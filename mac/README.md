# Open Walkpad for Mac

Native menu bar app. Talks DeerRun 0xFBA0 directly over Bluetooth. The Bridge stays the web and phone path.

Only Greg's DeerRun pad (0xFBA0) is verified. SupeRun and FTMS 0x1826 are untested. A nearby device in the pairing list is not a support claim.

## Build and test

```bash
cd mac
swift test
./Scripts/build-app.sh
open ".build/Open Walkpad.app"
```

The build is unsigned or ad-hoc signed. Connecting never starts the belt. A disconnect does not report the belt as stopped.

Hardware proof waits for a recorded test on Greg's DeerRun pad.
