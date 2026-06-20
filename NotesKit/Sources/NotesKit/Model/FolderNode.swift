import Foundation

/// A folder in the notes tree. Mirrors a real directory on disk.
///
/// A folder contains sub-folders and notes, so the whole tree is just
/// `FolderNode`s nested inside each other — exactly like Finder.
public struct FolderNode: Identifiable, Hashable, Sendable {
    public let url: URL
    public var subfolders: [FolderNode]
    public var notes: [NoteFile]

    public var id: URL { url }
    public var name: String { url.lastPathComponent }

    public init(url: URL, subfolders: [FolderNode] = [], notes: [NoteFile] = []) {
        self.url = url
        self.subfolders = subfolders
        self.notes = notes
    }

    /// SwiftUI's `OutlineGroup` wants `nil` (not an empty array) for leaves, so
    /// it knows whether to draw an expand arrow.
    public var subfoldersOptional: [FolderNode]? {
        subfolders.isEmpty ? nil : subfolders
    }

    /// Every note in this folder and all sub-folders, flattened. Used for search.
    public var allNotes: [NoteFile] {
        notes + subfolders.flatMap(\.allNotes)
    }
}
