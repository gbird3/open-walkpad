import Foundation
import DeerRunProtocol

public enum InstallDecision: Equatable, Sendable {
    case skip
    case deferUntilBeltStops
    case prompt
}

public enum InstallPolicy {
    /// Prompt only when the app is outside /Applications, the user has not opted out,
    /// and the belt is not moving. A moving belt defers the prompt.
    public static func decision(
        bundlePath: String,
        dontAskAgain: Bool,
        beltState: BeltState?
    ) -> InstallDecision {
        if dontAskAgain || isInApplications(bundlePath) {
            return .skip
        }
        if beltIsMoving(beltState) {
            return .deferUntilBeltStops
        }
        return .prompt
    }

    public static func isInApplications(_ bundlePath: String) -> Bool {
        let path = (bundlePath as NSString).standardizingPath
        return path == "/Applications" || path.hasPrefix("/Applications/")
    }

    public static func beltIsMoving(_ beltState: BeltState?) -> Bool {
        switch beltState {
        case .running, .starting:
            return true
        case .paused, .stopped, .none:
            return false
        }
    }
}
