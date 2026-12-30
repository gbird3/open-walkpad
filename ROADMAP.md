# Open Walkpad roadmap

Draft, Dec 30, 2026. Details and sources are in RESEARCH.md. Rule for every phase: Greg's DeerRun path keeps working, and a pad model is listed as supported only after a recorded test. Only Greg's DeerRun pad (0xFBA0) is verified. SupeRun and FTMS are untested.

Design: Ledger, with the Mac menu bar app as the design base. See [docs/design/DESIGN.md](docs/design/DESIGN.md), [docs/design/tokens.json](docs/design/tokens.json), and the mockups in [docs/design/img/](docs/design/img/).

## Phase 0: Harden the core and packaging (short, comes first)

Both headline tracks depend on this.

- Protocol tests for the DeerRun 0xFBA0 encoder and decoder in Python and JS, run in CI.
- Fix the dropped-write bug in the Web Bluetooth transport, with Stop taking priority.
- Changelog, contributing notes, compatibility table with evidence. List Greg's DeerRun pad as verified and mark SupeRun and FTMS as untested.
- Hosted static UI (GitHub Pages) so people can try it with no install. Pages is not enabled today.
- Safer bridge defaults for shared networks, reconnect after drops, clearer errors.

Exit: tests and lint run on every change, the UI is reachable from a public URL, install docs cover uv and pip.

## Headline track A: macOS menu bar app

Why: menu bar control with live stats and global shortcuts is the most repeated desktop ask (WalkingMate, PitPat Bar, DeskTrek, Boardwalk). Build this track to Ledger in [docs/design/DESIGN.md](docs/design/DESIGN.md).

- A1. Native Swift and SwiftUI menu bar app using CoreBluetooth and the DeerRun 0xFBA0 protocol. The Mac app talks to the pad directly. The Bridge remains the web and phone path.
- A2. Menu bar app prototype on the Mac mini: connect, start, pause, stop, speed up and down, live speed, steps, time in the menu bar title. DeerRun first.
- A3. Global hotkeys, launch at login, auto reconnect, remember the pad.
- A4. FTMS support in the same app once FTMS is tested.
- A5. Packaging: unsigned or ad-hoc build for Greg first. Signed and notarized builds need an Apple Developer account (Greg's authority).
- A6. Optional: export to Apple Health through a file or Shortcuts hand-off, since Mac apps cannot write HealthKit directly.
- Restyle the existing web UI to the Ledger tokens.

## Headline track B: Android app

Why: Greg uses a Pixel; Android Chrome already supports Web Bluetooth, but a native app can auto-connect, run in the background with a notification, and write to Health Connect.

- B1. Make the web UI installable as a PWA and confirm it works in Android Chrome over the hosted page. Cheapest Android option, no store.
- B2. Native Android app (Kotlin) reusing the protocol definitions: one screen, auto-connect to the saved pad, big controls, notification controls.
- B3. Walk history on the phone, auto-save when the pad's remote stops the belt, pause does not split a walk.
- B4. Health Connect export (steps, distance, workout).
- B5. Distribution: signed APK on GitHub Releases first. Google Play needs a developer account (Greg's authority).

## Track C: Broader pad support

- FTMS in the Python bridge, not only the browser. FTMS stays untested until a real FTMS pad is recorded.
- Compatibility report flow: scan.py output users can paste, stored as evidence.
- Other PitPat GATT layouts and FitShow only after captures from real pads.
- SupeRun stays untested until a recorded test on a SupeRun pad.

## Track D: Integrations

- Apple Health via Shortcuts hand-off on iPhone (pattern used by Walkpad).
- TCX/CSV already exist; add GPX or FIT only if asked.
- Home Assistant via MQTT or a documented REST API.
- Zwift footpod bridge is out of scope unless requested.

## Later

- Walk reminders and desk-break timers beyond the Pomodoro program.
- iPhone native app (Becca uses iPhone; Safari lacks Web Bluetooth, so the bridge or Bluefy covers it for now).
