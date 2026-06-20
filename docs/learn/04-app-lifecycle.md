# 04 — App lifecycle: how it starts and when it saves

## Where an app begins: `@main` and `App`
Every SwiftUI app has one entry point marked `@main`. Ours:
- macOS: `Apps/Mac/NotesMacApp.swift`
- iOS: `Apps/iOS/NotesiOSApp.swift`

```swift
@main
struct NotesMacApp: App {
    var body: some Scene {
        WindowGroup { ContentView() }   // a window containing our UI
    }
}
```
- `App` is the whole program. Its `body` returns **Scenes**.
- A **Scene** is a unit of UI the system manages. `WindowGroup` = a normal app window
  (on iPhone, the full screen). Inside it we put `ContentView`, the shared UI from
  `NotesKit`. Both apps use the *same* `ContentView` — that's the payoff of the shared
  package.

## Startup flow
1. System launches the app → creates the `WindowGroup` → shows `ContentView`.
2. `ContentView` has `.task { await model.load() }`. `.task` runs when the view first
   appears. `model.load()` asks `FileStore` to walk the notes folder and fills the
   sidebar/list.
3. You pick a note → `NoteListView`'s `.onChange(of: model.selectedNote)` calls
   `model.open(note)`, which reads the file's text into `model.noteText` → the editor
   shows it.

## When do we save?
Three moments (all in `NotesModel`):
1. **While typing:** every change schedules a **debounced** save 0.5s later
   (`textChanged()`), cancelling the previous one. So we write once you pause, not on
   every keystroke.
2. **When switching notes:** `open()` calls `flushSave()` first, writing the previous
   note immediately.
3. **When the app leaves the foreground:** `ContentView` watches `scenePhase`; when it
   becomes inactive/background it calls `flushSave()`.

`scenePhase` is SwiftUI's report of whether the app is `.active`, `.inactive`, or
`.background` — handy for "save before the user leaves."

## Why this matters
A notes app must never lose text. Debounce keeps it smooth; the flush-on-switch and
flush-on-background guarantee the latest text reaches disk before anything risky happens.

## Next
`learn/05-signing-and-running.md` — building and installing.
