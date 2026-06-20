import Foundation

#if os(macOS)
import AppKit
/// One name for "the OS font type" so shared code works on both platforms.
public typealias PlatformFont = NSFont
public typealias PlatformColor = NSColor
#else
import UIKit
public typealias PlatformFont = UIFont
public typealias PlatformColor = UIColor
#endif

/// macOS (AppKit) and iOS (UIKit) spell their system colors differently.
/// These little shims give us one spelling that compiles on both.
extension PlatformColor {
    static var labelCompat: PlatformColor {
        #if os(macOS)
        return .labelColor
        #else
        return .label
        #endif
    }
    static var secondaryLabelCompat: PlatformColor {
        #if os(macOS)
        return .secondaryLabelColor
        #else
        return .secondaryLabel
        #endif
    }
    static var tertiaryLabelCompat: PlatformColor {
        #if os(macOS)
        return .tertiaryLabelColor
        #else
        return .tertiaryLabel
        #endif
    }
    static var linkCompat: PlatformColor {
        #if os(macOS)
        return .linkColor
        #else
        return .link
        #endif
    }
    static var codeBackgroundCompat: PlatformColor {
        #if os(macOS)
        return .controlBackgroundColor
        #else
        return .secondarySystemBackground
        #endif
    }
}

/// Fonts, colors and sizes used to render markdown. Tweak here to restyle.
/// (Not `Sendable`: it holds AppKit/UIKit fonts and only ever runs on the main thread.)
public struct MarkdownTheme {
    public var baseSize: CGFloat
    public var bodyFont: PlatformFont
    public var monoFont: PlatformFont
    public var textColor: PlatformColor
    /// Color for syntax characters like `#`, `**`, `` ` `` — dimmed, Bear-style.
    public var markerColor: PlatformColor
    public var linkColor: PlatformColor
    public var codeBackground: PlatformColor

    public init(
        baseSize: CGFloat,
        bodyFont: PlatformFont,
        monoFont: PlatformFont,
        textColor: PlatformColor,
        markerColor: PlatformColor,
        linkColor: PlatformColor,
        codeBackground: PlatformColor
    ) {
        self.baseSize = baseSize
        self.bodyFont = bodyFont
        self.monoFont = monoFont
        self.textColor = textColor
        self.markerColor = markerColor
        self.linkColor = linkColor
        self.codeBackground = codeBackground
    }

    public static var standard: MarkdownTheme {
        let size: CGFloat = 17
        return MarkdownTheme(
            baseSize: size,
            bodyFont: .systemFont(ofSize: size),
            monoFont: .monospacedSystemFont(ofSize: size - 1, weight: .regular),
            textColor: .labelCompat,
            markerColor: .tertiaryLabelCompat,
            linkColor: .linkCompat,
            codeBackground: .codeBackgroundCompat
        )
    }

    /// Heading font for levels 1...6 (level 1 biggest).
    public func headingFont(level: Int) -> PlatformFont {
        let sizes: [CGFloat] = [30, 25, 22, 20, 18, 17]
        let s = sizes[min(max(level, 1), 6) - 1]
        return FontTraits.with(.systemFont(ofSize: s), bold: true, italic: false)
    }
}

/// Helpers to add bold/italic to a font — again, different APIs per platform.
enum FontTraits {
    static func with(_ font: PlatformFont, bold: Bool, italic: Bool) -> PlatformFont {
        #if os(macOS)
        var mask: NSFontTraitMask = []
        if bold { mask.insert(.boldFontMask) }
        if italic { mask.insert(.italicFontMask) }
        guard !mask.isEmpty else { return font }
        return NSFontManager.shared.convert(font, toHaveTrait: mask)
        #else
        var traits = font.fontDescriptor.symbolicTraits
        if bold { traits.insert(.traitBold) }
        if italic { traits.insert(.traitItalic) }
        guard let desc = font.fontDescriptor.withSymbolicTraits(traits) else { return font }
        return UIFont(descriptor: desc, size: font.pointSize)
        #endif
    }
}
