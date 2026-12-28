import SwiftUI
import ThemeKit
import NoraUI

/// CopyButton, laid out as LobeHub UI documents it: the demo, then the parameters.
struct CopyButtonExample: View {
    var body: some View {
        ExamplePage(
            title: "CopyButton",
            summary: "CopyButton copies text content to the clipboard. It shows a button with a copy icon, and a tooltip; once clicked, it shows a check to say the content was copied."
        ) {
            ExampleBlock(title: "Default", code: CopyButtonCode.basic) {
                CopyButton(content: "content")
                    .frame(maxWidth: .infinity, minHeight: 120)
            }
            CopyButtonAPIs()
        }
    }
}

/// CopyButton's parameters, as LobeHub UI's documentation lists them.
private struct CopyButtonAPIs: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            SwiftUI.Text("APIs").font(.app(size: 18, weight: .bold)).foregroundStyle(.textPrimary)
            SwiftUI.Text("CopyButton also takes ActionIcon's parameters (variant, size, active, disabled, shadow, color, tooltipPlacement). When clicked, it shows a check for 2 seconds to say the content was copied.")
                .font(.app(size: 12)).foregroundStyle(.textTertiary)
            APITable(rows: [
                .init(property: "content", description: "The text copied: a string, or a closure read when the button is clicked", type: "String | () -> String", defaultValue: "-"),
                .init(property: "icon", description: "The icon shown until the content is copied", type: "Hugeicon", defaultValue: ".copy01"),
                .init(property: "title", description: "The tooltip", type: "String", defaultValue: "\"Copy\""),
                .init(property: "glass", description: "Draws the button on frosted glass", type: "Bool", defaultValue: "true"),
                .init(property: "onClick", description: "Called after the content is copied", type: "(() -> Void)?", defaultValue: "-"),
            ])
        }
    }
}
