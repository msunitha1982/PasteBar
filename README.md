# PasteBar 📋

A lightweight, native clipboard manager for macOS — inspired by [Maccy](https://maccy.app), built to run on **macOS Big Sur and later**.

> Press **⌘⇧V** anywhere to instantly access your clipboard history.

---

## Install

### Option A — One-liner *(easiest)*
```bash
curl -fsSL https://raw.githubusercontent.com/msunitha1982/PasteBar/main/install.sh | bash
```
Downloads the latest pre-built app, installs it to `/Applications`, and launches it. No compiler needed.

### Option B — Download
Go to [Releases](../../releases/latest), download `PasteBar.zip`, unzip, drag to `/Applications`.

### Option C — Build from source
Requires Xcode Command Line Tools (~500 MB, **not** the 15 GB Xcode):
```bash
xcode-select --install   # one-time setup
git clone https://github.com/msunitha1982/PasteBar.git
cd PasteBar
./build.sh
open PasteBar.app
```

---

## First launch

macOS will ask for **Accessibility** permission so PasteBar can paste items into other apps:

> **System Preferences → Security & Privacy → Privacy → Accessibility → add PasteBar ✓**

---

## Usage

| Action | How |
|---|---|
| Open clipboard history | **⌘⇧V** |
| Search | Just start typing after opening |
| Navigate | **↑ ↓** arrow keys |
| Copy selected item | **Enter** |
| Copy & paste immediately | **⌥ + click** or enable auto-paste in Preferences |
| Copy without formatting | **⌥⇧ + click** |
| Pin an item | Right-click → Pin (survives Clear) |
| Delete an item | Right-click → Delete |
| Preferences | Clipboard icon in menu bar → Preferences |
| Quit | Clipboard icon → Quit |

---

## Features

- **Native NSMenu UI** — looks and feels exactly like a macOS system menu
- **Appears at your cursor** — pops up right where you're working
- **Live search** — filters as you type
- **Keyboard navigation** — ↑↓ to move, Enter to copy, Esc to close
- **⌘1–⌘9** shortcuts for quick access to the first 9 items
- **Pinned items** — marked with `•`, survive history clears
- **Text, images, RTF, HTML, file URLs** — all supported
- **App icons** shown next to each entry
- **Deduplication** — copying the same thing twice moves it to the top
- **Configurable history size** (default 200)
- **No Dock icon** — lives quietly in the menu bar
- **JSON storage** — human-readable, at `~/Library/Application Support/PasteBar/history.json`
- **Universal binary** — native on both Apple Silicon and Intel Macs
- **Zero telemetry** — no network calls, ever

---

## Requirements

- macOS Big Sur (11.0) or later
- Apple Silicon or Intel Mac

---

## Why not just use Maccy?

Maccy 2.x requires macOS 14 Sonoma — it uses SwiftData and `@Observable` which are macOS 14-only APIs. PasteBar backports the same experience to Big Sur using pure AppKit and JSON storage.

---

## License

MIT
