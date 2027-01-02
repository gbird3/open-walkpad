# Changelog

## Unreleased

- Trim the Mac popover to about 300 by 260 points. Keep the compact header, speed stepper, four presets, one stats line, and the state-based glass controls. Move the daily goal and recent walks into a More row that remembers whether it is expanded. Drop the speed bar. Connecting never starts the belt. Stop stays visible whenever the belt may be moving. DeerRun 0xFBA0 command bytes are unchanged. Control-Option-S is unchanged.
- Restyle the existing web remote to the current Ledger tokens, including light and dark appearance. Stop is translucent tinted glass with a red label and icon. Pause uses matching neutral glass. Start and Resume stay solid primary buttons. Stop stays one action with no confirmation. DeerRun 0xFBA0 behavior is unchanged. Only Greg's DeerRun pad (0xFBA0) is verified. SupeRun and FTMS 0x1826 stay untested.
- Change the Mac popover controls with belt state: Connect when disconnected, a full-width green Start when stopped, equal Pause and Stop while running, and Resume and Stop while paused. Stop stays visible whenever the belt may be moving. The popover uses Liquid Glass on macOS 26 and a material fallback on earlier versions. Connecting never starts the belt. DeerRun 0xFBA0 command bytes are unchanged.
- Add JavaScript tests for the browser DeerRun 0xFBA0 codec and the current FTMS 0x1826 Treadmill Data parser. They reuse `tests/fixtures/deerrun.json` with the Python tests. The Heartbeat bytes are now a named export so the JavaScript tests can pin them. Protocol packets are unchanged. Only Greg's DeerRun pad (0xFBA0) is verified. FTMS 0x1826 stays untested on hardware.
- Pin the current DeerRun 0xFBA0 encoder and decoder bytes with Python tests and a shared fixture at `tests/fixtures/deerrun.json`. Protocol packets are unchanged. Only Greg's DeerRun pad (0xFBA0) is verified.
- Add the first Mac menu bar slice under `mac/`: a pure Swift DeerRun 0xFBA0 protocol package with unit tests, a Ledger MenuBarExtra popover, and CoreBluetooth pairing plus telemetry. Connecting never starts the belt. Stop is queued ahead of other writes. A disconnect does not report the belt as stopped. Only Greg's DeerRun pad (0xFBA0) is verified. SupeRun and FTMS 0x1826 stay untested.
- Move Mac tickets to the top of the backlog. Defer CI ticket #12 until the project has more to run.
- Attach the Mac popover directly under the menu bar item and stop showing the floating Open Walkpad label.
- Use Greg's side-profile walking pad as the Mac menu bar and popover header icon.
- Wire Mac Start, Pause, Resume, Stop, speed steps, and presets to the same DeerRun 0xFBA0 packets as the Python bridge. A preset or speed tap does not start a stopped belt. Stop stays first, and an unconfirmed command is shown in the popover.
- Record Greg's Dec 30, 2026 Mac control test on his DeerRun pad, which advertised as Mindtree-HID. Other models stay untested.
- Add Mac Quit, including a warning when the belt may still be moving, plus a Settings window, compact mode, the shortcut overlay, and the first-pair flow. Settings come to the front for the accessory app.
- Save Mac walks locally. Pause keeps one session open, and Stop saves it. An unexpected Bluetooth drop reconnects without starting the belt and says the belt may still be moving.
- Drive the Mac daily goal from saved sessions and the Settings step goal. The desk-break reminder uses the Settings interval and posts a local notification.
- Add an opt-in Apple Health hand-off. A finished walk can be passed to a user-installed Shortcut. The Mac app does not write HealthKit. Setup is in docs/APPLE_HEALTH.md.
- Polish the Mac popover against Ledger: compact steppers, Stop without the shortcut hint in compact mode, shortcut key caps, menu bar speed type, VoiceOver labels, and reduced motion.
- Document how to build the Mac app, open the unsigned build, and what is verified.
- Estimate Mac steps from walk distance and stride length when the pad reports 0 steps, and label those counts as estimated. Copy telemetry log keeps the last few minutes of raw notification hex.
- Add a Mac DMG with an Applications shortcut, and a first-launch prompt to move Open Walkpad into Applications. The prompt waits while the belt is moving.
- Let the Mac menu bar show speed, time, distance, steps, a rotating readout, or the icon only. Add Imperial and Metric units, with feet and inches or centimeters for height.
