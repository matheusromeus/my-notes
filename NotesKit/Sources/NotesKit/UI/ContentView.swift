import SwiftUI

/// The whole app screen: a three-column layout (folders | notes | editor),
/// which is exactly how Apple Notes and Mail are built on both platforms.
public struct ContentView: View {
    @State private var model = NotesModel()
    @Environment(\.scenePhase) private var scenePhase

    // One highlighter for the session (it pre-compiles regexes once).
    private let highlighter = MarkdownHighlighter()

    public init() {}

    public var body: some View {
        NavigationSplitView {
            SidebarView(model: model)
                .navigationTitle("Folders")
        } content: {
            NoteListView(model: model)
        } detail: {
            EditorPane(model: model, highlighter: highlighter)
        }
        .task { await model.load() }
        .onChange(of: scenePhase) { _, phase in
            // Save when the app is backgrounded / loses focus.
            if phase != .active {
                Task { await model.flushSave() }
            }
        }
    }
}

/// Left column: the folder tree.
struct SidebarView: View {
    @Bindable var model: NotesModel

    var body: some View {
        List(selection: $model.selectedFolder) {
            if let root = model.root {
                OutlineGroup([root], id: \.id, children: \.subfoldersOptional) { folder in
                    Label(folder.url == root.url ? "All Notes" : folder.name,
                          systemImage: folder.url == root.url ? "tray.full" : "folder")
                        .tag(folder.url)
                }
            }
        }
        .toolbar {
            Button {
                Task { await model.newFolder() }
            } label: {
                Label("New Folder", systemImage: "folder.badge.plus")
            }
        }
    }
}

/// Middle column: notes in the selected folder.
struct NoteListView: View {
    @Bindable var model: NotesModel

    var body: some View {
        List(selection: $model.selectedNote) {
            ForEach(model.visibleNotes) { note in
                VStack(alignment: .leading, spacing: 2) {
                    Text(note.title).font(.headline).lineLimit(1)
                    Text(note.modified, format: .dateTime.day().month().year())
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding(.vertical, 2)
                .tag(note)
                .contextMenu {
                    Button(role: .destructive) {
                        Task { await model.delete(note) }
                    } label: {
                        Label("Delete", systemImage: "trash")
                    }
                }
            }
        }
        .searchable(text: $model.search, placement: .sidebar, prompt: "Search notes")
        .navigationTitle("Notes")
        .onChange(of: model.selectedNote) { _, note in
            if let note { Task { await model.open(note) } }
        }
        .toolbar {
            Button {
                Task { await model.newNote() }
            } label: {
                Label("New Note", systemImage: "square.and.pencil")
            }
        }
    }
}

/// Right column: the markdown editor (or an empty state).
struct EditorPane: View {
    @Bindable var model: NotesModel
    let highlighter: MarkdownHighlighter

    var body: some View {
        Group {
            if model.selectedNote != nil {
                MarkdownEditor(text: $model.noteText, highlighter: highlighter)
                    .onChange(of: model.noteText) { _, _ in
                        model.textChanged()
                    }
            } else {
                ContentUnavailableView(
                    "No Note Selected",
                    systemImage: "note.text",
                    description: Text("Pick a note, or create one with the pencil button.")
                )
            }
        }
        .navigationTitle(model.selectedNote?.title ?? "Notes")
    }
}
