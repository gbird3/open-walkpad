import Combine
import Foundation
import SwiftUI
import DeerRunProtocol
import PadSession

@MainActor
final class AppModel: ObservableObject, @MainActor DeerRunBluetoothDelegate {
    @Published var phase: ConnectionPhase = .idle
    @Published var bluetoothAvailable = true
    @Published var nearbyPads: [NearbyPad] = []
    @Published var savedPadID: UUID?
    @Published var savedPadName: String?
    @Published var lastStatus: TreadmillStatus?
    @Published var lastBeltState: BeltState?
    @Published var lastError: String?
    @Published var pairingVisible = false
    @Published var stopPending = false
    @Published var commandPending = false
    @Published var commandError: String?
    @Published var targetMph = 1.2
    @Published var moreExpanded = false
    @Published var savedSessions: [WalkSession] = []
    @Published var openSession: WalkSession?
    @Published var reconnectAttempt = 0
    @Published var lastSavedSession: WalkSession?
    @Published var deskBreakTick = Date()
    @Published var healthHandoffError: String?
    private var menuBarPreview = false
    private var popoverPreviewState: String?
    @Published var onboardingStep = 1
    @Published var onboardingDone = false
    let settings = AppSettings()

    var openSettingsHandler: (() -> Void)?
    var openShortcutsHandler: (() -> Void)?
    var quitHandler: (() -> Void)?
    var quitMenuHandler: (() -> Void)?
    var reloadShortcutsHandler: (() -> Void)?
    var openPopoverHandler: (() -> Void)?
    var closePopoverHandler: (() -> Void)?
    var beltStateHandler: (() -> Void)?

    private var pendingCommand: PendingBeltCommand?
    private var ackTimer: Timer?
    private var deskBreakTimer: Timer?
    private var deskBreakAnchor = Date()
    private var scheduledDeskBreakMinutes = -1
    private var reconnectTimer: Timer?
    private var reconnectCancelled = false
    private var ledger = SessionLedger()
    private var settingsObservation: Set<AnyCancellable> = []

    private let bluetooth = DeerRunBluetooth()
    private let defaults = UserDefaults.standard

    init() {
        bluetooth.delegate = self
        settings.objectWillChange
            .sink { [weak self] _ in self?.objectWillChange.send() }
            .store(in: &settingsObservation)
        if let raw = defaults.string(forKey: "savedPadID") {
            savedPadID = UUID(uuidString: raw)
        }
        savedPadName = defaults.string(forKey: "savedPadName")
        moreExpanded = defaults.bool(forKey: "popoverMoreExpanded")
        onboardingDone = defaults.bool(forKey: "onboardingDone") || savedPadID != nil
        let archive = SessionStore.load()
        ledger = SessionLedger(saved: archive.saved)
        ledger.open = archive.open
        ledger.strideMeters = settings.strideMeters
        savedSessions = ledger.saved
        openSession = ledger.open
        targetMph = UnitConvert.mph(fromKmh: settings.startingSpeedKmh)
        if savedPadID != nil {
            pairingVisible = false
        }
        deskBreakAnchor = Date()
        DeskBreakNotifier.requestPermission()
        startDeskBreakTimer()
        settings.objectWillChange
            .sink { [weak self] _ in
                guard let self else { return }
                if self.settings.deskBreakMinutes != self.scheduledDeskBreakMinutes {
                    self.startDeskBreakTimer()
                }
            }
            .store(in: &settingsObservation)
        if settings.autoReconnect, savedPadID != nil, !CommandLine.arguments.contains(where: { $0.hasPrefix("--preview-") || $0 == "--menubar-preview" }) {
            DispatchQueue.main.async { [weak self] in
                self?.reconnect()
            }
        }
    }

    var showsFirstPair: Bool {
        !onboardingDone && savedPadID == nil
    }

    func finishOnboarding() {
        onboardingDone = true
        defaults.set(true, forKey: "onboardingDone")
        pairingVisible = false
    }

    func forgetPad() {
        bluetooth.disconnect()
        savedPadID = nil
        savedPadName = nil
        defaults.removeObject(forKey: "savedPadID")
        defaults.removeObject(forKey: "savedPadName")
        phase = .idle
    }

    func copyTelemetryLog() -> String {
        bluetooth.telemetryLogText(padName: savedPadName)
    }

    func openSettings() { openSettingsHandler?() }
    func openShortcuts() { openShortcutsHandler?() }
    func requestQuit() { quitHandler?() }
    func requestQuitMenu() { quitMenuHandler?() }
    func reloadShortcuts() { reloadShortcutsHandler?() }
    func openPopoverFromSettings() { openPopoverHandler?() }
    func closePopover() { closePopoverHandler?() }

    func toggleMore() {
        moreExpanded.toggle()
        persistMoreExpanded()
    }

    private func persistMoreExpanded() {
        guard popoverPreviewState == nil, !menuBarPreview else { return }
        defaults.set(moreExpanded, forKey: "popoverMoreExpanded")
    }

    var todaySteps: Int {
        DailyProgress.stepsToday(saved: savedSessions, open: openSession, now: Date())
    }

    var deskBreakMinutesRemaining: Int? {
        DailyProgress.deskBreakMinutesRemaining(
            intervalMinutes: settings.deskBreakMinutes,
            lastBreakAt: deskBreakAnchor,
            now: deskBreakTick
        )
    }

    private func startDeskBreakTimer() {
        deskBreakTimer?.invalidate()
        scheduledDeskBreakMinutes = settings.deskBreakMinutes
        deskBreakAnchor = Date()
        deskBreakTick = deskBreakAnchor
        guard settings.deskBreakMinutes > 0 else { return }
        deskBreakTimer = Timer.scheduledTimer(withTimeInterval: 30, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.checkDeskBreak()
            }
        }
    }

    private func checkDeskBreak() {
        deskBreakTick = Date()
        guard let remaining = deskBreakMinutesRemaining, remaining == 0 else { return }
        DeskBreakNotifier.notify()
        deskBreakAnchor = Date()
        deskBreakTick = deskBreakAnchor
    }

    var snapshot: PadSessionSnapshot {
        PadSessionSnapshot(
            phase: phase,
            lastBeltState: lastBeltState,
            lastStatus: lastStatus,
            savedPadName: savedPadName,
            bluetoothAvailable: bluetoothAvailable
        )
    }

    var menuBarState: MenuBarIconState {
        PadSession.menuBarIconState(for: snapshot)
    }

    var isConnected: Bool { phase == .connected }

    var popoverControls: PopoverControlLayout {
        PopoverControls.layout(
            phase: phase,
            beltState: lastBeltState,
            speedKmh: lastStatus?.speedKmh,
            startPending: pendingCommand == .start,
            resumePending: pendingCommand == .resume,
            stopPending: stopPending || pendingCommand == .stop,
            bluetoothAvailable: bluetoothAvailable
        )
    }

    var padTitle: String {
        savedPadName ?? "No saved pad"
    }

    var connectionDetail: String {
        if !bluetoothAvailable {
            return "Bluetooth off"
        }
        if phase == .idle && savedPadID == nil {
            return "Pair a walking pad"
        }
        switch phase {
        case .connected:
            return "Connected · Bluetooth"
        case .connecting:
            return "Connecting · Bluetooth"
        case .scanning:
            return "Scanning · Bluetooth"
        case .reconnecting:
            return "Reconnecting · Bluetooth"
        case .disconnected:
            return savedPadID == nil ? "Not connected" : "Disconnected"
        case .idle:
            return savedPadID == nil ? "Pair a walking pad" : "Saved on this Mac"
        }
    }

    var chipText: String {
        if !bluetoothAvailable || phase == .disconnected { return "Disconnected" }
        if phase == .connecting || phase == .scanning { return "Connecting" }
        if phase == .reconnecting { return "Reconnecting" }
        switch lastBeltState {
        case .running, .starting: return "Running"
        case .paused: return "Paused"
        default: return "Idle"
        }
    }

    var speedMphText: String {
        UnitConvert.formatSpeed(kmh: lastStatus?.speedKmh ?? 0, units: settings.units, includeUnit: false)
    }

    var speedUnitText: String { settings.units.speedUnit }

    var menuBarSample: MenuBarSample? {
        guard let lastStatus else { return nil }
        return MenuBarSample(
            speedKmh: lastStatus.speedKmh,
            durationSec: lastStatus.durationSec,
            distanceKm: lastStatus.distanceKm,
            steps: resolvedSteps.count,
            stepsEstimated: resolvedSteps.source == .estimated,
            units: settings.units
        )
    }

    var durationText: String {
        MenuBarDisplay.formatTime(lastStatus?.durationSec ?? 0)
    }

    var distanceText: String {
        UnitConvert.formatDistance(km: lastStatus?.distanceKm ?? 0, units: settings.units)
    }

    func displaySpeed(_ kmh: Double) -> String {
        UnitConvert.formatSpeed(kmh: kmh, units: settings.units, includeUnit: false)
    }

    func displayDistance(km: Double) -> String {
        UnitConvert.formatDistance(km: km, units: settings.units)
    }

    var resolvedSteps: ResolvedSteps {
        if let openSession {
            return ResolvedSteps(count: openSession.steps, source: openSession.stepSource)
        }
        let padSteps = lastStatus?.steps ?? 0
        return ResolvedSteps(count: padSteps, source: .pad)
    }

    var stepsText: String {
        let steps = resolvedSteps.count
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        let number = formatter.string(from: NSNumber(value: steps)) ?? "\(steps)"
        if resolvedSteps.source == .estimated {
            return "~\(number) est."
        }
        return number
    }

    var mphDisplay: Bool {
        lastStatus?.unitMode != .kmh
    }

    func startPairing() {
        pairingVisible = true
        lastError = nil
        bluetooth.startScan()
    }

    func cancelPairing() {
        bluetooth.stopScan()
        pairingVisible = false
        if phase == .scanning {
            phase = savedPadID == nil ? .idle : .disconnected
        }
    }

    func selectPad(_ pad: NearbyPad) {
        savedPadID = pad.id
        savedPadName = pad.name
        defaults.set(pad.id.uuidString, forKey: "savedPadID")
        defaults.set(pad.name, forKey: "savedPadName")
        pairingVisible = false
        bluetooth.connect(id: pad.id)
    }

    func reconnect() {
        reconnectCancelled = false
        reconnectAttempt = 0
        beginReconnectAttempt()
    }

    func cancelReconnect() {
        reconnectCancelled = true
        reconnectTimer?.invalidate()
        reconnectTimer = nil
        reconnectAttempt = 0
        phase = savedPadID == nil ? .idle : .disconnected
    }

    private func beginReconnectAttempt() {
        guard let savedPadID else {
            startPairing()
            return
        }
        guard ReconnectPolicy.shouldAttempt(
            autoReconnect: settings.autoReconnect || reconnectAttempt == 0,
            hasSavedPad: true,
            cancelled: reconnectCancelled,
            attemptsMade: reconnectAttempt
        ) else {
            phase = .disconnected
            return
        }
        reconnectAttempt += 1
        lastError = nil
        phase = reconnectAttempt > 1 || self.phase == .reconnecting ? .reconnecting : .connecting
        if reconnectAttempt > 1 { phase = .reconnecting }
        bluetooth.connect(id: savedPadID)
    }

    private func scheduleReconnect() {
        guard ReconnectPolicy.shouldAttempt(
            autoReconnect: settings.autoReconnect,
            hasSavedPad: savedPadID != nil,
            cancelled: reconnectCancelled,
            attemptsMade: reconnectAttempt
        ) else {
            phase = .disconnected
            return
        }
        phase = .reconnecting
        reconnectTimer?.invalidate()
        reconnectTimer = Timer.scheduledTimer(withTimeInterval: 2.0, repeats: false) { [weak self] _ in
            Task { @MainActor in
                self?.beginReconnectAttempt()
            }
        }
    }

    private func handOffIfEnabled(_ session: WalkSession) {
        guard settings.healthSync else { return }
        healthHandoffError = HealthShortcut.handOff(session, shortcutName: HealthHandoff.defaultShortcutName)
    }

    private func persistSessions() {
        savedSessions = ledger.saved
        openSession = ledger.open
        SessionStore.save(SessionArchive(saved: ledger.saved, open: ledger.open))
    }

    var speedLimits: (min: Double, max: Double) {
        let pad = BeltControl.mphLimits(maxSpeedKmh: lastStatus?.maxSpeedKmh)
        let userMax = min(pad.max, UnitConvert.mph(fromKmh: settings.maxSpeedKmh))
        return (pad.min, max(pad.min, userMax))
    }

    var canDecreaseSpeed: Bool {
        isConnected && targetMph > speedLimits.min + 0.001
    }

    var canIncreaseSpeed: Bool {
        isConnected && targetMph < speedLimits.max - 0.001
    }

    var speedStepMph: Double {
        max(0.1, UnitConvert.displaySpeed(kmh: settings.speedIncrementKmh, units: .imperial))
    }

    func primaryControl() {
        let layout = popoverControls
        guard layout.primaryEnabled, let action = layout.primary else { return }
        switch action {
        case .connect:
            connectFromPopover()
        case .start:
            guard isConnected else { return }
            send(.start, packet: BeltControl.startPacket(mphDisplay: mphDisplay))
        case .pause:
            guard isConnected else { return }
            send(.pause, packet: BeltControl.pausePacket(mphDisplay: mphDisplay))
        case .resume:
            guard isConnected else { return }
            send(.resume, packet: BeltControl.startPacket(mphDisplay: mphDisplay))
        }
    }

    func connectFromPopover() {
        guard !isConnected else { return }
        if savedPadID != nil {
            reconnect()
        } else {
            startPairing()
        }
    }

    func stop() {
        guard isConnected else { return }
        commandError = nil
        stopPending = true
        pendingCommand = .stop
        commandPending = true
        bluetooth.sendStop(mphDisplay: mphDisplay)
        armAckTimer()
    }

    func nudgeSpeed(_ delta: Double) {
        guard isConnected else { return }
        let limits = speedLimits
        let display = UnitConvert.displaySpeed(kmh: UnitConvert.kmh(fromMph: targetMph), units: settings.units)
        let step = max(0.1, UnitConvert.displaySpeed(kmh: settings.speedIncrementKmh, units: settings.units))
        let nextDisplay = display + (delta < 0 ? -step : step)
        let nextMph = UnitConvert.mph(fromKmh: UnitConvert.kmh(fromDisplaySpeed: nextDisplay, units: settings.units))
        let stepped = BeltControl.steppedMph(nextMph, delta: 0, minMph: limits.min, maxMph: limits.max)
        applyTarget(stepped)
    }

    func choosePreset(_ mph: Double) {
        guard isConnected else { return }
        let limits = speedLimits
        let clamped = min(max(mph, limits.min), limits.max)
        applyTarget(clamped)
    }

    func choosePreset(speedKmh: Double) {
        choosePreset(UnitConvert.mph(fromKmh: speedKmh))
    }

    private func applyTarget(_ mph: Double) {
        targetMph = mph
        guard let packet = BeltControl.speedChangePacket(
            mph: mph,
            beltState: lastBeltState,
            mphDisplay: mphDisplay
        ) else {
            return
        }
        send(.speed(mph: mph), packet: packet)
    }

    private func send(_ command: PendingBeltCommand, packet: Data) {
        commandError = nil
        pendingCommand = command
        commandPending = true
        bluetooth.send(packet)
        armAckTimer()
    }

    private func armAckTimer() {
        ackTimer?.invalidate()
        ackTimer = Timer.scheduledTimer(withTimeInterval: 2.5, repeats: false) { [weak self] _ in
            Task { @MainActor in
                guard let self, let pending = self.pendingCommand else { return }
                self.commandError = pending.timeoutMessage
                self.pendingCommand = nil
                self.commandPending = false
                self.stopPending = false
            }
        }
    }

    private func clearPendingIfAcknowledged(by status: TreadmillStatus) {
        guard let pendingCommand, pendingCommand.isAcknowledged(by: status) else { return }
        self.pendingCommand = nil
        commandPending = false
        stopPending = false
        commandError = nil
        ackTimer?.invalidate()
        ackTimer = nil
    }

    func bluetoothDidUpdateAvailability(_ available: Bool) {
        if menuBarPreview {
            restorePreview()
            return
        }
        bluetoothAvailable = available
        if !available {
            phase = .disconnected
        } else if phase == .disconnected && savedPadID == nil && lastStatus == nil {
            phase = .idle
        }
    }

    func bluetoothDidUpdateNearby(_ pads: [NearbyPad]) {
        nearbyPads = pads
    }

    func bluetoothDidChangePhase(_ phase: ConnectionPhase, error: String?) {
        if menuBarPreview {
            restorePreview()
            return
        }
        if phase == .disconnected && !reconnectCancelled && reconnectAttempt > 0 && settings.autoReconnect {
            if let error { lastError = error }
            scheduleReconnect()
            return
        }
        if phase == .connecting && reconnectAttempt > 0 {
            self.phase = .reconnecting
        } else {
            self.phase = phase
        }
        if let error {
            lastError = error
        } else if phase == .connected {
            lastError = nil
            stopPending = false
            reconnectAttempt = 0
            reconnectCancelled = false
            reconnectTimer?.invalidate()
        }
        if phase == .connected || phase == .connecting {
            pairingVisible = false
        }
    }

    func bluetoothDidReceive(_ status: TreadmillStatus) {
        if menuBarPreview && status.serial != "PREVIEW" {
            restorePreview()
            return
        }
        lastStatus = status
        lastBeltState = status.beltState
        beltStateHandler?()
        if status.beltState == .running || status.beltState == .starting || status.beltState == .paused {
            if status.targetSpeedMph > 0 {
                targetMph = status.targetSpeedMph
            } else if status.speedMph > 0 {
                targetMph = status.speedMph
            }
        }
        clearPendingIfAcknowledged(by: status)
        ledger.strideMeters = settings.strideMeters
        if let saved = ledger.observe(status: status, at: Date()) {
            lastSavedSession = saved
            handOffIfEnabled(saved)
        }
        if menuBarPreview {
            savedSessions = ledger.saved
            openSession = ledger.open
        } else {
            persistSessions()
        }
    }

    private func restorePreview() {
        if let popoverPreviewState {
            applyPopoverPreview(state: popoverPreviewState)
        } else {
            applyMenuBarPreview()
        }
    }

    /// Sample popover states for screenshots when Bluetooth is unavailable.
    func applyPopoverPreview(state: String) {
        popoverPreviewState = state
        menuBarPreview = true
        bluetoothAvailable = true
        savedPadName = savedPadName ?? "Desk pad"
        savedPadID = savedPadID ?? UUID()
        onboardingDone = true
        pairingVisible = false
        lastError = nil
        commandError = nil
        stopPending = false
        commandPending = false
        pendingCommand = nil
        moreExpanded = CommandLine.arguments.contains("--preview-more")
        ledger = SessionLedger()
        ledger.strideMeters = settings.strideMeters
        savedSessions = []
        openSession = nil
        lastSavedSession = nil

        switch state {
        case "disconnected":
            phase = .disconnected
            lastBeltState = .stopped
            lastStatus = previewStatus(belt: .stopped, mph: 0, duration: 0, miles: 0)
            targetMph = 1.2
            savedSessions = []
            openSession = nil
        case "paused":
            phase = .connected
            applyPreviewWalk(belt: .paused, mph: 0, targetMph: 1.8)
        case "running":
            phase = .connected
            applyPreviewWalk(belt: .running, mph: 1.8)
        default:
            phase = .connected
            lastBeltState = .stopped
            lastStatus = previewStatus(belt: .stopped, mph: 0, duration: 0, miles: 0)
            targetMph = 1.2
            savedSessions = previewRecentWalks()
            openSession = nil
        }
    }

    private func previewRecentWalks() -> [WalkSession] {
        [
            WalkSession(
                id: "preview-recent",
                startedAt: Date().addingTimeInterval(-3600),
                endedAt: Date().addingTimeInterval(-1800),
                durationSec: 30 * 60,
                distanceMi: 0.90,
                steps: 1880,
                stepSource: .estimated,
                calories: 48,
                avgSpeedMph: 1.8
            )
        ]
    }

    private func applyPreviewWalk(belt: BeltState, mph: Double, targetMph: Double? = nil) {
        lastBeltState = belt
        self.targetMph = targetMph ?? mph
        let sample = previewStatus(
            belt: belt,
            mph: mph,
            targetMph: targetMph ?? (mph == 0 ? 1.2 : mph),
            duration: 28 * 60 + 14,
            miles: 0.82
        )
        var start = sample
        start.distanceKm = 0
        start.durationSec = 0
        start.speedKmh = 0
        bluetoothDidReceive(start)
        bluetoothDidReceive(sample)
        lastBeltState = belt
        self.targetMph = targetMph ?? mph
        savedSessions = previewRecentWalks() + ledger.saved
        openSession = ledger.open
    }

    private func previewStatus(
        belt: BeltState,
        mph: Double,
        targetMph: Double? = nil,
        duration: Int,
        miles: Double
    ) -> TreadmillStatus {
        TreadmillStatus(
            beltState: belt,
            speedKmh: UnitConvert.kmh(fromMph: mph),
            targetSpeedKmh: UnitConvert.kmh(fromMph: targetMph ?? (mph == 0 ? 1.2 : mph)),
            distanceKm: UnitConvert.km(fromMiles: miles),
            steps: 0,
            calories: duration == 0 ? 0 : 40,
            durationSec: duration,
            unitMode: .mph,
            maxSpeedKmh: 6,
            serial: "PREVIEW",
            rawHex: "",
            timestamp: Date().timeIntervalSince1970
        )
    }

    /// Sample running walk for menu bar screenshots when Bluetooth is unavailable.
    func applyMenuBarPreview() {
        menuBarPreview = true
        phase = .connected
        bluetoothAvailable = true
        savedPadName = savedPadName ?? "Walking pad"
        lastBeltState = .running
        let sample = TreadmillStatus(
            beltState: .running,
            speedKmh: UnitConvert.kmh(fromMph: 1.8),
            targetSpeedKmh: UnitConvert.kmh(fromMph: 1.8),
            distanceKm: UnitConvert.km(fromMiles: 0.82),
            steps: 0,
            calories: 40,
            durationSec: 28 * 60 + 14,
            unitMode: .mph,
            maxSpeedKmh: 6,
            serial: "PREVIEW",
            rawHex: "",
            timestamp: Date().timeIntervalSince1970
        )
        targetMph = 1.8
        var start = sample
        // First frame sets the walk baseline, so a second frame can estimate steps.
        start.distanceKm = 0
        start.durationSec = 0
        bluetoothDidReceive(start)
        bluetoothDidReceive(sample)
        savedSessions = ledger.saved
        openSession = ledger.open
    }

    func bluetoothDidDisconnect(lastBeltState: BeltState?, unexpected: Bool) {
        if menuBarPreview {
            restorePreview()
            return
        }
        // A disconnect never reports the belt as stopped.
        self.lastBeltState = PadSession.beltStateAfterDisconnect(previous: lastBeltState ?? self.lastBeltState)
        ledger.noteDisconnect()
        persistSessions()
        stopPending = false
        commandPending = false
        pendingCommand = nil
        ackTimer?.invalidate()
        if unexpected {
            scheduleReconnect()
        }
    }
}
