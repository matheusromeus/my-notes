# 01 — Just enough Swift + SwiftUI to read our code

You don't need to be a Swift expert. Here are the ideas our code uses.

## Swift in 2 minutes
- `let` = constant, `var` = variable.
- `struct` = a **value type** (copied when passed around). Great for data. `NoteFile`
  and `FolderNode` are structs.
- `class` = a **reference type** (shared, one instance). `NotesModel` is a class because
  the whole UI shares one.
- `enum` = a fixed set of cases (or, like our `NotesLocation`, a neat namespace).
- `actor` = like a class, but it protects its data so only one task uses it at a time.
  `FileStore` is an actor — that's how we keep file I/O safe and off the UI thread.
- **Optionals** (`URL?`): a value that might be missing (`nil`). `if let x = maybe { }`
  unwraps it safely.
- **Protocols** (`Identifiable`, `Hashable`): capabilities a type promises. SwiftUI
  lists need `Identifiable` (a stable `id`) to track rows.

## Concurrency: async / await
- A function marked `async` may pause and resume later (e.g. while reading a file).
- `await` is "wait here for that async work, without freezing the app."
- `Task { ... }` starts a piece of async work. We use it in the UI to call into the
  `FileStore` actor, e.g. `Task { await model.newNote() }`.

## SwiftUI in 2 minutes
SwiftUI is **declarative**: you describe what the screen should look like for the
current state, and it re-draws when the state changes.

- A **View** is a struct with a `body` describing the UI. `ContentView` is our root.
- **State holders:**
  - `@State` — a view owns this value (e.g. our `ContentView` owns the `NotesModel`).
  - `@Observable` — marks a class whose property changes auto-update the UI. `NotesModel`
    is `@Observable`, so when `selectedNote` changes, the editor refreshes.
  - `@Bindable` — lets a child view create two-way `$bindings` to an `@Observable`
    object's properties (e.g. `$model.search` feeds the search box).
  - `Binding` (`$something`) — a two-way handle: read *and* write a value that lives
    elsewhere. The editor takes `$model.noteText`.
- `@MainActor` — "run this on the main thread," required for UI. `NotesModel` is
  `@MainActor`.

## Reading our `ContentView`
```swift
NavigationSplitView {
    SidebarView(model: model)      // column 1: folders
} content: {
    NoteListView(model: model)     // column 2: notes
} detail: {
    EditorPane(model: model, ...)  // column 3: the editor
}
.task { await model.load() }       // load the tree when the view appears
```
`NavigationSplitView` is the built-in three-column layout. On iPhone it automatically
collapses into a drill-down navigation stack — same code, different shape.

## Bridging to AppKit/UIKit
SwiftUI can't do everything (our editor needs a native text view). The bridges are
`NSViewRepresentable` (macOS) and `UIViewRepresentable` (iOS): you build/​update an
AppKit/UIKit view and route its callbacks through a `Coordinator`. See
`learn/03-textkit2-and-editing.md`.

## Next
`learn/02-icloud-and-files.md` — how notes are stored.
