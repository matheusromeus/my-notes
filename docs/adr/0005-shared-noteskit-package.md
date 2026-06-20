# ADR 0005 — One shared `NotesKit` package; apps are thin shells

**Status:** Accepted · 2026-06-21

## Context
We're shipping two apps (macOS + iOS) that should behave identically. We must decide
how to share code between them and avoid writing everything twice.

## Decision
Put **all** logic and almost all UI in a local Swift package, `NotesKit`. The two app
targets (`Apps/Mac`, `Apps/iOS`) contain only their `@main` entry point and a couple of
platform tweaks. Both depend on `NotesKit`.

Platform differences inside `NotesKit` are handled with `#if os(macOS)` / `#if os(iOS)`
(e.g. `NSTextView` vs `UITextView`, AppKit vs UIKit colors).

## Why
- Write once, run on both. The `ContentView`, view model, store, and highlighter are
  literally the same code on both platforms.
- A Swift package builds and tests in isolation (`swift build` in `NotesKit/`), giving
  fast feedback without launching a full app.
- Clear seam: "logic in the package, platform shell in the app."

## Consequences
- ➕ Minimal duplication; fixes apply to both apps at once.
- ➕ Faster iteration (build/test the package alone).
- ➖ Cross-platform code needs occasional `#if os(...)` branches and small compat shims.
- ➖ The package must keep its public API `public`, since the apps are separate modules.
