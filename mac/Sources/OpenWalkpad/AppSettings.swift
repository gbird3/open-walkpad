import Foundation
import PadSession
import ServiceManagement

struct PresetSetting: Codable, Equatable, Identifiable {
    var id: Int
    var name: String
    /// Stored in km/h so a units switch does not rewrite the preset.
    var speedKmh: Double

    var mph: Double { UnitConvert.mph(fromKmh: speedKmh) }

    init(id: Int, name: String, mph: Double) {
        self.id = id
        self.name = name
        self.speedKmh = UnitConvert.kmh(fromMph: mph)
    }

    init(id: Int, name: String, speedKmh: Double) {
        self.id = id
        self.name = name
        self.speedKmh = speedKmh
    }

    enum CodingKeys: String, CodingKey {
        case id, name, mph, speedKmh
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(Int.self, forKey: .id)
        name = try container.decode(String.self, forKey: .name)
        if let kmh = try container.decodeIfPresent(Double.self, forKey: .speedKmh) {
            speedKmh = kmh
        } else {
            let mph = try container.decode(Double.self, forKey: .mph)
            speedKmh = UnitConvert.kmh(fromMph: mph)
        }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(name, forKey: .name)
        try container.encode(speedKmh, forKey: .speedKmh)
    }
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
    @Published var units: DisplayUnits = DisplayUnits.fromLocale()
    @Published var startingSpeedKmh = UnitConvert.kmh(fromMph: 1.2)
    @Published var maxSpeedKmh = UnitConvert.kmh(fromMph: 3.0)
    @Published var speedIncrementKmh = UnitConvert.kmh(fromMph: 0.1)
    @Published var shortcutsEnabled = true
    @Published var strideMeters = StepCount.defaultStrideMeters
    @Published var heightMeters = 0.0
    @Published var menuBarReadout: MenuBarReadout = .speed
    @Published var menuBarRotateSeconds = 4
    @Published var menuBarRotateSpeed = true
    @Published var menuBarRotateTime = true
    @Published var menuBarRotateDistance = true
    @Published var menuBarRotateSteps = false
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

    var unitsMph: Bool { units == .imperial }

    var menuBarRotation: MenuBarRotation {
        MenuBarRotation(
            includeSpeed: menuBarRotateSpeed,
            includeTime: menuBarRotateTime,
            includeDistance: menuBarRotateDistance,
            includeSteps: menuBarRotateSteps,
            intervalSeconds: menuBarRotateSeconds
        )
    }

    init() {
        load()
        refreshLaunchAtLogin()
    }

    func save() {
        menuBarRotateSeconds = MenuBarDisplay.clampedInterval(menuBarRotateSeconds)
        let payload = StoredSettings(
            autoReconnect: autoReconnect,
            dailyGoal: dailyGoal,
            deskBreakMinutes: deskBreakMinutes,
            unitsMph: unitsMph,
            units: units,
            startingSpeedMph: UnitConvert.mph(fromKmh: startingSpeedKmh),
            maxSpeedMph: UnitConvert.mph(fromKmh: maxSpeedKmh),
            speedIncrementMph: UnitConvert.mph(fromKmh: speedIncrementKmh),
            startingSpeedKmh: startingSpeedKmh,
            maxSpeedKmh: maxSpeedKmh,
            speedIncrementKmh: speedIncrementKmh,
            shortcutsEnabled: shortcutsEnabled,
            healthSync: healthSync,
            strideMeters: strideMeters,
            heightMeters: heightMeters,
            menuBarReadout: menuBarReadout,
            menuBarRotateSeconds: menuBarRotateSeconds,
            menuBarRotateSpeed: menuBarRotateSpeed,
            menuBarRotateTime: menuBarRotateTime,
            menuBarRotateDistance: menuBarRotateDistance,
            menuBarRotateSteps: menuBarRotateSteps,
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

    func setHeight(feet: Int, inches: Int) {
        guard let meters = UnitConvert.heightMeters(feet: feet, inches: inches) else { return }
        heightMeters = meters
        applyHeightToStride()
    }

    func setHeight(centimeters: Double) {
        guard let meters = UnitConvert.heightMeters(centimeters: centimeters) else { return }
        heightMeters = meters
        applyHeightToStride()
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
        if let storedUnits = stored.units {
            units = storedUnits
        } else {
            units = stored.unitsMph ? .imperial : .metric
        }
        if let kmh = stored.startingSpeedKmh {
            startingSpeedKmh = kmh
        } else {
            startingSpeedKmh = UnitConvert.kmh(fromMph: stored.startingSpeedMph)
        }
        if let kmh = stored.maxSpeedKmh {
            maxSpeedKmh = kmh
        } else {
            maxSpeedKmh = UnitConvert.kmh(fromMph: stored.maxSpeedMph)
        }
        if let kmh = stored.speedIncrementKmh {
            speedIncrementKmh = kmh
        } else {
            speedIncrementKmh = UnitConvert.kmh(fromMph: stored.speedIncrementMph)
        }
        shortcutsEnabled = stored.shortcutsEnabled
        healthSync = stored.healthSync
        if let stride = stored.strideMeters, stride > 0 { strideMeters = stride }
        heightMeters = stored.heightMeters ?? 0
        menuBarReadout = stored.menuBarReadout ?? .speed
        menuBarRotateSeconds = MenuBarDisplay.clampedInterval(stored.menuBarRotateSeconds ?? 4)
        menuBarRotateSpeed = stored.menuBarRotateSpeed ?? true
        menuBarRotateTime = stored.menuBarRotateTime ?? true
        menuBarRotateDistance = stored.menuBarRotateDistance ?? true
        menuBarRotateSteps = stored.menuBarRotateSteps ?? false
        if stored.presets.count == 4 { presets = stored.presets }
        if !stored.shortcuts.isEmpty { shortcuts = stored.shortcuts }
    }
}

private struct StoredSettings: Codable {
    var autoReconnect: Bool
    var dailyGoal: Int
    var deskBreakMinutes: Int
    var unitsMph: Bool
    var units: DisplayUnits?
    var startingSpeedMph: Double
    var maxSpeedMph: Double
    var speedIncrementMph: Double
    var startingSpeedKmh: Double?
    var maxSpeedKmh: Double?
    var speedIncrementKmh: Double?
    var shortcutsEnabled: Bool
    var healthSync: Bool
    var strideMeters: Double?
    var heightMeters: Double?
    var menuBarReadout: MenuBarReadout?
    var menuBarRotateSeconds: Int?
    var menuBarRotateSpeed: Bool?
    var menuBarRotateTime: Bool?
    var menuBarRotateDistance: Bool?
    var menuBarRotateSteps: Bool?
    var presets: [PresetSetting]
    var shortcuts: [ShortcutSetting]
}
