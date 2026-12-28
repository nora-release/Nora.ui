import SwiftUI
import ThemeKit
import NoraUI

/// Descriptions, laid out as LobeHub UI documents it: its demo, spans and hints, then its
/// parameters.
struct DescriptionsExample: View {
    var body: some View {
        ExamplePage(title: "Descriptions", summary: "Label and value pairs in one or more columns, with an optional header and a bordered style.") {
            ExampleBlock(title: "Basic", code: DescriptionsCode.basic) {
                VStack(spacing: 32) {
                    Descriptions(
                        items: [
                            DescriptionsItem("Words", value: "3,482"), DescriptionsItem("Crawler", value: "jina"),
                            DescriptionsItem("Chars", value: "18,904"), DescriptionsItem("Lines", value: "1–212"),
                        ],
                        column: 2
                    )
                    Descriptions(
                        "Basic info",
                        items: [
                            DescriptionsItem("File name", value: "quarterly-report.pdf"),
                            DescriptionsItem("Size", value: "2.4 MB"),
                            DescriptionsItem("Uploaded", value: "2026-09-24 14:03"),
                        ],
                        colon: false, labelWidth: 120
                    ) {
                        ActionIcon(icon: .download01, title: "Download")
                    }
                    Descriptions(
                        items: [
                            DescriptionsItem("Name", value: "GitHub Token"),
                            DescriptionsItem("Key", value: "ghp_••••••••3kQ"),
                            DescriptionsItem("Type", value: "OAuth"),
                        ],
                        bordered: true
                    )
                }
                .padding(16)
            }
            ExampleBlock(
                title: "Span and hint",
                note: "span stretches a value over that many pairs, up to a whole row; one that does not fit what is left of its row starts the next. hint is a muted line under the value, and a value can be any view.",
                code: DescriptionsCode.span
            ) {
                Descriptions(
                    "Order",
                    items: [
                        DescriptionsItem("Number", value: "#10482"),
                        DescriptionsItem("Status") { Tag("Paid", color: .green, size: .small) },
                        DescriptionsItem("Address", value: "1 Market Street, Suite 300, San Francisco, CA 94105, United States", span: 2),
                        DescriptionsItem("Total", value: "$236.40", hint: "Incl. tax"),
                        DescriptionsItem("Placed", value: "2026-09-24 14:03", hint: "UTC+8"),
                    ],
                    column: 2, bordered: true, colon: false
                )
                .padding(16)
            }
            VStack(alignment: .leading, spacing: 10) {
                SwiftUI.Text("APIs").font(.app(size: 18, weight: .bold)).foregroundStyle(.textPrimary)
                section("Descriptions", [
                    .init(property: "title", description: "Over the pairs", type: "String?", defaultValue: "-"),
                    .init(property: "items", description: "The pairs, in order", type: "[DescriptionsItem]", defaultValue: "-"),
                    .init(property: "column", description: "How many pairs stand in a row", type: "Int", defaultValue: "1"),
                    .init(property: "bordered", description: "Draws the pairs as a table, with lines between them", type: "Bool", defaultValue: "false"),
                    .init(property: "colon", description: "Puts a colon after each label", type: "Bool", defaultValue: "true"),
                    .init(property: "labelWidth", description: "How wide the labels are; as wide as the widest without it", type: "CGFloat?", defaultValue: "-"),
                    .init(property: "extra", description: "At the end of the title's row", type: "() -> View", defaultValue: "-"),
                    .init(property: ".valueRender", description: "Draws the values your way, such as to format numbers", type: "(DescriptionsItem, Int) -> View", defaultValue: "-"),
                ])
                section("DescriptionsItem", [
                    .init(property: "label", description: "What it is", type: "String?", defaultValue: "-"),
                    .init(property: "value / content", description: "Its value, as text or a view", type: "String / () -> View", defaultValue: "-"),
                    .init(property: "key", description: "Tells the item from the others, for valueRender", type: "String?", defaultValue: "-"),
                    .init(property: "hint", description: "A muted line under the value, such as a time zone", type: "String?", defaultValue: "-"),
                    .init(property: "span", description: "How many pairs' room it takes, up to column", type: "Int", defaultValue: "1"),
                ])
            }
        }
    }

    @ViewBuilder private func section(_ title: String, _ rows: [APITable.Row]) -> some View {
        SwiftUI.Text(title).font(.app(size: 14, weight: .semibold)).foregroundStyle(.textPrimary).padding(.top, 8)
        APITable(rows: rows)
    }
}
