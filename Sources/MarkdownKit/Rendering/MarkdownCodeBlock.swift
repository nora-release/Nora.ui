import AppKit
import CodeKit

@MainActor
public final class MarkdownCodeBlock: NSObject {
    let language: String?
    let source: String
    let ordinal: Int
    let isCollapsed: Bool
    let isSnippet: Bool
    /// The file the code belongs to, named in the header in place of its language.
    let title: String?

    public init(language: String?, source: String, ordinal: Int = 0, isCollapsed: Bool = false, isSnippet: Bool = false, title: String? = nil) {
        self.language = language
        self.source = source
        self.ordinal = ordinal
        self.isCollapsed = isCollapsed
        self.isSnippet = isSnippet
        self.title = title.flatMap { $0.isEmpty ? nil : $0 }
    }

    var headerTitle: String {
        title ?? displayLanguage
    }

    var headerIcon: NSImage? {
        title.flatMap { MarkdownFileIcon.image(path: $0) } ?? MarkdownFileIcon.image(language: language)
    }

    var displayLanguage: String {
        CodeLanguage.matching(language)?.name ?? "Plaintext"
    }
}

extension NSAttributedString.Key {
    public static let markdownCodeBlock = NSAttributedString.Key("MarkdownCodeBlock")
}
