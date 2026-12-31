# Open Walkpad backlog

Ordered index. Phase 0 spec: [#2](https://github.com/gbird3/open-walkpad/issues/2). Mac menu bar spec: [#18](https://github.com/gbird3/open-walkpad/issues/18). Each ticket is sized for one PR, small, reversible, and must keep Greg's DeerRun 0xFBA0 path working. AFK means an agent can do it without the pad. HITL means Greg must act: physical pad testing, money, accounts, signing keys, public posting, or license changes.

Greg verified Mac controls on Dec 30, 2026 on his DeerRun pad, which advertised as Mindtree-HID. SupeRun and FTMS 0x1826 are untested.

Native GitHub blocked-by edges could not be written from this environment. Each blocked ticket carries a `Blocked by:` line instead.

Mac work is first. Phase 0 protocol fixtures stay just ahead of the Mac tickets that depend on them. CI stays deferred until there is more to the project.

## Mac menu bar app, in order

Design: [docs/design/DESIGN.md](docs/design/DESIGN.md). Spec: [#18](https://github.com/gbird3/open-walkpad/issues/18).

Phase 0 fixtures the Mac protocol port depends on:

1. [#3 Pin DeerRun 0xFBA0 protocol bytes with Python tests](https://github.com/gbird3/open-walkpad/issues/3). AFK. Unblocked.
2. [#9 Add JavaScript protocol tests and shared fixtures](https://github.com/gbird3/open-walkpad/issues/9). AFK. Blocked by #3.

Mac tickets:

1. [#19 Port DeerRun 0xFBA0 protocol to Swift and unit test it](https://github.com/gbird3/open-walkpad/issues/19). AFK. Bytes pinned to the current Python and JavaScript encoder. Shared Phase 0 fixture files can still land in #3 and #9.
2. [#21 Add the Mac menu bar shell and Ledger popover chrome](https://github.com/gbird3/open-walkpad/issues/21). AFK. Blocked by #19.
3. [#22 Pair, connect, and show live DeerRun telemetry in the Mac popover](https://github.com/gbird3/open-walkpad/issues/22). AFK. Blocked by #19 and #21. Hardware proof waits for #26.
4. [#23 Add Mac Start, Pause, Resume, Stop, speed, and presets](https://github.com/gbird3/open-walkpad/issues/23). AFK. Blocked by #22. Hardware confirmation stays on #26.
5. [#25 Save Mac sessions and show reconnect banners without starting the belt](https://github.com/gbird3/open-walkpad/issues/25). AFK. Blocked by #22.
6. [#24 Add Mac compact mode, shortcuts, Settings, and first-pair flow](https://github.com/gbird3/open-walkpad/issues/24). AFK. Implemented on this branch.
7. [#20 Restyle the existing web UI to Ledger tokens](https://github.com/gbird3/open-walkpad/issues/20). AFK. Unblocked.
8. [#26 HITL: test the Mac menu bar app on Greg's DeerRun pad](https://github.com/gbird3/open-walkpad/issues/26). HITL. Blocked by #23, #24, and #25.
9. [#27 HITL: Apple Developer signing and notarization for the Mac app](https://github.com/gbird3/open-walkpad/issues/27). HITL. Blocked by #26.

## Phase 0 AFK, in order

1. [#3 Pin DeerRun 0xFBA0 protocol bytes with Python tests](https://github.com/gbird3/open-walkpad/issues/3). AFK. Unblocked.
2. [#9 Add JavaScript protocol tests and shared fixtures](https://github.com/gbird3/open-walkpad/issues/9). AFK. Blocked by #3.
3. [#13 Queue Direct Web Bluetooth writes and give Stop priority](https://github.com/gbird3/open-walkpad/issues/13). AFK. Blocked by #9.
4. [#4 Add changelog, contributing notes, and a conservative compatibility table](https://github.com/gbird3/open-walkpad/issues/4). AFK. Unblocked.
5. [#15 Add a tested Stop retry helper without changing pad defaults](https://github.com/gbird3/open-walkpad/issues/15). AFK. Blocked by #13.
6. [#14 Retry Bridge reconnect after an unexpected Bluetooth drop](https://github.com/gbird3/open-walkpad/issues/14). AFK. Blocked by #12.
7. [#5 Add a Bridge bind option and document LAN exposure](https://github.com/gbird3/open-walkpad/issues/5). AFK. Unblocked.
8. [#7 Count every session from today in the Daily goal](https://github.com/gbird3/open-walkpad/issues/7). AFK. Unblocked. Double counting with live pad counters stays on #10.
9. [#6 Escape preset labels in the web UI](https://github.com/gbird3/open-walkpad/issues/6). AFK. Unblocked.
10. [#8 Document pip and uvx install paths](https://github.com/gbird3/open-walkpad/issues/8). AFK. Unblocked.

## Deferred

1. [#12 Run protocol tests and lint in CI](https://github.com/gbird3/open-walkpad/issues/12). AFK. Deferred until there is more to the project. Do not add CI workflows yet.

## Phase 0 HITL

1. [#10 HITL: record DeerRun pad checks for counters, Bluetooth drop, and Stop defaults](https://github.com/gbird3/open-walkpad/issues/10). HITL. Unblocked.
2. [#11 HITL: enable GitHub Pages and verify the hosted static UI](https://github.com/gbird3/open-walkpad/issues/11). HITL. Unblocked.

## Later, not ticketed yet

- PWA manifest and icons
- Diagnostics export
- FTMS 0x1826 paused state and speed limits in the browser
- Bridge API docs
- FTMS 0x1826 support in the Bridge
- Android PWA check, then a native app skeleton

## Needs Greg's pad (physical test)

Tracked by #10 and #26:

- Confirm Daily goal double counting behavior and whether counters reset between walks.
- Confirm whether the belt keeps running or stops when Bluetooth drops.
- Any change to Stop, Disconnect, or speed handling defaults.
- Mac menu bar app on Greg's DeerRun pad.
- FTMS testing needs an FTMS pad. SupeRun needs a recorded test on a SupeRun pad.

## Needs Greg's authority

- Enabling GitHub Pages: #11
- Apple Developer account for signing and notarizing the menu bar app: #27
- Google Play developer account and store listing; release signing keys
- Posting or announcing on Reddit, HN, X, or contacting other projects
- License changes
