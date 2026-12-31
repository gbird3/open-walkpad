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

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        statusItemController = StatusItemController(model: model)
        hideStrayWindows()
        DispatchQueue.main.async { [weak self] in
            self?.hideStrayWindows()
        }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        false
    }

    private func hideStrayWindows() {
        for window in NSApp.windows where !(window is NSPanel) {
            window.orderOut(nil)
            window.setIsVisible(false)
        }
    }
}
