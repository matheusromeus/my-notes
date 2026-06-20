# ADR 0004 — Organize notes by real filesystem folders

**Status:** Accepted · 2026-06-21

## Context
Notes need organization. Options: real folders on disk, a flat list with `#tags`, or
both. The user chose **folders mirroring the filesystem**.

## Decision
The sidebar shows the actual folder tree under the `Notes` directory. Creating a folder
in the app makes a real directory; a note is a `.md` file inside one. No database, no
index — the filesystem *is* the model.

## Why
- Transparent and portable: what you see in the app equals what you see in Finder /
  Files. Nothing is hidden in an app-private database.
- Matches the "it's just files" philosophy (ADR 0002).
- Simple to build and reason about: `FileStore.loadTree()` just walks directories.

## Consequences
- ➕ Dead simple, fully transparent, survives the app being deleted.
- ➕ Move/organize notes from Finder and the app reflects it.
- ➖ No tags or cross-folder grouping in v1. Search spans subfolders, but a note lives
  in exactly one folder. Tags could be layered on later by parsing `#tags` from content
  without changing storage.
- ➖ Very large trees are re-read on refresh (fine for personal note counts).
