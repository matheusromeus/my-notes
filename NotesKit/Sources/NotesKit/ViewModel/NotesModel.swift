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
    /// Recreated when the user switches vault (its `root` is the chosen folder).
    public private(set) var store: FileStore
    /// The currently chosen vault (notes root) folder.
    public private(set) var vaultURL: URL

    /// The whole folder tree (root + everything inside).
    public var root: FolderNode?

    // MARK: - UI state for pickers / dialogs / alerts
    /// Drives the "Choose Vault…" folder picker.
    public var showVaultPicker = false
    /// The note currently being renamed (drives the rename dialog).
    public var renameTarget: NoteFile?
    /// Text bound to the rename dialog's field.
    public var renameText: String = ""
    /// A user-facing warning to show in an alert (duplicate / bad characters).
    public var alertMessage: String?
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

    public init(store: FileStore? = nil) {
        if let store {
            self.store = store
            self.vaultURL = store.root
        } else {
            // Use the saved vault if there is one, else the default location.
            let url = Vault.resolve() ?? NotesLocation.rootURL()
            self.vaultURL = url
            self.store = FileStore(root: url)
        }
    }

    // MARK: - Vault (choose the notes root folder)

    /// Switch to a user-chosen folder, remember it, and reload its `.md` files.
    public func chooseVault(_ url: URL) async {
        Vault.save(url)
        vaultURL = url
        store = FileStore(root: url)
        selectedFolder = url
        selectedNote = nil
        noteText = ""
        loadedNoteURL = nil
        root = nil
        await load()
    }

    /// Display name of the current vault (its folder name).
    public var vaultName: String { vaultURL.lastPathComponent }

    // MARK: - Loading

    public func load() async {
        let tree = await store.loadTree()
        root = tree
        if selectedFolder == nil { selectedFolder = tree.url }

        // Test affordance: launch with `-autoOpenFirst` to open the first note on
        // launch (used for automated screenshots/verification). No effect normally.
        if selectedNote == nil,
           ProcessInfo.processInfo.arguments.contains("-autoOpenFirst"),
           let first = visibleNotes.first {
            await open(first)
        }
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

    // MARK: - Rename (with validation + duplicate warning)

    /// Open the rename dialog for a note.
    public func beginRename(_ note: NoteFile) {
        renameTarget = note
        renameText = note.title
    }

    /// Validate and commit the rename. Sets `alertMessage` on any problem.
    public func commitRename() async {
        guard let target = renameTarget else { return }
        let newName = renameText.trimmingCharacters(in: .whitespacesAndNewlines)

        // Close the dialog first so its alert and any warning alert don't clash.
        renameTarget = nil

        // No-op if unchanged.
        if newName == target.title { return }

        // 1. Forbidden characters / empty name.
        if let problem = NameValidator.validate(newName) {
            alertMessage = problem.errorDescription
            return
        }

        // 2. Duplicate name in the same folder (nice message before we even try).
        let folderURL = target.url.deletingLastPathComponent()
        if let folder = root.flatMap({ find($0, url: folderURL) }) {
            let clash = folder.notes.contains {
                $0.url != target.url && $0.title.localizedCaseInsensitiveCompare(newName) == .orderedSame
            }
            if clash {
                alertMessage = "A note named “\(newName)” already exists in this folder."
                return
            }
        }

        // 3. Do it. renameStrict still guards against any race/missed clash.
        do {
            let newURL = try await store.renameStrict(target.url, to: newName)
            await load()
            if let renamed = root.flatMap({ findNote($0, url: newURL) }) {
                await open(renamed)
            }
        } catch {
            alertMessage = error.localizedDescription
        }
    }

    private func findNote(_ node: FolderNode, url: URL) -> NoteFile? {
        if let n = node.notes.first(where: { $0.url == url }) { return n }
        for sub in node.subfolders {
            if let hit = findNote(sub, url: url) { return hit }
        }
        return nil
    }
}
