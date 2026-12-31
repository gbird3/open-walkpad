import Foundation

/// Text handed to a user-installed Shortcut. Open Walkpad does not write HealthKit.
public enum HealthHandoff {
    public static let defaultShortcutName = "Open Walkpad Health"

    public static func shortcutInput(for session: WalkSession) -> String {
        let miles = String(format: "%.2f", session.distanceMi)
        return "steps=\(session.steps); miles=\(miles); duration_sec=\(session.durationSec); calories=\(session.calories); steps_source=\(session.stepSource.rawValue)"
    }
}
