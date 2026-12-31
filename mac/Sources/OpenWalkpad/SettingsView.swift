import AppKit
import PadSession
import SwiftUI

struct SettingsView: View {
    @ObservedObject var model: AppModel
    @ObservedObject var settings: AppSettings
    @State private var pane = "General"

    var body: some View {
        HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 4) {
                ForEach(["General", "Menu bar", "Speed", "Shortcuts", "Advanced"], id: \.self) { item in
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
                    case "Menu bar": menuBarPane
                    case "Speed": speedPane
                    case "Shortcuts": shortcutsPane
                    case "Advanced": advancedPane
                    default: generalPane
                    }
                }
                .padding(14)
            }
        }
        .frame(width: 640, height: 620)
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
            settingsRow("Units", detail: "Speed, distance, stride, and height follow this choice.") {
                Picker("", selection: $settings.units) {
                    Text("Imperial").tag(DisplayUnits.imperial)
                    Text("Metric").tag(DisplayUnits.metric)
                }
                .labelsHidden()
                .frame(width: 140)
                .onChange(of: settings.units) { _, _ in settings.save() }
            }
            heightAndStrideRows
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

    private var heightAndStrideRows: some View {
        VStack(alignment: .leading, spacing: 16) {
            if settings.units == .imperial {
                settingsRow("Height", detail: "Sets stride to 0.415 × height. Stride stays editable.") {
                    Stepper(value: feetBinding, in: 3...7) {
                        Text("\(feetBinding.wrappedValue) ft")
                            .monospacedDigit()
                            .frame(width: 36, alignment: .trailing)
                    }
                    Stepper(value: inchesBinding, in: 0...11) {
                        Text("\(inchesBinding.wrappedValue) in")
                            .monospacedDigit()
                            .frame(width: 36, alignment: .trailing)
                    }
                }
            } else {
                settingsRow("Height", detail: "Sets stride to 0.415 × height. Stride stays editable.") {
                    Stepper(value: centimetersBinding, in: 90...230) {
                        Text("\(centimetersBinding.wrappedValue) cm")
                            .monospacedDigit()
                            .frame(width: 52, alignment: .trailing)
                    }
                }
            }
            settingsRow("Stride length", detail: "Used when the pad reports 0 steps. Edit to override the height estimate.") {
                TextField("stride", value: strideDisplayBinding, format: .number.precision(.fractionLength(1)))
                    .frame(width: 70)
                    .onSubmit { settings.save() }
                    .onChange(of: settings.strideMeters) { _, _ in settings.save() }
                Text(settings.units.strideUnit).foregroundStyle(.secondary)
            }
        }
    }

    private var feetBinding: Binding<Int> {
        Binding(
            get: {
                let meters = settings.heightMeters > 0 ? settings.heightMeters : 1.778
                return UnitConvert.feetAndInches(fromMeters: meters).feet
            },
            set: { settings.setHeight(feet: $0, inches: inchesBinding.wrappedValue) }
        )
    }

    private var inchesBinding: Binding<Int> {
        Binding(
            get: {
                let meters = settings.heightMeters > 0 ? settings.heightMeters : 1.778
                return UnitConvert.feetAndInches(fromMeters: meters).inches
            },
            set: { settings.setHeight(feet: feetBinding.wrappedValue, inches: $0) }
        )
    }

    private var centimetersBinding: Binding<Int> {
        Binding(
            get: {
                let meters = settings.heightMeters > 0 ? settings.heightMeters : 1.78
                return UnitConvert.centimeters(fromMeters: meters)
            },
            set: { settings.setHeight(centimeters: Double($0)) }
        )
    }

    private var strideDisplayBinding: Binding<Double> {
        Binding(
            get: { UnitConvert.displayStride(meters: settings.strideMeters, units: settings.units) },
            set: { settings.strideMeters = UnitConvert.meters(fromDisplayStride: $0, units: settings.units) }
        )
    }

    private var menuBarPane: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("While walking").font(.headline)
            settingsRow("Menu bar text", detail: "Idle stays icon only. Pause keeps the last stat.") {
                Picker("", selection: $settings.menuBarReadout) {
                    Text("Speed").tag(MenuBarReadout.speed)
                    Text("Time").tag(MenuBarReadout.time)
                    Text("Distance").tag(MenuBarReadout.distance)
                    Text("Steps").tag(MenuBarReadout.steps)
                    Text("Rotate").tag(MenuBarReadout.rotate)
                    Text("Icon only").tag(MenuBarReadout.iconOnly)
                }
                .labelsHidden()
                .frame(width: 140)
                .onChange(of: settings.menuBarReadout) { _, _ in settings.save() }
            }
            if settings.menuBarReadout == .rotate {
                settingsRow("Rotate every", detail: "2 to 10 seconds.") {
                    Stepper(value: $settings.menuBarRotateSeconds, in: 2...10) {
                        Text("\(settings.menuBarRotateSeconds) s")
                            .monospacedDigit()
                    }
                    .onChange(of: settings.menuBarRotateSeconds) { _, _ in settings.save() }
                }
                Toggle("Speed", isOn: $settings.menuBarRotateSpeed)
                    .onChange(of: settings.menuBarRotateSpeed) { _, _ in settings.save() }
                Toggle("Time", isOn: $settings.menuBarRotateTime)
                    .onChange(of: settings.menuBarRotateTime) { _, _ in settings.save() }
                Toggle("Distance", isOn: $settings.menuBarRotateDistance)
                    .onChange(of: settings.menuBarRotateDistance) { _, _ in settings.save() }
                Toggle("Steps", isOn: $settings.menuBarRotateSteps)
                    .onChange(of: settings.menuBarRotateSteps) { _, _ in settings.save() }
            }
        }
    }

    private var speedPane: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Speed limits").font(.headline)
            settingsRow("Starting speed", detail: "Local target for a new walk.") {
                speedField(startingSpeedBinding)
            }
            settingsRow("Maximum speed", detail: "Also limited by the pad's reported maximum.") {
                speedField(maxSpeedBinding)
            }
            settingsRow("Speed increment", detail: nil) {
                speedField(incrementBinding)
            }
            Text("Presets").font(.headline)
            ForEach($settings.presets) { $preset in
                HStack {
                    Text("⌃⌥\(preset.id)").frame(width: 36, alignment: .leading)
                    TextField("Name", text: $preset.name)
                    speedField(presetSpeedBinding($preset), width: 60)
                }
                .onSubmit { settings.save() }
            }
        }
    }

    private var startingSpeedBinding: Binding<Double> {
        displaySpeedBinding(
            get: { settings.startingSpeedKmh },
            set: { settings.startingSpeedKmh = $0 }
        )
    }

    private var maxSpeedBinding: Binding<Double> {
        displaySpeedBinding(
            get: { settings.maxSpeedKmh },
            set: { settings.maxSpeedKmh = $0 }
        )
    }

    private var incrementBinding: Binding<Double> {
        displaySpeedBinding(
            get: { settings.speedIncrementKmh },
            set: { settings.speedIncrementKmh = $0 }
        )
    }

    private func presetSpeedBinding(_ preset: Binding<PresetSetting>) -> Binding<Double> {
        Binding(
            get: { UnitConvert.displaySpeed(kmh: preset.wrappedValue.speedKmh, units: settings.units) },
            set: { preset.wrappedValue.speedKmh = UnitConvert.kmh(fromDisplaySpeed: $0, units: settings.units) }
        )
    }

    private func displaySpeedBinding(get: @escaping () -> Double, set: @escaping (Double) -> Void) -> Binding<Double> {
        Binding(
            get: { UnitConvert.displaySpeed(kmh: get(), units: settings.units) },
            set: { set(UnitConvert.kmh(fromDisplaySpeed: $0, units: settings.units)) }
        )
    }

    private func speedField(_ value: Binding<Double>, width: CGFloat = 70) -> some View {
        HStack(spacing: 6) {
            TextField(settings.units.speedUnit, value: value, format: .number.precision(.fractionLength(1)))
                .frame(width: width)
                .onSubmit { settings.save() }
            Text(settings.units.speedUnit)
                .foregroundStyle(.secondary)
                .fixedSize()
        }
        .fixedSize()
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
            .frame(maxWidth: .infinity, alignment: .leading)
            accessory()
                .fixedSize()
                .layoutPriority(1)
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
