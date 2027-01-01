import Foundation
import DeerRunProtocol

/// The left-hand popover action. Connect never starts the belt.
public enum PopoverPrimaryAction: String, Equatable, Sendable {
    case connect
    case start
    case pause
    case resume
}

/// Visible Mac popover controls for the current connection and belt state.
public struct PopoverControlLayout: Equatable, Sendable {
    public var primary: PopoverPrimaryAction?
    public var showsStop: Bool
    public var primaryEnabled: Bool
    public var stopEnabled: Bool

    public init(
        primary: PopoverPrimaryAction?,
        showsStop: Bool,
        primaryEnabled: Bool,
        stopEnabled: Bool
    ) {
        self.primary = primary
        self.showsStop = showsStop
        self.primaryEnabled = primaryEnabled
        self.stopEnabled = stopEnabled
    }

    public var isSplit: Bool {
        primary != nil && showsStop
    }
}

/// Maps connection and belt state to the split-button popover controls.
public enum PopoverControls {
    /// True when the belt may still be moving, so Stop must stay visible.
    public static func beltMayBeMoving(
        connected: Bool,
        beltState: BeltState?,
        speedKmh: Double?,
        startPending: Bool = false,
        resumePending: Bool = false,
        stopPending: Bool = false
    ) -> Bool {
        if startPending || resumePending || stopPending { return true }
        if let speedKmh, speedKmh > 0.05 { return true }
        switch beltState {
        case .running, .starting, .paused:
            return true
        case .stopped:
            return false
        case .none:
            // Unknown while connected is treated as moving until the pad reports stopped.
            return connected
        }
    }

    public static func layout(
        phase: ConnectionPhase,
        beltState: BeltState?,
        speedKmh: Double? = nil,
        startPending: Bool = false,
        resumePending: Bool = false,
        stopPending: Bool = false,
        bluetoothAvailable: Bool = true
    ) -> PopoverControlLayout {
        let connected = phase == .connected
        let moving = beltMayBeMoving(
            connected: connected,
            beltState: beltState,
            speedKmh: speedKmh,
            startPending: startPending,
            resumePending: resumePending,
            stopPending: stopPending
        )

        if !connected {
            let connecting = phase == .connecting || phase == .scanning || phase == .reconnecting
            return PopoverControlLayout(
                primary: .connect,
                showsStop: moving,
                primaryEnabled: bluetoothAvailable && !connecting,
                stopEnabled: false
            )
        }

        if moving {
            let primary: PopoverPrimaryAction?
            switch beltState {
            case .paused:
                primary = stopPending ? nil : .resume
            case .running, .starting:
                primary = .pause
            case .stopped:
                primary = .pause
            case .none:
                primary = (startPending || resumePending || (speedKmh ?? 0) > 0.05) ? .pause : nil
            }
            return PopoverControlLayout(
                primary: primary,
                showsStop: true,
                primaryEnabled: primary != nil,
                stopEnabled: true
            )
        }

        return PopoverControlLayout(
            primary: .start,
            showsStop: false,
            primaryEnabled: true,
            stopEnabled: false
        )
    }
}
