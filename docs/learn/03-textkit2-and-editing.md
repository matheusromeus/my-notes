# 03 — The live markdown editor (TextKit 2)

This is the most important — and most advanced — part of the app. Take it slowly.

## What we're building
A single editor where markdown is styled *as you type*: `# Heading` is big, `**bold**`
is bold, the `#`/`**` markers are dimmed. No preview pane. And it stays smooth even in a
very long note.

## Why not SwiftUI's `TextEditor`?
`TextEditor` only handles plain text — it can't color/resize parts of the text live,
and it bogs down on big documents. So we wrap Apple's real text engine instead
(ADR 0003).

## The pieces

### TextKit — the text engine
"TextKit" is the system that turns characters into laid-out, drawn text. The current
version, **TextKit 2**, only lays out the part of the document that's on screen
("viewport layout"). That's why scrolling a 10,000-line note stays smooth. We opt in
with `NSTextView(usingTextLayoutManager: true)` / `UITextView(usingTextLayoutManager: true)`.

### `NSTextStorage` — the styled text buffer
This holds your characters **plus their attributes** (font, color, etc.). Changing an
attribute (making a range bold) does *not* change the characters, so styling is cheap
and won't cause infinite edit loops.

### Bridging into SwiftUI — `MarkdownEditor.swift`
SwiftUI can't host an `NSTextView` directly, so we use `NSViewRepresentable` (macOS) /
`UIViewRepresentable` (iOS):
- `makeNSView/makeUIView` builds the text view once.
- `updateNSView/updateUIView` pushes new text in *only* when it changed externally
  (like switching notes) — otherwise it would fight your typing.
- A **`Coordinator`** receives delegate callbacks from the text view.

### Two callbacks the Coordinator handles
1. **Text changed** (`textDidChange` / `textViewDidChange`): copy the new text back into
   `model.noteText` (which triggers the debounced save).
2. **Storage edited** (`textStorage(_:didProcessEditing:range:changeInLength:)`): the
   perfect moment to re-apply styles. We call the highlighter here with the exact range
   that changed.

## The performance trick — re-style only what changed
`MarkdownHighlighter` (in `Markdown/`) never restyles the whole document on each
keystroke. It takes the edited range, expands it to the surrounding **paragraph**
(`NSString.paragraphRange(for:)`), and restyles just that. Typing in line 8,000 only
touches line 8,000. This single idea is what makes it feel instant.

How one paragraph is styled:
1. **Reset** the range to plain body text (`setAttributes` wipes old styling).
2. **Block styling**, line by line: headings (`#`), blockquotes (`>`), code fences
   (```` ``` ````), and list markers (`-`, `1.`) — the markers get dimmed.
3. **Inline styling** with small regexes: `**bold**`, `_italic_`, `` `code` ``,
   `~~strike~~`, `[link](url)`. For each, the content is styled and the surrounding
   syntax characters are dimmed.

When a note first loads we call `highlightAll` once; after that, only per-paragraph
updates run.

## Known rough edge
Because styling is per-paragraph, a multi-line fenced code block doesn't yet share one
continuous background (each fence line is styled on its own). Inline and per-line
styling are solid. This is a noted future polish item (ADR 0003).

## Next
`learn/04-app-lifecycle.md` — startup and saving.
