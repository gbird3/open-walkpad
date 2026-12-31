# Open Walkpad for Mac

Menu bar app for Greg's DeerRun pad. It talks DeerRun 0xFBA0 over Bluetooth and has no Dock icon.

## Build

```bash
cd mac
swift test
./Scripts/build-app.sh
```

## Open the unsigned app

The build is unsigned or ad-hoc signed. From `mac/`:

```bash
open ".build/Open Walkpad.app"
```

If macOS blocks it, Control-click the app, choose Open, and confirm. Allow Bluetooth when asked. Connecting never starts the belt.

Quit from the popover, the status-item menu, or Command-Q. If the belt may still be moving, the app offers Stop and Quit.

Apple Health stays off until you turn it on. Setup is in [docs/APPLE_HEALTH.md](../docs/APPLE_HEALTH.md). The app does not write HealthKit.

## What is verified

Only Greg's DeerRun pad is verified. On Dec 30, 2026 it advertised as Mindtree-HID, and Greg confirmed Mac Start, Pause, Stop, speed, and presets. See [docs/COMPATIBILITY.md](../docs/COMPATIBILITY.md).

SupeRun, FTMS 0x1826, and other DeerRun models are untested. A name in the pairing list is not a support claim.
