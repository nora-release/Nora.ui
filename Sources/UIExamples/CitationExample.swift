import SwiftUI
import ThemeKit
import NoraUI

/// Citation, laid out as LobeHub UI documents it: markers after a sentence, then its parameters.
struct CitationExample: View {
    @State private var index = 1
    @State private var label = false
    @State private var snippet = true
    @State private var url = CitationURLChoice.https

    var body: some View {
        ExamplePage(
            title: "Citation",
            summary: "An inline source marker such as [1] that shows the source title, snippet and link on hover or click, placed right after the sentence it supports."
        ) {
            ExampleBlock(
                title: "Default",
                note: "Only http and https addresses get a link.",
                code: CitationCode.default(index: index, label: label, snippet: snippet, url: url.value)
            ) {
                ExampleControl(name: "index", values: [1, 2, 3], label: { "\($0)" }, value: $index)
                ExampleControl(name: "label", value: $label)
                ExampleControl(name: "snippet", value: $snippet)
                ExampleControl(name: "url", values: CitationURLChoice.allCases, label: \.label, value: $url)
            } content: {
                HStack(alignment: .firstTextBaseline, spacing: 0) {
                    SwiftUI.Text("Solar now supplies about 7% of global electricity.")
                        .font(.app(size: 14))
                        .foregroundStyle(.textPrimary)
                    Citation(
                        index: index,
                        label: label ? "ember-energy.org" : nil,
                        title: "Global Electricity Review 2026",
                        snippet: snippet ? CitationExample.snippet : nil,
                        url: url.value
                    )
                }
                .frame(maxWidth: .infinity, minHeight: 100)
            }
            ExampleBlock(
                title: "Usage",
                note: "Put a Citation right after the sentence it supports. Hovering the marker, or clicking it, opens a card with the source, the title, a snippet and an \"Open source\" link; Escape or a click outside closes it. label replaces the number, for example with a domain.",
                code: CitationCode.usage
            ) {
                HStack(alignment: .firstTextBaseline, spacing: 0) {
                    SwiftUI.Text("Solar now supplies about 7% of global electricity.")
                        .font(.app(size: 14))
                        .foregroundStyle(.textPrimary)
                    Citation(
                        index: 1,
                        title: "Global Electricity Review 2026",
                        snippet: CitationExample.snippet,
                        url: "https://ember-energy.org/latest-insights/global-electricity-review-2026/"
                    )
                    Citation(label: "iea.org", title: "Renewables 2026", url: "https://www.iea.org/reports/renewables-2026")
                }
                .frame(maxWidth: .infinity, minHeight: 100)
            }
            CitationAPIs()
        }
    }

    static let snippet = "Solar generation grew by a record amount, reaching 7% of the world's electricity."
}

enum CitationURLChoice: CaseIterable, Hashable, Sendable {
    case https, none, unsafe

    var value: String? {
        switch self {
        case .https: "https://ember-energy.org/latest-insights/global-electricity-review-2026/"
        case .none: nil
        case .unsafe: "javascript:alert(1)"
        }
    }

    var label: String {
        switch self {
        case .https: "https://ember-energy.org/…"
        case .none: "-"
        case .unsafe: "javascript:…"
        }
    }
}

/// Citation's parameters, as LobeHub UI's documentation lists them.
private struct CitationAPIs: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            SwiftUI.Text("APIs").font(.app(size: 18, weight: .bold)).foregroundStyle(.textPrimary)
            VStack(alignment: .leading, spacing: 10) {
                SwiftUI.Text("Citation").font(.app(size: 14, weight: .semibold)).foregroundStyle(.textPrimary)
                SwiftUI.Text("SwiftUI lays views beside text rather than in it: put it after the sentence in a row aligned on the text's baseline, or in a wrapping Flexbox.")
                    .font(.app(size: 12)).foregroundStyle(.textTertiary)
                APITable(rows: Self.rows)
            }
        }
    }

    static let rows: [APITable.Row] = [
        .init(property: "index", description: "Marker number", type: "Int", defaultValue: "1"),
        .init(property: "label", description: "Marker text instead of the number, e.g. a domain", type: "String?", defaultValue: "-"),
        .init(property: "title", description: "The source title", type: "String?", defaultValue: "-"),
        .init(property: "snippet", description: "The quoted passage, one or two lines", type: "String?", defaultValue: "-"),
        .init(property: "source", description: "The publisher or domain; defaults to the host of url", type: "String?", defaultValue: "-"),
        .init(property: "url", description: "The source URL (http or https); shows its icon, asked of the site itself, and an \"Open source\" link", type: "String?", defaultValue: "-"),
        .init(property: "texts", description: "Overrides the built-in texts: openSource, and source with {marker}", type: "CitationTexts", defaultValue: "-"),
    ]
}
