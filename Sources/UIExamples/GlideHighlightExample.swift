import Hugeicons
import SwiftUI
import ThemeKit
import NoraUI

/// GlideHighlight, laid out as LobeHub UI documents it: a list, a row of tabs, then its parameters.
struct GlideHighlightExample: View {
    @State private var disabled = false

    var body: some View {
        ExamplePage(
            title: "GlideHighlight",
            summary: "A single hover layer that glides between the rows of a menu, list or tab strip instead of blinking on each one. It follows the pointer."
        ) {
            ExampleBlock(
                title: "Basic",
                note: "Mark each row with glideRow(). The highlight fades in on the first row it meets, then slides to the next one; rows need no hover background of their own.",
                code: GlideHighlightCode.basic(disabled: disabled)
            ) {
                ExampleControl(name: "disabled", value: $disabled)
            } content: {
                GlideHighlight(disabled: disabled) {
                    VStack(spacing: 2) {
                        ForEach(Self.rows, id: \.label) { row in
                            GlideListRow(icon: row.icon, label: row.label)
                        }
                    }
                }
                .frame(width: 208)
                .padding(16)
            }
            ExampleBlock(
                title: "Horizontal",
                note: "The layer tracks position and size on both axes, so the same container works for a row of tabs. Shape it with radius and color.",
                code: GlideHighlightCode.horizontal
            ) {
                GlideHighlight(radius: 999) {
                    HStack(spacing: 2) {
                        ForEach(Self.tabs, id: \.self) { label in
                            SwiftUI.Button {} label: {
                                SwiftUI.Text(label)
                                    .font(.app(size: 14))
                                    .foregroundStyle(.textPrimary)
                                    .padding(.vertical, 6)
                                    .padding(.horizontal, 12)
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .glideRow()
                        }
                    }
                }
                .padding(16)
            }
            GlideHighlightAPIs()
        }
    }

    static let rows: [(icon: Hugeicon, label: String)] = [
        (.inboxUnread, "Inbox"),
        (.aiMagic, "Agents"),
        (.userGroup, "Team"),
        (.bookOpen01, "Knowledge"),
        (.settings01, "Settings"),
    ]

    static let tabs = ["Overview", "Activity", "Usage", "Billing", "Members"]
}

private struct GlideListRow: View {
    let icon: Hugeicon
    let label: String

    var body: some View {
        SwiftUI.Button {} label: {
            HStack(spacing: 10) {
                Icon(icon, size: 16, color: .textPrimary)
                SwiftUI.Text(label).font(.app(size: 14)).foregroundStyle(.textPrimary)
            }
            .padding(.vertical, 7)
            .padding(.horizontal, 10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .glideRow()
    }
}

/// GlideHighlight's parameters, as LobeHub UI's documentation lists them.
private struct GlideHighlightAPIs: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            SwiftUI.Text("APIs").font(.app(size: 18, weight: .bold)).foregroundStyle(.textPrimary)
            section("GlideHighlight") { APITable(rows: Self.container) }
            section("glideRow()") { APITable(rows: Self.row) }
        }
    }

    private func section(_ title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            SwiftUI.Text(title).font(.app(size: 14, weight: .semibold)).foregroundStyle(.textPrimary)
            content()
        }
    }

    static let container: [APITable.Row] = [
        .init(property: "disabled", description: "Stop tracking rows and hide the highlight", type: "Bool", defaultValue: "false"),
        .init(property: "radius", description: "Corner radius of the highlight", type: "CGFloat", defaultValue: "6"),
        .init(property: "color", description: "Fill of the highlight; the control background when nil", type: "Color?", defaultValue: "-"),
        .init(property: "content", description: "The rows, each marked with glideRow(), laid out as you like", type: "@ViewBuilder () -> Content", defaultValue: "-"),
    ]

    static let row: [APITable.Row] = [
        .init(property: "disabled", description: "A row the highlight leaves instead of landing on; so is one inside .disabled(true)", type: "Bool", defaultValue: "false"),
    ]
}
