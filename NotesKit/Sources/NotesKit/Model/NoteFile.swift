import Foundation

/// One markdown note = one `.md` file on disk.
///
/// This is a lightweight value type (a `struct`) — it just describes a file, it
/// doesn't hold the note's text. We read the text on demand from `FileStore`.
public struct NoteFile: Identifiable, Hashable, Sendable {
    /// The file's location on disk.
    public let url: URL
    /// When the file was last changed (used to sort + show "last edited").
    public let modified: Date

    /// SwiftUI lists need a stable identity per row; the URL is unique per file.
    public var id: URL { url }

    /// Filename without the `.md` extension — what we show in the UI.
    public var title: String { url.deletingPathExtension().lastPathComponent }

    public init(url: URL, modified: Date) {
        self.url = url
        self.modified = modified
    }
}
