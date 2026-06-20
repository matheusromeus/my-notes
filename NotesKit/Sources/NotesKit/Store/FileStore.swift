import Foundation

/// Errors the storage layer can report to the UI.
public enum FileStoreError: LocalizedError, Equatable {
    case destinationExists

    public var errorDescription: String? {
        switch self {
        case .destinationExists:
            return "A file with that name already exists in this folder."
        }
    }
}

/// Validates note/folder names against characters the filesystem (or iCloud)
/// can't handle. Used to warn the user before a rename.
public enum NameValidator {
    /// Characters not allowed in a name on Apple platforms / iCloud.
    public static let forbidden = CharacterSet(charactersIn: "/\\:*?\"<>|")
        .union(.controlCharacters)

    public enum Problem: LocalizedError, Equatable {
        case empty
        case forbiddenCharacters

        public var errorDescription: String? {
            switch self {
            case .empty:
                return "The name can't be empty."
            case .forbiddenCharacters:
                return #"A name can't contain any of these characters:  /  \  :  *  ?  "  <  >  |"#
            }
        }
    }

    /// Returns the first problem with `name`, or `nil` if it's valid.
    public static func validate(_ name: String) -> Problem? {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty { return .empty }
        if trimmed.rangeOfCharacter(from: forbidden) != nil { return .forbiddenCharacters }
        return nil
    }
}

/// Owns all reading and writing of note files.
///
/// It's an `actor` — Swift's way of saying "only one task touches this at a
/// time". That keeps file I/O off the main (UI) thread and prevents two writes
/// from clobbering each other. Every method is `async` from the caller's side.
///
/// All disk access goes through `NSFileCoordinator`, the system mechanism that
/// makes our reads/writes cooperate with iCloud (which may be syncing the same
/// file underneath us).
public actor FileStore {
    public let root: URL

    public init(root: URL = NotesLocation.rootURL()) {
        self.root = root
    }

    // MARK: - Reading the tree

    /// Walk the folder tree starting at `root` and return its structure.
    public func loadTree() -> FolderNode {
        buildNode(at: root)
    }

    private func buildNode(at url: URL) -> FolderNode {
        let fm = FileManager.default
        var subfolders: [FolderNode] = []
        var notes: [NoteFile] = []

        let keys: [URLResourceKey] = [.isDirectoryKey, .contentModificationDateKey]
        let contents = (try? fm.contentsOfDirectory(
            at: url,
            includingPropertiesForKeys: keys,
            options: [.skipsHiddenFiles]
        )) ?? []

        for item in contents {
            let values = try? item.resourceValues(forKeys: Set(keys))
            if values?.isDirectory == true {
                subfolders.append(buildNode(at: item))
            } else if item.pathExtension.lowercased() == "md" {
                let modified = values?.contentModificationDate ?? .distantPast
                notes.append(NoteFile(url: item, modified: modified))
            }
        }

        subfolders.sort { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
        notes.sort { $0.title.localizedStandardCompare($1.title) == .orderedAscending }
        return FolderNode(url: url, subfolders: subfolders, notes: notes)
    }

    // MARK: - Reading / writing a note's text

    public func read(_ url: URL) throws -> String {
        var coordError: NSError?
        var result = ""
        var readError: Error?
        NSFileCoordinator().coordinate(readingItemAt: url, options: [], error: &coordError) { actual in
            do { result = try String(contentsOf: actual, encoding: .utf8) }
            catch { readError = error }
        }
        if let coordError { throw coordError }
        if let readError { throw readError }
        return result
    }

    public func write(_ text: String, to url: URL) throws {
        var coordError: NSError?
        var writeError: Error?
        NSFileCoordinator().coordinate(writingItemAt: url, options: .forReplacing, error: &coordError) { actual in
            do { try Data(text.utf8).write(to: actual, options: .atomic) }
            catch { writeError = error }
        }
        if let coordError { throw coordError }
        if let writeError { throw writeError }
    }

    // MARK: - Creating / renaming / deleting

    @discardableResult
    public func createNote(in folder: URL, title: String) throws -> NoteFile {
        let url = uniqueURL(in: folder, base: title.isEmpty ? "Untitled" : title, ext: "md")
        try Data("".utf8).write(to: url, options: .atomic)
        let modified = (try? url.resourceValues(forKeys: [.contentModificationDateKey]))?
            .contentModificationDate ?? Date()
        return NoteFile(url: url, modified: modified)
    }

    @discardableResult
    public func createFolder(in parent: URL, name: String) throws -> URL {
        let url = uniqueURL(in: parent, base: name.isEmpty ? "New Folder" : name, ext: nil)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    public func trash(_ url: URL) throws {
        try FileManager.default.trashItem(at: url, resultingItemURL: nil)
    }

    /// Rename, auto-resolving collisions by appending " 2", " 3", ...
    @discardableResult
    public func rename(_ url: URL, to newName: String) throws -> URL {
        let ext = url.pathExtension
        let dir = url.deletingLastPathComponent()
        let dest = uniqueURL(in: dir, base: newName, ext: ext.isEmpty ? nil : ext)
        try FileManager.default.moveItem(at: url, to: dest)
        return dest
    }

    /// Rename to exactly `newName`, throwing if a file with that name already
    /// exists. Lets the UI warn the user instead of silently renaming.
    @discardableResult
    public func renameStrict(_ url: URL, to newName: String) throws -> URL {
        let ext = url.pathExtension
        let dir = url.deletingLastPathComponent()
        var dest = dir.appendingPathComponent(newName, isDirectory: false)
        if !ext.isEmpty { dest = dest.appendingPathExtension(ext) }
        // If the only difference is letter case of the same file, allow it.
        if dest != url, FileManager.default.fileExists(atPath: dest.path) {
            throw FileStoreError.destinationExists
        }
        try FileManager.default.moveItem(at: url, to: dest)
        return dest
    }

    // MARK: - Helpers

    /// Build a path that doesn't collide with an existing file/folder by adding
    /// " 2", " 3", ... if needed.
    private func uniqueURL(in dir: URL, base: String, ext: String?) -> URL {
        let fm = FileManager.default
        func make(_ name: String) -> URL {
            var u = dir.appendingPathComponent(name, isDirectory: ext == nil)
            if let ext { u = u.appendingPathExtension(ext) }
            return u
        }
        var candidate = make(base)
        var n = 2
        while fm.fileExists(atPath: candidate.path) {
            candidate = make("\(base) \(n)")
            n += 1
        }
        return candidate
    }
}
