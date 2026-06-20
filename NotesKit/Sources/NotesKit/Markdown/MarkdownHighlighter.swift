import Foundation

#if os(macOS)
import AppKit
#else
import UIKit
#endif

/// Styles markdown *in place* inside the editor's text storage.
///
/// The key trick for smoothness: when you type, we only re-style the paragraph
/// you touched — never the whole document. So a 10,000-line note stays fast.
///
/// `NSTextStorage` is the shared text buffer behind both `NSTextView` (macOS)
/// and `UITextView` (iOS). Setting attributes (font/color) on it does NOT change
/// the underlying characters, so applying styles is cheap and loop-safe.
public final class MarkdownHighlighter {
    public let theme: MarkdownTheme

    public init(theme: MarkdownTheme = .standard) {
        self.theme = theme
    }

    // Pre-compiled regexes for inline styling. Compiling once is much faster.
    private let bold = try! NSRegularExpression(pattern: #"\*\*([^*\n]+)\*\*"#)
    private let italic = try! NSRegularExpression(pattern: #"_([^_\n]+)_"#)
    private let code = try! NSRegularExpression(pattern: #"`([^`\n]+)`"#)
    private let strike = try! NSRegularExpression(pattern: #"~~([^~\n]+)~~"#)
    private let link = try! NSRegularExpression(pattern: #"\[([^\]\n]+)\]\(([^)\n]+)\)"#)

    // MARK: - Entry points

    /// Re-style only the paragraph(s) overlapping `editedRange`. Call on every edit.
    public func highlight(_ storage: NSTextStorage, editedRange: NSRange) {
        let ns = storage.string as NSString
        guard ns.length > 0 else { return }
        let safe = NSRange(location: min(editedRange.location, ns.length),
                           length: min(editedRange.length, ns.length - min(editedRange.location, ns.length)))
        let para = ns.paragraphRange(for: safe)
        style(range: para, storage: storage, ns: ns)
    }

    /// Re-style the whole document. Call once when a note is loaded.
    public func highlightAll(_ storage: NSTextStorage) {
        let ns = storage.string as NSString
        guard ns.length > 0 else { return }
        style(range: NSRange(location: 0, length: ns.length), storage: storage, ns: ns)
    }

    // MARK: - Core

    private func style(range: NSRange, storage: NSTextStorage, ns: NSString) {
        storage.beginEditing()
        defer { storage.endEditing() }

        // 1. Reset everything in range to plain body text. setAttributes wipes
        //    any stale styling so we start from a clean slate.
        storage.setAttributes([
            .font: theme.bodyFont,
            .foregroundColor: theme.textColor,
        ], range: range)

        // 2. Block-level styling, line by line (headings, lists, quotes, fences).
        ns.enumerateSubstrings(in: range, options: [.byLines]) { _, lineRange, _, _ in
            self.styleLine(lineRange, storage: storage, ns: ns)
        }

        // 3. Inline styling across the whole range (bold, italic, code, links...).
        styleInline(range, storage: storage, ns: ns)
    }

    private func styleLine(_ lineRange: NSRange, storage: NSTextStorage, ns: NSString) {
        let line = ns.substring(with: lineRange)

        // Heading: #, ##, ... up to ######
        if let hashes = leadingHashes(line) {
            storage.addAttribute(.font, value: theme.headingFont(level: hashes), range: lineRange)
            // dim the "### " marker
            let markerLen = min(hashes + 1, lineRange.length)
            dim(NSRange(location: lineRange.location, length: markerLen), storage)
            return
        }

        // Blockquote: > text
        if let q = line.firstIndex(where: { !$0.isWhitespace }), line[q] == ">" {
            storage.addAttribute(.foregroundColor, value: theme.markerColor, range: lineRange)
            return
        }

        // Code fence line: ``` or ~~~
        let trimmed = line.trimmingCharacters(in: .whitespaces)
        if trimmed.hasPrefix("```") || trimmed.hasPrefix("~~~") {
            storage.addAttribute(.font, value: theme.monoFont, range: lineRange)
            dim(lineRange, storage)
            return
        }

        // Bullet list: -, *, + followed by a space → dim just the marker
        if let markerRange = bulletMarkerRange(line, lineStart: lineRange.location) {
            dim(markerRange, storage)
        }
        // Numbered list: 1. 2. ... → dim the "1." marker
        if let numRange = numberedMarkerRange(line, lineStart: lineRange.location) {
            dim(numRange, storage)
        }
    }

    private func styleInline(_ range: NSRange, storage: NSTextStorage, ns: NSString) {
        // Inline code first (so we don't bold inside code spans visually).
        apply(code, in: range, ns: ns) { full, _ in
            storage.addAttribute(.font, value: self.theme.monoFont, range: full)
            storage.addAttribute(.backgroundColor, value: self.theme.codeBackground, range: full)
            self.dim(NSRange(location: full.location, length: 1), storage)
            self.dim(NSRange(location: NSMaxRange(full) - 1, length: 1), storage)
        }

        apply(bold, in: range, ns: ns) { full, _ in
            self.addTrait(bold: true, italic: false, range: full, storage: storage)
            self.dim(NSRange(location: full.location, length: 2), storage)
            self.dim(NSRange(location: NSMaxRange(full) - 2, length: 2), storage)
        }

        apply(italic, in: range, ns: ns) { full, _ in
            self.addTrait(bold: false, italic: true, range: full, storage: storage)
            self.dim(NSRange(location: full.location, length: 1), storage)
            self.dim(NSRange(location: NSMaxRange(full) - 1, length: 1), storage)
        }

        apply(strike, in: range, ns: ns) { full, _ in
            storage.addAttribute(.strikethroughStyle, value: NSUnderlineStyle.single.rawValue, range: full)
            self.dim(NSRange(location: full.location, length: 2), storage)
            self.dim(NSRange(location: NSMaxRange(full) - 2, length: 2), storage)
        }

        apply(link, in: range, ns: ns) { full, match in
            // [text](url): color the visible text, dim the brackets + url.
            if match.numberOfRanges >= 2 {
                let textRange = match.range(at: 1)
                storage.addAttribute(.foregroundColor, value: self.theme.linkColor, range: textRange)
            }
            // dim everything that isn't the visible text
            self.dim(NSRange(location: full.location, length: 1), storage) // [
            if match.numberOfRanges >= 2 {
                let textEnd = NSMaxRange(match.range(at: 1))
                self.dim(NSRange(location: textEnd, length: NSMaxRange(full) - textEnd), storage) // ](url)
            }
        }
    }

    // MARK: - Small helpers

    private func dim(_ range: NSRange, _ storage: NSTextStorage) {
        guard range.length > 0, NSMaxRange(range) <= storage.length else { return }
        storage.addAttribute(.foregroundColor, value: theme.markerColor, range: range)
    }

    private func addTrait(bold: Bool, italic: Bool, range: NSRange, storage: NSTextStorage) {
        // Preserve the existing font size while adding bold/italic.
        let current = (storage.attribute(.font, at: range.location, effectiveRange: nil) as? PlatformFont) ?? theme.bodyFont
        storage.addAttribute(.font, value: FontTraits.with(current, bold: bold, italic: italic), range: range)
    }

    private func apply(
        _ regex: NSRegularExpression,
        in range: NSRange,
        ns: NSString,
        _ body: (_ fullRange: NSRange, _ match: NSTextCheckingResult) -> Void
    ) {
        regex.enumerateMatches(in: ns as String, options: [], range: range) { match, _, _ in
            guard let match else { return }
            body(match.range, match)
        }
    }

    /// Number of leading `#` if this line is a heading (1–6), else nil.
    private func leadingHashes(_ line: String) -> Int? {
        var count = 0
        for ch in line {
            if ch == "#" { count += 1 } else { break }
        }
        guard count >= 1, count <= 6 else { return nil }
        // Must be followed by a space (or be the whole line).
        let after = line.index(line.startIndex, offsetBy: count)
        if after == line.endIndex || line[after] == " " { return count }
        return nil
    }

    private func bulletMarkerRange(_ line: String, lineStart: Int) -> NSRange? {
        let chars = Array(line)
        var i = 0
        while i < chars.count, chars[i] == " " || chars[i] == "\t" { i += 1 }
        guard i < chars.count, "-*+".contains(chars[i]),
              i + 1 < chars.count, chars[i + 1] == " " else { return nil }
        return NSRange(location: lineStart + i, length: 1)
    }

    private func numberedMarkerRange(_ line: String, lineStart: Int) -> NSRange? {
        let chars = Array(line)
        var i = 0
        while i < chars.count, chars[i] == " " || chars[i] == "\t" { i += 1 }
        var digits = 0
        while i + digits < chars.count, chars[i + digits].isNumber { digits += 1 }
        guard digits > 0, i + digits < chars.count, chars[i + digits] == "." else { return nil }
        return NSRange(location: lineStart + i, length: digits + 1)
    }
}
