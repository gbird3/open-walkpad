# Open Walkpad for Mac

Menu bar app for Greg's DeerRun pad. It talks DeerRun 0xFBA0 over Bluetooth and has no Dock icon.

## Build

```bash
cd mac
swift test
./Scripts/build-app.sh
```

That writes `.build/Open Walkpad.app` and `.build/Open-Walkpad.dmg`.

## Install

Open `Open-Walkpad.dmg` and drag **Open Walkpad** onto **Applications**.

If the app is opened from somewhere else, such as Downloads or the disk image, it asks **Move Open Walkpad to Applications?** with **Move**, **Not Now**, and **Don't ask again**. Move copies the app into `/Applications`, replaces an older copy there, and reopens from Applications. The prompt waits if the belt is moving.

The build is unsigned or ad-hoc signed. If macOS blocks the app, Control-click it, choose Open, and confirm. Allow Bluetooth when asked. Connecting never starts the belt.

Quit from the popover, the status-item menu, or Command-Q. If the belt may still be moving, the app offers Stop and Quit.

Settings has an app-wide Units choice, Imperial or Metric, taken from the Mac locale on first launch. Imperial height uses feet and inches. Metric height uses centimeters. The derived stride sits next to height and stays editable. While the belt runs, Menu bar can show Speed, Time, Distance, Steps, Rotate, or Icon only. Rotate cycles the checked stats every 2 to 10 seconds.

Apple Health stays off until you turn it on. Setup is in [docs/APPLE_HEALTH.md](../docs/APPLE_HEALTH.md). The app does not write HealthKit.

## What is verified

Only Greg's DeerRun pad is verified. On Dec 30, 2026 it advertised as Mindtree-HID, and Greg confirmed Mac Start, Pause, Stop, speed, and presets. See [docs/COMPATIBILITY.md](../docs/COMPATIBILITY.md).

SupeRun, FTMS 0x1826, and other DeerRun models are untested. A name in the pairing list is not a support claim.
