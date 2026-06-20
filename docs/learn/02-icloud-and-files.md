# 02 — How notes are stored, and why iCloud does the syncing

## The big idea
A note is just a `.md` text file. A folder is just a folder. The app reads and writes
files; **iCloud** copies those files between your devices. We write **no sync code**
(ADR 0002).

## Where the files live — `NotesLocation.swift`
- **macOS:** `~/Library/Mobile Documents/com~apple~CloudDocs/Notes`
  That long path is the real on-disk location of **iCloud Drive**. Anything there is
  synced by iCloud automatically. So saving a note on your Mac → iCloud uploads it.
- **iOS:** the app's own `Documents` folder (shown in the Files app because of two
  Info.plist switches we set: `UIFileSharingEnabled` and
  `LSSupportsOpeningDocumentsInPlace`).

> Honest limitation: on iOS that Documents folder isn't *automatically* the same iCloud
> folder as the Mac. Wiring iOS to the identical iCloud folder needs an "iCloud
> container" entitlement + app signing, which we deferred (ADR 0002, 0007). The code is
> isolated in one file so it's an easy upgrade later.

## Reading & writing safely — `FileStore.swift`
`FileStore` is an `actor`, so all disk work is serialized and never blocks the UI.

Every read/write is wrapped in **`NSFileCoordinator`**. Why? Because iCloud might be
downloading or uploading the same file at the same moment. The coordinator is the
system's "take turns" mechanism — it ensures we and iCloud don't trample each other.

```swift
NSFileCoordinator().coordinate(readingItemAt: url, ...) { actualURL in
    result = try String(contentsOf: actualURL, encoding: .utf8)
}
```

Writes use `.atomic`: the file is written to a temp file then swapped in, so a crash
mid-write can't leave a half-written note.

## The folder tree — `FolderNode`
`FileStore.loadTree()` walks the directory and builds a tree of `FolderNode`s
(sub-folders + `.md` notes). The filesystem *is* the data model (ADR 0004) — no hidden
database. What you see in Finder is what you see in the app.

## Saving without lag — debounced autosave (`NotesModel.swift`)
Saving on every keystroke would hammer the disk. Instead we **debounce**: each edit
schedules a save 0.5s in the future and cancels the previous one. You stop typing →
0.5s later it writes once. We also force a save (`flushSave()`) when you switch notes or
the app goes to the background, so nothing is lost.

## Next
`learn/03-textkit2-and-editing.md` — the editor itself.
