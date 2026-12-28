import SwiftUI
import ThemeKit

// After LobeHub UI's Snippet (MIT, see LICENSE).

/// One line of highlighted code, such as a command, with a button that copies it.
public struct Snippet: View {
    static let height: CGFloat = 38

    let code: String
    private let prefix: String?
    private let language: String
    private let copyable: Bool
    private let variant: HighlighterVariant
    private let shadow: Bool
    private let spotlight: Bool

    /// - Parameters:
    ///   - code: The code, without the space around it. One too long for its row scrolls sideways.
    ///   - prefix: Shown before the code and not copied, such as a prompt's `$`.
    ///   - language: Its language by id or alias.
    ///   - copyable: Shows a copy button.
    ///   - spotlight: Lights it under the pointer.
    public init(
        _ code: String,
        prefix: String? = nil,
        language: String = "tsx",
        copyable: Bool = true,
        variant: HighlighterVariant = .filled,
        shadow: Bool = false,
        spotlight: Bool = false
    ) {
        self.code = code.trimmingCharacters(in: .whitespacesAndNewlines)
        self.prefix = prefix
        self.language = language
        self.copyable = copyable
        self.variant = variant
        self.shadow = shadow
        self.spotlight = spotlight
    }

    /// What it shows: the prefix and the code.
    var shown: String {
        [prefix ?? "", code].filter { !$0.isEmpty }.joined(separator: " ")
    }

    public var body: some View {
        HStack(spacing: 8) {
            SyntaxHighlighter(shown, language: language, rowHeight: Self.height)
            // Nothing passes under the button for glass to blur.
            if copyable { CopyButton(content: code, size: .small, glass: false) }
        }
        .padding(.leading, 12)
        .padding(.trailing, 8)
        .frame(height: Self.height)
        .clipShape(RoundedRectangle(cornerRadius: HighlighterSurface.radius, style: .continuous))
        .spotlight(spotlight, cornerRadius: HighlighterSurface.radius)
        .background { HighlighterSurface(variant: variant, shadow: shadow, fill: Color.themed { $0.content.controlBackground }) }
    }
}
