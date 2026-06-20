import XCTest
@testable import NotesKit

/// Verifies the storage layer round-trips real files in a temp folder.
/// This is the "does the engine actually work" check we can run without any UI.
final class FileStoreTests: XCTestCase {

    private func tempRoot() -> URL {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("NotesKitTests-\(UUID().uuidString)", isDirectory: true)
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    func testCreateReadWriteTree() async throws {
        let root = tempRoot()
        defer { try? FileManager.default.removeItem(at: root) }
        let store = FileStore(root: root)

        // Create a note, write text, read it back.
        let note = try await store.createNote(in: root, title: "Hello")
        XCTAssertEqual(note.title, "Hello")
        try await store.write("# Hi\nbody", to: note.url)
        let text = try await store.read(note.url)
        XCTAssertEqual(text, "# Hi\nbody")

        // Create a subfolder with a nested note.
        let sub = try await store.createFolder(in: root, name: "Sub")
        _ = try await store.createNote(in: sub, title: "Nested")

        // The tree should reflect 1 top note, 1 subfolder, 1 nested note.
        let tree = await store.loadTree()
        XCTAssertEqual(tree.notes.count, 1)
        XCTAssertEqual(tree.subfolders.count, 1)
        XCTAssertEqual(tree.subfolders.first?.notes.count, 1)
        XCTAssertEqual(tree.allNotes.count, 2)
    }

    func testUniqueNamesDontCollide() async throws {
        let root = tempRoot()
        defer { try? FileManager.default.removeItem(at: root) }
        let store = FileStore(root: root)

        let a = try await store.createNote(in: root, title: "Untitled")
        let b = try await store.createNote(in: root, title: "Untitled")
        XCTAssertNotEqual(a.url, b.url) // second one becomes "Untitled 2.md"
    }

    func testRenameStrictRejectsDuplicate() async throws {
        let root = tempRoot()
        defer { try? FileManager.default.removeItem(at: root) }
        let store = FileStore(root: root)

        let a = try await store.createNote(in: root, title: "Alpha")
        _ = try await store.createNote(in: root, title: "Beta")

        // Renaming Alpha → Beta must fail (Beta already exists).
        do {
            _ = try await store.renameStrict(a.url, to: "Beta")
            XCTFail("expected destinationExists error")
        } catch let error as FileStoreError {
            XCTAssertEqual(error, .destinationExists)
        }

        // Renaming to a free name works.
        let renamed = try await store.renameStrict(a.url, to: "Gamma")
        XCTAssertEqual(renamed.lastPathComponent, "Gamma.md")
    }

    func testNameValidatorCatchesForbiddenAndEmpty() {
        XCTAssertEqual(NameValidator.validate(""), .empty)
        XCTAssertEqual(NameValidator.validate("   "), .empty)
        XCTAssertEqual(NameValidator.validate("a/b"), .forbiddenCharacters)
        XCTAssertEqual(NameValidator.validate("a:b"), .forbiddenCharacters)
        XCTAssertEqual(NameValidator.validate("with|pipe"), .forbiddenCharacters)
        XCTAssertNil(NameValidator.validate("Perfectly fine name"))
    }

    func testTrashRemovesNote() async throws {
        let root = tempRoot()
        defer { try? FileManager.default.removeItem(at: root) }
        let store = FileStore(root: root)

        let note = try await store.createNote(in: root, title: "Trash me")
        try await store.trash(note.url)
        let tree = await store.loadTree()
        XCTAssertEqual(tree.notes.count, 0)
    }
}
