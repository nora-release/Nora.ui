import Hugeicons
import SwiftUI
import ThemeKit
import NoraUI

/// Badge, laid out as LobeHub UI documents it: the basic demo, then the parameters.
struct BadgeExample: View {
    var body: some View {
        ExamplePage(
            title: "Badge",
            summary: "Status dots with text, and numeric or dot count badges anchored to their children's corner."
        ) {
            ExampleBlock(title: "Basic", code: BadgeCode.basic) {
                VStack(alignment: .leading, spacing: 24) {
                    VStack(alignment: .leading, spacing: 8) {
                        Badge(status: .success, text: "Success")
                        Badge(status: .processing, text: "Processing")
                        Badge(status: .default, text: "Default")
                        Badge(status: .error, text: "Error")
                        Badge(status: .warning, text: "Warning")
                        Badge(text: "Custom color", color: .huePurple)
                    }
                    HStack(spacing: 24) {
                        Badge(count: 5) { BadgeSquare() }
                        Badge(count: 128, overflowCount: 99) { BadgeSquare() }
                        Badge(dot: true) { BadgeSquare() }
                        Badge(count: 0, showZero: true) { BadgeSquare() }
                        Badge(count: 4, size: .small) { BadgeSquare() }
                    }
                    HStack(spacing: 32) {
                        Badge(count: "A", size: .mini, color: .hueGray, textColor: .themed { $0.content.surface }) { Icon(.wrench01, size: 16) }
                        Badge(count: 24, size: .mini, color: .themeAccent, textColor: .onAccent) { Icon(.wrench01, size: 16) }
                    }
                    HStack(spacing: 24) {
                        Badge(count: 12)
                        Badge(count: 128, overflowCount: 99)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            BadgeAPIs()
        }
    }
}

/// The 40-point square LobeHub UI's demo hangs its count badges on.
private struct BadgeSquare: View {
    var body: some View {
        RoundedRectangle(cornerRadius: 6, style: .continuous)
            .fill(Color.themed { $0.content.controlBackground })
            .frame(width: 40, height: 40)
    }
}

/// Badge's parameters, as LobeHub UI's documentation lists them.
private struct BadgeAPIs: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            SwiftUI.Text("APIs").font(.app(size: 18, weight: .bold)).foregroundStyle(.textPrimary)
            note("Status mode: passing status, or text without content, renders an inline dot plus label. .processing adds a pulsing ring around the dot. color overrides the dot color for any status.")
            note("Count mode: wrapping content anchors a pill to the top-right corner. count takes a number (hidden at 0 unless showZero, capped at overflowCount with a + suffix) or text. dot renders a small circle instead of the count. offset nudges the pill. With no content, the pill renders inline.")
            APITable(rows: [
                .init(property: "status", description: "The dot's colour; processing pulses", type: "BadgeStatus?", defaultValue: "-"),
                .init(property: "text", description: "The label beside the status dot", type: "String?", defaultValue: "-"),
                .init(property: "color", description: "The dot's or pill's colour", type: "Color?", defaultValue: "-"),
                .init(property: "count", description: "A number or text in the pill", type: "BadgeCount?", defaultValue: "-"),
                .init(property: "dot", description: "Shows a small dot instead of the count", type: "Bool", defaultValue: "false"),
                .init(property: "overflowCount", description: "The largest number shown before it is capped with +", type: "Int", defaultValue: "99"),
                .init(property: "showZero", description: "Shows the pill when the count is 0", type: "Bool", defaultValue: "false"),
                .init(property: "size", description: "The pill's height: default 18, small 14, mini 12 for an icon, growing away from it", type: "BadgeSize", defaultValue: ".default"),
                .init(property: "textColor", description: "The label's colour in place of white", type: "Color?", defaultValue: "-"),
                .init(property: "offset", description: "Nudges the pill by this many points", type: "CGSize", defaultValue: ".zero"),
                .init(property: "content", description: "What the pill is anchored to", type: "() -> some View", defaultValue: "-"),
            ])
        }
    }

    private func note(_ text: String) -> some View {
        SwiftUI.Text(text)
            .font(.app(size: 12)).foregroundStyle(.textTertiary)
            .fixedSize(horizontal: false, vertical: true)
    }
}
