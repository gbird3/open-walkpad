# DeerRun step reporting

Open Walkpad reads steps from the DeerRun 0xFBA0 telemetry frame as a big-endian `uint32` at byte offset 14. `protocol.py`, `static/protocol.js`, and the Swift decoder all use that offset. Distance is a big-endian `uint32` at offset 7, in metres.

Public PitPat decoders use the same layout:

- [peteh/pacekeeper `TreadmillHandler.cpp`](https://github.com/peteh/pacekeeper/blob/master/src/TreadmillHandler.cpp) reads `steps = readU32(pData, 14)` and distance at offset 7. PaceKeeper was verified on a PitPat-T01 / SupeRun BA06-B1.
- [PitPat Bar `docs/PROTOCOL.md`](https://github.com/moritzWa/pitpat-menubar/blob/main/docs/PROTOCOL.md) lists offset 14 as Steps. It notes that pads may advertise as `PitPat-T01` or `Mindtree-HID`. That note is about the advertised name, not a step-count test on Greg's pad.
- [sirfergy/HomeAssistantWalkingPad `protocol.py`](https://github.com/sirfergy/HomeAssistantWalkingPad/blob/main/custom_components/walkingpad/protocol.py) reads `steps = int.from_bytes(payload[14:18], "big")`. Its entity list shows Distance, Duration, and Calories, and does not expose a Steps sensor.
- [KeiranY/PitPat-WebBT `treadmill.js`](https://github.com/KeiranY/PitPat-WebBT/blob/main/treadmill.js) reads `u32(14)` as steps.
- [nicx/pacekeeper-esphome `walkingpad.h`](https://github.com/nicx/pacekeeper-esphome/blob/main/esphome/components/walkingpad/walkingpad.h) also reads steps at offset 14, then says: "This firmware doesn't populate the steps field in the BLE packet (always 0) — same behavior confirmed against two independent reimplementations of the protocol, so it's not a parsing bug, the device just never fills it in." That project estimates steps from speed and time when the raw count is 0.

No public capture from Greg's DeerRun pad is in this repo. The shared offset is the one those projects use, and at least one PitPat firmware leaves that field at 0 while distance still updates. Until a raw notification log from Greg's pad shows a different field, the decoder keeps offset 14.

When the pad reports 0 steps and the walk has distance, Open Walkpad estimates steps as walk distance divided by stride length. The default stride is 0.762 m, about 30 inches. Settings can edit the stride or derive it from height with a 0.415 ratio. Estimated counts are labeled in the UI. Saved walks and the Shortcuts hand-off record whether the count came from the pad or from that estimate.

Copy telemetry log, in the option-click menu and in Settings, copies the last few minutes of raw notification hex so a sample can be checked against this layout.
