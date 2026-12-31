# Open Walkpad research

Dated Dec 30, 2026. Sources are linked inline. Reddit pages were read through the fetch tool where it worked; some Reddit threads and the justuseapp review pages could not be loaded, so Reddit coverage is partial. App Store reviews come from Apple's public customer-review RSS feeds, read Dec 30, 2026.

Repo claims below were re-checked against the local tree at commit 054f02a and against the GitHub API on Dec 30, 2026.

## 1. Repo assessment: gbird3/open-walkpad

Read via the GitHub API at commit 054f02a ("Initial commit: Open WalkPad BLE bridge and standalone Web Bluetooth remote", Dec 29, 2026 4:55 PM MT). Public, MIT license (Copyright 2026 Greg Bird), default branch main, one commit, no releases, no pull requests, 0 open issues, no GitHub Actions workflows, GitHub Pages not enabled (`has_pages` is false; the Pages API returns 404). `https://gbird3.github.io/open-walkpad/` redirects to `http://gbirdtech.com/open-walkpad/`, which also returns 404.

### Layout

| File | Role |
|---|---|
| protocol.py | DeerRun/PitPat 0xFBA0 packet encoder and telemetry decoder |
| ble_manager.py | bleak connection manager: scan, connect, heartbeat, pending command, session history in sessions.json |
| server.py | FastAPI app: REST control endpoints, /ws state stream, serves static/ |
| scan.py | CLI BLE scanner and GATT inspector |
| static/protocol.js | Browser copy of the 0xFBA0 codec, FTMS 0x1826 parser, DirectBleTransport (Web Bluetooth) |
| static/app.js, index.html, styles.css | UI: controls, presets, programs, daily goal, history, CSV/TCX export, settings |
| pyproject.toml, uv.lock | Python 3.11+, bleak, fastapi, uvicorn; project version 0.1.0 |

No tests, no lint config, no CI, no CHANGELOG, no packaging beyond a dependency list (no console script, no Dockerfile, no launchd/systemd unit).

### How the DeerRun path works

- Service 0xFBA0, write 0xFBA1, notify 0xFBA2. Commands are 23-byte packets starting 0x6A 0x17, speed in thousandths of km/h, command byte 0 stop, 2 pause, 4 start/set speed, with bit 0x08 meaning mph display. XOR checksum over bytes 1..20, terminator 0x43. A 5-byte heartbeat 6A 05 FD F8 43 is written after PitPat notifications, and again from a timer when the pad has been quiet for about 1.8 seconds.
- The decoder accepts frames that start with 0x66 or 0x67, are at least 31 bytes, and end with 0x43. The README describes those frames as 53-byte and 65-byte; the parser does not require those lengths. Fields: current and target speed, distance, steps, calories, duration, unit flag, belt state bits, max speed, serial (0x66 only). Checksum verified.
- The Python manager stores one pending command and writes it right away when the write lock is free. After each notification it writes the pending command if one is waiting, otherwise the heartbeat. On stop it finalizes the session and zeroes the displayed speed. Disconnect does not send Stop first.
- Python and JS encoders match. Packets generated from protocol.py (start at 0, start at 2.4 km/h, stop, pause, km/h display, and the 0.5 km/h and 9.0 km/h clamp cases) are identical to makePitPatPacket in protocol.js. Python files compile and both JS files pass node --check.
- Compatibility: only Greg's DeerRun pad (0xFBA0) is verified. SupeRun and FTMS are untested.

### How the FTMS path works

- Only in the browser (static/protocol.js). After GATT connect it tries 0xFBA0 first, then FTMS 0x1826. On the FTMS path it writes Request Control (0x00) to the Control Point 0x2AD9, then subscribes to Treadmill Data 0x2ACD. Later commands are Start (0x07), Stop (0x08 01), Pause (0x08 02), Set Target Speed (0x02, little-endian 0.01 km/h).
- The Python bridge has no FTMS support. ble_manager.scan only lists devices advertising 0xFBA0 or with PitPat/DeerRun/SupeRun/WalkingPad in the name. scan.py is broader: it also treats FTMS 0x1826 and several other service prefixes as candidates.
- FTMS parsing infers belt state from speed > 0.05, so a paused FTMS belt reads as stopped. Steps stay 0 because FTMS Treadmill Data has no step field and the parser never fills one. Max speed is hard-coded to 6.0 km/h. The Control Point indication (the FTMS response) is never subscribed to, so failed commands are silent.
- FTMS in this repo has no recorded test.

### Bugs and gaps found by reading (none verified on hardware)

1. Web Bluetooth writes can be dropped. DirectBleTransport._writeRaw returns without sending if another write is in flight, and PitPat notifications trigger a heartbeat write. A Start, Stop or speed command that lands during a heartbeat is silently lost. The Python side keeps one pending command and writes it on the next opportunity. Fix: a small write queue, with Stop jumping the queue.
2. Bridge binds 0.0.0.0:8765 with no authentication. Anyone on the same Wi-Fi can start the belt or change speed. Fine on a home network, a risk on shared networks. Consider an optional token or a --host flag.
3. No BLE reconnect. After an unexpected BLE drop both transports just go to "disconnected". The web UI does retry the bridge WebSocket. Competing apps (Boardwalk, WalkingMate, Stride) reconnect on their own.
4. Speed floor and ceiling mismatch. The API accepts speed_kmh from 0.5 to 12.0 and speed_mph from 0.3 to 7.5, but the encoder raises any positive speed below 1.0 km/h to 1.0 and caps speed at 6.0 km/h. The UI minimum of 0.6 mph is about 0.97 km/h, which the encoder also raises to 1.0 km/h.
5. Daily goal only sees the latest 30 sessions (both snapshots return sessions[:30]), and it adds the pad's current distance on top of saved sessions. If the pad does not reset its counters between walks, totals could be double counted. Needs a check on Greg's pad before changing.
6. Workout history is split: bridge sessions live in sessions.json on the host, Direct BT sessions live in browser localStorage. Switching modes shows a different history.
7. Preset labels are written with innerHTML, including the preset editor value attributes. They are local user input, so low risk, but worth escaping.
8. README says the UI "works straight from GitHub Pages", but Pages is not enabled for this repo and the public URLs above return 404. iPhone Safari has no Web Bluetooth, so iPhone users need the bridge; a similar project (Ajit-STASH/walkpad) points iPhone users to the Bluefy browser instead. Neither is documented.
9. Install requires uv. There is no pip path, no pinned Python note beyond >=3.11, and no start-at-login instructions.
10. Compatibility claims are broad: README says "SupeRun / compatible walking pads" and "standard FTMS". Only Greg's DeerRun pad (0xFBA0) is verified. SupeRun and FTMS are untested.

### What others need to install and use it

A hosted static page (Pages) for zero-install Web Bluetooth, a compatibility table with evidence per model, troubleshooting (close the vendor app, one connection at a time, browser support), pip or uvx install, optional autostart, and a changelog.

## 2. What people want and hate

### Vendor apps: what they get wrong

PitPat (joyfit inc, App Store id 1598065258, 3.37 stars from 84 ratings). DeerRun and SupeRun pads pair with PitPat. Of the 100 most recent US reviews, 46 are 1 star, 15 are 2 star, 30 are 5 star. Recurring complaints, June to Dec 2026:
- Forced app and account to use the pad: "You can't use the treadmill until you download and register" (Sep 10, 2026); "I don't want to sign up for an app... I just want to use the Treadmill I already paid for" (Aug 14, 2026).
- Ads, pop-ups, AI features and games bury the remote: "Can I just have a basic remote control please?" (Jun 29, 2026); "Changing the speed of the pad is now clunky due to app redesign, forcing game like features instead of acting like a simple remote control" (Aug 6, 2026); "Can't even find the start treadmill button" (Jun 23, 2026).
- Speed taken over by the app: "they insist on taking over control of the speed" (Aug 2, 2026). A UK review notes PitPat races can make the pad "accelerate or stop automatically" (https://bestexercise.co.uk/is-the-pitpat-walking-pad-any-good/).
- Background limits: the app must stay in the foreground; "you can't do anything else on your phone while running the app" (Oct 7, 2026). A Facebook group post reports the pad dropping Bluetooth when leaving the app (https://www.facebook.com/groups/pitpat/posts/1602894193562049/, seen only as a search snippet).
- Pause resets the workout: "When you pause it, the app resets your workout" (Aug 27, 2026).
- Apple Health sync fails or is partial (Sep 21, Sep 26, Jul 16, Jun 30, 2026). History lost after logout (Sep 2, 2026). Step counts revised downward later (Jun 10, 2026).
- Privacy worries: microphone and group chat complaints (Aug 23, Jun 22, 2026).
- "No way to save speeds" (Oct 9, 2026). Open Walkpad already has editable presets.
Source: https://apps.apple.com/us/app/pitpat/id1598065258 (reviews via https://itunes.apple.com/us/rss/customerreviews/id=1598065258/sortby=mostrecent/json)

KingSmith "WalkingPad" app (id 1437694173, 1.56 stars from 69) and "KS Fit-Easy Workout" (id 6769698398, 2.38 stars from 37); KS Fit on Google Play 2.1 stars from about 2.0K reviews (https://play.google.com/store/apps/details?id=com.kingsmith.xiaojin&hl=en_US):
- Login and verification failures lock people out, sometimes with the pad speed-limited until the app works ("Stuck with a walking pad at 1.75 mph", 2020; many "current network unavailable" login failures in Oct 2026).
- App partly in Chinese.
- Stopping loses session stats; no cumulative daily totals (2020 review). A Reddit developer built an alternative for the same reason: https://www.reddit.com/r/WalkingPads/comments/1l3z7wh/a_better_app_for_kingsmith_ks_walkingpads_sold_on/
- Data collection concerns, including a complaint that login requires accepting broad data sharing (Dec 11, 2026).
- Health Connect sync silently stopped (Google Play review, Oct 16, 2026).
- One pad can only be connected to one phone at a time (Nov 21, 2026).

WalkingPad+ (lolo LLC, third-party KingSmith controller, id 6505090388, 4.11 stars from 319): crashes, Bluetooth drops that end the workout, workouts not saved, pause resets to zero, inconsistent Apple Health sync, and one report that pause and end would not stop the belt (Mar 3, 2026). Also "if I switch to another app... the workout stops which stops the machine" (Jul 24, 2025).

UREVO app (id 1658714520, 3.76 stars from 383): mandatory online account (Nov 6, 2026), AI subscription update burying stats (Aug 27, 2026), same workout synced to Apple Health multiple times (Nov 23, 2026), a misplaced speed preset under the up button that jumped to speed six (Dec 13, 2026), crashes.

SPX Fitness / Sperax (id 6738949007, 1.61 stars from 107): does not connect to Apple Health (Nov 29, Dec 24, Oct 2, 2025), disconnects mid-walk, account verification failures.

Common thread: people want a plain, reliable remote. No account, no ads, no games, no subscription, speed that does what the button says, workouts that survive pauses and disconnects, and data that reaches Apple Health or Health Connect.

### Feature asks seen across sources

| Ask | Evidence |
|---|---|
| No account, no cloud, no ads | PitPat, KS Fit, UREVO reviews above; Stride and Walkpad READMEs pitch exactly this |
| Menu bar control with live stats | WalkingMate (https://walkingmate.zendit.fi/, Show HN https://news.ycombinator.com/item?id=45691541, r/MacOS post https://www.reddit.com/r/MacOS/comments/1qf6drp/i_made_a_menu_bar_app_to_control_my_walkingpad); PitPat Bar (https://github.com/moritzWa/pitpat-menubar); DeskTrek menu bar control center; Boardwalk |
| Global keyboard shortcuts | WalkingMate global hotkeys; Open Walkpad has in-page shortcuts only |
| Steps and workouts to Apple Health / Health Connect | WalkingMate companion app; Zancada posts (https://www.reddit.com/r/treadmills/comments/1wvun3x/i_made_an_android_app_for_walking_pads_kingsmith/, https://www.reddit.com/r/walkingdesks/comments/1xuds1o/the_walking_pad_app_i_posted_here_last_week_is/); Walkpad Apple Shortcuts hand-off; many vendor reviews |
| Watch undercounts steps while typing, so use the pad's own counter | Zancada posts above |
| Auto-save when stopped with the pad's own remote; pause should not split a walk | Zancada; WalkingPad+ and PitPat reviews |
| Auto reconnect | WalkingMate 1.9.10 release notes; Boardwalk; Stride |
| Home Assistant / MQTT | https://www.reddit.com/r/homeassistant/comments/1q2gvj9/esp_based_mqtt_bridge_for_superun_walkingpad/ ; hass-pitpat integrations; WalkingMate MQTT |
| Walk reminders | WalkingMate issue #5 "Reminder to walk" (https://github.com/raine/WalkingMate/issues/5) |
| Floating window / always visible stats | WalkingMate issue #4 |
| Zwift | davenusbaum/walkingpad bridges a DeerRun/PitPat pad to Zwift as a footpod |
| Automation (Shortcuts, Stream Deck) | Boardwalk boardwalk:// URL scheme |
| Diagnostics to add unsupported pads | Zancada "Share device details"; Walkpad "Copy log" |

Desk-break timers: I found no direct user request beyond the walk reminder above. Open Walkpad's Pomodoro program covers part of it. Treat as unverified demand.

### Safety lessons from other projects

- WalkingMate issue #10: on a Vitalwalk Apollo 11 Max, minus increased speed by 1 mph and plus jumped to 5 mph, and the user "almost fell off" (https://github.com/raine/WalkingMate/issues/10). Speed controls must be checked per protocol before claiming support.
- Walkpad and Stride give Stop priority and re-send it until the pad reports stopped; Disconnect sends Stop first.
- Sources disagree on whether PitPat pads stop on their own when the controller goes away. cesalazar/hass-pitpat says the belt keeps going if Bluetooth drops; Walkpad says these pads are reported to stop by themselves, not yet tested on the DeerRun Q2. Unknown for Greg's pad.

### Similar projects

| Project | What it is | Notes |
|---|---|---|
| https://github.com/ph4r05/ph4-walkingpad | Python KingSmith controller, 112 stars | Issues show connection flakiness, discovery failures, Windows breakage; #25 asks for FTMS support for newer models |
| https://github.com/cagnulein/qdomyos-zwift | QZ, Zwift bridge, 959 stars | Many KingSmith issues; DeerRun/PitPat issues #2621, #3589, #4058, #4360 show PitPat variants and firmware differences; #5482 asks for real step counts on an FTMS pad |
| https://github.com/moritzWa/pitpat-menubar | Signed macOS menu bar app for PitPat 0xFBA0 | Tested on PitPat-T01 firmware 37; connects only briefly per command; has protocol tests |
| https://github.com/tehrenstrom/DeskTrek | macOS walking game with menu bar control | Claims DeerRun Urban Pro Plus (PitPat-T01) confirmed; KingSmith, FTMS, FitShow families |
| https://github.com/Palmetto-Interactive-LLC/boardwalk | Free macOS FTMS controller | Tested on YIJIAN ESLinker; URL scheme automation |
| https://github.com/Rick-Pro/stride-android | Android remote for PitPat pads | Tested on HY-BA06B1 (Pixel 8 Pro); mentions three PitPat GATT layouts (FBA0, wrapped FF01/FF02, FFF1/FFF2); sideloaded APK, CI |
| https://github.com/Ajit-STASH/walkpad | Web Bluetooth remote for PitPat family | Bluefy for iPhone, Apple Health via Shortcuts, protocol tests |
| https://github.com/KeiranY/PitPat-WebBT | Web Bluetooth PitPat dashboard | Live demo on GitHub Pages |
| https://github.com/azmke/pitpat-treadmill-control | Python Dash PitPat controller | Docker |
| https://github.com/dernassesmart/hass-pitpat , https://github.com/cesalazar/hass-pitpat | Home Assistant PitPat integrations | Speed range 0.5 to 6.0 km/h; T01 reports 0 steps per cesalazar |
| https://github.com/davenusbaum/walkingpad | DeerRun/PitPat to Zwift footpod bridge | Tested with a DeerRun PitPat-T01 |
| https://github.com/charnam/pitpat | Remote-only activation of handleless PitPat pads | Shows some pads require the app to activate |
| https://github.com/lukstei/zone2pad | Browser heart-rate zone 2 control for a UREVO pad | Show HN Dec 18, 2026 |

### Brands and protocols

- KingSmith / WalkingPad dominates open-source discussion (ph4, QZ, WalkingMate, several HA integrations). Protocols: KingSmith proprietary (WiLink) and FTMS on some models.
- DeerRun / SupeRun / PitPat (0xFBA0) has a smaller but active set of projects, several from 2026.
- FTMS (0x1826) appears on some budget pads and some KingSmith models. FitShow is a separate protocol used by UREVO, Sperax and others according to DeskTrek and Zancada.

### Compatibility evidence (do not mark anything supported without a test)

- Open Walkpad: Greg verified Mac Start, Pause, Stop, speed, and presets on Dec 30, 2026 on his DeerRun pad (0xFBA0), which advertised as Mindtree-HID. See [docs/COMPATIBILITY.md](docs/COMPATIBILITY.md). SupeRun is untested. FTMS is untested. Other DeerRun models are untested.
- PitPat-T01: confirmed by DeskTrek (DeerRun Urban Pro Plus), PitPat Bar, cesalazar/hass-pitpat, davenusbaum/walkingpad. Those results belong to those projects, not to Open Walkpad.
- PitPat HY-BA06B1: tested by Stride on Android. Not tested with Open Walkpad.
- DeerRun Q2, Z10, Z20, SupeRun BA09: listed by Stride as "should work, not all tested". Unverified for Open Walkpad.
- Other PitPat GATT layouts (FF01/FF02, FFF1/FFF2): reported by Stride only. Unverified.
- FTMS in Open Walkpad: no recorded test.
