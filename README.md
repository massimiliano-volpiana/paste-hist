# Paste Hist

<p align="left">
  <img src="docs/icon.png" width="80" alt="Paste Hist icon"/>
</p>

A lightweight native macOS clipboard manager inspired by Windows clipboard history (Win+V).

![macOS 13+](https://img.shields.io/badge/macOS-13%2B-blue) ![Swift 5.9+](https://img.shields.io/badge/Swift-5.9%2B-orange) ![License](https://img.shields.io/badge/license-MIT-green)

---

## Features

- **Menu bar only** — no Dock icon, stays out of your way
- **Global hotkey** `⌘⇧V` — opens the panel from any app, right where your cursor is
- **Auto-paste** — press `↵` on an item and it pastes directly into what you were typing
- **Keyboard navigation** — `↑↓` navigate · `↵` paste · `⌘⌫` delete · `⌘⇧⌫` clear all · `Esc` close
- **Search** — filter history by typing in the search bar
- **Filter chips** — All · Links · Emails · Images
- **Pin items** — pin important clips to keep them at the top forever
- **Image capture** — opt-in: copy images and screenshots to your history with thumbnail preview
- **Settings** — accessible via ⚙ in the popup: launch at login, custom hotkey, history size, image capture
- **Persisted history** — survives restarts and shutdowns (up to 50 items by default, configurable)
- **Resizable window** — drag the edges to resize the panel; size is remembered between sessions
- **Optimised for large histories** — list uses lazy rendering, no slowdown even with hundreds of items

---

## Install

### Download (easiest)

1. Download `PasteHist.zip` from the [latest release](../../releases/latest)
2. Unzip and move **Paste Hist.app** to `/Applications`
3. Right-click the app → **Open** → **Open** (required once to bypass Gatekeeper on unsigned builds)
4. Grant **Accessibility** permission when prompted — needed for auto-paste

### Build from source

```bash
git clone <repo-url>
cd paste-hist
swift build -c release
```

**Create the .app bundle:**

```bash
APP="PasteHist.app"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp .build/release/PasteIt "$APP/Contents/MacOS/PasteIt"
cp Sources/PasteIt/Info.plist "$APP/Contents/Info.plist"
cp Sources/PasteIt/Assets/PasteHist.icns "$APP/Contents/Resources/PasteHist.icns"
codesign --force --deep --sign - "$APP"
open "$APP"
```

> **Tip:** to avoid re-granting Accessibility on every new build, create a self-signed certificate in **Keychain Access → Certificate Assistant → Create a Certificate** (type: *Code Signing*) and use `--sign "Your Cert Name"` instead of `--sign -`.

---

## Accessibility permission

On first launch Paste Hist will prompt for Accessibility access. Grant it in:

**System Settings → Privacy & Security → Accessibility → enable Paste Hist**

This is required for the auto-paste feature (simulating `⌘V` in the target app). Every clipboard manager on macOS needs it.

---

## Project structure

```
Sources/PasteIt/
├── main.swift                  App entry point
├── AppDelegate.swift           Menu bar icon and app lifecycle
├── AppSettings.swift           Persistent user settings
├── ClipboardMonitor.swift      Watches the clipboard for new copies
├── ClipboardStore.swift        Stores and persists the history
├── ClipboardItem.swift         Data model for a single clipboard entry
├── HotkeyManager.swift         Global keyboard shortcut registration
├── NavigationState.swift       Shared state for selection and search
├── PopupWindowController.swift Floating panel, animations, paste logic
├── ClipboardListView.swift     SwiftUI list, row views, inline settings
├── SettingsView.swift          Settings panel embedded in the popup
└── PasteLog.swift              Debug logger (disabled by default)
```

---

## License

MIT
