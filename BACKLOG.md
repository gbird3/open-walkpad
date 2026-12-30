# Open Walkpad backlog

Draft, Dec 30, 2026. Ordered. Each item is sized for one daily PR, small, reversible, and must keep Greg's DeerRun path working. "Unblocked" means no physical pad test and no decision that needs Greg's authority. Only Greg's DeerRun pad (0xFBA0) is verified. SupeRun and FTMS are untested.

## Unblocked, in order

1. **Protocol unit tests for DeerRun 0xFBA0 (Python).** Add tests/ for protocol.py: packet layout and checksum for start, stop, pause, set speed; speed clamping; decode of synthetic 0x66 and 0x67 frames; bad checksum, bad header and short frames return None; belt state bits.
   Accept: pytest passes locally and the tests pin the exact bytes the current encoder emits (captured before any change), so the DeerRun path is locked.
2. **JS protocol tests.** Node test file (node --test, no dependencies) for static/protocol.js: same packets as Python for the same inputs, PitPat parsing, FTMS Treadmill Data parsing with several flag combinations.
   Accept: node --test passes; a shared fixture file lists input and expected hex so Python and JS stay in step.
3. **CI workflow.** GitHub Actions running pytest, node --test, ruff check, and node --check on push and PR.
   Accept: workflow passes on main; no behavior change.
4. **Fix dropped writes in Direct Web Bluetooth.** Replace the "return if writing" guard in _writeRaw with a serial queue; Stop and Pause go to the front.
   Accept: JS test with a fake characteristic shows a command issued during a heartbeat write is still sent, in order, with Stop first; DeerRun packet bytes unchanged.
5. **CHANGELOG.md and compatibility table.** Changelog starting at 0.1.0. README table listing DeerRun (Greg's pad, working) and marking SupeRun and FTMS as untested.
   Accept: docs only.
6. **Stop priority and safe disconnect in the UI.** Stop is re-sent until the pad reports stopped (bounded retries); Disconnect offers or sends Stop first only if that matches current behavior on Greg's pad. Current disconnect does not send Stop. Start with the retry logic behind the existing Stop path and no change to packet contents.
   Accept: unit test of the retry helper; behavior on the pad confirmed later (see flagged list) before enabling retries by default if unsure.
7. **Auto reconnect after unexpected BLE drop (bridge).** On disconnect while previously connected, retry scan and connect with backoff for a limited time; never auto-start the belt.
   Accept: test with a mocked bleak client; manual check can wait.
8. **Bridge bind option.** Add --host (default stays 0.0.0.0 so phone access keeps working) and document the LAN exposure; optional token later.
   Accept: default behavior unchanged; --host 127.0.0.1 works.
9. **Daily goal counts all of today's sessions.** Use the full session list for the goal instead of the latest 30, or add a separate today total.
   Accept: unit test with 31+ sessions. The possible double count with live pad counters stays flagged for a pad check.
10. **Escape preset labels.** Build preset and history rows with textContent instead of innerHTML.
    Accept: a label containing HTML renders as text.
11. **pip install path and start instructions.** README section for pip and uvx, plus launchd example for the Mac mini.
    Accept: docs only; commands verified in a clean venv on the box.
12. **PWA manifest and icons.** Makes the hosted UI installable on Android.
    Accept: Lighthouse installability checks pass on a local static server.
13. **Diagnostics export.** Button that copies connection mode, device name, protocol, and recent raw frames (no personal data) for compatibility reports.
    Accept: works in both transports; nothing sent anywhere.
14. **FTMS paused state and speed limits in the browser.** Subscribe to FTMS Machine Status / Control Point indications if available; read Supported Speed Range.
    Accept: parser tests; stays behind FTMS branch so DeerRun is untouched. Real FTMS behavior unverified.
15. **Bridge API docs for the menu bar app.** Document REST and WebSocket payloads in docs/API.md.
    Accept: docs only.
16. **FTMS support in the Python bridge.** New module, selected by advertised service; DeerRun path unchanged.
    Accept: unit tests with fake GATT; real FTMS pad test flagged.

## Headline track items (after Phase 0)

- macOS: menu bar prototype as a client of the bridge (Swift, built on the Mac mini), then global hotkeys, launch at login, reconnect.
- Android: PWA check on Greg's Pixel, then native Kotlin app skeleton with protocol tests ported from fixtures.

## Needs Greg's pad (physical test)

- Confirm daily goal double counting behavior and whether counters reset between walks.
- Confirm whether the belt keeps running or stops when Bluetooth drops.
- Any change to Stop, Disconnect or speed handling defaults.
- FTMS testing needs an FTMS pad; other PitPat layouts need those pads. SupeRun needs a recorded test on a SupeRun pad.

## Needs Greg's authority

- Enabling GitHub Pages (publishes a public site).
- Apple Developer account for signing and notarizing the menu bar app; Mac App Store.
- Google Play developer account and store listing; release signing keys.
- Posting or announcing on Reddit, HN, X, or contacting other projects.
- License changes.
