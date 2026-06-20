# ADR 0002 — Plain `.md` files in iCloud Drive; no custom sync

**Status:** Accepted · 2026-06-21

## Context
Notes must sync across the user's Mac and iPhone. The user already uses iCloud and
explicitly said: "it's just files, iCloud handles sync." We need to decide how the app
stores notes and how much sync logic *we* write.

## Decision
Store each note as a plain UTF-8 `.md` file inside a `Notes` folder.
- **macOS:** put that folder inside iCloud Drive's on-disk location
  (`~/Library/Mobile Documents/com~apple~CloudDocs/Notes`). iCloud syncs anything in
  there automatically.
- **iOS:** use the app's own Documents directory (made visible in the Files app).
- We write **no sync code at all**. We only use `NSFileCoordinator` to read/write
  safely while iCloud may be touching the same file.

## Why
- The user wants files, not a database. Plain `.md` is portable, future-proof, openable
  in any editor.
- iCloud already syncs iCloud Drive folders for free and reliably. Re-implementing sync
  would be a huge amount of hard, bug-prone work for zero benefit here.
- Using the plain folder path avoids needing an **iCloud entitlement**, which would
  require a configured Apple Developer account. This keeps the app runnable immediately
  (see ADR 0007).

## Consequences
- ➕ Zero sync code; data is just files the user owns.
- ➕ Runs with no developer-account setup.
- ➖ On iOS the app's Documents folder isn't automatically the same iCloud folder as
  macOS. For true cross-device sync on iOS we'll later switch iOS to an iCloud document
  container (needs the iCloud entitlement + signing). The code is isolated in
  `NotesLocation.swift` so this is a one-spot change.
- ➖ We rely on iCloud's timing; conflicts (same note edited on two offline devices)
  are resolved by iCloud, which may keep a "conflicted copy" file. Acceptable for v1.
