# Open Walkpad design

Ledger, with the Mac menu bar app as the design base. The web remote and Android app use the same system. Follows the system light or dark appearance.

- Design page: [Open Walkpad design system and mockups](https://cursor.com/canvas/store-c6cdb4f9-cfd6-4f5d-9fc4-a662fa60e493/1b3eb922-2ba4-4e35-8220-99edd194119e)
- Tokens: [tokens.json](tokens.json), W3C design tokens format.
- Menu bar icons: [icons/](icons/), side-profile set chosen for the Mac app.

All numbers, device names, presets and speeds in the examples are example data. Device names are not compatibility claims. List a pad model as supported only with recorded evidence. Dimensions are macOS points unless noted otherwise.

## Principles

1. The remote is the whole screen. No account, ads, games or feed; those are the main complaints about PitPat, KS Fit and UREVO.
2. Stop is one tap and never behind a confirmation. On the Mac it appears as soon as the belt may be moving. Red is reserved for Stop and errors.
3. Speed is big, and every change is shown: the target while the belt ramps, the pad's own minimum and maximum, and steps of 0.1.
4. A walk survives pauses and drops. Pause never resets or splits a session, and a lost connection says plainly that the belt may still be moving.
5. Controls follow the user. The menu bar, global shortcuts, Android notification and home-screen widget carry the same controls, so the app never has to stay in front.
6. Data stays on the user's device and goes where the user wants it, such as Apple Health or Health Connect, using the pad's own step count.

## Tokens

In `tokens.json`, colors are under `color.light` and `color.dark` with matching names. Dimensions use `{ "value": n, "unit": "px" }` and durations use `{ "value": n, "unit": "ms" }`. Colors are hex strings.

### Color

| Token | Light | Dark | Role |
|---|---|---|---|
| `color.bg` | `#EFEBE2` | `#171614` | Window background and opaque fallback |
| `color.surface` | `#F7F5EF` | `#262420` | Solid popover, cards and content |
| `color.raised` | `#E7E2D7` | `#35322C` | Tracks and secondary fills |
| `color.ink` | `#211F1B` | `#F5F2EA` | Primary text |
| `color.muted` | `#575249` | `#B7B1A4` | Secondary text and labels |
| `color.line` | `#CDC6B8` | `#464239` | Decorative separators |
| `color.control-border` | `#867F72` | `#8D8678` | Boundaries of controls, such as an off switch |
| `color.running` | `#176B45` | `#63CF9A` | Belt running and daily goal |
| `color.running-soft` | `#D9E9DF` | `#1D3C2D` | Running chip background |
| `color.paused` | `#8A5100` | `#EBB75C` | Belt paused |
| `color.paused-soft` | `#F2E3C4` | `#42341B` | Paused chip background |
| `color.stopped` | `#575249` | `#B7B1A4` | Connected and idle |
| `color.stopped-soft` | `#E7E2D7` | `#35322C` | Idle chip background |
| `color.disconnected` | `#465366` | `#AAB6C8` | Connecting, reconnecting and disconnected |
| `color.disconnected-soft` | `#E0E3E6` | `#2A313B` | Connection warning background |
| `color.danger` | `#C22E1C` | `#C22E1C` | Red reserved for Stop and urgent errors |
| `color.on-danger` | `#FFFFFF` | `#FFFFFF` | Not used by the translucent Stop button; only for a solid danger surface |
| `color.danger-soft` | `#F5DDD6` | `#48241E` | Error background |
| `color.primary` | `#211F1B` | `#F5F2EA` | Start and other primary actions |
| `color.on-primary` | `#F7F5EF` | `#171614` | Label on primary actions |
| `color.focus` | `#1D5CB8` | `#8DB9FF` | Keyboard focus ring |
| `color.material` | `#F7F5EFE0` | `#262420E0` | Translucent Mac popover (88% opacity) |

### Stop and matching control tokens

Eight-digit hex colors end in the alpha value. Stop fill is 11% red in light mode and 15% in dark mode. The `stop` group in `tokens.json` also records these opacities, the 1 px border, and the 3 px focus ring with a 2 px offset.

| Token | Light | Dark | Role |
|---|---|---|---|
| `color.stop-fill` | `#C22E1C1C` | `#FF5A4526` | Stop resting fill |
| `color.stop-fill-hover` | `#C22E1C2B` | `#FF5A4538` | Stop hover fill |
| `color.stop-fill-pressed` | `#C22E1C3D` | `#FF5A454A` | Stop pressed fill |
| `color.stop-fill-disabled` | `#C22E1C0D` | `#FF5A450F` | Stop fill while disconnected |
| `color.stop-border` | `#B52A19BF` | `#FF8C7ABF` | Stop 1 px hairline border |
| `color.stop-border-pressed` | `#921F12` | `#FFB0A3` | Stop border while pressed |
| `color.stop-highlight` | `#FFFFFFB3` | `#FFFFFF24` | Stop and matching control inner top highlight |
| `color.stop-label` | `#86190E` | `#FFC4B9` | Stop label and icon |
| `color.stop-hint` | `#86190E` | `#F5B3A7` | Stop shortcut hint |
| `color.stop-disabled-label` | `#574B45` | `#B7B1A4` | Stop label while disconnected |
| `color.stop-solid-fallback` | `#F1DFD8` | `#462C26` | Stop fill when Reduce Transparency is on |
| `color.control-glass-fill` | `#FFFFFF8C` | `#FFFFFF14` | Matching neutral glass for Pause and Connect on Mac |
| `color.control-glass-hover` | `#FFFFFFCC` | `#FFFFFF24` | Neutral glass control hover |
| `color.control-glass-pressed` | `#211F1B1A` | `#FFFFFF30` | Neutral glass control pressed |
| `color.control-glass-border` | `#211F1B40` | `#FFFFFF38` | Neutral glass control hairline border |
| `color.start-glass-fill` | `#4DC57785` | `#2FA05E57` | Green glass fill for Start and Resume on Mac |
| `color.start-glass-fill-hover` | `#4DC577A3` | `#2FA05E70` | Green glass hover fill for Start and Resume |
| `color.start-glass-fill-pressed` | `#30B163B8` | `#24854F85` | Green glass pressed fill for Start and Resume |
| `color.start-glass-border` | `#18774266` | `#84E5A57A` | Green glass hairline border for Start and Resume |
| `color.start-glass-label` | `#0B4A29` | `#E0FFEA` | Start and Resume label and icon on green glass |
| `color.start-glass-solid-fallback` | `#D5EEDB` | `#204B31` | Start and Resume fill when Reduce Transparency is on |

Measured contrast of the Stop label:

| State | Light surface | Light lowest | Dark surface | Dark lowest |
|---|---|---|---|---|
| Default | 7.55:1 | 6.96:1 | 8.39:1 | 7.88:1 |
| Hover | 6.89:1 | 6.36:1 | 7.51:1 | 7.08:1 |
| Pressed | 6.14:1 | 5.70:1 | 6.68:1 | 6.33:1 |
| Focus | 7.55:1 | 6.96:1 | 8.39:1 | 7.88:1 |
| Pending | 6.89:1 | 6.36:1 | 7.51:1 | 7.08:1 |
| Disabled | 7.15:1 | 6.56:1 | 6.76:1 | 6.35:1 |

The lowest values include the solid background and the translucent popover over each color of the wallpaper in the mockups. 
Over even a pure black or pure white wallpaper, the enabled Stop label stays at or above 4.86:1.

### Type

| Token | Size | Weight | Line height | Use |
|---|---|---|---|---|
| `type.speed-hero` | 56 | 500 | 58 | Main Mac speed |
| `type.speed-compact` | 36 | 500 | 38 | Compact Mac speed |
| `type.title` | 17 | 650 | 22 | Overlay and panel titles |
| `type.stat` | 17 | 550 | 22 | Live stats |
| `type.body` | 13 | 400 | 17 | Body and settings |
| `type.caption` | 12 | 400 | 16 | Secondary copy |
| `type.label` | 11 | 550 | 14 | Labels and footer |

`font.sans` is the system font: SF Pro on macOS, the system sans-serif on the web, Roboto on Android. Use tabular figures for all live values. Labels are sentence case. `font.mono` is the system monospace font.

### Spacing, radius, size and material

| Group | Values |
|---|---|
| `space.0` to `space.9` | 0, 2, 4, 6, 8, 10, 12, 16, 20, 24 |
| Radius | `control` 8, `group` 12, `stop` 12, `touch` 16, `window` 16, `popover` 22, `pill` 999 |
| Mac sizes | `menu-bar` 28 high, `popover-width` 316, `compact-width` 292, `mac-control` 30, `mac-stepper` 38, `mac-stop` 52 |
| Touch sizes | `web-touch` 44, `android-touch` 48, `touch-stop` 64 |
| Material | `material.blur` 30, `material.saturation` 1.6 |

### Motion

| Token | Duration | Use |
|---|---|---|
| `motion.press` | 80 ms | Press feedback, scale to 0.97 |
| `motion.hover` | 120 ms | Hover |
| `motion.state` | 160 ms | State and speed bar changes |
| `motion.popover` | 180 ms | Popover fades in and moves down 4 px |
| `motion.goal` | 300 ms | Daily goal ring |
| `motion.connecting` | 1400 ms loop | Connecting indicator pulse |
| `motion.reduced` | 0 ms | All motion when Reduce Motion is on |

Easing is `motion.easing`, cubic-bezier(0.2, 0, 0, 1).

## Components

### Start, Pause and Stop

- Mac controls follow belt state (split button). Disconnected: one **Connect** button. Stopped or idle: one full-width **Start** on green glass. Running: **Pause** on neutral glass and **Stop**, equal width. Paused: **Resume** on green glass and **Stop**. Each has an icon and a word.
- Stop is a separate red button. It sends Stop immediately, takes priority over other commands, and never asks for confirmation. Stop ends and saves the walk. Pause keeps the same walk open. Stop stays visible whenever the belt may be moving: running, paused, starting, unknown state, or speed above zero. If state is uncertain, show Stop.
- Stop uses translucent tinted glass on every platform: `stop-fill` over the surface behind it, a 1 px `stop-border`, a subtle inner top highlight (`stop-highlight`), and a red `stop-label` for both the text and the square icon. With Reduce Transparency, use `stop-solid-fallback`.
- Pause and Connect use matching neutral glass: `control-glass-fill`, `control-glass-border`, the same inner highlight, and an ink label and icon. On the Mac, Start and Resume use green glass: `start-glass-fill`, `start-glass-border`, and `start-glass-label`. Red stays reserved for Stop. On web and Android, Start and Resume remain solid primary buttons.
- The Mac shortcut hint sits at the right edge of Stop, 10.5 points in regular weight, separate from the centered label. Compact mode omits the hint.
- Web and Android: Stop is full width and sits below Start or Pause.
- Other variants considered: outline glass, which is easier to overlook, and tinted glass with a solid red icon chip, which is busier. Tinted glass is the selected design.
- Mac: a single Connect or Start capsule fills the row. When Stop appears, the row splits into two equal capsules. The split uses a short spring of about 280 ms. Reduce Motion changes the controls in place.
- Connecting or reconnecting never starts the belt. Start runs only after an explicit press. A disconnect never reports the belt as stopped.

| State | Appearance and behavior |
|---|---|
| Default | Resting colors above |
| Hover | Deeper tint: Stop uses `stop-fill-hover` (17% light, 22% dark); neutral glass uses `control-glass-hover` |
| Pressed | Deepest tint: Stop uses `stop-fill-pressed` (24% light, 29% dark) and `stop-border-pressed`; neutral glass uses `control-glass-pressed`. Slight scale down, 80 ms |
| Focus | 3 px `focus` ring, offset from the button |
| Disabled | Not actionable, used when there is no connection. Stop stays in place with a faint `stop-fill-disabled`, a neutral border and `stop-disabled-label`. Other controls use reduced opacity |
| Pending | Stop uses the hover fill. Spinner replaces the icon. Start shows "Sending"; Stop shows "Stopping" until the pad reports that the belt stopped |

If the pad does not confirm Stop, show the "Stop not confirmed" error and let the user send Stop again.

### Speed stepper and presets

- Minus on the left, current target and unit in the center, plus on the right. On the Mac, the large speed display itself sits between minus and plus.
- Each press changes speed by 0.1 units (default). Clamp to the pad's reported range and the user's configured maximum.
- Minus is disabled at the minimum and plus at the maximum. Values never wrap or jump. All speed controls are disabled while disconnected.
- While the belt ramps, keep showing the reported speed and add "Going to 2.8 mph" under the value.
- Presets are four equal buttons. Choosing a preset sets the target speed; on the Mac it does not start a stopped belt by itself. The active preset is filled or raised; others are neutral. Presets are editable and must stay within the speed limits.

### Live stat tiles

- A small muted label above a tabular value and its unit: speed, time, distance, steps, and optionally calories.
- Use the pad's own counters. During a pause, keep the accumulated values.
- Web tiles are separate cards. The Mac combines time, distance and steps into one grouped strip with thin dividers.

### Connection status chip

- A pill with a dot and a word. Text is always `ink` on the matching soft background.

| State | Dot | Text |
|---|---|---|
| Running | Filled `running` | Running |
| Paused | Filled `paused` | Paused |
| Idle or stopped | Filled `stopped` | Idle (Mac), Stopped (web and Android) |
| Connecting | `disconnected` | Connecting |
| Reconnecting | `disconnected` | Reconnecting |
| Disconnected | Hollow `disconnected` | Disconnected |

### Daily goal ring

- A `running` circular progress ring starting at 12 o'clock, with round caps, over a `raised` track. Progress stops visually at 100%.
- Large rings show the percentage in the center. Small rings (Mac, 38 points) omit the center text.
- Place today's steps and the goal beside it, for example "5,840 / 8,000 steps". The default goal shown is 8,000 steps and is editable.

### Session list row

- A circular walking icon, then the start day and time, then duration and distance with an optional note. Total steps align to the right.
- Notes include "in progress", "1 pause" and "stopped from pad remote".
- Rows are separated by a thin line. A paused walk remains one row. A walk stopped with the pad's own remote is saved automatically.

### Toasts and errors

- Surface panel with an icon, a bold title, a short explanation and an optional action. A 4 px left border indicates success (`running`), warning (`paused`) or error (`danger`).
- Say what happened and what to do. Never cover Stop.
- Success: "Walk saved. 51 min, 4,280 steps. Pause did not split it."
- Warning: "Speed not confirmed. The pad did not confirm 2.8 mph. Showing 2.5 mph." Action: Retry.
- Error: "Stop not confirmed. No reply from the pad. Press Stop again, or use the pad's remote." Action: Stop again.

## Mac menu bar app

The app lives only in the menu bar and has no Dock icon. Clicking the menu bar item opens the popover directly below it. Settings open in a separate window with Command Comma.

### Menu bar icon

Use the side-profile walking pad as an 18 point monochrome template image. macOS tints it for light and dark menu bars. Source files: [icons/side-profile.svg](icons/side-profile.svg), [icons/side-profile-paused.svg](icons/side-profile-paused.svg), and [icons/side-profile-disconnected.svg](icons/side-profile-disconnected.svg). The paused file is 26 by 18 because it includes the pause bars. The item is 22 points high; trailing text is 13 point medium with tabular figures, 4 points after the icon.

| State | Appearance |
|---|---|
| Idle | Side-profile icon only |
| Connecting or reconnecting | Side-profile icon, gently pulsing. With Reduce Motion, the icon stays at reduced opacity |
| Running | Side-profile icon followed by the chosen readout: speed, time, distance, steps, a rotating stat, or the icon only |
| Paused | Side-profile icon with pause bars, plus the last chosen stat |
| Disconnected | Side-profile icon crossed by a diagonal slash, including when no pad is saved |

When the popover is open, the item has the standard highlighted background. VoiceOver reads "Open Walkpad" followed by the state.

![Menu bar icon states](img/mac-menu-bar-icons.png)

### Expanded popover

Width 316, padding 12, vertical gap 10 between sections, corner radius 22. Use Liquid Glass on macOS 26 and later, with a translucent material fallback on earlier versions: 30 point blur and 160% saturation, a hairline highlight border and a soft shadow. Reduce Transparency uses solid `surface`. Inner grouped areas use 12 point corners and a faint white fill (55% white in light, 5.5% white in dark).

From top to bottom:

1. **Header.** A 28 by 28 rounded square in `primary` containing the belt icon, then the saved pad name (13, semibold) over the connection detail (11, muted): "Connected · Bluetooth" or "Bluetooth unavailable". On the right, the status chip and a 26 point plain button that switches between expanded and compact views.
2. **Connection banner.** Only when not connected; see below.
3. **Speed.** 38 point circular minus and plus buttons at either end. Centered between them, the reported speed at 56 points with "mph" beside it. Below, an 11 point muted line:
   - Running: "Target 1.8 mph · limit 3.0"
   - Paused: "Walk saved · resumes at 1.8 mph"
   - Idle: "Starts at 1.2 mph"
   - Not connected: "Last reported speed", with the speed in muted text
4. **Speed bar.** A 4 point rounded track filled in `running`, proportional to the current speed divided by the user's maximum. Empty when idle, paused or disconnected.
5. **Presets.** Four equal segments in a recessed 11 point rounded container with 3 points of padding and 4 point gaps. Each segment is at least 40 high and shows the speed (13, semibold) over its name (10.5, muted). Example: 1.2 Typing, 1.8 Walking, 2.2 Calls, 2.6 Brisk. The selected segment has a raised background and a slight shadow.
6. **Live stats.** Three equal centered columns: Time, Distance, Steps. Example: 28:14, 0.82 mi, 1,764 steps.
7. **Daily goal.** A 38 point ring, then "Today" and "5,840 / 8,000 steps" on one line, and "73% of daily goal · desk break in 18 min" below.
8. **Controls.** One row of 52 point capsules. Disconnected: Connect. Stopped: full-width green Start. Running: equal Pause and Stop. Paused: equal Resume and Stop. Stop uses translucent red glass, a red square icon, red label and the smaller trailing hint "⌃⌥S".
9. **Footer.** A separator, then muted 11 point items: "Shortcuts ⌃⌥/" on the left and "Settings ⌘," on the right.

Starting a new walk uses the configured starting speed. Connecting or reconnecting never starts the belt.

![Expanded popover, light](img/mac-popover-light.png)

![Expanded popover, dark](img/mac-popover-dark.png)

### Compact mode

Width 292. Keep the header, the speed stepper with a 36 point speed and 32 point circular buttons, and the same state-based control row with 52 point capsules. Replace the presets, stats and goal with one centered muted line: "28:14 · 0.82 mi · 1,764 steps". Hide the speed bar and footer. Stop omits its shortcut hint.

![Compact popover](img/mac-compact.png)

### Keyboard shortcuts

Control Option / opens a centered overlay, up to 480 wide, over a dimmed background. Title "Keyboard shortcuts", subtitle "Work in any app while Open Walkpad is running". Shortcuts appear in two columns with key caps. The Stop row uses `stop-label`. Escape closes the overlay and does not affect the belt.

These are proposed default global shortcuts; all can be changed.

| Action | Default |
|---|---|
| Stop and save walk | Control Option S |
| Start, pause or resume | Control Option Space |
| Faster by 0.1 mph | Control Option Up |
| Slower by 0.1 mph | Control Option Down |
| Preset 1 | Control Option 1 |
| Preset 2 | Control Option 2 |
| Preset 3 | Control Option 3 |
| Preset 4 | Control Option 4 |
| Open or close popover | Control Option O |
| Show shortcuts | Control Option / |
| Open Settings | Command Comma |

![Keyboard shortcut overlay](img/mac-shortcut-overlay.png)

### Settings window

A separate window, about 640 wide, with standard macOS window buttons. A translucent sidebar on the left holds General, Menu bar, Speed, Shortcuts, and Advanced. The content panel on the right has an 11 point inset and 14 points of padding. Settings are grouped lists: each row has a title and optional description on the left and a native switch, field or popup menu on the right. Rows are at least 40 high.

**General**

- Walking pad
  - Saved pad: name, "Saved on this Mac" and connection detail, with a status chip.
  - Auto-reconnect: switch, on by default. Description: "Reconnect without starting the belt."
  - Pair another pad: button labeled "Pair…" that opens pairing.
- Preferences
  - Launch at login: switch.
  - Apple Health sync: switch, off until the user enables it. Description: "Hands completed walks to Apple Health through Shortcuts." macOS apps cannot write directly to HealthKit. Walks remain saved on the Mac either way.
  - Units: Imperial or Metric. First launch follows the Mac locale.
  - Height: feet and inches, or centimeters. Derived stride stays editable.
  - Daily goal: step count, for example 8,000 steps.
  - Desk-break reminder: popup, for example "Every 60 min".

**Menu bar**

- Menu bar text: Speed, Time, Distance, Steps, Rotate, or Icon only. Idle stays icon only. Pause keeps the last stat.
- Rotate every: 2 to 10 seconds, default 4. Checkboxes choose Speed, Time, Distance, and Steps.

**Speed**

- Speed limits
  - Starting speed: the speed of every new walk, for example 1.2 mph or 1.9 km/h.
  - Maximum speed: must be at or below the pad's reported maximum, for example 3.0 mph.
  - Speed increment: for example 0.1 mph.
- Presets: one row per preset with its name, its shortcut (⌃⌥1 to ⌃⌥4) and an editable speed.

**Shortcuts**

- Enable global shortcuts: switch that temporarily disables all of them without quitting.
- Controls: each action with its key combination. Show the main controls first.
- Footer: conflict status, such as "No conflicts found. A shortcut already used by macOS cannot be saved." Button: "Restore defaults".

![Settings, General](img/mac-settings-general.png)

![Settings, Speed](img/mac-settings-speed-dark.png)

![Settings, Shortcuts](img/mac-settings-shortcuts.png)

### First-pair flow

Three steps in a 300 point translucent panel. The top row has three progress dots and "1 of 3". Each step has a 48 point icon tile, a 20 point title, muted explanation, step content, and a full-width primary button at the bottom.

1. **Your walking pad, in the menu bar.** "Free, with no account. Open Walkpad connects directly over Bluetooth and keeps your walks on this Mac." A note says macOS will ask for Bluetooth access next and that Stop is always one click away. Button: **Allow Bluetooth**.
2. **Choose your walking pad.** "Turn on your pad. Close other apps that may be connected to it." List nearby devices with signal strength. The selected device has a check mark. Unknown devices offer "Details". Button: **Connect to Desk pad**, using the selected device's name.
3. **You're ready to walk.** Green check icon. "Desk pad is saved. The belt stays off until you press Start." Show the Stop shortcut and a Launch at login switch. Button: **Done**, which opens the idle popover. Apple Health sync stays off until enabled in Settings.

![First-pair flow](img/mac-onboarding.png)

### Connecting, reconnecting and disconnected

The banner sits under the popover header on `disconnected-soft`, with a 12 point radius and 10 points of padding.

| State | Banner | Action |
|---|---|---|
| Connecting | **Connecting to Desk pad.** "Waiting for Bluetooth. The belt will not start on its own." | None |
| Reconnecting | **Reconnecting to Desk pad.** "Attempt 2 of 5. Your walk is saved. The belt may still be moving; use the pad's remote or power switch to stop it." | Cancel reconnecting |
| Disconnected | **Desk pad is disconnected.** "Auto-reconnect gave up after 5 attempts. Your walk is saved. The belt may still be moving; use the pad's remote or power switch." | Reconnect |

In all three states, show the last reported speed labeled as such, keep the walk's stats, and disable speed controls and presets. The control row shows Connect. If the last known belt may still be moving, Stop stays visible and disabled. Under the controls add: "Stop cannot reach the pad while disconnected."

Never report the belt as stopped just because the connection dropped. It is not known whether every pad stops when Bluetooth disconnects.

![Disconnected](img/mac-disconnected.png)

![Reconnecting](img/mac-reconnecting.png)

## Stop button options

A, tinted glass, is the design applied everywhere.

![Stop button options](img/stop-variants.png)

## Web and Android adaptations

| Aspect | Web remote | Android |
|---|---|---|
| Material | Opaque panels by default; Stop and Pause use the translucent control tints over those panels. Other translucent material only for floating panels, with a solid fallback. | Opaque panels, including notifications and widgets. Stop and Pause draw the same translucent control tints over those panels. |
| Type | System sans-serif. Body 15 px. Main speed 104 px on desktop and 80 to 84 px on phone. | Roboto in scalable units. Same hierarchy and tabular figures. |
| Controls | At least 44 px targets; main controls 56 px; Stop 64 px. Keyboard shortcuts work while the page is focused. | At least 48 dp targets; Stop 64 dp at the bottom in thumb reach. Native switches and navigation. |
| Layout | Desktop: speed and controls in the left column, stats, daily goal and recent walks in the right. Phone: one column. | One screen for the remote, with Remote, History and Settings navigation. |
| Shared behavior | Same colors, state meanings, presets and pause behavior. Stop is one action with no confirmation. | Same as web. Reconnecting never starts the belt. |

Touch controls use the 16 point `radius.touch`.

**Android persistent notification.** An ongoing notification shown while the app is in the background. Title "Running at 1.8 mph", detail "28:14 · 0.82 mi · 1,764 steps", and actions for Pause or Resume, slower, faster and Stop. While reconnecting, it says the last known speed and that the belt may still be moving, and offers Reconnect instead of belt controls.

**Android home-screen widget.** A 4 by 2 widget, 24 point corners, with the status chip, a small goal ring, speed, time and steps, and a row of slower, faster, Pause and red Stop buttons.

**Web and Android pairing.** Show nearby devices in a list, each with signal strength and a Connect button. State that no account is needed and that the chosen pad reconnects automatically.

## Accessibility

- On solid surfaces, primary and secondary text contrast is at least 5.9:1 in both themes. The red Stop label is 7.55:1 in light mode and 8.39:1 in dark mode on the solid surface, and stays above 4.5:1 when hovered, pressed or focused on the mockup wallpapers. Keep text on translucent material readable over any wallpaper.
- Reduce Transparency replaces translucent material with solid `surface`, and Stop with `stop-solid-fallback`. Increase Contrast changes separators to `control-border`.
- Hit targets: Mac secondary controls are 24 to 30 points and Mac Stop is 52 points tall. Web targets are at least 44 px and Android targets at least 48 dp, with 64 px Stop on both.
- Never convey state by color alone. Every chip has a word, the disconnected chip has a hollow dot, and the menu bar icon changes shape.
- Every control is reachable by Tab in visual order and has a 3 px focus ring. Arrow keys change speed by 0.1.
- Give icon-only buttons accessible names, such as "Decrease speed by 0.1 mph" and "Show compact view".
- Screen readers announce speed changes politely and Stop results assertively, including when a Stop is not confirmed.
- With Reduce Motion, remove transitions, pulsing and ring animation. Numbers change in place.
- Speed limits come from the pad, further limited by the user's maximum. Plus and minus disable at the limits.
