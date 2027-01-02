import AppKit
import Combine
import PadSession
import SwiftUI

/// Owns the menu bar item and a panel placed flush under it.
/// SwiftUI MenuBarExtra on this macOS can open the window well below the item
/// and show a floating app-name label in that gap.
@MainActor
final class StatusItemController: NSObject {
    private let model: AppModel
    private let statusItem: NSStatusItem
    private let panel: NSPanel
    private var hosting: NSHostingView<LedgerPopover>?
    private var cancellables: Set<AnyCancellable> = []
    private var outsideClickMonitor: Any?
    private var localClickMonitor: Any?
    private var connectingPulse: Timer?
    private var connectingDimmed = false
    private var rotationTimer: Timer?
    private var rotationStartedAt = Date()
    private var lastShownStat: MenuBarStat?
    private var lastTitle = ""
    private var fading = false
    private var wasRunning = false

    init(model: AppModel) {
        self.model = model
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        panel = NSPanel(
            contentRect: NSRect(x: 0, y: 0, width: LedgerSize.popoverWidth, height: 280),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        super.init()
        configurePanel()
        configureButton()
        refreshButton()
        model.objectWillChange
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                self?.refreshButton()
                if self?.panel.isVisible == true {
                    self?.positionPanel()
                }
            }
            .store(in: &cancellables)
        rotationTimer = Timer.scheduledTimer(withTimeInterval: 0.25, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.refreshButton()
            }
        }
    }

    private func configurePanel() {
        panel.isFloatingPanel = true
        panel.level = .statusBar
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.hidesOnDeactivate = false
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient]
        panel.isReleasedWhenClosed = false
        let host = NSHostingView(rootView: LedgerPopover(model: model))
        host.translatesAutoresizingMaskIntoConstraints = false
        panel.contentView = host
        hosting = host
    }

    private func configureButton() {
        guard let button = statusItem.button else { return }
        button.imagePosition = .imageLeading
        button.font = NSFont.monospacedDigitSystemFont(ofSize: 13, weight: .medium)
        button.target = self
        button.action = #selector(togglePanel(_:))
        button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        // Leave the tooltip unset. A status-item tooltip becomes the floating
        // "Open Walkpad" label and can sit in the gap above the popover.
        button.toolTip = nil
        button.setAccessibilityLabel("Open Walkpad")
    }

    private func refreshButton() {
        guard let button = statusItem.button else { return }
        let state = model.menuBarState
        button.image = BeltGlyph.menuBarImage(state: state)
        button.image?.isTemplate = true
        if state == .running, !wasRunning {
            rotationStartedAt = Date()
        }
        wasRunning = state == .running
        if state != .running && state != .paused {
            lastShownStat = nil
        }
        let elapsed = Date().timeIntervalSince(rotationStartedAt)
        let pausedStat = state == .paused ? lastShownStat : nil
        let title = MenuBarDisplay.title(
            readout: model.settings.menuBarReadout,
            belt: state,
            sample: model.menuBarSample,
            rotation: model.settings.menuBarRotation,
            elapsed: elapsed,
            pausedStat: pausedStat
        ) ?? ""
        if state == .running {
            lastShownStat = MenuBarDisplay.activeStat(
                readout: model.settings.menuBarReadout,
                rotation: model.settings.menuBarRotation,
                elapsed: elapsed,
                pausedStat: nil
            )
        }
        applyTitle(title, on: button)
        applyFixedWidth(button: button, titleVisible: !title.isEmpty)
        updateConnectingAppearance(button: button, state: state)
        let stateWord: String
        switch state {
        case .idle: stateWord = "idle"
        case .connecting: stateWord = "connecting"
        case .running: stateWord = "running"
        case .paused: stateWord = "paused"
        case .disconnected: stateWord = "disconnected"
        }
        if title.isEmpty {
            button.setAccessibilityLabel("Open Walkpad, \(stateWord)")
        } else {
            button.setAccessibilityLabel("Open Walkpad, \(stateWord), \(title)")
        }
    }

    private func applyTitle(_ title: String, on button: NSStatusBarButton) {
        let reduceMotion = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        let rotated = !lastTitle.isEmpty && !title.isEmpty && lastTitle != title && model.settings.menuBarReadout == .rotate
        lastTitle = title
        guard rotated, !reduceMotion, !fading else {
            if !fading { button.title = title }
            return
        }
        fading = true
        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0.16
            button.animator().alphaValue = 0.2
        } completionHandler: {
            button.title = title
            NSAnimationContext.runAnimationGroup { context in
                context.duration = 0.16
                button.animator().alphaValue = 1
            } completionHandler: {
                Task { @MainActor in
                    self.fading = false
                }
            }
        }
    }

    private func applyFixedWidth(button: NSStatusBarButton, titleVisible: Bool) {
        guard titleVisible,
              let reserved = MenuBarDisplay.reservedText(
                readout: model.settings.menuBarReadout,
                rotation: model.settings.menuBarRotation,
                units: model.settings.units
              ),
              let font = button.font else {
            statusItem.length = NSStatusItem.variableLength
            return
        }
        let textWidth = (reserved as NSString).size(withAttributes: [.font: font]).width
        let iconWidth = button.image?.size.width ?? 18
        statusItem.length = ceil(iconWidth + 6 + textWidth + 10)
    }

    private func updateConnectingAppearance(button: NSStatusBarButton, state: MenuBarIconState) {
        let reduceMotion = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        if state == .connecting {
            if reduceMotion {
                stopConnectingPulse()
                button.alphaValue = 0.55
            } else if connectingPulse == nil {
                connectingDimmed = false
                button.alphaValue = 1
                connectingPulse = Timer.scheduledTimer(withTimeInterval: 0.7, repeats: true) { [weak self] _ in
                    Task { @MainActor in
                        guard let self, let button = self.statusItem.button else { return }
                        self.connectingDimmed.toggle()
                        button.alphaValue = self.connectingDimmed ? 0.45 : 1
                    }
                }
            }
        } else {
            stopConnectingPulse()
            button.alphaValue = 1
        }
    }

    private func stopConnectingPulse() {
        connectingPulse?.invalidate()
        connectingPulse = nil
        connectingDimmed = false
    }

    var statusButton: NSStatusBarButton? { statusItem.button }

    func openFromChrome() { openPanel() }

    func closeFromChrome() { closePanel() }

    func toggleFromChrome() {
        if panel.isVisible { closePanel() } else { openPanel() }
    }

    @objc private func togglePanel(_ sender: Any?) {
        let event = NSApp.currentEvent
        let rightClick = event?.type == .rightMouseUp
        let optionClick = event?.modifierFlags.contains(.option) == true
        if rightClick || optionClick {
            model.requestQuitMenu()
            return
        }
        if panel.isVisible {
            closePanel()
        } else {
            openPanel()
        }
    }

    private func openPanel() {
        positionPanel()
        panel.orderFrontRegardless()
        startMonitors()
    }

    private func closePanel() {
        panel.orderOut(nil)
        stopMonitors()
    }

    private func positionPanel() {
        guard let button = statusItem.button, let buttonWindow = button.window else { return }
        hosting?.layoutSubtreeIfNeeded()
        let fitting = hosting?.fittingSize ?? NSSize(width: LedgerSize.popoverWidth, height: 260)
        let panelSize = CGSize(
            width: max(fitting.width, LedgerSize.popoverWidth),
            height: max(fitting.height, 1)
        )
        let buttonRect = buttonWindow.convertToScreen(button.convert(button.bounds, to: nil))
        let screen = buttonWindow.screen?.visibleFrame ?? NSScreen.main?.visibleFrame ?? buttonRect
        let frame = PopoverPlacement.frame(
            statusItemFrame: buttonRect,
            panelSize: panelSize,
            screenFrame: screen
        )
        panel.setFrame(frame, display: true)
    }

    private func startMonitors() {
        stopMonitors()
        outsideClickMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
            Task { @MainActor in
                self?.closePanel()
            }
        }
        localClickMonitor = NSEvent.addLocalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] event in
            guard let self else { return event }
            if event.window === self.panel { return event }
            if event.window === self.statusItem.button?.window { return event }
            self.closePanel()
            return event
        }
    }

    private func stopMonitors() {
        if let outsideClickMonitor {
            NSEvent.removeMonitor(outsideClickMonitor)
            self.outsideClickMonitor = nil
        }
        if let localClickMonitor {
            NSEvent.removeMonitor(localClickMonitor)
            self.localClickMonitor = nil
        }
    }
}
