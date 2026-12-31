import AppKit
import Carbon
import SwiftUI
import PadSession

@MainActor
final class AppChrome: NSObject {
    let model: AppModel
    private var settingsWindow: NSWindow?
    private var overlayPanel: NSPanel?
    private var hotKeys: [EventHotKeyRef] = []
    private var hotKeyHandlerInstalled = false
    private weak var statusItemController: StatusItemController?

    init(model: AppModel, statusItemController: StatusItemController) {
        self.model = model
        self.statusItemController = statusItemController
        super.init()
        model.openSettingsHandler = { [weak self] in self?.showSettings() }
        model.openShortcutsHandler = { [weak self] in self?.toggleOverlay() }
        model.quitHandler = { [weak self] in self?.requestQuit() }
        model.quitMenuHandler = { [weak self] in self?.showStatusMenu() }
        model.reloadShortcutsHandler = { [weak self] in self?.registerHotKeys() }
        model.openPopoverHandler = { [weak self] in self?.statusItemController?.openFromChrome() }
        model.closePopoverHandler = { [weak self] in self?.statusItemController?.closeFromChrome() }
        installMainMenu()
        registerHotKeys()
        NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            self?.handleLocalKey(event) ?? event
        }
    }

    func showSettings() {
        model.closePopover()
        if settingsWindow == nil {
            let window = NSWindow(
                contentRect: NSRect(x: 0, y: 0, width: 620, height: 520),
                styleMask: [.titled, .closable, .miniaturizable],
                backing: .buffered,
                defer: false
            )
            window.title = "Settings"
            window.isReleasedWhenClosed = false
            window.hidesOnDeactivate = false
            window.collectionBehavior = [.moveToActiveSpace, .fullScreenAuxiliary]
            window.contentView = NSHostingView(rootView: SettingsView(model: model, settings: model.settings))
            settingsWindow = window
        }
        placeOnScreen(settingsWindow)
        // Accessory apps have no Dock icon, so the window has to be activated explicitly.
        NSApp.activate(ignoringOtherApps: true)
        settingsWindow?.makeKeyAndOrderFront(nil)
        settingsWindow?.orderFrontRegardless()
    }

    private func placeOnScreen(_ window: NSWindow?) {
        guard let window else { return }
        let screen = NSScreen.main ?? NSScreen.screens.first
        let visible = screen?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1280, height: 800)
        let size = window.frame.size
        let origin = NSPoint(
            x: visible.midX - size.width / 2,
            y: visible.midY - size.height / 2
        )
        window.setFrame(NSRect(origin: origin, size: size), display: true)
    }

    func toggleOverlay() {
        if overlayPanel?.isVisible == true {
            overlayPanel?.orderOut(nil)
            return
        }
        let panel = overlayPanel ?? NSPanel(
            contentRect: NSRect(x: 0, y: 0, width: 480, height: 320),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        panel.title = "Keyboard shortcuts"
        panel.isReleasedWhenClosed = false
        panel.contentView = NSHostingView(rootView: ShortcutOverlay(settings: model.settings) { [weak self] in
            self?.overlayPanel?.orderOut(nil)
        })
        panel.center()
        overlayPanel = panel
        NSApp.activate(ignoringOtherApps: true)
        panel.makeKeyAndOrderFront(nil)
    }

    func requestQuit() {
        switch QuitPolicy.decision(beltState: model.lastBeltState) {
        case .quitNow:
            NSApp.terminate(nil)
        case .warnBeltMayKeepMoving:
            let alert = NSAlert()
            alert.messageText = "The belt keeps moving"
            alert.informativeText = "Quitting Open Walkpad does not stop the belt. Stop and Quit sends Stop first. Quit leaves the belt as it is."
            alert.addButton(withTitle: "Stop and Quit")
            alert.addButton(withTitle: "Quit")
            alert.addButton(withTitle: "Cancel")
            NSApp.activate(ignoringOtherApps: true)
            switch alert.runModal() {
            case .alertFirstButtonReturn:
                model.stop()
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                    NSApp.terminate(nil)
                }
            case .alertSecondButtonReturn:
                NSApp.terminate(nil)
            default:
                break
            }
        }
    }

    func showStatusMenu() {
        let menu = NSMenu()
        menu.addItem(withTitle: "Settings…", action: #selector(menuSettings), keyEquivalent: ",")
        menu.addItem(withTitle: "Keyboard Shortcuts", action: #selector(menuShortcuts), keyEquivalent: "")
        menu.addItem(withTitle: "Copy telemetry log", action: #selector(menuCopyTelemetry), keyEquivalent: "")
        menu.addItem(.separator())
        menu.addItem(withTitle: "Quit Open Walkpad", action: #selector(menuQuit), keyEquivalent: "q")
        for item in menu.items { item.target = self }
        if let button = statusItemController?.statusButton {
            menu.popUp(positioning: nil, at: NSPoint(x: 0, y: button.bounds.height + 4), in: button)
        }
    }

    @objc private func menuSettings() { showSettings() }
    @objc private func menuShortcuts() { toggleOverlay() }
    @objc private func menuQuit() { requestQuit() }

    @objc private func menuCopyTelemetry() {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(model.copyTelemetryLog(), forType: .string)
    }

    private func installMainMenu() {
        let main = NSMenu()
        let appItem = NSMenuItem()
        let appMenu = NSMenu()
        appMenu.addItem(withTitle: "Settings…", action: #selector(menuSettings), keyEquivalent: ",")
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: "Quit Open Walkpad", action: #selector(menuQuit), keyEquivalent: "q")
        for item in appMenu.items { item.target = self }
        appItem.submenu = appMenu
        main.addItem(appItem)
        NSApp.mainMenu = main
    }

    private func handleLocalKey(_ event: NSEvent) -> NSEvent? {
        if event.modifierFlags.contains(.command), event.charactersIgnoringModifiers == "," {
            showSettings()
            return nil
        }
        if event.modifierFlags.contains(.command), event.charactersIgnoringModifiers == "q" {
            requestQuit()
            return nil
        }
        if event.keyCode == 53, overlayPanel?.isVisible == true {
            overlayPanel?.orderOut(nil)
            return nil
        }
        return event
    }

    func registerHotKeys() {
        for key in hotKeys {
            UnregisterEventHotKey(key)
        }
        hotKeys.removeAll()
        guard model.settings.shortcutsEnabled else { return }
        installHotKeyHandler()
        for (index, shortcut) in model.settings.shortcuts.enumerated() {
            guard let code = Self.carbonKey(shortcut.key) else { continue }
            var ref: EventHotKeyRef?
            let hotKeyID = EventHotKeyID(signature: OSType(0x4F575053), id: UInt32(index + 1))
            let status = RegisterEventHotKey(
                code,
                UInt32(controlKey | optionKey),
                hotKeyID,
                GetApplicationEventTarget(),
                0,
                &ref
            )
            if status == noErr, let ref {
                hotKeys.append(ref)
            }
        }
    }

    private func installHotKeyHandler() {
        guard !hotKeyHandlerInstalled else { return }
        hotKeyHandlerInstalled = true
        var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(
            GetApplicationEventTarget(),
            { _, event, userData -> OSStatus in
                guard let userData else { return noErr }
                let chrome = Unmanaged<AppChrome>.fromOpaque(userData).takeUnretainedValue()
                var hotKeyID = EventHotKeyID()
                GetEventParameter(
                    event,
                    EventParamName(kEventParamDirectObject),
                    EventParamType(typeEventHotKeyID),
                    nil,
                    MemoryLayout<EventHotKeyID>.size,
                    nil,
                    &hotKeyID
                )
                Task { @MainActor in
                    chrome.handleHotKey(id: hotKeyID.id)
                }
                return noErr
            },
            1,
            &spec,
            Unmanaged.passUnretained(self).toOpaque(),
            nil
        )
    }

    private func handleHotKey(id: UInt32) {
        let index = Int(id) - 1
        guard model.settings.shortcuts.indices.contains(index) else { return }
        switch model.settings.shortcuts[index].id {
        case "stop": model.stop()
        case "primary": model.primaryControl()
        case "faster": model.nudgeSpeed(model.settings.speedIncrementMph)
        case "slower": model.nudgeSpeed(-model.settings.speedIncrementMph)
        case "preset1": model.choosePreset(model.settings.presets[0].mph)
        case "preset2": model.choosePreset(model.settings.presets[1].mph)
        case "preset3": model.choosePreset(model.settings.presets[2].mph)
        case "preset4": model.choosePreset(model.settings.presets[3].mph)
        case "popover": statusItemController?.toggleFromChrome()
        case "overlay": toggleOverlay()
        default: break
        }
    }

    static func carbonKey(_ name: String) -> UInt32? {
        switch name.trimmingCharacters(in: .whitespacesAndNewlines).uppercased() {
        case "S": return UInt32(kVK_ANSI_S)
        case "SPACE": return UInt32(kVK_Space)
        case "UP": return UInt32(kVK_UpArrow)
        case "DOWN": return UInt32(kVK_DownArrow)
        case "1": return UInt32(kVK_ANSI_1)
        case "2": return UInt32(kVK_ANSI_2)
        case "3": return UInt32(kVK_ANSI_3)
        case "4": return UInt32(kVK_ANSI_4)
        case "O": return UInt32(kVK_ANSI_O)
        case "/": return UInt32(kVK_ANSI_Slash)
        default: return nil
        }
    }
}
