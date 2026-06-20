<div align="center">

# 📝 Notes

**A buttery-smooth, native markdown notes app for macOS & iOS.**

Live inline markdown styling · Plain `.md` files · iCloud sync for free · No lock-in.

[![Platform](https://img.shields.io/badge/platform-macOS%20%7C%20iOS-blue.svg)](#)
[![Swift](https://img.shields.io/badge/Swift-6.0-orange.svg)](https://swift.org)
[![SwiftUI](https://img.shields.io/badge/UI-SwiftUI%20%2B%20TextKit%202-purple.svg)](#)
[![License](https://img.shields.io/badge/license-MIT-green.svg)](LICENSE)
[![Tests](https://img.shields.io/badge/tests-10%2F10%20passing-brightgreen.svg)](#testing)

</div>

---

## Why this exists

Most note apps trap your writing in a proprietary database. **Notes** keeps every note
as a plain `.md` file in a folder you own — readable in any editor, synced by iCloud,
yours forever. The app's only job is to make editing those files feel *as smooth as
Apple Notes*.

```
┌─────────────┬──────────────────┬────────────────────────────┐
│  Folders    │  Notes           │  # Welcome to Notes        │
│             │                  │                            │
│  ▸ All      │  Welcome to No…  │  This is your **markdown**  │
│  ▾ Welcome  │  Nested note     │  notes app — _buttery_      │
│      Work   │                  │  like Apple Notes.          │
│      Ideas  │                  │                            │
│             │                  │  ## What works             │
│             │                  │  - Live inline styling      │
└─────────────┴──────────────────┴────────────────────────────┘
   sidebar         note list              live editor
```

## Screenshots

<div align="center">

| Live markdown editor | Note list |
|:--:|:--:|
| <img src="docs/media/ios-editor.png" width="280"> | <img src="docs/media/ios-list.png" width="280"> |

*iOS app. The macOS app shares the same engine in a three-column layout.*

</div>

## Features

- ✍️ **Live inline markdown** — headings grow, `**bold**` turns bold, syntax markers
  dim away as you type. One editor, no preview pane (Bear / iA Writer style).
- ⚡ **Buttery on huge notes** — built on **TextKit 2** with per-paragraph
  re-highlighting, so a 10,000-line note stays smooth.
- 📁 **Real folders** — the sidebar mirrors actual directories on disk. What you see in
  Finder is what you see in the app.
- 🗄️ **Choose your vault** — point the app at any folder; it lists the `.md` files and
  remembers your choice across launches.
- 🛟 **Safe renames** — warns on duplicate names and forbidden characters instead of
  silently mangling files.
- ☁️ **iCloud sync, zero sync code** — notes live in iCloud Drive; iCloud does the
  syncing. Nothing proprietary.
- 💾 **Never lose a keystroke** — debounced autosave, plus a forced save on note-switch
  and app-backgrounding.
- 🖥️📱 **One codebase, two apps** — macOS and iOS share a single Swift package.

## Architecture

A single shared package (`NotesKit`) holds all logic and UI; the two apps are thin
shells around it.

```
my-notes/
├── project.yml          # Xcode project described in readable YAML (XcodeGen)
├── NotesKit/            # 📦 shared package — the whole brain
│   └── Sources/NotesKit/
│       ├── Model/        # NoteFile, FolderNode        — plain data
│       ├── Store/        # FileStore (actor), location  — disk + iCloud coordination
│       ├── Markdown/     # theme + per-paragraph highlighter
│       ├── ViewModel/    # NotesModel (@Observable)     — app state + autosave
│       ├── UI/           # ContentView + 3-column panes
│       └── Editor/       # MarkdownEditor               — TextKit 2 native text view
├── Apps/Mac/            # macOS @main entry point
├── Apps/iOS/            # iOS @main entry point
└── docs/                # deep-dive docs, ADRs, and beginner guides
```

| Layer | What it does | Key type |
|-------|--------------|----------|
| Storage | Reads/writes `.md` safely alongside iCloud | `FileStore` (actor + `NSFileCoordinator`) |
| Markdown | Styles text in place, only the edited paragraph | `MarkdownHighlighter` |
| Editor | Native `NSTextView`/`UITextView` on TextKit 2 | `MarkdownEditor` |
| State | Single source of truth, debounced saves | `NotesModel` |

> 📖 The design decisions are written up as [ADRs](docs/) and there's a full set of
> [beginner-friendly guides](docs/README.md) explaining how everything works.

## Getting started

**Requirements:** macOS 15+, Xcode 26+, [XcodeGen](https://github.com/yonsy/XcodeGen)
(`brew install xcodegen`).

```bash
# 1. Generate the Xcode project from project.yml
xcodegen generate

# 2. Build & run the macOS app
xcodebuild -project Notes.xcodeproj -scheme NotesMac -derivedDataPath build/dd build
open build/dd/Build/Products/Debug/Notes.app

# 3. iOS (needs the iOS Simulator runtime: xcodebuild -downloadPlatform iOS)
xcodebuild -project Notes.xcodeproj -scheme NotesiOS \
  -destination 'platform=iOS Simulator,name=iPhone 16' build
```

Notes are stored in `~/Library/Mobile Documents/com~apple~CloudDocs/Notes` (iCloud
Drive) on macOS. Drop `.md` files there and they show up instantly.

Full build + signing instructions (including running on a physical iPhone):
[`docs/learn/05-signing-and-running.md`](docs/learn/05-signing-and-running.md).

## Testing

The core logic is covered by unit tests — storage round-trips and markdown styling —
runnable without any UI:

```bash
cd NotesKit && swift test     # 8 tests, 0 failures
```

## Roadmap

- [ ] Collapse syntax markers on lines away from the caret (full Bear-style hiding)
- [ ] Continuous background for multi-line fenced code blocks
- [ ] iCloud document container on iOS for identical cross-device folders
- [ ] Tag support parsed from `#tags` in note content
- [ ] Wiki-style `[[links]]` between notes

## License

[MIT](LICENSE)
