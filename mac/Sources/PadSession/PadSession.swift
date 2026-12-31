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

public enum QuitDecision: Equatable, Sendable {
    case quitNow
    case warnBeltMayKeepMoving
}

public enum QuitPolicy {
    /// Quitting does not stop the belt. Warn when the last known state is still moving or paused.
    public static func decision(beltState: BeltState?) -> QuitDecision {
        switch beltState {
        case .running, .starting, .paused:
            return .warnBeltMayKeepMoving
        case .stopped, .none:
            return .quitNow
        }
    }
}

/// DeerRun control packets and speed steps. Bytes match the Python bridge and protocol.js.
public enum BeltControl {
    public static let speedStepMph = 0.1
    public static let defaultPresetsMph: [(mph: Double, name: String)] = [
        (1.2, "Typing"),
        (1.8, "Walking"),
        (2.2, "Calls"),
        (2.6, "Brisk"),
    ]

    public static func startPacket(mphDisplay: Bool) -> Data {
        DeerRunProtocol.makeCommandPacket(
            command: DeerRunProtocol.commandStartSetSpeed,
            speedKmh: 0,
            mphDisplay: mphDisplay
        )
    }

    public static func pausePacket(mphDisplay: Bool) -> Data {
        DeerRunProtocol.makeCommandPacket(
            command: DeerRunProtocol.commandPause,
            speedKmh: 0,
            mphDisplay: mphDisplay
        )
    }

    public static func stopPacket(mphDisplay: Bool) -> Data {
        DeerRunProtocol.makeCommandPacket(
            command: DeerRunProtocol.commandStop,
            speedKmh: 0,
            mphDisplay: mphDisplay
        )
    }

    public static func speedPacket(mph: Double, mphDisplay: Bool) -> Data {
        DeerRunProtocol.makeCommandPacket(
            command: DeerRunProtocol.commandStartSetSpeed,
            speedKmh: mph * DeerRunProtocol.kmhPerMph,
            mphDisplay: mphDisplay
        )
    }

    public static func mphLimits(maxSpeedKmh: Double?) -> (min: Double, max: Double) {
        let maxKmh = maxSpeedKmh ?? DeerRunProtocol.maxSpeedKmh
        let minMph = (DeerRunProtocol.minSpeedKmh / DeerRunProtocol.kmhPerMph * 10).rounded() / 10
        let maxMph = (maxKmh / DeerRunProtocol.kmhPerMph * 10).rounded() / 10
        return (minMph, max(minMph, maxMph))
    }

    /// Step by 0.1 mph and clamp. Values never wrap.
    public static func steppedMph(_ current: Double, delta: Double, minMph: Double, maxMph: Double) -> Double {
        let next = ((current + delta) * 10).rounded() / 10
        return min(max(next, minMph), maxMph)
    }

    /// A preset or speed change may write only while the belt is already moving or paused.
    /// While stopped, the target stays local so the belt does not start.
    public static func speedChangePacket(
        mph: Double,
        beltState: BeltState?,
        mphDisplay: Bool
    ) -> Data? {
        switch beltState {
        case .running, .starting, .paused:
            return speedPacket(mph: mph, mphDisplay: mphDisplay)
        case .stopped, .none:
            return nil
        }
    }
}

public enum PendingBeltCommand: Equatable, Sendable {
    case start
    case pause
    case resume
    case stop
    case speed(mph: Double)

    public func isAcknowledged(by status: TreadmillStatus) -> Bool {
        switch self {
        case .start, .resume:
            return status.beltState == .running || status.beltState == .starting
        case .pause:
            return status.beltState == .paused
        case .stop:
            return status.beltState == .stopped
        case .speed(let mph):
            return abs(status.targetSpeedMph - mph) < 0.15 || abs(status.speedMph - mph) < 0.15
        }
    }

    public var timeoutMessage: String {
        switch self {
        case .start:
            return "Start not confirmed. The pad did not report the belt starting."
        case .pause:
            return "Pause not confirmed. The pad did not report the belt paused."
        case .resume:
            return "Resume not confirmed. The pad did not report the belt running."
        case .stop:
            return "Stop not confirmed. No reply from the pad. Press Stop again, or use the pad's remote."
        case .speed(let mph):
            return String(format: "Speed not confirmed. The pad did not confirm %.1f mph.", mph)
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
