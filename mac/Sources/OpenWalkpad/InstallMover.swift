import AppKit
import Foundation
import PadSession

@MainActor
final class InstallMover {
    private let model: AppModel
    private var shownThisLaunch = false
    private let defaultsKey = "installPromptDontAskAgain"
    private let destination = URL(fileURLWithPath: "/Applications/Open Walkpad.app")

    init(model: AppModel) {
        self.model = model
        model.beltStateHandler = { [weak self] in
            self?.considerPrompt()
        }
    }

    func considerPrompt() {
        // Telemetry calls this on every frame. Ask once per launch, and only after a moving belt stops.
        guard !shownThisLaunch else { return }
        let path = Bundle.main.bundleURL.path
        let dontAsk = UserDefaults.standard.bool(forKey: defaultsKey)
        switch InstallPolicy.decision(bundlePath: path, dontAskAgain: dontAsk, beltState: model.lastBeltState) {
        case .skip, .deferUntilBeltStops:
            break
        case .prompt:
            shownThisLaunch = true
            presentPrompt()
        }
    }

    private func presentPrompt() {
        let alert = NSAlert()
        alert.messageText = "Move Open Walkpad to Applications?"
        alert.informativeText = "Open Walkpad works best from the Applications folder. The belt is not moving."
        alert.addButton(withTitle: "Move")
        alert.addButton(withTitle: "Not Now")
        alert.showsSuppressionButton = true
        alert.suppressionButton?.title = "Don't ask again"
        NSApp.activate(ignoringOtherApps: true)
        let response = alert.runModal()
        if alert.suppressionButton?.state == .on {
            UserDefaults.standard.set(true, forKey: defaultsKey)
        }
        guard response == .alertFirstButtonReturn else { return }
        do {
            try moveToApplications()
        } catch {
            let failure = NSAlert()
            failure.messageText = "Could not move Open Walkpad"
            failure.informativeText = error.localizedDescription
            failure.runModal()
        }
    }

    private func moveToApplications() throws {
        let source = Bundle.main.bundleURL
        quitExistingCopy()
        do {
            try replaceCopy(from: source, to: destination)
        } catch {
            try replaceCopyWithAdministrator(from: source, to: destination)
        }
        stripQuarantine(destination)
        let configuration = NSWorkspace.OpenConfiguration()
        NSWorkspace.shared.openApplication(at: destination, configuration: configuration) { _, error in
            DispatchQueue.main.async {
                if error == nil {
                    try? FileManager.default.trashItem(at: source, resultingItemURL: nil)
                    NSApp.terminate(nil)
                }
            }
        }
    }

    private func quitExistingCopy() {
        let destinationPath = destination.standardizedFileURL.path
        for app in NSWorkspace.shared.runningApplications {
            guard app.bundleURL?.standardizedFileURL.path == destinationPath else { continue }
            if app.processIdentifier == ProcessInfo.processInfo.processIdentifier { continue }
            app.terminate()
        }
        let deadline = Date().addingTimeInterval(3)
        while Date() < deadline {
            let stillRunning = NSWorkspace.shared.runningApplications.contains {
                $0.bundleURL?.standardizedFileURL.path == destinationPath
                    && $0.processIdentifier != ProcessInfo.processInfo.processIdentifier
            }
            if !stillRunning { break }
            RunLoop.current.run(until: Date().addingTimeInterval(0.1))
        }
    }

    private func replaceCopy(from source: URL, to destination: URL) throws {
        let manager = FileManager.default
        if manager.fileExists(atPath: destination.path) {
            try manager.removeItem(at: destination)
        }
        try manager.copyItem(at: source, to: destination)
    }

    private func replaceCopyWithAdministrator(from source: URL, to destination: URL) throws {
        let script = """
        do shell script "rm -rf " & quoted form of "\(destination.path)" & " && cp -R " & quoted form of "\(source.path)" & " " & quoted form of "\(destination.path)" with administrator privileges
        """
        var error: NSDictionary?
        guard let appleScript = NSAppleScript(source: script) else {
            throw InstallError.administratorCopyFailed
        }
        appleScript.executeAndReturnError(&error)
        if error != nil || !FileManager.default.fileExists(atPath: destination.path) {
            throw InstallError.administratorCopyFailed
        }
    }

    private func stripQuarantine(_ url: URL) {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/xattr")
        process.arguments = ["-dr", "com.apple.quarantine", url.path]
        try? process.run()
        process.waitUntilExit()
    }
}

private enum InstallError: LocalizedError {
    case administratorCopyFailed

    var errorDescription: String? {
        "macOS did not allow the copy into Applications."
    }
}
