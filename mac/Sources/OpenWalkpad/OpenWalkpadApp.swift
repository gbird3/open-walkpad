import AppKit
import SwiftUI

@main
struct OpenWalkpadApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        // SwiftUI requires a scene. The menu bar panel is owned by AppDelegate.
        WindowGroup(id: "unused") {
            EmptyView()
                .frame(width: 0, height: 0)
        }
        .windowResizability(.contentSize)
        .defaultSize(width: 1, height: 1)
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let model = AppModel()
    private var statusItemController: StatusItemController?
    private var chrome: AppChrome?
    private var installMover: InstallMover?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        let status = StatusItemController(model: model)
        statusItemController = status
        chrome = AppChrome(model: model, statusItemController: status)
        installMover = InstallMover(model: model)
        hideStrayWindows()
        if CommandLine.arguments.contains("--menubar-preview") {
            UserDefaults.standard.set(true, forKey: "installPromptDontAskAgain")
            model.applyMenuBarPreview()
        }
        DispatchQueue.main.async { [weak self] in
            self?.installMover?.considerPrompt()
        }
        DispatchQueue.main.async { [weak self] in
            self?.hideStrayWindows()
        }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        false
    }

    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        .terminateNow
    }

    private func hideStrayWindows() {
        for window in NSApp.windows where window.title.isEmpty && !(window is NSPanel) {
            window.orderOut(nil)
            window.setIsVisible(false)
        }
    }
}
