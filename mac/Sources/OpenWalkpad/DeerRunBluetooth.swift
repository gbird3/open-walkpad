import CoreBluetooth
import Foundation
import DeerRunProtocol
import PadSession

struct NearbyPad: Identifiable, Equatable {
    let id: UUID
    var name: String
    var rssi: Int
    var advertisesDeerRunService: Bool
}

@MainActor
protocol DeerRunBluetoothDelegate: AnyObject {
    func bluetoothDidUpdateAvailability(_ available: Bool)
    func bluetoothDidUpdateNearby(_ pads: [NearbyPad])
    func bluetoothDidChangePhase(_ phase: ConnectionPhase, error: String?)
    func bluetoothDidReceive(_ status: TreadmillStatus)
    func bluetoothDidDisconnect(lastBeltState: BeltState?, unexpected: Bool)
}

@MainActor
final class DeerRunBluetooth: NSObject, @preconcurrency CBCentralManagerDelegate, @preconcurrency CBPeripheralDelegate {
    weak var delegate: DeerRunBluetoothDelegate?

    private var central: CBCentralManager!
    private var peripheral: CBPeripheral?
    private var writeCharacteristic: CBCharacteristic?
    private var notifyCharacteristic: CBCharacteristic?
    private var nearby: [UUID: NearbyPad] = [:]
    private var discovered: [UUID: CBPeripheral] = [:]
    private var mailbox = CommandMailbox()
    private var heartbeatTimer: Timer?
    private var lastNotifyAt = Date.distantPast
    private var lastBeltState: BeltState?
    private var writing = false
    private var telemetryLog: [(Date, String)] = []

    private let serviceUUID = CBUUID(string: "FBA0")
    private let writeUUID = CBUUID(string: "FBA1")
    private let notifyUUID = CBUUID(string: "FBA2")
    private let nameKeywords = ["pitpat", "deerrun", "superun", "walkingpad"]

    override init() {
        super.init()
        central = CBCentralManager(delegate: self, queue: .main)
    }

    var isBluetoothAvailable: Bool {
        central.state == .poweredOn
    }

    func startScan() {
        nearby.removeAll()
        delegate?.bluetoothDidUpdateNearby([])
        guard central.state == .poweredOn else {
            delegate?.bluetoothDidUpdateAvailability(false)
            return
        }
        delegate?.bluetoothDidChangePhase(.scanning, error: nil)
        central.scanForPeripherals(withServices: nil, options: [CBCentralManagerScanOptionAllowDuplicatesKey: false])
    }

    func stopScan() {
        central.stopScan()
    }

    func connect(id: UUID) {
        stopScan()
        let matches = central.retrievePeripherals(withIdentifiers: [id])
        guard let target = matches.first ?? discovered[id] else {
            delegate?.bluetoothDidChangePhase(.disconnected, error: "Saved pad is not available. Scan again.")
            return
        }
        connect(peripheral: target)
    }

    func disconnect() {
        stopHeartbeat()
        if let peripheral {
            central.cancelPeripheralConnection(peripheral)
        }
        peripheral = nil
        writeCharacteristic = nil
        notifyCharacteristic = nil
        mailbox = CommandMailbox()
        delegate?.bluetoothDidChangePhase(.disconnected, error: nil)
        delegate?.bluetoothDidDisconnect(lastBeltState: lastBeltState, unexpected: false)
    }

    /// Stop takes priority and is written immediately. Connecting never calls this with a start packet.
    func sendStop(mphDisplay: Bool) {
        mailbox.enqueueStop(mphDisplay: mphDisplay)
        flushWrite(force: true)
    }

    func send(_ packet: Data, isStop: Bool = false) {
        mailbox.enqueue(packet, isStop: isStop)
        flushWrite(force: true)
    }

    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        let available = central.state == .poweredOn
        delegate?.bluetoothDidUpdateAvailability(available)
        if !available {
            stopHeartbeat()
            delegate?.bluetoothDidChangePhase(.disconnected, error: bluetoothMessage(for: central.state))
        }
    }

    func centralManager(
        _ central: CBCentralManager,
        didDiscover peripheral: CBPeripheral,
        advertisementData: [String: Any],
        rssi RSSI: NSNumber
    ) {
        let advertised = (advertisementData[CBAdvertisementDataServiceUUIDsKey] as? [CBUUID]) ?? []
        let name = peripheral.name
            ?? (advertisementData[CBAdvertisementDataLocalNameKey] as? String)
            ?? ""
        let advertises = advertised.contains(serviceUUID)
        let nameHit = nameKeywords.contains { name.lowercased().contains($0) }
        guard advertises || nameHit else { return }

        discovered[peripheral.identifier] = peripheral
        nearby[peripheral.identifier] = NearbyPad(
            id: peripheral.identifier,
            name: name.isEmpty ? "Walking pad" : name,
            rssi: RSSI.intValue,
            advertisesDeerRunService: advertises
        )
        let sorted = nearby.values.sorted { $0.rssi > $1.rssi }
        delegate?.bluetoothDidUpdateNearby(sorted)
    }

    func centralManager(_ central: CBCentralManager, didConnect peripheral: CBPeripheral) {
        peripheral.delegate = self
        peripheral.discoverServices([serviceUUID])
        delegate?.bluetoothDidChangePhase(.connecting, error: nil)
    }

    func centralManager(_ central: CBCentralManager, didFailToConnect peripheral: CBPeripheral, error: Error?) {
        delegate?.bluetoothDidChangePhase(.disconnected, error: error?.localizedDescription ?? "Could not connect.")
    }

    func centralManager(_ central: CBCentralManager, didDisconnectPeripheral peripheral: CBPeripheral, error: Error?) {
        stopHeartbeat()
        writeCharacteristic = nil
        notifyCharacteristic = nil
        mailbox = CommandMailbox()
        self.peripheral = nil
        delegate?.bluetoothDidDisconnect(lastBeltState: lastBeltState, unexpected: true)
        delegate?.bluetoothDidChangePhase(.disconnected, error: error?.localizedDescription)
    }

    func peripheral(_ peripheral: CBPeripheral, didDiscoverServices error: Error?) {
        guard error == nil, let service = peripheral.services?.first(where: { $0.uuid == serviceUUID }) else {
            delegate?.bluetoothDidChangePhase(
                .disconnected,
                error: "This device did not expose DeerRun 0xFBA0. It is not treated as supported."
            )
            central.cancelPeripheralConnection(peripheral)
            return
        }
        peripheral.discoverCharacteristics([writeUUID, notifyUUID], for: service)
    }

    func peripheral(_ peripheral: CBPeripheral, didDiscoverCharacteristicsFor service: CBService, error: Error?) {
        writeCharacteristic = service.characteristics?.first(where: { $0.uuid == writeUUID })
        notifyCharacteristic = service.characteristics?.first(where: { $0.uuid == notifyUUID })
        guard let notifyCharacteristic, writeCharacteristic != nil else {
            delegate?.bluetoothDidChangePhase(
                .disconnected,
                error: "DeerRun 0xFBA1/0xFBA2 characteristics were missing."
            )
            central.cancelPeripheralConnection(peripheral)
            return
        }
        peripheral.setNotifyValue(true, for: notifyCharacteristic)
    }

    func peripheral(_ peripheral: CBPeripheral, didUpdateNotificationStateFor characteristic: CBCharacteristic, error: Error?) {
        guard error == nil, characteristic.isNotifying else {
            delegate?.bluetoothDidChangePhase(.disconnected, error: error?.localizedDescription ?? "Could not subscribe to telemetry.")
            return
        }
        // Connecting never starts the belt. Only the heartbeat is written here.
        mailbox = CommandMailbox()
        lastNotifyAt = Date()
        startHeartbeat()
        flushWrite(force: true)
        delegate?.bluetoothDidChangePhase(.connected, error: nil)
    }

    func peripheral(_ peripheral: CBPeripheral, didUpdateValueFor characteristic: CBCharacteristic, error: Error?) {
        guard error == nil, let data = characteristic.value else { return }
        lastNotifyAt = Date()
        recordTelemetry(data)
        if let status = DeerRunProtocol.parseNotification(data) {
            lastBeltState = status.beltState
            delegate?.bluetoothDidReceive(status)
        }
        flushWrite(force: false)
    }

    func peripheral(_ peripheral: CBPeripheral, didWriteValueFor characteristic: CBCharacteristic, error: Error?) {
        writing = false
        if error != nil {
            return
        }
        if mailbox.pendingCommand != nil {
            flushWrite(force: true)
        }
    }

    private func connect(peripheral: CBPeripheral) {
        self.peripheral = peripheral
        peripheral.delegate = self
        delegate?.bluetoothDidChangePhase(.connecting, error: nil)
        central.connect(peripheral, options: nil)
    }

    private func startHeartbeat() {
        stopHeartbeat()
        heartbeatTimer = Timer.scheduledTimer(withTimeInterval: 2.0, repeats: true) { [weak self] _ in
            Task { @MainActor in
                guard let self else { return }
                if Date().timeIntervalSince(self.lastNotifyAt) >= 1.8 {
                    self.flushWrite(force: false)
                }
            }
        }
    }

    private func stopHeartbeat() {
        heartbeatTimer?.invalidate()
        heartbeatTimer = nil
    }

    private func flushWrite(force: Bool) {
        guard let peripheral, let writeCharacteristic else { return }
        if writing && !force { return }
        if mailbox.pendingIsStop {
            writing = true
            let packet = mailbox.nextWrite()
            peripheral.writeValue(packet, for: writeCharacteristic, type: .withResponse)
            return
        }
        if writing { return }
        writing = true
        let packet = mailbox.nextWrite()
        peripheral.writeValue(packet, for: writeCharacteristic, type: .withResponse)
    }

    func telemetryLogText(padName: String?) -> String {
        let cutoff = Date().addingTimeInterval(-5 * 60)
        telemetryLog.removeAll { $0.0 < cutoff }
        let formatter = ISO8601DateFormatter()
        var lines = [
            "Open Walkpad telemetry log",
            "pad: \(padName ?? "none")",
            "frames: \(telemetryLog.count)",
        ]
        for sample in telemetryLog {
            lines.append("\(formatter.string(from: sample.0)) \(sample.1)")
        }
        return lines.joined(separator: "\n")
    }

    private func recordTelemetry(_ data: Data) {
        let cutoff = Date().addingTimeInterval(-5 * 60)
        telemetryLog.append((Date(), data.hexString))
        telemetryLog.removeAll { $0.0 < cutoff }
    }

    private func bluetoothMessage(for state: CBManagerState) -> String {
        switch state {
        case .poweredOff:
            return "Bluetooth is off."
        case .unauthorized:
            return "Bluetooth permission is required."
        case .unsupported:
            return "Bluetooth is unavailable on this Mac."
        case .resetting:
            return "Bluetooth is resetting."
        default:
            return "Bluetooth is unavailable."
        }
    }
}
