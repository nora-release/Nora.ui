import SwiftUI
import ThemeKit
import NoraUI

/// Collapsible, laid out as LobeHub UI documents it: its demo, then its parameters.
struct CollapsibleExample: View {
    @State private var open = true

    var body: some View {
        ExamplePage(title: "Collapsible", summary: "Shows and hides its content with the same height and fade as Accordion's panels, for sections that have a header of their own.") {
            ExampleBlock(title: "Default", note: "open drives the panel; its content is gone while it is closed unless keepMounted is on.", code: CollapsibleCode.basic) {
                VStack(alignment: .leading, spacing: 0) {
                    NoraUI.Button(open ? "Collapse" : "Expand") { open.toggle() }
                    Collapsible(open: open) {
                        SwiftUI.Text("Height animates open and closed; content fades and slides with it.")
                            .font(.app(size: 14))
                            .foregroundStyle(.textPrimary)
                            .padding(.vertical, 14)
                    }
                }
                .frame(maxWidth: .infinity, minHeight: 90, alignment: .topLeading)
            }
            VStack(alignment: .leading, spacing: 10) {
                SwiftUI.Text("APIs").font(.app(size: 18, weight: .bold)).foregroundStyle(.textPrimary)
                APITable(rows: [
                    .init(property: "open", description: "Whether the content shows", type: "Bool", defaultValue: "-"),
                    .init(property: "keepMounted", description: "Keeps the content, and what was typed or picked in it, while it is closed", type: "Bool", defaultValue: "false"),
                    .init(property: "content", description: "What shows and hides", type: "() -> View", defaultValue: "-"),
                ])
            }
        }
    }
}
