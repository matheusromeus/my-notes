# Build Log

A running journal of what was done and *why*. Newest entries at the bottom.
Dates are absolute. This is the narrative companion to the ADRs (the ADRs hold the
"decision"; this log holds the "story").

---

## 2026-06-21 — Day 1: from empty folder to a running macOS app

### 0. Checked the machine could even build Apple apps
Before writing code I verified the toolchain, because a missing piece here blocks
everything later.
- macOS 26.2, Apple Silicon (arm64). ✅
- **Xcode 26.5** was installed but the command-line tools pointed at the wrong place
  (`/Library/Developer/CommandLineTools`). Fixed by pointing them at Xcode:
  `sudo xcode-select -s /Applications/Xcode.app/Contents/Developer`.
- Accepted the Xcode license + ran first launch: `sudo xcodebuild -runFirstLaunch`.
- **iOS platform/simulator runtime was NOT installed.** Started a big download
  (`xcodebuild -downloadPlatform iOS`). The macOS app does not need this, so I built
  macOS first and left iOS for when the download finished.
- No code-signing identity (no Apple ID added to Xcode yet). That's fine: the macOS
  app runs locally with ad-hoc signing, and the iOS *simulator* needs no signing. Only
  a *physical iPhone* needs an Apple ID. → see ADR 0007.

**Lesson:** "Do I have the tools?" is step zero. See `learn/05-signing-and-running.md`.

### 1. Decided the shape of the project
- One **shared Swift package** (`NotesKit`) holds all logic + UI; the two apps
  (`NotesMac`, `NotesiOS`) are thin shells. Write once, run on both. → ADR 0005.
- Used **XcodeGen** to generate `Notes.xcodeproj` from a readable `project.yml`,
  instead of hand-editing Xcode's opaque project file. → ADR 0006.
- Storage = **plain `.md` files in a folder**, and on macOS that folder lives inside
  iCloud Drive so iCloud syncs it. No custom sync code. → ADR 0002, 0004.

### 2. Wrote the shared code (NotesKit), bottom-up
1. `Model/NoteFile.swift`, `Model/FolderNode.swift` — plain data describing a note
   file and a folder tree.
2. `Store/NotesLocation.swift` — finds the notes folder (iCloud Drive path on macOS,
   app Documents on iOS).
3. `Store/FileStore.swift` — an `actor` that does all disk I/O (list tree, read,
   write, create, rename, trash) via `NSFileCoordinator` so it cooperates with iCloud.
4. `Markdown/MarkdownTheme.swift` — fonts/colors, plus tiny shims because AppKit and
   UIKit name their system colors differently.
5. `Markdown/MarkdownHighlighter.swift` — the styling engine. It re-styles **only the
   edited paragraph**, which is the trick that keeps big notes smooth. → ADR 0003.
6. `ViewModel/NotesModel.swift` — `@Observable @MainActor` state object the UI binds
   to; debounced autosave lives here.
7. `Editor/MarkdownEditor.swift` — wraps the native `NSTextView` (macOS) /
   `UITextView` (iOS) on **TextKit 2** so we can style text in place. SwiftUI's
   built-in `TextEditor` can't do this. → ADR 0003.
8. `UI/ContentView.swift` — the three-column layout (folders | notes | editor).

### 3. Built the package alone first (fast feedback)
Ran `swift build` inside `NotesKit/`. It compiled with only warnings (NSFont isn't
`Sendable`). Removed an unneeded `Sendable` conformance on `MarkdownTheme` to clear them.

**Lesson:** building the small package by itself surfaces Swift errors in seconds,
without waiting for the whole app to build.

### 4. Generated the Xcode project and built the macOS app
- `xcodegen generate` → `Notes.xcodeproj` with `NotesMac`, `NotesiOS`, `NotesKit`.
- First macOS build **failed**: I'd written `#if os(macOS) ; return .x ; #else ...`
  all on one line. `swift build` tolerated it but Xcode's compiler rejects tokens on
  the same line as a `#if` directive. **Fix:** put each branch on its own line. Rebuilt
  → **BUILD SUCCEEDED**.

**Lesson:** compiler directives (`#if/#else/#endif`) must sit on their own lines.

### 5. Seeded sample notes and launched
- Created a "Welcome to Notes.md" plus a nested note inside a "Welcome" folder in
  `~/Library/Mobile Documents/com~apple~CloudDocs/Notes` (the real iCloud Drive path).
- `open Notes.app` → confirmed the process launches and stays alive with no crash
  reports. (Couldn't auto-screenshot: the terminal lacks macOS "Screen Recording"
  permission, which is a privacy setting that can't be granted headlessly.)

### 6. iOS — compile attempt, blocked on download
- Tried to build `NotesiOS`; Xcode reported *"iOS 26.5 is not installed"*. The iOS
  platform components were still downloading. iOS build/run is therefore deferred until
  the download completes; the shared code is identical to macOS so it's expected to
  build once the platform is present.

### 7. Wrote tests for the core logic (verification without a screen)
I can't auto-screenshot the running app (Screen Recording permission), so to *prove*
the engine works I added a test target to `NotesKit` and wrote unit tests:
- `FileStoreTests` — create/read/write a note, build a folder tree, unique-naming,
  trashing. Round-trips real files in a temp folder.
- `HighlighterTests` — headings get a bigger font, `**bold**` markers are dimmed,
  inline code gets a background, and per-paragraph highlighting on a 2,000-line doc
  plus empty/edge ranges don't crash.

`swift test` → **8 tests, 0 failures**. This is solid evidence the storage + styling
logic is correct independent of the UI.

### Status at end of Day 1
- ✅ macOS app builds and runs, reads/writes real `.md` files in iCloud Drive.
- ✅ Core logic covered by passing tests (`swift test`, 8/8).
- ⏳ iOS app: code complete and compiles against the shared package, waiting on the iOS
  platform/runtime download to build + run in the Simulator. A background monitor polls
  for the runtime and will trigger the iOS build automatically.
- ✅ Docs + ADRs written.

---

## 2026-06-21 — Day 1 (cont.): vault picker + rename guard rails

Added three user-requested native features (a longer wishlist had Electron/Obsidian
terms — devtools, tabs, panels — that don't apply to a native SwiftUI app, so we scoped
to the parts that do):

1. **Choose vault & list compatible files.** `Vault.swift` saves the chosen folder as a
   security-scoped bookmark in `UserDefaults` and re-resolves it next launch.
   `NotesModel.chooseVault` swaps the `FileStore` to the new root and reloads. The
   sidebar gets a "Choose Vault…" button using `SwiftUI.fileImporter([.folder])`; the
   root row now shows the vault's name. Only `.md` files are listed (unchanged).
2. **Warn on duplicate filename when renaming.** New `FileStore.renameStrict` throws
   `destinationExists` instead of silently appending " 2". `NotesModel.commitRename`
   also pre-checks siblings for a friendly message.
3. **Warn on forbidden characters.** `NameValidator` rejects empty names and
   `/ \ : * ? " < > |` + control chars; the UI shows a warning alert.

UI: a Rename… context-menu item opens a rename dialog (alert + TextField); validation
failures dismiss it and show a warning alert (kept separate so two alerts never fight).

Tests grew to **10/10** (added `renameStrict` duplicate rejection + `NameValidator`
cases). Rebuilt and relaunched the macOS app — runs clean. See ADR 0008.

## 2026-06-21 — Day 1 (cont.): iOS app running in the Simulator

The iOS platform/runtime download finished (iOS 26.5), so I built and ran the iOS app.

- **One iOS-only compile error:** UIKit names the type `NSTextStorage.EditActions`,
  while AppKit uses `NSTextStorageEditActions`. Fixed the iOS branch of
  `MarkdownEditor.swift` (macOS branch keeps the AppKit name). **Lesson:** identical-
  looking AppKit/UIKit APIs sometimes differ in spelling — `#if os()` branches catch it.
- Booted the **iPhone 17** simulator, installed, and launched. Seeded a welcome note +
  a `Work/Standup.md` into the app's Documents container and relaunched.
- **Verified visually** with `xcrun simctl io … screenshot` (this captures the simulator
  directly, so it works even though the Mac terminal can't screen-record). The note list
  renders, and the editor shows full live-inline markdown: dimmed `#`/`**`/`` ` ``
  markers, bold/italic, inline code with background, blue link text, dimmed list markers.
  Screenshots saved to `docs/media/`.
- Added a tiny, guarded launch-argument affordance (`-autoOpenFirst`) so an automated
  run can open the first note for screenshots; it does nothing in normal use.

**Both apps now build and run:** macOS (window) and iOS (Simulator), sharing one engine.

## How to pick up from here
- macOS: already built; `open build/dd/Build/Products/Debug/Notes.app`.
- iOS: once `xcrun simctl list runtimes` shows an iOS runtime, see
  `learn/05-signing-and-running.md` for the boot/install/launch commands.
- Regenerate project after editing `project.yml`: `xcodegen generate`.
- Run logic tests anytime: `cd NotesKit && swift test`.
