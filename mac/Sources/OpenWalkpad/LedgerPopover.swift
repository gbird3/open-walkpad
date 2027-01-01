import SwiftUI
import PadSession
import DeerRunProtocol

struct LedgerPopover: View {
    @ObservedObject var model: AppModel
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Namespace private var controlGlass

    var body: some View {
        let palette = LedgerPalette.current(colorScheme)
        VStack(alignment: .leading, spacing: LedgerSize.sectionGap) {
            if model.showsFirstPair {
                FirstPairView(model: model, settings: model.settings)
            } else {
            header(palette)
            if model.pairingVisible {
                pairingPanel(palette)
            } else {
                if showsBanner {
                    banner(palette)
                }
                speedBlock(palette)
                if !model.compact {
                    speedBar(palette)
                    presets(palette)
                    stats(palette)
                    dailyGoal(palette)
                } else {
                    Text("\(model.durationText) · \(model.distanceText) · \(model.stepsText)\(model.resolvedSteps.source == .estimated ? "" : " steps")")
                        .font(.system(size: 12).monospacedDigit())
                        .foregroundStyle(palette.muted)
                        .frame(maxWidth: .infinity)
                }
                controls(palette)
                if let commandError = model.commandError {
                    Text(commandError)
                        .font(.system(size: 11))
                        .foregroundStyle(palette.danger)
                        .fixedSize(horizontal: false, vertical: true)
                } else if !model.isConnected {
                    Text("Stop cannot reach the pad while disconnected.")
                        .font(.system(size: 11))
                        .foregroundStyle(palette.muted)
                        .frame(maxWidth: .infinity)
                }
                if let saved = model.lastSavedSession, !model.compact {
                    Text("Walk saved. \(saved.durationSec / 60) min, \(saved.steps) steps. Pause did not split it.")
                        .font(.system(size: 11))
                        .foregroundStyle(palette.running)
                        .fixedSize(horizontal: false, vertical: true)
                }
                if !model.compact {
                    historyStrip(palette)
                    footer(palette)
                }
            }
            }
        }
        .padding(LedgerSize.padding)
        .frame(width: model.compact ? LedgerSize.compactWidth : LedgerSize.popoverWidth)
        .background(PopoverGlassBackground(
            palette: palette,
            reduceTransparency: reduceTransparency,
            colorScheme: colorScheme
        ))
        .clipShape(RoundedRectangle(cornerRadius: LedgerSize.popoverRadius, style: .continuous))
    }

    private var showsBanner: Bool {
        !model.isConnected
    }

    private func header(_ palette: LedgerPalette) -> some View {
        HStack(spacing: 8) {
            Image(nsImage: BeltGlyph.headerImage(
                fill: NSColor(palette.primary),
                glyph: NSColor(palette.onPrimary)
            ))
            VStack(alignment: .leading, spacing: 1) {
                Text(model.padTitle)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(palette.ink)
                    .lineLimit(1)
                Text(model.connectionDetail)
                    .font(.system(size: 11))
                    .foregroundStyle(palette.muted)
                    .lineLimit(1)
            }
            Spacer(minLength: 6)
            statusChip(palette)
            Button {
                model.compact.toggle()
            } label: {
                Image(systemName: "rectangle.split.2x1")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(palette.muted)
                    .frame(width: 26, height: 26)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(model.compact ? "Show expanded view" : "Show compact view")
        }
    }

    private func statusChip(_ palette: LedgerPalette) -> some View {
        let text = model.chipText
        let colors = chipColors(text, palette)
        return HStack(spacing: 5) {
            Circle()
                .strokeBorder(colors.dot, lineWidth: text == "Disconnected" ? 1.4 : 0)
                .background(Circle().fill(text == "Disconnected" ? Color.clear : colors.dot))
                .frame(width: 7, height: 7)
            Text(text)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(palette.ink)
                .lineLimit(1)
                .fixedSize()
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(colors.background)
        .clipShape(Capsule())
        .fixedSize()
    }

    private func chipColors(_ text: String, _ palette: LedgerPalette) -> (dot: Color, background: Color) {
        switch text {
        case "Running": return (palette.running, palette.runningSoft)
        case "Paused": return (palette.paused, palette.pausedSoft)
        case "Connecting", "Reconnecting", "Disconnected": return (palette.disconnected, palette.disconnectedSoft)
        default: return (palette.stopped, palette.stoppedSoft)
        }
    }

    private func banner(_ palette: LedgerPalette) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(bannerTitle)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(palette.ink)
            Text(bannerBody)
                .font(.system(size: 12))
                .foregroundStyle(palette.muted)
                .fixedSize(horizontal: false, vertical: true)
            if let error = model.lastError {
                Text(error)
                    .font(.system(size: 12))
                    .foregroundStyle(palette.danger)
            }
            VStack(alignment: .leading, spacing: 4) {
                if model.phase == .reconnecting {
                    Button("Cancel reconnecting") { model.cancelReconnect() }
                        .buttonStyle(.plain)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(palette.ink)
                } else if model.savedPadID != nil {
                    Button("Reconnect") { model.reconnect() }
                        .buttonStyle(.plain)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(palette.ink)
                }
                Button(model.savedPadID == nil ? "Pair…" : "Pair another pad…") {
                    model.startPairing()
                }
                .buttonStyle(.plain)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(palette.ink)
            }
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(palette.disconnectedSoft)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    private var bannerTitle: String {
        if !model.bluetoothAvailable { return "Bluetooth unavailable." }
        switch model.phase {
        case .connecting, .scanning: return "Connecting to \(model.padTitle)."
        case .reconnecting: return "Reconnecting to \(model.padTitle)."
        case .disconnected: return "\(model.padTitle) is disconnected."
        default: return "No walking pad connected."
        }
    }

    private var bannerBody: String {
        if !model.bluetoothAvailable {
            return "Turn on Bluetooth to pair. Connecting never starts the belt."
        }
        switch model.phase {
        case .connecting, .scanning:
            return "Waiting for Bluetooth. The belt will not start on its own."
        case .reconnecting:
            return "Attempt \(max(model.reconnectAttempt, 1)) of 5. Your walk is saved. The belt may still be moving; use the pad's remote or power switch to stop it."
        case .disconnected:
            return "Auto-reconnect gave up after 5 attempts. Your walk is saved. The belt may still be moving; use the pad's remote or power switch."
        default:
            return "Pair a nearby pad to show live speed. Connecting never starts the belt."
        }
    }

    private func pairingPanel(_ palette: LedgerPalette) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Choose your walking pad")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(palette.ink)
            Text("Turn on your pad. Close other apps that may be connected to it. Listing a device is not a compatibility claim.")
                .font(.system(size: 12))
                .foregroundStyle(palette.muted)
            if model.nearbyPads.isEmpty {
                Text(model.bluetoothAvailable ? "Scanning for nearby pads…" : "Bluetooth unavailable.")
                    .font(.system(size: 12))
                    .foregroundStyle(palette.muted)
                    .padding(.vertical, 8)
            } else {
                ForEach(model.nearbyPads) { pad in
                    Button {
                        model.selectPad(pad)
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(pad.name)
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundStyle(palette.ink)
                                Text(signalLabel(pad.rssi))
                                    .font(.system(size: 11))
                                    .foregroundStyle(palette.muted)
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                                .foregroundStyle(palette.muted)
                        }
                        .padding(8)
                        .background(palette.groupFill)
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
            }
            Button("Cancel") { model.cancelPairing() }
                .buttonStyle(.plain)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(palette.ink)
        }
        .padding(10)
        .background(palette.disconnectedSoft)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    private func signalLabel(_ rssi: Int) -> String {
        if rssi >= -60 { return "Strong signal" }
        if rssi >= -75 { return "Medium signal" }
        return "Weak signal"
    }

    private func speedBlock(_ palette: LedgerPalette) -> some View {
        VStack(spacing: 4) {
            HStack {
                stepperButton("minus", enabled: model.canDecreaseSpeed, palette: palette, size: model.compact ? LedgerSize.compactStepper : LedgerSize.stepper) {
                    model.nudgeSpeed(-1)
                }
                Spacer()
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text(model.speedMphText)
                        .font(.system(size: model.compact ? 36 : 56, weight: .medium).monospacedDigit())
                        .foregroundStyle(model.isConnected ? palette.ink : palette.muted)
                        .tracking(-2.5)
                    Text(model.speedUnitText)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(palette.muted)
                }
                Spacer()
                stepperButton("plus", enabled: model.canIncreaseSpeed, palette: palette, size: model.compact ? LedgerSize.compactStepper : LedgerSize.stepper) {
                    model.nudgeSpeed(1)
                }
            }
            Text(speedCaption)
                .font(.system(size: 11))
                .foregroundStyle(palette.muted)
        }
    }

    private var speedCaption: String {
        if !model.isConnected { return "Last reported speed" }
        switch model.lastBeltState {
        case .running, .starting:
            let target = model.displaySpeed(model.lastStatus?.targetSpeedKmh ?? 0)
            let limit = model.displaySpeed(model.lastStatus?.maxSpeedKmh ?? 6)
            return "Target \(target) \(model.speedUnitText) · limit \(limit)"
        case .paused:
            let resume = model.lastStatus?.targetSpeedKmh ?? UnitConvert.kmh(fromMph: model.targetMph)
            return "Walk saved · resumes at \(model.displaySpeed(resume)) \(model.speedUnitText)"
        default:
            return "Starts at \(model.displaySpeed(UnitConvert.kmh(fromMph: model.targetMph))) \(model.speedUnitText)"
        }
    }

    private func stepperButton(_ system: String, enabled: Bool, palette: LedgerPalette, size: CGFloat, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: system)
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(palette.muted)
                .frame(width: size, height: size)
                .background(palette.groupFill)
                .overlay(Circle().stroke(palette.controlGlassBorder, lineWidth: 0.5))
                .clipShape(Circle())
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
        .opacity(enabled ? 1 : 0.45)
        .accessibilityLabel(system == "minus" ? "Decrease speed" : "Increase speed")
    }

    private func speedBar(_ palette: LedgerPalette) -> some View {
        GeometryReader { geo in
            let maxMph = max(model.lastStatus?.maxSpeedMph ?? 3.7, 0.1)
            let fraction = model.lastBeltState == .running
                ? min(1, (model.lastStatus?.speedMph ?? 0) / maxMph)
                : 0
            ZStack(alignment: .leading) {
                Capsule().fill(palette.raised)
                Capsule()
                    .fill(palette.running)
                    .frame(width: geo.size.width * fraction)
            }
        }
        .frame(height: 4)
    }

    private func presets(_ palette: LedgerPalette) -> some View {
        return HStack(spacing: 4) {
            ForEach(model.settings.presets) { item in
                let selected = abs(model.targetMph - item.mph) < 0.05
                Button {
                    model.choosePreset(speedKmh: item.speedKmh)
                } label: {
                    VStack(spacing: 1) {
                        Text(model.displaySpeed(item.speedKmh))
                            .font(.system(size: 13, weight: .semibold).monospacedDigit())
                        Text(item.name)
                            .font(.system(size: 10.5))
                            .foregroundStyle(palette.muted)
                    }
                    .foregroundStyle(palette.ink)
                    .frame(maxWidth: .infinity, minHeight: 40)
                    .background(selected ? palette.surface : Color.clear)
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                }
                .buttonStyle(.plain)
                .disabled(!model.isConnected)
                .accessibilityLabel("\(item.name), \(model.displaySpeed(item.speedKmh)) \(model.speedUnitText)")
            }
        }
        .padding(3)
        .background(palette.groupFill)
        .overlay(
            RoundedRectangle(cornerRadius: 11, style: .continuous)
                .stroke(palette.controlGlassBorder.opacity(0.45), lineWidth: 0.5)
        )
        .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
        .opacity(model.isConnected ? 1 : 0.55)
    }

    private func stats(_ palette: LedgerPalette) -> some View {
        HStack(spacing: 0) {
            statColumn("Time", model.durationText, palette)
            Divider().overlay(palette.line)
            statColumn("Distance", model.distanceText, palette)
            Divider().overlay(palette.line)
            statColumn(model.resolvedSteps.source == .estimated ? "Steps est." : "Steps", model.stepsText, palette)
        }
        .padding(.vertical, 8)
        .background(palette.groupFill)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    private func statColumn(_ label: String, _ value: String, _ palette: LedgerPalette) -> some View {
        VStack(spacing: 2) {
            Text(label)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(palette.muted)
            Text(value)
                .font(.system(size: 17, weight: .semibold).monospacedDigit())
                .foregroundStyle(palette.ink)
        }
        .frame(maxWidth: .infinity)
    }

    private func dailyGoal(_ palette: LedgerPalette) -> some View {
        let steps = model.todaySteps
        let goal = max(model.settings.dailyGoal, 1)
        let progress = DailyProgress.goalFraction(steps: steps, goal: goal)
        return HStack(spacing: 10) {
            ZStack {
                Circle().stroke(palette.line, lineWidth: 4)
                Circle()
                    .trim(from: 0, to: progress)
                    .stroke(palette.running, style: StrokeStyle(lineWidth: 4, lineCap: .round))
                    .rotationEffect(.degrees(-90))
            }
            .frame(width: 38, height: 38)
            .padding(2)
            VStack(alignment: .leading, spacing: 2) {
                HStack {
                    Text("Today")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(palette.ink)
                    Spacer()
                    Text("\(steps.formatted()) / \(goal.formatted()) steps")
                        .font(.system(size: 12).monospacedDigit())
                        .foregroundStyle(palette.ink)
                }
                Text(goalCaption(progress: progress))
                    .font(.system(size: 11))
                    .foregroundStyle(palette.muted)
            }
        }
    }

    private func goalCaption(progress: Double) -> String {
        let percent = "\(Int(progress * 100))% of daily goal"
        guard let remaining = model.deskBreakMinutesRemaining else { return percent }
        if remaining == 0 { return "\(percent) · desk break now" }
        return "\(percent) · desk break in \(remaining) min"
    }

    private func controls(_ palette: LedgerPalette) -> some View {
        let layout = model.popoverControls
        let row = HStack(spacing: layout.showsStop ? LedgerSize.splitGap : 0) {
            if let primary = layout.primary {
                GlassActionButton(
                    title: primaryTitle(primary),
                    systemImage: primaryIcon(primary),
                    enabled: layout.primaryEnabled,
                    pending: model.commandPending && !model.stopPending && primary != .connect,
                    tone: primaryTone(primary),
                    reduceTransparency: reduceTransparency,
                    palette: palette,
                    action: { model.primaryControl() }
                )
                .modifier(ControlGlassID(id: "primary", namespace: controlGlass))
            }
            if layout.showsStop {
                StopGlassButton(
                    enabled: layout.stopEnabled,
                    pending: model.stopPending,
                    reduceTransparency: reduceTransparency,
                    palette: palette,
                    showsHint: !model.compact,
                    action: { model.stop() }
                )
                .modifier(ControlGlassID(id: "stop", namespace: controlGlass))
                .transition(reduceMotion ? .identity : .move(edge: .trailing).combined(with: .opacity))
            }
        }
        return Group {
            if #available(macOS 26.0, *) {
                GlassEffectContainer(spacing: layout.showsStop ? LedgerSize.splitGap : 0) {
                    row
                }
            } else {
                row
            }
        }
        .animation(reduceMotion ? nil : .spring(duration: 0.28, bounce: 0.12), value: layout)
    }

    private func primaryTitle(_ action: PopoverPrimaryAction) -> String {
        if model.commandPending && !model.stopPending && action != .connect {
            return "Sending"
        }
        switch action {
        case .connect: return "Connect"
        case .start: return "Start"
        case .pause: return "Pause"
        case .resume: return "Resume"
        }
    }

    private func primaryIcon(_ action: PopoverPrimaryAction) -> String {
        switch action {
        case .connect: return "dot.radiowaves.left.and.right"
        case .pause: return "pause.fill"
        case .start, .resume: return "play.fill"
        }
    }

    private func primaryTone(_ action: PopoverPrimaryAction) -> GlassControlTone {
        switch action {
        case .start, .resume: return .start
        case .connect, .pause: return .neutral
        }
    }

    private func historyStrip(_ palette: LedgerPalette) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Recent walks")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(palette.muted)
            if model.savedSessions.isEmpty {
                Text("Stop saves a walk on this Mac.")
                    .font(.system(size: 11))
                    .foregroundStyle(palette.muted)
            } else {
                ForEach(model.savedSessions.prefix(3)) { session in
                    Text("\(session.durationSec / 60):\(String(format: "%02d", session.durationSec % 60)) · \(model.displayDistance(km: UnitConvert.km(fromMiles: session.distanceMi))) · \(session.stepSource == .estimated ? "~" : "")\(session.steps) steps\(session.stepSource == .estimated ? " est." : "")")
                        .font(.system(size: 11).monospacedDigit())
                        .foregroundStyle(palette.ink)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func footer(_ palette: LedgerPalette) -> some View {
        VStack(spacing: 8) {
            Rectangle()
                .fill(palette.line)
                .frame(height: 1)
            HStack {
                Button("Shortcuts ⌃⌥/") { model.openShortcuts() }
                    .accessibilityLabel("Keyboard shortcuts")
                Spacer()
                Button("Settings ⌘,") { model.openSettings() }
                    .accessibilityLabel("Settings")
                Button("Quit") { model.requestQuit() }
                    .accessibilityLabel("Quit Open Walkpad")
            }
            .buttonStyle(.plain)
            .font(.system(size: 11))
            .foregroundStyle(palette.muted)
        }
    }
}

private struct ControlGlassID: ViewModifier {
    let id: String
    let namespace: Namespace.ID

    func body(content: Content) -> some View {
        if #available(macOS 26.0, *) {
            content.glassEffectID(id, in: namespace)
        } else {
            content
        }
    }
}
