import MathKit
import SwiftUI
import ThemeKit

// After LobeHub UI's MathFormula (MIT, see LICENSE): a TeX formula, inline or as
// a centred block. It is set by MathKit, as the formulas of a conversation are, rather than KaTeX.
// On the web an inline formula joins the text by where it is written; here `inlineText` joins it
// to a SwiftUI Text.

/// A TeX formula: part of a line of text, or centred on a line of its own.
public struct MathFormula: View {
    /// The size of KaTeX's letters beside those of the text around them, whose letters are taller.
    static let letterScale: CGFloat = 1.21

    let value: String
    let block: Bool
    let displayMargin: Bool
    let fontSize: CGFloat

    /// - Parameters:
    ///   - value: The TeX source, such as `\frac{1}{n} \sum_{i=1}^{n} x_i`. One that cannot be set
    ///     shows as it is written, in the error colour.
    ///   - block: Centres the formula on a line of its own; one wider than its place scrolls sideways.
    ///   - displayMargin: Keeps a line's room above and below a block formula.
    ///   - fontSize: The size of the text around it.
    public init(_ value: String, block: Bool = false, displayMargin: Bool = true, fontSize: CGFloat = 14) {
        self.value = value
        self.block = block
        self.displayMargin = displayMargin
        self.fontSize = fontSize
    }

    public var body: some View {
        if block {
            ViewThatFits(in: .horizontal) {
                blockFormula.frame(maxWidth: .infinity)
                ScrollView(.horizontal) { blockFormula }
            }
            .padding(.vertical, displayMargin ? fontSize : 0)
        } else {
            inlineText
        }
    }

    /// The formula as text, on the baseline of what it is joined to:
    /// `Text("Energy and mass: ") + MathFormula("E = mc^2").inlineText`.
    public var inlineText: SwiftUI.Text {
        guard let formula = formula(isInline: true) else { return source }
        return SwiftUI.Text(image(formula))
            .baselineOffset(formula.baselineOffset)
            .foregroundStyle(.textPrimary)
    }

    @ViewBuilder private var blockFormula: some View {
        if let formula = formula(isInline: false) {
            image(formula).foregroundStyle(.textPrimary)
        } else {
            source.fixedSize(horizontal: true, vertical: false)
        }
    }

    private var source: SwiftUI.Text {
        SwiftUI.Text(verbatim: value)
            .font(.app(size: fontSize))
            .foregroundStyle(Color.themed { $0.status.error })
    }

    private func image(_ formula: RenderedFormula) -> SwiftUI.Image {
        SwiftUI.Image(nsImage: formula.image).renderingMode(.template)
    }

    func formula(isInline: Bool) -> RenderedFormula? {
        try? MathRenderer.render(
            value, isInline: isInline,
            fontSize: fontSize * Self.letterScale * ThemeTypography.shared.choice.scale,
            color: .inkBlack, padding: isInline ? 1 : 3
        )
    }
}
