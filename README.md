# PasteIt

A lightweight native macOS clipboard manager inspired by Windows clipboard history (Win+V).

![macOS 13+](https://img.shields.io/badge/macOS-13%2B-blue) ![Swift 5.7+](https://img.shields.io/badge/Swift-5.7%2B-orange)

## Features

- **Menu bar app** — lives in the menu bar, no Dock icon
- **Global hotkey** `⌘⇧V` — opens the panel from any app, at any time
- **Clipboard history** — keeps the last 50 copied items, even after relaunch
- **Keyboard navigation** — `↑↓` to move between items, `↵` to paste, `Esc` to dismiss
- **Auto-paste** — selecting an item pastes it directly into whatever you were typing in, no extra steps
- **Near-cursor popup** — the panel appears right where your cursor is, so you don't have to look away from the input field

## Requirements

- macOS 13 Ventura or later
- **Accessibility permission** — required once, so the app can paste on your behalf

## Build

```bash
git clone https://github.com/massimiliano-volpiana/paste-it.git
cd paste-it
swift build -c release
```

### Run directly

```bash
.build/release/PasteIt
```

### Create a .app bundle

```bash
APP="PasteIt.app"
mkdir -p "$APP/Contents/MacOS"
cp .build/release/PasteIt "$APP/Contents/MacOS/PasteIt"
cp Sources/PasteIt/Info.plist "$APP/Contents/Info.plist"
codesign --force --deep --sign - "$APP"
```

> **Tip:** to avoid macOS asking to re-grant Accessibility permission after every new build, create a self-signed code-signing certificate in **Keychain Access → Certificate Assistant → Create a Certificate** (type: *Code Signing*) and replace `sign -` with `sign "Your Cert Name"`.

## Accessibility permission

On first launch PasteIt will prompt for Accessibility access. Grant it in:

**System Settings → Privacy & Security → Accessibility → enable PasteIt**

If paste stops working after reinstalling a new build, remove PasteIt from that list and re-add it.

## Project structure

```
Sources/PasteIt/
├── main.swift                  App entry point
├── AppDelegate.swift           Menu bar icon and app lifecycle
├── ClipboardMonitor.swift      Watches the clipboard for new copies
├── ClipboardStore.swift        Stores and persists the history
├── ClipboardItem.swift         Data model for a single clipboard entry
├── HotkeyManager.swift         Global keyboard shortcut registration
├── NavigationState.swift       Shared state for selection and search
├── PopupWindowController.swift Floating panel, animations, paste logic
├── ClipboardListView.swift     SwiftUI list and row views
└── PasteLog.swift              Debug logger (disabled by default)
```

## License

MIT
