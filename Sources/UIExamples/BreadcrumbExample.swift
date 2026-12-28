import SwiftUI
import ThemeKit
import NoraUI

/// Breadcrumb, laid out as LobeHub UI documents it: three trails, then its parameters.
struct BreadcrumbExample: View {
    @State private var separator = BreadcrumbSeparatorChoice.chevron
    @State private var fontSize: CGFloat = 14
    @State private var clicked: String?

    var body: some View {
        ExamplePage(
            title: "Breadcrumb",
            summary: "A trail of links to the current page, with a chevron separator."
        ) {
            ExampleBlock(
                title: "Default",
                note: "The last item is the current page. Items with href open it; items with only onClick are buttons.",
                code: BreadcrumbCode.default(separator: separator.value, fontSize: fontSize)
            ) {
                ExampleControl(name: "separator", values: BreadcrumbSeparatorChoice.allCases, label: \.label, value: $separator)
                ExampleControl(name: "fontSize", values: [12, 14, 16], label: { "\(Int($0))" }, value: $fontSize)
            } content: {
                Flexbox(gap: 12, padding: 16) {
                    Breadcrumb(
                        items: [
                            BreadcrumbItem(title: "Home") { clicked = "Home" },
                            BreadcrumbItem(title: "Evals") { clicked = "Evals" },
                            BreadcrumbItem(title: "Agent Bench v3") { clicked = "Agent Bench v3" },
                            BreadcrumbItem(title: "Case #1042"),
                        ],
                        separator: separator.value,
                        fontSize: fontSize
                    )
                    if let clicked {
                        SwiftUI.Text("Clicked: \(clicked)").font(.app(size: 12)).foregroundStyle(.textPrimary.opacity(0.6))
                    }
                }
                .frame(minHeight: 100)
            }
            ExampleBlock(title: "Basic", code: BreadcrumbCode.basic) {
                Flexbox(gap: 16, padding: 16) {
                    Breadcrumb(items: [
                        BreadcrumbItem(title: "Writing assistant", href: URL(string: "https://github.com/nora-release")),
                        BreadcrumbItem(title: "Usage & cost"),
                    ])
                    Breadcrumb(
                        items: [
                            BreadcrumbItem(title: "Home") {},
                            BreadcrumbItem(title: "Evals") {},
                            BreadcrumbItem(title: "Agent Bench v3") {},
                            BreadcrumbItem(title: "Case #1042"),
                        ],
                        fontSize: 12
                    )
                    Breadcrumb(items: [BreadcrumbItem(title: "Docs"), BreadcrumbItem(title: "Guides")], separator: "/")
                }
            }
            BreadcrumbAPIs()
        }
    }
}

enum BreadcrumbSeparatorChoice: CaseIterable, Hashable, Sendable {
    case chevron, slash, dot

    var value: String? {
        switch self {
        case .chevron: nil
        case .slash: "/"
        case .dot: "·"
        }
    }

    var label: String {
        switch self {
        case .chevron: "chevron"
        case .slash: "\"/\""
        case .dot: "\"·\""
        }
    }
}

/// Breadcrumb's parameters, as LobeHub UI's documentation lists them.
private struct BreadcrumbAPIs: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            SwiftUI.Text("APIs").font(.app(size: 18, weight: .bold)).foregroundStyle(.textPrimary)
            section("Breadcrumb") { APITable(rows: Self.breadcrumb) }
            section("BreadcrumbItem") { APITable(rows: Self.item) }
        }
    }

    private func section(_ title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            SwiftUI.Text(title).font(.app(size: 14, weight: .semibold)).foregroundStyle(.textPrimary)
            content()
        }
    }

    static let breadcrumb: [APITable.Row] = [
        .init(property: "items", description: "The steps, the last being the current page", type: "[BreadcrumbItem]", defaultValue: "-"),
        .init(property: "separator", description: "Text between steps; a chevron icon when nil", type: "String?", defaultValue: "-"),
        .init(property: "fontSize", description: "Size of the steps' text", type: "CGFloat", defaultValue: "14"),
    ]

    static let item: [APITable.Row] = [
        .init(property: "key", description: "Identity of the step", type: "String?", defaultValue: "-"),
        .init(property: "title", description: "The step's text", type: "String", defaultValue: "-"),
        .init(property: "href", description: "An address the step opens", type: "URL?", defaultValue: "-"),
        .init(property: "onClick", description: "Called when the step is clicked; with no href it makes the step a button", type: "(() -> Void)?", defaultValue: "-"),
    ]
}
