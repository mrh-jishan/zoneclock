# ZoneClock

A small world clock for macOS (and iOS): see the current time and date in the time zones you choose, as a desktop widget, in the menu bar, and in the app.

- **Widget** (small / medium / large, plus iPhone Lock Screen): pick its time zones with *Edit Widget*.
- **Menu bar**: pinned cities shown next to the system clock, grouped into one item or as separate items (⌘-drag to move), or just an icon.
- **App**: big local clock, a day bar per city (night / sunrise / day / sunset), "Today / Tomorrow" dates, and a time-travel slider for planning across zones.
- 12 / 24-hour switch, show in Dock, open at login.

## Install on a Mac

1. Download the latest **ZoneClock-x.y.z.dmg** from [Releases](../../releases).
2. Open it and drag **ZoneClock** into **Applications**.
3. The app isn't notarized by Apple, so the first launch needs one extra step. Either:
   - In Terminal run:
     ```
     xattr -dr com.apple.quarantine /Applications/ZoneClock.app
     ```
     then open it normally, **or**
   - Open it once, then go to **System Settings › Privacy & Security** and click **Open Anyway**.
4. Add the widget: right-click the desktop › **Edit Widgets** › search **ZoneClock**.
   Turn on **Open at login** from the menu bar panel's Settings to keep the menu bar clock running.

Requires macOS 14 Sonoma or later. Works on Apple Silicon and Intel.

## Build from source

```
brew install xcodegen
xcodegen generate
open ZoneClock.xcodeproj
```

Set your own team under *Signing & Capabilities* to run it on your Mac or iPhone.

## Releasing

Push a tag and GitHub Actions builds the app and attaches a DMG and zip to a GitHub Release:

```
git tag v1.0.1 && git push origin v1.0.1
```

Or run the **Build & Release** workflow manually from the Actions tab with a version number.
