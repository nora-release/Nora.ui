import SwiftUI
import ThemeKit

// After LobeHub UI's SyntaxHighlighter (MIT, see LICENSE): code highlighted by
// Shiki in the current theme's code theme, padded unless borderless, its lines 4 points apart.

/// Code highlighted in the current theme's code theme. The code can be selected.
public struct SyntaxHighlighter: View {
    let code: String
    let language: String?
    let variant: HighlighterVariant
    let wrap: Bool
    /// Puts the code in the middle of a row this high, without a scroll bar, which would lie over it.
    var rowHeight: CGFloat?

    /// - Parameters:
    ///   - code: The code.
    ///   - language: Its language by id or alias; one Shiki does not know draws plain.
    ///   - variant: A padded variant puts 16 points around the code.
    ///   - wrap: Wraps long lines rather than scrolling sideways.
    public init(_ code: String, language: String?, variant: HighlighterVariant = .borderless, wrap: Bool = false) {
        self.code = code
        self.language = language
        self.variant = variant
        self.wrap = wrap
    }

    init(_ code: String, language: String?, rowHeight: CGFloat) {
        self.init(code, language: language)
        self.rowHeight = rowHeight
    }

    public var body: some View {
        if wrap {
            // Every line shows; a Highlighter shorter than its code clips it rather than ending it in an ellipsis.
            text
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
        } else {
            ScrollView(.horizontal, showsIndicators: rowHeight == nil) {
                text
                    .fixedSize()
                    .frame(height: rowHeight)
                    .background { if rowHeight == nil { NoraScrollerAdopter() } }
            }
            // The code's width stays inside the scroll view rather than widening what holds it.
            .frame(minWidth: 0, maxWidth: .infinity, alignment: .leading)
        }
    }

    private var text: some View {
        SwiftUI.Text(HighlighterText.highlighted(code, language: language?.lowercased()))
            .lineSpacing(HighlighterText.lineGap)
            .textSelection(.enabled)
            .padding(variant.padded ? 16 : 0)
    }
}
