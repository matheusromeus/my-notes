# ADR 0003 — Live-inline editor via TextKit 2 (not SwiftUI `TextEditor`)

**Status:** Accepted · 2026-06-21

## Context
The editor is the heart of the app. The user chose a **live inline** style (Bear / iA
Writer): markdown is styled *in place* as you type — `# Heading` shows big, `**bold**`
shows bold, and the syntax markers are dimmed — with no separate preview pane. It must
stay smooth on large notes.

Options for the text surface:
- **SwiftUI `TextEditor`** — easy, but it's plain text only: it can't apply styles to
  ranges as you type, and it stutters on long documents.
- **`NSTextView` / `UITextView` on TextKit 2** — Apple's full-power native text
  engine, wrapped into SwiftUI.

## Decision
Wrap the native text views (`NSTextView` on macOS, `UITextView` on iOS) using TextKit 2
(`usingTextLayoutManager: true`), bridged into SwiftUI with
`NSViewRepresentable` / `UIViewRepresentable` in `Editor/MarkdownEditor.swift`.
Style with a custom `MarkdownHighlighter` that **re-styles only the edited paragraph**.

## Why
- Only the native views let us paint fonts/colors onto the live text (`NSTextStorage`).
- **TextKit 2** lays out only the visible portion ("viewport layout"), so scrolling a
  huge note is smooth.
- Re-highlighting just the changed paragraph (via `NSString.paragraphRange`) instead of
  the whole document is what keeps typing instant in a 10,000-line note. This is the
  single most important performance decision in the app.

## Consequences
- ➕ Buttery, Apple-Notes-class editing; one highlighter shared by both platforms.
- ➖ More complex than `TextEditor`: we manage a `Coordinator` and an
  `NSTextStorageDelegate`. Documented in `learn/03-textkit2-and-editing.md`.
- ➖ The highlighter is line/paragraph-based, so multi-line constructs (e.g. a fenced
  code block's shared background) aren't fully tracked yet. Inline + per-line styling
  works. Listed as a future polish item.
