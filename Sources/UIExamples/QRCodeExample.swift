import SwiftUI
import ThemeKit
import NoraUI

/// QRCode, laid out as LobeHub UI documents it: its demo, then its parameters.
struct QRCodeExample: View {
    @State private var isExpired = true
    private let link = "https://github.com/nora-release"

    var body: some View {
        ExamplePage(title: "QRCode", summary: "A QR code, dark on white in every theme, with an optional icon in its middle and loading and expired states.") {
            ExampleBlock(
                title: "Basic",
                note: "The code stays dark on white in a dark theme so phones can read it; color and background change that. An icon raises the error level to high and clears the squares under it. An expired code has a Refresh button when onRefresh is set.",
                code: QRCodeCode.basic
            ) {
                Grid(gap: 24, maxItemWidth: 192) {
                    QRCode(link)
                    QRCode(link) { Avatar("Nora", size: 36, shape: .circle) }
                    QRCode(link, status: .loading)
                    QRCode(link, status: isExpired ? .expired : .active, onRefresh: { isExpired = false })
                }
                .padding(16)
            }
            VStack(alignment: .leading, spacing: 10) {
                SwiftUI.Text("APIs").font(.app(size: 18, weight: .bold)).foregroundStyle(.textPrimary)
                APITable(rows: [
                    .init(property: "value", description: "What the code says; one too long for a code leaves it blank", type: "String", defaultValue: "-"),
                    .init(property: "size", description: "The code's side, without the 16 points around it", type: "CGFloat", defaultValue: "160"),
                    .init(property: "errorLevel", description: "How much of it can be lost and it still reads: low, medium, quartile or high", type: "QRCodeErrorLevel", defaultValue: ".medium"),
                    .init(property: "color", description: "Of the dark squares", type: "Color", defaultValue: ".inkBlack"),
                    .init(property: "background", description: "Of the rest", type: "Color", defaultValue: ".inkWhite"),
                    .init(property: "bordered", description: "Draws a line around it", type: "Bool", defaultValue: "true"),
                    .init(property: "status", description: "Covers it with a spinner or \"Expired\"", type: "QRCodeStatus", defaultValue: ".active"),
                    .init(property: "icon", description: "In the middle, cut to a circle 22 % of the code across", type: "() -> View", defaultValue: "-"),
                    .init(property: "onRefresh", description: "Gives an expired code a Refresh button", type: "(() -> Void)?", defaultValue: "-"),
                ])
            }
        }
    }
}
