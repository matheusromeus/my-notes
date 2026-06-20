import SwiftUI

#if os(macOS)
import AppKit
#else
import UIKit
#endif

/// A SwiftUI view that wraps the *native* text view (NSTextView on macOS,
/// UITextView on iOS) running on TextKit 2.
///
/// Why not SwiftUI's built-in `TextEditor`? It can't style text in place and
/// stutters on long documents. The native views give us the buttery, Apple-Notes
/// feel and let our `MarkdownHighlighter` paint styles as you type.
///
/// `*Representable` is the bridge: SwiftUI builds and updates an AppKit/UIKit
/// view, and a `Coordinator` carries the delegate callbacks back to us.

#if os(macOS)

public struct MarkdownEditor: NSViewRepresentable {
    @Binding var text: String
    let highlighter: MarkdownHighlighter

    public init(text: Binding<String>, highlighter: MarkdownHighlighter) {
        self._text = text
        self.highlighter = highlighter
    }

    public func makeCoordinator() -> Coordinator { Coordinator(self) }

    public func makeNSView(context: Context) -> NSScrollView {
        // `usingTextLayoutManager: true` opts into TextKit 2 (viewport-based
        // layout → only on-screen text is laid out → smooth scrolling).
        let textView = NSTextView(usingTextLayoutManager: true)
        textView.delegate = context.coordinator
        textView.textStorage?.delegate = context.coordinator
        textView.isRichText = false
        textView.allowsUndo = true
        textView.font = highlighter.theme.bodyFont
        textView.textContainerInset = NSSize(width: 28, height: 24)
        textView.isVerticallyResizable = true
        textView.isHorizontallyResizable = false
        textView.autoresizingMask = [.width]
        textView.textContainer?.widthTracksTextView = true
        textView.string = text
        if let storage = textView.textStorage {
            highlighter.highlightAll(storage)
        }
        context.coordinator.textView = textView

        let scroll = NSScrollView()
        scroll.documentView = textView
        scroll.hasVerticalScroller = true
        scroll.drawsBackground = true
        return scroll
    }

    public func updateNSView(_ nsView: NSScrollView, context: Context) {
        guard let textView = context.coordinator.textView else { return }
        // Only push text in when it changed externally (e.g. switching notes),
        // otherwise we'd fight the user's typing.
        if textView.string != text {
            textView.string = text
            if let storage = textView.textStorage {
                highlighter.highlightAll(storage)
            }
        }
    }

    public final class Coordinator: NSObject, NSTextViewDelegate, NSTextStorageDelegate {
        let parent: MarkdownEditor
        weak var textView: NSTextView?

        init(_ parent: MarkdownEditor) { self.parent = parent }

        public func textDidChange(_ notification: Notification) {
            guard let textView else { return }
            parent.text = textView.string
        }

        // Called after the text buffer is edited — the ideal place to re-style
        // just the changed range. Attribute-only fixups here are safe.
        public func textStorage(
            _ textStorage: NSTextStorage,
            didProcessEditing editedMask: NSTextStorageEditActions,
            range editedRange: NSRange,
            changeInLength delta: Int
        ) {
            guard editedMask.contains(.editedCharacters) else { return }
            parent.highlighter.highlight(textStorage, editedRange: editedRange)
        }
    }
}

#else

public struct MarkdownEditor: UIViewRepresentable {
    @Binding var text: String
    let highlighter: MarkdownHighlighter

    public init(text: Binding<String>, highlighter: MarkdownHighlighter) {
        self._text = text
        self.highlighter = highlighter
    }

    public func makeCoordinator() -> Coordinator { Coordinator(self) }

    public func makeUIView(context: Context) -> UITextView {
        let textView = UITextView(usingTextLayoutManager: true) // TextKit 2
        textView.delegate = context.coordinator
        textView.textStorage.delegate = context.coordinator
        textView.font = highlighter.theme.bodyFont
        textView.backgroundColor = .clear
        textView.textContainerInset = UIEdgeInsets(top: 16, left: 14, bottom: 16, right: 14)
        textView.alwaysBounceVertical = true
        textView.keyboardDismissMode = .interactive
        textView.autocorrectionType = .default
        textView.text = text
        highlighter.highlightAll(textView.textStorage)
        context.coordinator.textView = textView
        return textView
    }

    public func updateUIView(_ uiView: UITextView, context: Context) {
        if uiView.text != text {
            uiView.text = text
            highlighter.highlightAll(uiView.textStorage)
        }
    }

    public final class Coordinator: NSObject, UITextViewDelegate, NSTextStorageDelegate {
        let parent: MarkdownEditor
        weak var textView: UITextView?

        init(_ parent: MarkdownEditor) { self.parent = parent }

        public func textViewDidChange(_ textView: UITextView) {
            parent.text = textView.text
        }

        public func textStorage(
            _ textStorage: NSTextStorage,
            didProcessEditing editedMask: NSTextStorage.EditActions,
            range editedRange: NSRange,
            changeInLength delta: Int
        ) {
            guard editedMask.contains(.editedCharacters) else { return }
            parent.highlighter.highlight(textStorage, editedRange: editedRange)
        }
    }
}

#endif
