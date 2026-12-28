import SwiftUI
import ThemeKit
import NoraUI

/// AnimatedNumber, laid out as LobeHub UI documents it: its demo, then its parameters.
struct AnimatedNumberExample: View {
    @State private var tokens = 12480

    var body: some View {
        ExamplePage(
            title: "AnimatedNumber",
            summary: "A number that counts up or down to its new value whenever it changes, for token totals, costs and other live counters. It is plain text in the font and colour around it."
        ) {
            ExampleBlock(
                title: "Basic",
                note: "The first drawing shows the value as it is; later changes ease to the new one. A change on the way goes on from the number on screen. formatter is given the number on its way, which has a fraction while it moves.",
                code: AnimatedNumberCode.basic
            ) {
                VStack(alignment: .leading, spacing: 16) {
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        AnimatedNumber(tokens)
                            .font(.app(size: 28, weight: .bold).monospacedDigit())
                            .foregroundStyle(.textPrimary)
                        NoraUI.Text("tokens", type: .secondary)
                    }
                    AnimatedNumber(tokens * 3, duration: .milliseconds(800)) { String(format: "$%.4f", $0 / 1_000_000) }
                        .font(.app(size: 14))
                        .foregroundStyle(.textSecondary)
                    HStack(spacing: 8) {
                        NoraUI.Button("Add 1,536", size: .small) { tokens += 1536 }
                        NoraUI.Button("Reset", size: .small) { tokens = 0 }
                    }
                }
                .padding(24)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            VStack(alignment: .leading, spacing: 10) {
                SwiftUI.Text("APIs").font(.app(size: 18, weight: .bold)).foregroundStyle(.textPrimary)
                APITable(rows: [
                    .init(property: "value", description: "The number to show. Changing it counts up or down to the new one", type: "Double / Int", defaultValue: "-"),
                    .init(property: "duration", description: "How long it takes to get there", type: "Duration", defaultValue: ".milliseconds(500)"),
                    .init(property: "formatter", description: "Writes the number on its way; without it the number is rounded, with its thousands apart", type: "((Double) -> String)?", defaultValue: "-"),
                ])
                SwiftUI.Text("With Reduce Motion on, the number changes at once.")
                    .font(.app(size: 12))
                    .foregroundStyle(.textTertiary)
            }
        }
    }
}
