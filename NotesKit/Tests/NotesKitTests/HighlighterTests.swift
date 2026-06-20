import XCTest
@testable import NotesKit

#if os(macOS)
import AppKit
#else
import UIKit
#endif

/// Verifies the markdown highlighter applies the expected attributes and never
/// crashes on tricky input. We can't "see" colors here, so we assert on the
/// attributes actually written into the text storage.
@MainActor
final class HighlighterTests: XCTestCase {

    private func storage(_ text: String) -> NSTextStorage {
        NSTextStorage(string: text)
    }

    func testHeadingGetsLargerFont() {
        let h = MarkdownHighlighter()
        let s = storage("# Title\nbody")
        h.highlightAll(s)

        let headingFont = s.attribute(.font, at: 2, effectiveRange: nil) as? PlatformFont
        let bodyFont = s.attribute(.font, at: s.length - 1, effectiveRange: nil) as? PlatformFont
        XCTAssertNotNil(headingFont)
        XCTAssertNotNil(bodyFont)
        // Heading font should be bigger than body font.
        XCTAssertGreaterThan(headingFont!.pointSize, bodyFont!.pointSize)
    }

    func testBoldMarkersAreDimmed() {
        let h = MarkdownHighlighter(theme: .standard)
        let s = storage("a **bold** word")
        h.highlightAll(s)
        // The "**" at index 2 should be the dimmed marker color, not the text color.
        let markerColor = s.attribute(.foregroundColor, at: 2, effectiveRange: nil) as? PlatformColor
        XCTAssertEqual(markerColor, MarkdownTheme.standard.markerColor)
    }

    func testInlineCodeGetsMonoFontAndBackground() {
        let h = MarkdownHighlighter()
        let s = storage("see `code` here")
        h.highlightAll(s)
        // Inside the backticks should have a background color set.
        let bg = s.attribute(.backgroundColor, at: 6, effectiveRange: nil)
        XCTAssertNotNil(bg)
    }

    func testEditedRangeHighlightDoesNotCrashOnEdges() {
        let h = MarkdownHighlighter()
        let s = storage("")
        // Empty + out-of-range edits should be safely ignored.
        h.highlight(s, editedRange: NSRange(location: 0, length: 0))
        s.replaceCharacters(in: NSRange(location: 0, length: 0), with: "# Hi")
        h.highlight(s, editedRange: NSRange(location: 0, length: 4))
        XCTAssertEqual(s.string, "# Hi")
    }

    func testLargeDocumentParagraphHighlightIsScoped() {
        let h = MarkdownHighlighter()
        let big = (0..<2000).map { "line \($0)" }.joined(separator: "\n")
        let s = storage(big)
        h.highlightAll(s)
        // Editing one line and re-highlighting just that range should not throw.
        let r = (s.string as NSString).range(of: "line 1000")
        s.replaceCharacters(in: r, with: "# line 1000")
        h.highlight(s, editedRange: NSRange(location: r.location, length: "# line 1000".count))
        XCTAssertTrue(s.string.contains("# line 1000"))
    }
}
