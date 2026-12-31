import Foundation
import DeerRunProtocol

/// Connection and belt-safety rules that stay independent of CoreBluetooth.
public enum ConnectionPhase: String, Equatable, Sendable {
    case idle
    case scanning
    case connecting
    case connected
    case reconnecting
    case disconnected
}

public enum MenuBarIconState: String, Equatable, Sendable {
    case idle
    case connecting
    case running
    case paused
    case disconnected
}

public struct PadSessionSnapshot: Equatable, Sendable {
    public var phase: ConnectionPhase
    public var lastBeltState: BeltState?
    public var lastStatus: TreadmillStatus?
    public var savedPadName: String?
    public var bluetoothAvailable: Bool

    public init(
        phase: ConnectionPhase = .idle,
        lastBeltState: BeltState? = nil,
        lastStatus: TreadmillStatus? = nil,
        savedPadName: String? = nil,
        bluetoothAvailable: Bool = true
    ) {
        self.phase = phase
        self.lastBeltState = lastBeltState
        self.lastStatus = lastStatus
        self.savedPadName = savedPadName
        self.bluetoothAvailable = bluetoothAvailable
    }
}

public enum PadSession {
    /// Writes issued while connecting. Heartbeat is allowed. Start is never included.
    public static func packetsIssuedOnConnect() -> [Data] {
        [DeerRunProtocol.heartbeatPacket]
    }

    public static func connectStartsBelt() -> Bool {
        packetsIssuedOnConnect().contains { packet in
            packet.count == 23 && (packet[12] & 0xF7) == DeerRunProtocol.commandStartSetSpeed
        }
    }

    /// A dropped connection keeps the last known belt state. The belt is not reported as stopped.
    public static func beltStateAfterDisconnect(previous: BeltState?) -> BeltState? {
        previous
    }

    public static func disconnectReportsBeltStopped(previous: BeltState?) -> Bool {
        beltStateAfterDisconnect(previous: previous) == .stopped && previous != .stopped
    }

    public static func menuBarIconState(for snapshot: PadSessionSnapshot) -> MenuBarIconState {
        switch snapshot.phase {
        case .scanning, .connecting, .reconnecting:
            return .connecting
        case .disconnected:
            return .disconnected
        case .idle:
            return snapshot.bluetoothAvailable ? .idle : .disconnected
        case .connected:
            switch snapshot.lastBeltState {
            case .running, .starting:
                return .running
            case .paused:
                return .paused
            case .stopped, .none:
                return .idle
            }
        }
    }
}

/// Outbound DeerRun writes. Stop replaces any queued command and is the next packet written.
public struct CommandMailbox: Equatable, Sendable {
    public private(set) var pendingCommand: Data?
    public private(set) var pendingIsStop: Bool = false

    public init() {}

    public mutating func enqueue(_ packet: Data, isStop: Bool = false) {
        if isStop {
            pendingCommand = packet
            pendingIsStop = true
            return
        }
        if pendingIsStop {
            return
        }
        pendingCommand = packet
        pendingIsStop = false
    }

    public mutating func enqueueStop(mphDisplay: Bool = true) {
        enqueue(
            DeerRunProtocol.makeCommandPacket(
                command: DeerRunProtocol.commandStop,
                speedKmh: 0,
                mphDisplay: mphDisplay
            ),
            isStop: true
        )
    }

    /// Next write. A queued Stop wins over heartbeat and every other command.
    public mutating func nextWrite() -> Data {
        if let pendingCommand {
            let packet = pendingCommand
            self.pendingCommand = nil
            pendingIsStop = false
            return packet
        }
        return DeerRunProtocol.heartbeatPacket
    }
}
