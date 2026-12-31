import Foundation
import PadSession

enum HealthShortcut {
    /// Runs the user-installed Shortcut. Does not import or call HealthKit.
    static func handOff(_ session: WalkSession, shortcutName: String) -> String? {
        let input = HealthHandoff.shortcutInput(for: session)
        let file = FileManager.default.temporaryDirectory.appendingPathComponent("open-walkpad-health.txt")
        do {
            try input.write(to: file, atomically: true, encoding: .utf8)
        } catch {
            return "Could not prepare the walk for Shortcuts."
        }
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/shortcuts")
        process.arguments = ["run", shortcutName, "--input-path", file.path]
        let err = Pipe()
        process.standardError = err
        do {
            try process.run()
            process.waitUntilExit()
        } catch {
            return "Could not run the Shortcuts app."
        }
        if process.terminationStatus != 0 {
            return "Shortcut “\(shortcutName)” did not run. Install it from the setup notes, then try again."
        }
        return nil
    }
}
