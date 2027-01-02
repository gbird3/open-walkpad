# Open Walkpad

Local-first walking pad control. The product is a remote and a small bridge, not a vendor account or a cloud service.

## Language

**Walking pad**:
A compact treadmill controlled over Bluetooth. This repo currently treats Greg's DeerRun pad as the only verified device.
_Avoid_: treadmill (when you mean this product's pad), machine

**DeerRun 0xFBA0**:
The vendor Bluetooth protocol used by the verified DeerRun pad: service 0xFBA0, write characteristic 0xFBA1, notify characteristic 0xFBA2.
_Avoid_: PitPat protocol (unless naming the vendor app family), proprietary BLE

**PitPat**:
The vendor phone app and device family that DeerRun and SupeRun pads pair with. Useful as a discovery hint, not as proof that a pad works here.
_Avoid_: vendor app (when you mean PitPat specifically)

**SupeRun**:
A walking pad brand that advertises the same 0xFBA0 family. Untested in this repo.
_Avoid_: compatible pad

**FTMS 0x1826**:
The standard Bluetooth Fitness Machine Service path. Present only in Direct Web Bluetooth mode today, and untested.
_Avoid_: generic treadmill, standard BLE

**Bridge**:
The local Python process that talks Bluetooth to the pad and serves the web UI and control API on the LAN.
_Avoid_: server, backend, proxy

**Direct Web Bluetooth mode**:
The browser talks to the pad itself, with no Bridge. Needs a browser that supports Web Bluetooth.
_Avoid_: standalone mode, client BLE

**Heartbeat**:
The short keep-alive write sent to a DeerRun 0xFBA0 pad so the connection stays useful when the pad is quiet, and after notifications.
_Avoid_: ping, poll

**Telemetry frame**:
A notification from the pad that carries speed, distance, steps, time, and belt state.
_Avoid_: packet (when you mean a status notification), status dump

**Belt state**:
Whether the walking surface is stopped, starting, running, or paused.
_Avoid_: status (alone), machine state

**Session**:
One saved walk, with duration, distance, calories, steps, and average speed.
_Avoid_: workout (unless quoting the UI), activity

**Daily goal**:
The user's target for today. The web remote uses distance or minutes. Ledger's Mac design uses steps.
_Avoid_: streak, challenge

**Preset**:
A named speed shortcut the user can edit.
_Avoid_: favorite, quick jump (unless quoting the UI)

**Program**:
A timed sequence of speeds the UI runs, such as Warmup, Cruise, Cooldown or Pomodoro Desk Walk.
_Avoid_: routine, workout plan

**Compatibility evidence**:
A recorded test on a real pad. A model is supported only after that evidence exists.
_Avoid_: should work, compatible

**Ledger**:
The approved design system for Open Walkpad. The Mac menu bar app is the design base. The web remote and Android app use the same system.
_Avoid_: theme, skin, brand kit

**Menu bar app**:
The native Mac companion that lives in the menu bar, talks to the walking pad over Bluetooth, and has no Dock icon.
_Avoid_: Mac client, tray app, desktop widget

**Popover**:
The panel that opens under the menu bar item and holds the remote.
_Avoid_: dropdown, HUD, window (when you mean this panel)

**Compact mode**:
The trimmed popover, about 300 by 260 points, that keeps the header, speed, presets, one stats line, and the walk controls. Daily goal and recent walks sit behind More.
_Avoid_: mini mode, collapsed UI

**Status chip**:
The pill that names belt state or connection state in words, with a matching dot.
_Avoid_: badge, indicator (alone)

**Saved pad**:
The walking pad this Mac remembers after pairing, so later launches can reconnect without starting the belt.
_Avoid_: device (alone), paired machine

## Relationships

- A **Walking pad** speaks either **DeerRun 0xFBA0** or **FTMS 0x1826**
- The **Bridge** and **Direct Web Bluetooth mode** are two ways to reach the same **Walking pad**
- A **Heartbeat** keeps a **DeerRun 0xFBA0** connection alive
- A **Telemetry frame** updates **Belt state** and the live stats that become a **Session**
- **Compatibility evidence** is required before a pad model is listed as supported
- **Ledger** is the shared design system for the **Menu bar app**, the web remote, and later Android
- The **Menu bar app** opens a **Popover** in **Compact mode**, with More for the daily goal and recent walks
- A **Saved pad** is the walking pad the **Menu bar app** reconnects to

## Flagged ambiguities

- "PitPat" can mean the vendor app, the device family, or the 0xFBA0 protocol. Prefer **DeerRun 0xFBA0** for the verified protocol and **PitPat** for the vendor app or family.
- "FTMS" in the README is a code path, not a tested product claim. Say **FTMS 0x1826** and mark it untested until a recorded test exists.
