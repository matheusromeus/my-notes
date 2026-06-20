# Notes — Project Documentation

A personal markdown notes app: a **macOS desktop app** and an **iOS companion**,
built to feel buttery like Apple Notes. Notes are plain `.md` files in iCloud Drive,
so iCloud handles all syncing — the app never does.

This `docs/` folder is written for someone **new to Apple app development**. Read it
in this order.

## Start here
1. [`learn/00-xcode-and-targets.md`](learn/00-xcode-and-targets.md) — what Xcode, a
   project, a target, a scheme, and a Swift package actually are.
2. [`learn/01-swift-swiftui-basics.md`](learn/01-swift-swiftui-basics.md) — enough
   Swift + SwiftUI to read our code.
3. [`learn/02-icloud-and-files.md`](learn/02-icloud-and-files.md) — how we store notes
   and why we let iCloud do the syncing.
4. [`learn/03-textkit2-and-editing.md`](learn/03-textkit2-and-editing.md) — how the
   live markdown editor works and why it's smooth.
5. [`learn/04-app-lifecycle.md`](learn/04-app-lifecycle.md) — how an app starts, and
   when we save.
6. [`learn/05-signing-and-running.md`](learn/05-signing-and-running.md) — how to build,
   run, and put the app on a real iPhone.

## The story of the build
- [`BUILD-LOG.md`](BUILD-LOG.md) — a step-by-step journal of exactly what was done and
  why, including the mistakes and fixes. Read this to understand how the project came
  to be.

## The decisions
Architecture Decision Records (ADRs) — one file per significant choice. Each says what
we decided, why, and the trade-offs.
- [`adr/0001-native-swiftui.md`](adr/0001-native-swiftui.md)
- [`adr/0002-icloud-files-no-custom-sync.md`](adr/0002-icloud-files-no-custom-sync.md)
- [`adr/0003-textkit2-editor-not-texteditor.md`](adr/0003-textkit2-editor-not-texteditor.md)
- [`adr/0004-folders-as-filesystem.md`](adr/0004-folders-as-filesystem.md)
- [`adr/0005-shared-noteskit-package.md`](adr/0005-shared-noteskit-package.md)
- [`adr/0006-xcodegen-project-generation.md`](adr/0006-xcodegen-project-generation.md)
- [`adr/0007-local-run-no-sandbox.md`](adr/0007-local-run-no-sandbox.md)
- [`adr/0008-vault-folder-and-name-validation.md`](adr/0008-vault-folder-and-name-validation.md)

## Project layout
```
my-notes/
  project.yml            # describes the Xcode project (XcodeGen reads this)
  Notes.xcodeproj        # generated — do not edit by hand
  NotesKit/              # shared Swift package: all real logic + UI
    Sources/NotesKit/
      Model/             # NoteFile, FolderNode  (plain data types)
      Store/             # NotesLocation, FileStore  (disk access)
      Markdown/          # MarkdownTheme, MarkdownHighlighter  (styling)
      ViewModel/         # NotesModel  (app state)
      UI/                # ContentView + sidebar/list/editor panes
      Editor/            # MarkdownEditor  (TextKit 2 native text view)
  Apps/
    Mac/                 # macOS app entry point only
    iOS/                 # iOS app entry point only
  docs/                  # you are here
```

## How to build & run
See [`learn/05-signing-and-running.md`](learn/05-signing-and-running.md). Short version:
```bash
xcodegen generate                      # regenerate the .xcodeproj after editing project.yml
# macOS:
xcodebuild -scheme NotesMac -derivedDataPath build/dd build
open build/dd/Build/Products/Debug/Notes.app
# iOS (needs the iOS simulator runtime installed):
xcodebuild -scheme NotesiOS -destination 'platform=iOS Simulator,name=iPhone 16' build
```
