import AppKit
import SwiftUI

struct SettingsView: View {
    @ObservedObject var model: AppModel
    @ObservedObject var settings: AppSettings
    @State private var pane = "General"

    var body: some View {
        HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 4) {
                ForEach(["General", "Speed", "Shortcuts", "Advanced"], id: \.self) { item in
                    Button(item) { pane = item }
                        .buttonStyle(.plain)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(pane == item ? Color.primary.opacity(0.08) : Color.clear)
                        .clipShape(RoundedRectangle(cornerRadius: 6))
                }
                Spacer()
            }
            .padding(12)
            .frame(width: 160)
            Divider()
            ScrollView {
                Group {
                    switch pane {
                    case "Speed": speedPane
                    case "Shortcuts": shortcutsPane
                    case "Advanced": advancedPane
                    default: generalPane
                    }
                }
                .padding(14)
            }
        }
        .frame(width: 620, height: 520)
        .onChange(of: settings.dailyGoal) { _, _ in settings.save() }
    }

    private var generalPane: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Walking pad").font(.headline)
            settingsRow("Saved pad", detail: model.savedPadName ?? "No pad saved") {
                Text(model.connectionDetail).foregroundStyle(.secondary)
            }
            settingsRow("Auto-reconnect", detail: "Reconnect without starting the belt.") {
                Toggle("", isOn: $settings.autoReconnect).labelsHidden()
                    .onChange(of: settings.autoReconnect) { _, _ in settings.save() }
            }
            HStack {
                Button("Pair…") { model.startPairing(); model.openPopoverFromSettings() }
                Button("Forget pad") { model.forgetPad() }
                    .disabled(model.savedPadID == nil)
            }
            Text("Preferences").font(.headline)
            settingsRow("Launch at login", detail: settings.launchAtLoginError) {
                Toggle("", isOn: Binding(
                    get: { settings.launchAtLogin },
                    set: { settings.setLaunchAtLogin($0) }
                )).labelsHidden()
            }
            settingsRow("Apple Health sync", detail: model.healthHandoffError ?? "Hands completed walks to Apple Health through Shortcuts.") {
                Toggle("", isOn: $settings.healthSync).labelsHidden()
                    .onChange(of: settings.healthSync) { _, _ in settings.save() }
            }
            settingsRow("Daily goal", detail: "Steps") {
                TextField("8000", value: $settings.dailyGoal, format: .number)
                    .frame(width: 80)
                    .onSubmit { settings.save() }
            }
            settingsRow("Stride length", detail: "Used when the pad reports 0 steps. Default is a typical walking stride.") {
                TextField("0.76", value: $settings.strideMeters, format: .number)
                    .frame(width: 70)
                    .onSubmit { settings.save() }
                Text("m").foregroundStyle(.secondary)
            }
            settingsRow("Height", detail: "Optional. Sets stride to 0.415 × height.") {
                TextField("m", value: $settings.heightMeters, format: .number)
                    .frame(width: 70)
                Button("Use height") { settings.applyHeightToStride() }
            }
            settingsRow("Desk-break reminder", detail: nil) {
                Picker("", selection: $settings.deskBreakMinutes) {
                    Text("Off").tag(0)
                    Text("Every 30 min").tag(30)
                    Text("Every 60 min").tag(60)
                    Text("Every 90 min").tag(90)
                }
                .labelsHidden()
                .frame(width: 150)
                .onChange(of: settings.deskBreakMinutes) { _, _ in settings.save() }
            }
        }
    }

    private var speedPane: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Speed limits").font(.headline)
            settingsRow("Units", detail: nil) {
                Picker("", selection: $settings.unitsMph) {
                    Text("Miles per hour").tag(true)
                    Text("Kilometers per hour").tag(false)
                }
                .labelsHidden()
                .frame(width: 180)
                .onChange(of: settings.unitsMph) { _, _ in settings.save() }
            }
            settingsRow("Starting speed", detail: "Used as the local target for a new walk. Start still sends the pad's start packet.") {
                TextField("1.2", value: $settings.startingSpeedMph, format: .number)
                    .frame(width: 70)
                    .onSubmit { settings.save() }
            }
            settingsRow("Maximum speed", detail: "Also limited by the pad's reported maximum.") {
                TextField("3.0", value: $settings.maxSpeedMph, format: .number)
                    .frame(width: 70)
                    .onSubmit { settings.save() }
            }
            settingsRow("Speed increment", detail: nil) {
                TextField("0.1", value: $settings.speedIncrementMph, format: .number)
                    .frame(width: 70)
                    .onSubmit { settings.save() }
            }
            Text("Presets").font(.headline)
            ForEach($settings.presets) { $preset in
                HStack {
                    Text("⌃⌥\(preset.id)").frame(width: 36, alignment: .leading)
                    TextField("Name", text: $preset.name)
                    TextField("mph", value: $preset.mph, format: .number)
                        .frame(width: 60)
                }
                .onSubmit { settings.save() }
            }
        }
    }

    private var shortcutsPane: some View {
        VStack(alignment: .leading, spacing: 12) {
            settingsRow("Enable global shortcuts", detail: "Turn this off to pause every shortcut without quitting.") {
                Toggle("", isOn: $settings.shortcutsEnabled).labelsHidden()
                    .onChange(of: settings.shortcutsEnabled) { _, _ in
                        settings.save()
                        model.reloadShortcuts()
                    }
            }
            ForEach($settings.shortcuts) { $shortcut in
                HStack {
                    Text(shortcut.title)
                    Spacer()
                    Text("⌃⌥")
                    TextField("Key", text: $shortcut.key)
                        .frame(width: 70)
                        .onSubmit {
                            settings.save()
                            model.reloadShortcuts()
                        }
                }
            }
            Text("Shortcuts use Control and Option plus the key. A shortcut already used by macOS may not fire.")
                .font(.caption)
                .foregroundStyle(.secondary)
            Button("Restore defaults") {
                settings.restoreShortcutDefaults()
                model.reloadShortcuts()
            }
        }
    }

    private var advancedPane: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Telemetry").font(.headline)
            Text("Copies the last few minutes of raw pad notifications. Send that sample if steps stay at 0 while distance changes.")
                .font(.caption)
                .foregroundStyle(.secondary)
            Button("Copy telemetry log") {
                NSPasteboard.general.clearContents()
                NSPasteboard.general.setString(model.copyTelemetryLog(), forType: .string)
            }
        }
    }

    private func settingsRow<Accessory: View>(_ title: String, detail: String?, @ViewBuilder accessory: () -> Accessory) -> some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                if let detail, !detail.isEmpty {
                    Text(detail).font(.caption).foregroundStyle(.secondary)
                }
            }
            Spacer()
            accessory()
        }
        .frame(minHeight: 40)
    }
}

struct ShortcutOverlay: View {
    @ObservedObject var settings: AppSettings
    @Environment(\.colorScheme) private var colorScheme
    var onClose: () -> Void

    var body: some View {
        let stopLabel = LedgerPalette.current(colorScheme).stopLabel
        VStack(alignment: .leading, spacing: 12) {
            Text("Keyboard shortcuts").font(.title2.weight(.semibold))
            Text("Work in any app while Open Walkpad is running.")
                .foregroundStyle(.secondary)
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], alignment: .leading, spacing: 8) {
                ForEach(settings.shortcuts) { shortcut in
                    HStack {
                        Text(shortcut.title)
                            .foregroundStyle(shortcut.id == "stop" ? stopLabel : .primary)
                        Spacer()
                        Text("⌃⌥\(shortcut.key)")
                            .font(.system(size: 12, weight: .medium).monospaced())
                            .padding(.horizontal, 6)
                            .padding(.vertical, 3)
                            .background(Color.primary.opacity(0.08))
                            .clipShape(RoundedRectangle(cornerRadius: 5, style: .continuous))
                    }
                }
                HStack {
                    Text("Open Settings")
                    Spacer()
                    Text("⌘,")
                        .font(.system(size: 12, weight: .medium).monospaced())
                        .padding(.horizontal, 6)
                        .padding(.vertical, 3)
                        .background(Color.primary.opacity(0.08))
                        .clipShape(RoundedRectangle(cornerRadius: 5, style: .continuous))
                }
            }
            Button("Close", action: onClose)
        }
        .padding(20)
        .frame(width: 480)
    }
}
