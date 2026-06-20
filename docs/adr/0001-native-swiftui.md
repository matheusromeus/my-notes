# ADR 0001 — Build native with SwiftUI (not Electron / web / cross-platform)

**Status:** Accepted · 2026-06-21

## Context
The goal is an app that feels *buttery like Apple Notes* on macOS and iOS. That feel
comes from native scrolling, native text input, native animations, and low memory use.
Options considered:
- **Native SwiftUI + AppKit/UIKit** — Apple's own UI frameworks.
- **Electron / web wrapper** — one web codebase in a browser shell.
- **Flutter / React Native** — cross-platform toolkits.

## Decision
Use **native SwiftUI**, dropping down to AppKit (`NSTextView`) and UIKit
(`UITextView`) only where SwiftUI isn't enough (the text editor).

## Why
- Apple-Notes smoothness *is* the requirement. Only native text views give true native
  text editing, selection, undo, and 120Hz-capable scrolling.
- The app is macOS + iOS only — the main reason to go cross-platform (also shipping
  Windows/Android/web) doesn't apply.
- Smallest footprint, best battery, best OS integration (iCloud, Files app, share sheet).

## Consequences
- ➕ Best possible feel and integration; one Apple-native skill set to learn.
- ➕ SwiftUI lets macOS + iOS share almost all UI code.
- ➖ Locked to Apple platforms (acceptable — that's the target).
- ➖ Must learn some AppKit/UIKit for the editor (see ADR 0003).
