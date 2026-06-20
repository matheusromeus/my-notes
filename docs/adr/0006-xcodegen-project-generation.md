# ADR 0006 — Generate the Xcode project with XcodeGen

**Status:** Accepted · 2026-06-21

## Context
An Xcode project (`.xcodeproj`) is normally created and edited through Xcode's GUI. Its
internal file (`project.pbxproj`) is a large, opaque format that's painful to edit by
hand and produces ugly diffs/merge conflicts. We're building headlessly (no GUI clicks)
and want the project description to be readable and reproducible.

## Decision
Describe the project in a short, human-readable `project.yml` and generate
`Notes.xcodeproj` with **XcodeGen** (`xcodegen generate`). Treat `Notes.xcodeproj` as a
build artifact, not something to edit by hand.

## Why
- `project.yml` is clear and reviewable: targets, platforms, settings, dependencies in
  ~50 lines.
- Reproducible: delete `Notes.xcodeproj`, run `xcodegen generate`, get it back exactly.
- No GUI required — fits an automated/headless workflow.

## Consequences
- ➕ Readable project config; trivial to add targets or change settings.
- ➕ Avoids `.pbxproj` merge conflicts.
- ➖ One extra tool to install (`brew install xcodegen`).
- ➖ After editing `project.yml` you must re-run `xcodegen generate`. If you change
  settings *inside Xcode's GUI*, they'll be overwritten on the next generate — so make
  config changes in `project.yml`, not the GUI.
