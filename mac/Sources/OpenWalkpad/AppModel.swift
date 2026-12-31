import Foundation
import SwiftUI
import DeerRunProtocol
import PadSession

@MainActor
final class AppModel: ObservableObject, @MainActor DeerRunBluetoothDelegate {
    @Published var phase: ConnectionPhase = .idle
    @Published var bluetoothAvailable = true
    @Published var nearbyPads: [NearbyPad] = []
    @Published var savedPadID: UUID?
    @Published var savedPadName: String?
    @Published var lastStatus: TreadmillStatus?
    @Published var lastBeltState: BeltState?
    @Published var lastError: String?
    @Published var pairingVisible = false
    @Published var stopPending = false
    @Published var commandPending = false
    @Published var commandError: String?
    @Published var targetMph = 1.2
    @Published var compact = false

    private var pendingCommand: PendingBeltCommand?
    private var ackTimer: Timer?

    private let bluetooth = DeerRunBluetooth()
    private let defaults = UserDefaults.standard

    init() {
        bluetooth.delegate = self
        if let raw = defaults.string(forKey: "savedPadID") {
            savedPadID = UUID(uuidString: raw)
        }
        savedPadName = defaults.string(forKey: "savedPadName")
        if savedPadID != nil {
            pairingVisible = false
        }
    }

    var snapshot: PadSessionSnapshot {
        PadSessionSnapshot(
            phase: phase,
            lastBeltState: lastBeltState,
            lastStatus: lastStatus,
            savedPadName: savedPadName,
            bluetoothAvailable: bluetoothAvailable
        )
    }

    var menuBarState: MenuBarIconState {
        PadSession.menuBarIconState(for: snapshot)
    }

    var isConnected: Bool { phase == .connected }

    var padTitle: String {
        savedPadName ?? "No saved pad"
    }

    var connectionDetail: String {
        if !bluetoothAvailable {
            return "Bluetooth off"
        }
        if phase == .idle && savedPadID == nil {
            return "Pair a walking pad"
        }
        switch phase {
        case .connected:
            return "Connected · Bluetooth"
        case .connecting:
            return "Connecting · Bluetooth"
        case .scanning:
            return "Scanning · Bluetooth"
        case .reconnecting:
            return "Reconnecting · Bluetooth"
        case .disconnected:
            return savedPadID == nil ? "Not connected" : "Disconnected"
        case .idle:
            return savedPadID == nil ? "Pair a walking pad" : "Saved on this Mac"
        }
    }

    var chipText: String {
        if !bluetoothAvailable || phase == .disconnected { return "Disconnected" }
        if phase == .connecting || phase == .scanning { return "Connecting" }
        if phase == .reconnecting { return "Reconnecting" }
        switch lastBeltState {
        case .running, .starting: return "Running"
        case .paused: return "Paused"
        default: return "Idle"
        }
    }

    var speedMphText: String {
        guard let lastStatus else { return "0.0" }
        return String(format: "%.1f", lastStatus.speedMph)
    }

    var menuBarSpeedText: String? {
        guard menuBarState == .running, let lastStatus else { return nil }
        return String(format: "%.1f mph", lastStatus.speedMph)
    }

    var durationText: String {
        let seconds = lastStatus?.durationSec ?? 0
        return String(format: "%d:%02d", seconds / 60, seconds % 60)
    }

    var distanceText: String {
        String(format: "%.2f mi", lastStatus?.distanceMi ?? 0)
    }

    var stepsText: String {
        let steps = lastStatus?.steps ?? 0
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        return formatter.string(from: NSNumber(value: steps)) ?? "\(steps)"
    }

    var mphDisplay: Bool {
        lastStatus?.unitMode != .kmh
    }

    func startPairing() {
        pairingVisible = true
        lastError = nil
        bluetooth.startScan()
    }

    func cancelPairing() {
        bluetooth.stopScan()
        pairingVisible = false
        if phase == .scanning {
            phase = savedPadID == nil ? .idle : .disconnected
        }
    }

    func selectPad(_ pad: NearbyPad) {
        savedPadID = pad.id
        savedPadName = pad.name
        defaults.set(pad.id.uuidString, forKey: "savedPadID")
        defaults.set(pad.name, forKey: "savedPadName")
        pairingVisible = false
        bluetooth.connect(id: pad.id)
    }

    func reconnect() {
        guard let savedPadID else {
            startPairing()
            return
        }
        lastError = nil
        bluetooth.connect(id: savedPadID)
    }

    var speedLimits: (min: Double, max: Double) {
        BeltControl.mphLimits(maxSpeedKmh: lastStatus?.maxSpeedKmh)
    }

    var canDecreaseSpeed: Bool {
        isConnected && targetMph > speedLimits.min + 0.001
    }

    var canIncreaseSpeed: Bool {
        isConnected && targetMph < speedLimits.max - 0.001
    }

    func primaryControl() {
        guard isConnected else { return }
        switch lastBeltState {
        case .running, .starting:
            send(.pause, packet: BeltControl.pausePacket(mphDisplay: mphDisplay))
        case .paused:
            send(.resume, packet: BeltControl.startPacket(mphDisplay: mphDisplay))
        case .stopped, .none:
            send(.start, packet: BeltControl.startPacket(mphDisplay: mphDisplay))
        }
    }

    func stop() {
        guard isConnected else { return }
        commandError = nil
        stopPending = true
        pendingCommand = .stop
        commandPending = true
        bluetooth.sendStop(mphDisplay: mphDisplay)
        armAckTimer()
    }

    func nudgeSpeed(_ delta: Double) {
        guard isConnected else { return }
        let limits = speedLimits
        let next = BeltControl.steppedMph(targetMph, delta: delta, minMph: limits.min, maxMph: limits.max)
        applyTarget(next)
    }

    func choosePreset(_ mph: Double) {
        guard isConnected else { return }
        let limits = speedLimits
        let clamped = min(max(mph, limits.min), limits.max)
        applyTarget(clamped)
    }

    private func applyTarget(_ mph: Double) {
        targetMph = mph
        guard let packet = BeltControl.speedChangePacket(
            mph: mph,
            beltState: lastBeltState,
            mphDisplay: mphDisplay
        ) else {
            return
        }
        send(.speed(mph: mph), packet: packet)
    }

    private func send(_ command: PendingBeltCommand, packet: Data) {
        commandError = nil
        pendingCommand = command
        commandPending = true
        bluetooth.send(packet)
        armAckTimer()
    }

    private func armAckTimer() {
        ackTimer?.invalidate()
        ackTimer = Timer.scheduledTimer(withTimeInterval: 2.5, repeats: false) { [weak self] _ in
            Task { @MainActor in
                guard let self, let pending = self.pendingCommand else { return }
                self.commandError = pending.timeoutMessage
                self.pendingCommand = nil
                self.commandPending = false
                self.stopPending = false
            }
        }
    }

    private func clearPendingIfAcknowledged(by status: TreadmillStatus) {
        guard let pendingCommand, pendingCommand.isAcknowledged(by: status) else { return }
        self.pendingCommand = nil
        commandPending = false
        stopPending = false
        commandError = nil
        ackTimer?.invalidate()
        ackTimer = nil
    }

    func bluetoothDidUpdateAvailability(_ available: Bool) {
        bluetoothAvailable = available
        if !available {
            phase = .disconnected
        } else if phase == .disconnected && savedPadID == nil && lastStatus == nil {
            phase = .idle
        }
    }

    func bluetoothDidUpdateNearby(_ pads: [NearbyPad]) {
        nearbyPads = pads
    }

    func bluetoothDidChangePhase(_ phase: ConnectionPhase, error: String?) {
        self.phase = phase
        if let error {
            lastError = error
        } else if phase == .connected {
            lastError = nil
            stopPending = false
        }
        if phase == .connected || phase == .connecting {
            pairingVisible = false
        }
    }

    func bluetoothDidReceive(_ status: TreadmillStatus) {
        lastStatus = status
        lastBeltState = status.beltState
        if status.beltState == .running || status.beltState == .starting || status.beltState == .paused {
            if status.targetSpeedMph > 0 {
                targetMph = status.targetSpeedMph
            } else if status.speedMph > 0 {
                targetMph = status.speedMph
            }
        }
        clearPendingIfAcknowledged(by: status)
    }

    func bluetoothDidDisconnect(lastBeltState: BeltState?) {
        // A disconnect never reports the belt as stopped.
        self.lastBeltState = PadSession.beltStateAfterDisconnect(previous: lastBeltState ?? self.lastBeltState)
        stopPending = false
        commandPending = false
        pendingCommand = nil
        ackTimer?.invalidate()
    }
}
