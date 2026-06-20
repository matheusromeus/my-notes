import Foundation
import SwiftUI

/// The app's single source of truth for the UI.
///
/// `@Observable` means SwiftUI automatically re-draws any view that reads these
/// properties when they change. `@MainActor` means all of this runs on the main
/// (UI) thread — safe for driving the interface. Disk work is handed off to the
/// `FileStore` actor via `await`.
@MainActor
@Observable
public final class NotesModel {
    public let store: FileStore

    /// The whole folder tree (root + everything inside).
    public var root: FolderNode?
    /// Which folder is selected in the sidebar.
    public var selectedFolder: URL?
    /// Which note is selected in the list.
    public var selectedNote: NoteFile?
    /// The text currently shown in the editor.
    public var noteText: String = ""
    /// Search box contents.
    public var search: String = ""

    /// Holds the pending debounced save so we can cancel + reschedule it.
    private var saveTask: Task<Void, Never>?
    /// The file the editor text belongs to (so a late save can't hit the wrong file).
    private var loadedNoteURL: URL?

    public init(store: FileStore = FileStore()) {
        self.store = store
    }

    // MARK: - Loading

    public func load() async {
        let tree = await store.loadTree()
        root = tree
        if selectedFolder == nil { selectedFolder = tree.url }
    }

    /// The folder node currently selected (defaults to root).
    public var currentFolderNode: FolderNode? {
        guard let root else { return nil }
        return find(root, url: selectedFolder ?? root.url)
    }

    private func find(_ node: FolderNode, url: URL) -> FolderNode? {
        if node.url == url { return node }
        for sub in node.subfolders {
            if let hit = find(sub, url: url) { return hit }
        }
        return nil
    }

    /// Notes to show in the list, after folder + search filtering.
    public var visibleNotes: [NoteFile] {
        guard let node = currentFolderNode else { return [] }
        // When searching, look through all sub-folders too.
        let base = search.isEmpty ? node.notes : node.allNotes
        guard !search.isEmpty else { return base }
        let q = search.lowercased()
        return base.filter { $0.title.lowercased().contains(q) }
    }

    // MARK: - Opening / editing

    public func open(_ note: NoteFile) async {
        await flushSave()                // save the previous note first
        selectedNote = note
        loadedNoteURL = note.url
        noteText = (try? await store.read(note.url)) ?? ""
    }

    /// Called whenever the editor text changes. Saves are *debounced*: we wait
    /// 0.5s of no typing before writing, so we don't hit the disk on every keystroke.
    public func textChanged() {
        guard let url = loadedNoteURL else { return }
        saveTask?.cancel()
        let text = noteText
        saveTask = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(500))
            guard !Task.isCancelled else { return }
            try? await self?.store.write(text, to: url)
        }
    }

    /// Force any pending save to happen now (on note switch, app backgrounding).
    public func flushSave() async {
        saveTask?.cancel()
        saveTask = nil
        if let url = loadedNoteURL {
            try? await store.write(noteText, to: url)
        }
    }

    // MARK: - Mutations

    public func newNote() async {
        guard let folder = selectedFolder ?? root?.url else { return }
        guard let note = try? await store.createNote(in: folder, title: "Untitled") else { return }
        await load()
        await open(note)
    }

    public func newFolder() async {
        guard let parent = selectedFolder ?? root?.url else { return }
        _ = try? await store.createFolder(in: parent, name: "New Folder")
        await load()
    }

    public func delete(_ note: NoteFile) async {
        try? await store.trash(note.url)
        if selectedNote?.url == note.url {
            selectedNote = nil
            noteText = ""
            loadedNoteURL = nil
        }
        await load()
    }
}
