# ZoneClock

A small world clock for macOS (and iOS). See the current time and date in the time zones you choose: on your desktop as a widget, in the menu bar next to the system clock, and in the app.

<p align="center">
  <img src="docs/widgets.png" alt="ZoneClock widgets in small, medium and large sizes, light and dark" width="900">
</p>

## Features

- **Desktop widget** in small, medium and large sizes (plus the iPhone Lock Screen). Each widget has its own list of cities: right-click it › *Edit "World Clock"*.
- **Menu bar clock** next to the system clock, using the same system font. Pinned cities are grouped into one item, or shown as separate items you can ⌘-drag, or as just an icon.
- **Day bar for each city**: 24 hour blocks (dark = night, orange = morning/evening, blue = 9–5 working hours) with a sun or moon on the current hour, so you can see at a glance whether someone is awake or at work.
- **Clear dates** like "Today, Dec 14 · +8h" or "Tomorrow, Dec 15", so day changes are obvious.
- Stays in the menu bar even after ⌘Q, until you turn it off. Opens at login automatically (you can switch that off).
- 12/24-hour switch, Show in Dock, Open at login.
- Light on resources: about 0% CPU when idle, about 50–60 MB of memory, and it wakes once a minute to update the menu bar.

<table>
  <tr>
    <td align="center"><b>Menu bar + panel</b></td>
    <td align="center"><b>App window</b></td>
  </tr>
  <tr>
    <td valign="top" align="center">
      <img src="docs/menubar.png" alt="Pinned clocks in the menu bar" width="300"><br><br>
      <img src="docs/panel.png" alt="Menu bar panel with all clocks" width="340">
    </td>
    <td valign="top" align="center">
      <img src="docs/window.png" alt="ZoneClock app window" width="420">
    </td>
  </tr>
</table>

## Install on a Mac

Requires **macOS 14 Sonoma or later**. Works on Apple Silicon and Intel Macs.

1. Go to [**Releases**](../../releases/latest) and download **ZoneClock-x.y.z.dmg**.
2. Open the DMG and drag **ZoneClock** onto the **Applications** folder.
3. Eject the DMG.

### First launch: allow the app in Security settings

ZoneClock isn't signed with a paid Apple Developer ID or notarized by Apple, so macOS blocks it the first time you open it. You only have to allow it once.

**Option A: System Settings (no Terminal)**

1. Open **ZoneClock** from Applications. macOS shows a message like *"ZoneClock" Not Opened* or *Apple could not verify "ZoneClock" is free of malware*. Click **Done** (don't move it to the Trash).
2. Open the Apple menu › **System Settings** › **Privacy & Security**.
3. Scroll down to the **Security** section. You'll see *"ZoneClock" was blocked to protect your Mac*. Click **Open Anyway**.
4. Enter your Mac password or use Touch ID.
5. In the dialog that appears, click **Open Anyway** again.

ZoneClock now opens normally from then on.

> On macOS 15 Sequoia and later, right-click › **Open** no longer skips this check. Use **Open Anyway** in Privacy & Security as above.
> The **Open Anyway** button only shows for about an hour after you try to open the app. If you don't see it, open ZoneClock again and go back to Privacy & Security.

**Option B: Terminal (one command)**

```sh
xattr -dr com.apple.quarantine /Applications/ZoneClock.app
```

Then open ZoneClock normally. This removes the "downloaded from the internet" flag that triggers the check.

### After the first launch

- **Menu bar:** your pinned cities appear next to the system clock. Click them to open the panel.
- **Widget:** right-click the desktop › **Edit Widgets**, search for **ZoneClock**, and drag the size you want onto the desktop. Right-click the widget › *Edit "World Clock"* to choose its cities. (The app must have been opened at least once for the widget to show up.)
- **Start with your Mac:** open the menu bar panel › **Settings** › turn on **Open at login**.

## Using it

| To… | Do this |
|---|---|
| Add a city | Click **+** in the app (or press ⌘N), search by city, region or abbreviation (PST, CET) |
| Remove a city | Hover over it and click the trash icon, or right-click › **Remove** |
| Reorder cities | Drag them in the app's list (the menu bar follows this order) |
| Show a city in the menu bar | Hover over it and click the pin, or right-click › **Show in Menu Bar** |
| Move the menu bar clock | Hold **⌘** and drag it in the menu bar |
| One item vs separate items vs icon only | Settings › **Group clocks into one item** / **Show icon only** |
| Hide the Dock icon | Settings › turn off **Show in Dock** |
| Close the window | ⌘Q, ⌘W or the red button: the menu bar clock keeps running |
| Remove it from the menu bar | Settings › turn off **Show in the menu bar** |
| Fully quit | Menu bar panel › **Quit** |

## Uninstall

Quit ZoneClock from the menu bar panel, then drag **ZoneClock** from Applications to the Trash. Remove any ZoneClock widgets from the desktop first.

## Build from source

```sh
brew install xcodegen
xcodegen generate
open ZoneClock.xcodeproj
```

Set your own team under *Signing & Capabilities* to run it on your Mac or iPhone. The iPhone version installs from Xcode (it isn't in the App Store).

## Releasing

Push a tag and GitHub Actions builds the app and attaches a DMG and zip to a GitHub Release:

```sh
git tag v2.0.1 && git push origin v2.0.1
```

Or run the **Build & Release** workflow manually from the Actions tab with a version number.
