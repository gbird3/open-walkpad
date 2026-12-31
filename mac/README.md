# Open Walkpad for Mac

Native menu bar app. Talks DeerRun 0xFBA0 directly over Bluetooth. The Bridge stays the web and phone path.

Greg verified Mac Start, Pause, Stop, speed, and presets on Dec 30, 2026 on his DeerRun pad, which advertised as Mindtree-HID. See [docs/COMPATIBILITY.md](../docs/COMPATIBILITY.md). SupeRun and FTMS 0x1826 are untested. A nearby device in the pairing list is not a support claim.

## Build and test

```bash
cd mac
swift test
./Scripts/build-app.sh
open ".build/Open Walkpad.app"
```

The build is unsigned or ad-hoc signed. Connecting never starts the belt. A disconnect does not report the belt as stopped. Quit while the belt is moving warns that the belt keeps moving.
