# Open WalkPad

A clean, zero-account, local-first Bluetooth remote for walking pads. The verified pad is Greg's DeerRun pad on DeerRun 0xFBA0. SupeRun and FTMS (`0x1826`) stay untested.

Built as a lightweight, customizable replacement for bloated vendor apps — big thumb-friendly buttons, editable speed presets, daily goal tracking, quick auto-programs, standing-desk keyboard shortcuts, and one-tap CSV/TCX export.

## Features

- **Big, reliable controls:** Large `−`/`+` buttons, slider, quick-jump presets, and Start / Pause / End & Save.
- **Dual Bluetooth transport:**
  - **Direct Web Bluetooth** (Chrome/Edge/Brave on Mac, Windows, Chromebook, Android — zero install, works straight from GitHub Pages or any static host).
  - **Local Python BLE Bridge** (`bleak` + FastAPI — connects from your Mac/PC and serves a mobile-friendly web UI over Wi-Fi so Safari/iPhone can control the pad too).
- **Customizable:** Edit all 6 speed presets + labels, step size (`0.1` / `0.2` / `0.5`), units (`MPH` / `KM/H`), daily goal (distance or minutes), standing-desk keyboard shortcuts (`↑`/`↓`, `Space`), screen wake lock, and mobile haptics.
- **Quick Programs:** Built-in *Warmup → Cruise → Cooldown*, *Pomodoro Desk Walk*, and *Brisk Intervals*.
- **Your data stays yours:** Local workout history with one-tap **CSV** and **TCX** export.

## Quick Start (Local Bridge)

Requires Python 3.11+ and [`uv`](https://docs.astral.sh/uv/).

```bash
uv sync
uv run python server.py
```

Then open:
- **Mac / PC:** `http://localhost:8765`
- **Phone (same Wi-Fi):** `http://<your-mac-ip>:8765` (printed on startup)

> **Tip:** BLE walking pads only allow one active connection at a time. Make sure any vendor app is fully closed on your phone before connecting.

## Standalone Web Bluetooth Mode

The `static/` directory (`index.html`, `styles.css`, `app.js`, `protocol.js`) is completely self-contained and can be deployed directly to GitHub Pages, Vercel, or Cloudflare Pages.

## Protocol Support

- **DeerRun 0xFBA0 protocol**: `0xFBA1` write, `0xFBA2` notify. Handles both `0x66` and `0x67` telemetry frames. Verified on Greg's DeerRun pad, which advertised as Mindtree-HID. SupeRun is untested.
- **Standard Bluetooth FTMS (`0x1826`)**: present in Direct Web Bluetooth mode. Untested.
- Includes `scan.py` for discovering nearby BLE devices and inspecting GATT services/notifications.

## Mac menu bar app

The first native slice lives in [`mac/`](mac/). It is a menu bar app with no Dock icon. Build and test:

```bash
cd mac
swift test
./Scripts/build-app.sh
open ".build/Open Walkpad.app"
```

The build is unsigned or ad-hoc signed. Connecting never starts the belt. A disconnect does not report the belt as stopped. Greg verified Mac Start, Pause, Stop, speed, and presets on Dec 30, 2026 on his DeerRun pad, which advertised as Mindtree-HID. See [docs/COMPATIBILITY.md](docs/COMPATIBILITY.md). Other models stay untested.

## Design

Ledger is the approved design system. The Mac menu bar app is the design base. Spec, tokens, and mockups are in [docs/design/DESIGN.md](docs/design/DESIGN.md), [docs/design/tokens.json](docs/design/tokens.json), and [docs/design/img/](docs/design/img/).

## Roadmap

Planning notes are in [RESEARCH.md](RESEARCH.md), [ROADMAP.md](ROADMAP.md), and [BACKLOG.md](BACKLOG.md). Compatibility evidence is in [docs/COMPATIBILITY.md](docs/COMPATIBILITY.md). Only Greg's DeerRun pad is verified. SupeRun and FTMS are untested.

## License

MIT
