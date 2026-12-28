import SwiftUI
import ThemeKit
import NoraUI

/// FollowUp, laid out as LobeHub UI documents it: pills under an answer, then its parameters.
struct FollowUpExample: View {
    @State private var sent: String?
    @State private var title = true
    @State private var count = 3

    var body: some View {
        ExamplePage(
            title: "FollowUp",
            summary: "Suggested next prompts shown as pills under an answer; clicking one hands its message back so it can be sent as the next turn."
        ) {
            ExampleBlock(
                title: "Usage",
                note: "Put two to four short follow-ups at the end of an answer. A string item is both the pill text and the message; an item can send a longer message than its label. onFollowUp receives the message, the item and its index.",
                code: FollowUpCode.usage(title: title, count: count)
            ) {
                ExampleControl(name: "title", value: $title)
                ExampleControl(name: "items", values: [0, 2, 3, 4], label: { "\($0)" }, value: $count)
            } content: {
                Flexbox(gap: 12, padding: 24) {
                    FollowUp(items: Array(Self.items.prefix(count)), title: title ? "Try next" : nil) { message, _, _ in
                        sent = message
                    }
                    if let sent {
                        SwiftUI.Text("Sent: \(sent)").font(.app(size: 12)).foregroundStyle(.textPrimary.opacity(0.6))
                    }
                }
                .frame(minHeight: 100)
            }
            FollowUpAPIs()
        }
    }

    static let items: [FollowUpItem] = [
        "Compare with last quarter",
        "Break down by region",
        "Export as CSV",
        FollowUpItem(label: "Explain", message: "Explain how these numbers were worked out, step by step."),
    ]
}

/// FollowUp's parameters, as LobeHub UI's documentation lists them.
private struct FollowUpAPIs: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            SwiftUI.Text("APIs").font(.app(size: 18, weight: .bold)).foregroundStyle(.textPrimary)
            section("FollowUp") { APITable(rows: Self.followUp) }
            section("FollowUpItem") { APITable(rows: Self.item) }
        }
    }

    private func section(_ title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            SwiftUI.Text(title).font(.app(size: 14, weight: .semibold)).foregroundStyle(.textPrimary)
            content()
        }
    }

    static let followUp: [APITable.Row] = [
        .init(property: "items", description: "Suggested next prompts, two to four short ones. A string is both the label and the message", type: "[FollowUpItem]", defaultValue: "-"),
        .init(property: "title", description: "A caption above the pills, e.g. \"Try next\"", type: "String?", defaultValue: "-"),
        .init(property: "onFollowUp", description: "Called with the pill's message, the item and its index when a pill is clicked", type: "(String, FollowUpItem, Int) -> Void", defaultValue: "-"),
    ]

    static let item: [APITable.Row] = [
        .init(property: "key", description: "Identity of the item", type: "String?", defaultValue: "-"),
        .init(property: "label", description: "Pill text", type: "String", defaultValue: "-"),
        .init(property: "message", description: "The message sent when the pill is clicked; label when none", type: "String?", defaultValue: "-"),
    ]
}
