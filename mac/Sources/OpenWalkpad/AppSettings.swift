import Foundation
import PadSession
import ServiceManagement

struct PresetSetting: Codable, Equatable, Identifiable {
    var id: Int
    var name: String
    var mph: Double
}

struct ShortcutSetting: Codable, Equatable, Identifiable {
    var id: String
    var title: String
    var key: String
}

@MainActor
final class AppSettings: ObservableObject {
    @Published var autoReconnect = true
    @Published var launchAtLogin = false
    @Published var healthSync = false
    @Published var dailyGoal = 8000
    @Published var deskBreakMinutes = 60
    @Published var unitsMph = true
    @Published var startingSpeedMph = 1.2
    @Published var maxSpeedMph = 3.0
    @Published var speedIncrementMph = 0.1
    @Published var shortcutsEnabled = true
    @Published var strideMeters = StepCount.defaultStrideMeters
    @Published var heightMeters = 0.0
    @Published var presets: [PresetSetting] = AppSettings.defaultPresets
    @Published var shortcuts: [ShortcutSetting] = AppSettings.defaultShortcuts
    @Published var launchAtLoginError: String?

    private let defaults = UserDefaults.standard
    private let key = "openWalkpad.settings.v1"

    static let defaultPresets = [
        PresetSetting(id: 1, name: "Typing", mph: 1.2),
        PresetSetting(id: 2, name: "Walking", mph: 1.8),
        PresetSetting(id: 3, name: "Calls", mph: 2.2),
        PresetSetting(id: 4, name: "Brisk", mph: 2.6),
    ]

    static let defaultShortcuts = [
        ShortcutSetting(id: "stop", title: "Stop and save walk", key: "S"),
        ShortcutSetting(id: "primary", title: "Start, pause or resume", key: "Space"),
        ShortcutSetting(id: "faster", title: "Faster by 0.1 mph", key: "Up"),
        ShortcutSetting(id: "slower", title: "Slower by 0.1 mph", key: "Down"),
        ShortcutSetting(id: "preset1", title: "Preset 1", key: "1"),
        ShortcutSetting(id: "preset2", title: "Preset 2", key: "2"),
        ShortcutSetting(id: "preset3", title: "Preset 3", key: "3"),
        ShortcutSetting(id: "preset4", title: "Preset 4", key: "4"),
        ShortcutSetting(id: "popover", title: "Open or close popover", key: "O"),
        ShortcutSetting(id: "overlay", title: "Show shortcuts", key: "/"),
    ]

    init() {
        load()
        refreshLaunchAtLogin()
    }

    func save() {
        let payload = StoredSettings(
            autoReconnect: autoReconnect,
            dailyGoal: dailyGoal,
            deskBreakMinutes: deskBreakMinutes,
            unitsMph: unitsMph,
            startingSpeedMph: startingSpeedMph,
            maxSpeedMph: maxSpeedMph,
            speedIncrementMph: speedIncrementMph,
            shortcutsEnabled: shortcutsEnabled,
            healthSync: healthSync,
            strideMeters: strideMeters,
            heightMeters: heightMeters,
            presets: presets,
            shortcuts: shortcuts
        )
        if let data = try? JSONEncoder().encode(payload) {
            defaults.set(data, forKey: key)
        }
    }

    func applyHeightToStride() {
        guard heightMeters > 0 else { return }
        strideMeters = StepCount.strideMeters(fromHeightMeters: heightMeters)
        save()
    }

    func restoreShortcutDefaults() {
        shortcuts = Self.defaultShortcuts
        save()
    }

    func setLaunchAtLogin(_ enabled: Bool) {
        launchAtLoginError = nil
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
            refreshLaunchAtLogin()
        } catch {
            launchAtLoginError = error.localizedDescription
            refreshLaunchAtLogin()
        }
    }

    private func refreshLaunchAtLogin() {
        launchAtLogin = SMAppService.mainApp.status == .enabled
    }

    private func load() {
        guard let data = defaults.data(forKey: key),
              let stored = try? JSONDecoder().decode(StoredSettings.self, from: data) else {
            return
        }
        autoReconnect = stored.autoReconnect
        dailyGoal = stored.dailyGoal
        deskBreakMinutes = stored.deskBreakMinutes
        unitsMph = stored.unitsMph
        startingSpeedMph = stored.startingSpeedMph
        maxSpeedMph = stored.maxSpeedMph
        speedIncrementMph = stored.speedIncrementMph
        shortcutsEnabled = stored.shortcutsEnabled
        healthSync = stored.healthSync
        if let stride = stored.strideMeters, stride > 0 { strideMeters = stride }
        heightMeters = stored.heightMeters ?? 0
        if stored.presets.count == 4 { presets = stored.presets }
        if !stored.shortcuts.isEmpty { shortcuts = stored.shortcuts }
    }
}

private struct StoredSettings: Codable {
    var autoReconnect: Bool
    var dailyGoal: Int
    var deskBreakMinutes: Int
    var unitsMph: Bool
    var startingSpeedMph: Double
    var maxSpeedMph: Double
    var speedIncrementMph: Double
    var shortcutsEnabled: Bool
    var healthSync: Bool
    var strideMeters: Double?
    var heightMeters: Double?
    var presets: [PresetSetting]
    var shortcuts: [ShortcutSetting]
}
