import SwiftUI
import ThemeKit
import NoraUI

/// MathFormula, laid out as LobeHub UI documents it: its usage, then its parameters.
struct MathFormulaExample: View {
    @State private var value = MathFormulaCode.mean
    @State private var block = true
    @State private var displayMargin = true

    var body: some View {
        ExamplePage(title: "MathFormula", summary: "A TeX formula, inline or as a centred block.") {
            ExampleBlock(
                title: "Usage",
                note: """
                block centres the formula on a line of its own; without it the formula sits in the text, which \
                inlineText joins to a Text. A formula that cannot be set shows its source in the error colour, and \
                a wide block scrolls sideways.
                """,
                code: MathFormulaCode.usage
            ) {
                VStack(alignment: .leading, spacing: 8) {
                    MathFormula(MathFormulaCode.mean, block: true)
                    SwiftUI.Text("Energy and mass: \(MathFormula("E = mc^2").inlineText), inline with the text.")
                        .font(.app(size: 14))
                        .foregroundStyle(.textPrimary)
                }
                .padding(24)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            ExampleBlock(
                title: "Playground",
                note: "Break the source, or make the window narrow, to see what it does then.",
                code: MathFormulaCode.playground(value: value, block: block, displayMargin: displayMargin)
            ) {
                ExampleTextControl(name: "value", value: $value)
                ExampleControl(name: "block", value: $block)
                ExampleControl(name: "displayMargin", value: $displayMargin)
            } content: {
                MathFormula(value, block: block, displayMargin: displayMargin)
                    .background(Color.themed { $0.content.controlBackground }.opacity(0.5))
                    .padding(24)
                    .frame(maxWidth: .infinity)
            }
            VStack(alignment: .leading, spacing: 10) {
                SwiftUI.Text("APIs").font(.app(size: 18, weight: .bold)).foregroundStyle(.textPrimary)
                APITable(rows: [
                    .init(property: "value", description: "The TeX source, such as \\frac{1}{n} \\sum_{i=1}^{n} x_i", type: "String", defaultValue: "-"),
                    .init(property: "block", description: "A centred formula on a line of its own instead of inline text", type: "Bool", defaultValue: "false"),
                    .init(property: "displayMargin", description: "Keeps a line's room above and below a block formula; false sets it flush with what is around it", type: "Bool", defaultValue: "true"),
                    .init(property: "fontSize", description: "The size of the text around it", type: "CGFloat", defaultValue: "14"),
                    .init(property: "inlineText", description: "The formula as a Text, to join to the words around it", type: "SwiftUI.Text", defaultValue: "-"),
                ])
            }
        }
    }
}
