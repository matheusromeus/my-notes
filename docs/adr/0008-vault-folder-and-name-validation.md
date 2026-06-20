# ADR 0008 — User-chosen vault folder + filename validation

**Status:** Accepted · 2026-06-21

## Context
Originally the notes root was fixed (iCloud Drive/Notes, or app Documents on iOS).
Users want to pick *which* folder is their notes "vault", and they want guard rails when
renaming notes (no duplicate names, no characters the filesystem rejects).

## Decision
1. **Choose vault:** a "Choose Vault…" action opens the system folder picker
   (`SwiftUI.fileImporter` with `[.folder]` — `NSOpenPanel` on macOS, document picker on
   iOS). The choice is remembered across launches via a **security-scoped bookmark**
   stored in `UserDefaults` (`Vault.swift`). On first run we fall back to the default
   location (`NotesLocation`). The app lists only compatible files (`.md`).
2. **Rename safety:** renaming goes through `FileStore.renameStrict`, which refuses to
   overwrite an existing file (throws `FileStoreError.destinationExists`). Before that,
   `NameValidator` rejects empty names and forbidden characters
   (`/ \ : * ? " < > |` and control chars). The UI shows a warning alert instead of
   silently mangling the name.

## Why
- A vault picker makes the app usable with any folder (Obsidian-style) without
  hard-coding paths.
- Security-scoped bookmarks are the supported way to keep access to a user-picked folder
  across launches, and they're required on sandboxed iOS.
- `renameStrict` + `NameValidator` give clear, early feedback and prevent data loss from
  accidental overwrites — the previous `rename` silently appended " 2".

## Consequences
- ➕ Flexible storage location; safe, friendly renames.
- ➕ Validation logic (`NameValidator`) is shared and unit-tested.
- ➖ One global vault for now (no multi-vault switcher yet).
- ➖ The resolved security-scoped URL is kept open for the app's lifetime (no paired
   `stopAccessingSecurityScopedResource`). Fine for a single active vault; revisit if we
   add multi-vault.
