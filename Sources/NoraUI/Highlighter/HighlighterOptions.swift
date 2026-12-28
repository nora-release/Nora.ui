import AppKit
import CodeKit
import SwiftUI

/// How a Highlighter's container is drawn.
public enum HighlighterVariant: String, CaseIterable, Sendable {
    /// The faint fill.
    case filled
    /// A hairline around the container surface.
    case outlined
    /// No surface, and the code unpadded.
    case borderless

    /// Whether the code sits inside padding.
    var padded: Bool {
        self != .borderless
    }
}

/// What `actionsRender` is told: the code, its language, the size its icons take, and the actions
/// the Highlighter would show by itself.
public struct HighlighterActionsContext {
    public let actionIconSize: ActionIconSize
    public let content: String
    public let language: String
    /// The copy button, or nothing when `copyable` is off.
    public let originalNode: CopyButton?
}

/// What `bodyRender` is told: the code, its language and the highlighted code the Highlighter
/// would show by itself.
public struct HighlighterBodyContext {
    public let content: String
    public let language: String
    public let originalNode: SyntaxHighlighter
}

/// LobeHub UI's language lookups: by id or alias, case ignored.
enum HighlighterLanguage {
    static let plaintext = "plaintext"

    /// The language's name, or Plaintext.
    static func displayName(_ input: String) -> String {
        CodeLanguage.matching(input)?.name ?? "Plaintext"
    }

    /// A file name of the language's, for its icon: `*.` and its first alias or its id.
    static func filename(_ input: String) -> String {
        guard !input.isEmpty else { return "Plaintext" }
        let language = CodeLanguage.matching(input)
        return "*.\(language?.aliases?.first ?? language?.id ?? "txt")"
    }
}

/// Shiki's colours and fonts, as SwiftUI text takes them.
@MainActor
enum HighlighterText {
    /// The code size LobeHub UI's `--lobe-highlighter-font-size` gives.
    static let fontSize: CGFloat = 12
    /// LobeHub UI's `--lobe-syntax-highlighter-line-gap`.
    static let lineGap: CGFloat = 4

    static let highlighter = CodeHighlighter(fontSize: fontSize)

    static func highlighted(_ code: String, language: String?) -> AttributedString {
        attributed(highlighter.attributedString(code: code, language: language))
    }

    static func attributed(_ text: NSAttributedString) -> AttributedString {
        var result = AttributedString()
        text.enumerateAttributes(in: NSRange(location: 0, length: text.length)) { attributes, range, _ in
            var run = AttributedString(text.attributedSubstring(from: range).string)
            if let color = attributes[.foregroundColor] as? NSColor { run.foregroundColor = Color(nsColor: color) }
            if let font = attributes[.font] as? NSFont { run.font = Font(font) }
            if attributes[.underlineStyle] != nil { run.underlineStyle = .single }
            if attributes[.strikethroughStyle] != nil { run.strikethroughStyle = .single }
            result += run
        }
        return result
    }
}
