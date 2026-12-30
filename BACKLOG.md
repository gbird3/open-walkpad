# Open Walkpad backlog

Ordered index of Phase 0 work. Spec: [#2](https://github.com/gbird3/open-walkpad/issues/2). Each ticket is sized for one PR, small, reversible, and must keep Greg's DeerRun 0xFBA0 path working. AFK means an agent can do it without the pad. HITL means Greg must act: physical pad testing, money, accounts, signing keys, public posting, or license changes.

Only Greg's DeerRun pad (0xFBA0) is verified. SupeRun and FTMS 0x1826 are untested.

Native GitHub blocked-by edges could not be written from this environment. Each blocked ticket carries a `Blocked by:` line instead.

## Phase 0, in order

1. [#3 Pin DeerRun 0xFBA0 protocol bytes with Python tests](https://github.com/gbird3/open-walkpad/issues/3). AFK. Unblocked.
2. [#9 Add JavaScript protocol tests and shared fixtures](https://github.com/gbird3/open-walkpad/issues/9). AFK. Blocked by #3.
3. [#12 Run protocol tests and lint in CI](https://github.com/gbird3/open-walkpad/issues/12). AFK. Blocked by #3 and #9.
4. [#13 Queue Direct Web Bluetooth writes and give Stop priority](https://github.com/gbird3/open-walkpad/issues/13). AFK. Blocked by #9.
5. [#4 Add changelog, contributing notes, and a conservative compatibility table](https://github.com/gbird3/open-walkpad/issues/4). AFK. Unblocked.
6. [#15 Add a tested Stop retry helper without changing pad defaults](https://github.com/gbird3/open-walkpad/issues/15). AFK. Blocked by #13.
7. [#14 Retry Bridge reconnect after an unexpected Bluetooth drop](https://github.com/gbird3/open-walkpad/issues/14). AFK. Blocked by #12.
8. [#5 Add a Bridge bind option and document LAN exposure](https://github.com/gbird3/open-walkpad/issues/5). AFK. Unblocked.
9. [#7 Count every session from today in the Daily goal](https://github.com/gbird3/open-walkpad/issues/7). AFK. Unblocked. Double counting with live pad counters stays on #10.
10. [#6 Escape preset labels in the web UI](https://github.com/gbird3/open-walkpad/issues/6). AFK. Unblocked.
11. [#8 Document pip and uvx install paths](https://github.com/gbird3/open-walkpad/issues/8). AFK. Unblocked.
12. [#10 HITL: record DeerRun pad checks for counters, Bluetooth drop, and Stop defaults](https://github.com/gbird3/open-walkpad/issues/10). HITL. Unblocked.
13. [#11 HITL: enable GitHub Pages and verify the hosted static UI](https://github.com/gbird3/open-walkpad/issues/11). HITL. Unblocked.

## Later, not in Phase 0

These stay on the roadmap and are not ticketed yet:

- PWA manifest and icons
- Diagnostics export
- FTMS 0x1826 paused state and speed limits in the browser
- Bridge API docs for the menu bar app
- FTMS 0x1826 support in the Bridge
- macOS menu bar prototype
- Android PWA check, then a native app skeleton

## Needs Greg's pad (physical test)

Tracked by #10:

- Confirm Daily goal double counting behavior and whether counters reset between walks.
- Confirm whether the belt keeps running or stops when Bluetooth drops.
- Any change to Stop, Disconnect, or speed handling defaults.
- FTMS testing needs an FTMS pad. SupeRun needs a recorded test on a SupeRun pad.

## Needs Greg's authority

- Enabling GitHub Pages: #11
- Apple Developer account for signing and notarizing the menu bar app; Mac App Store
- Google Play developer account and store listing; release signing keys
- Posting or announcing on Reddit, HN, X, or contacting other projects
- License changes
