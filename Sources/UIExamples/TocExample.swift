import SwiftUI
import ThemeKit
import NoraUI

/// Toc, laid out as LobeHub UI documents it: an article that scrolls beside its outline, the
/// anchor tree format, then its parameters.
struct TocExample: View {
    var body: some View {
        ExamplePage(
            title: "Toc",
            summary: "Scroll-spy table of contents with an animated outline rail that highlights the active section."
        ) {
            ExampleBlock(
                title: "Basic",
                note: "The rail steps in beside nested headings with rounded bends, and the highlight slides along it to the active one. A nested heading also marks its section. Clicking a link scrolls to it, at once when motion is reduced.",
                code: TocCode.basic
            ) {
                TocArticleDemo(items: TocArticleDemo.flatItems)
            }
            ExampleBlock(
                title: "Anchor tree",
                note: "items also takes AnchorItem trees, as Anchor does: each top item a section, its children sections within it.",
                code: TocCode.anchors
            ) {
                TocArticleDemo(items: nil)
            }
            TocAPIs()
        }
    }
}

private struct TocSection {
    let id: String
    let level: TocLevel
    let title: String
    let body: String
}

private struct TocArticleDemo: View {
    let items: [TocItem]?

    @State private var scroll = TocScroll()

    var body: some View {
        HStack(alignment: .top, spacing: 24) {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(Self.sections, id: \.id) { section in
                        article(section).tocTarget(section.id, in: scroll)
                    }
                }
                .padding(.trailing, 8)
            }
            .tocContainer(scroll)
            .frame(maxWidth: 600)
            Group {
                if let items {
                    Toc(items: items, scroll: scroll, offset: 8)
                } else {
                    Toc(items: Self.anchorItems, scroll: scroll, offset: 8)
                }
            }
            .frame(width: 200)
        }
        .frame(height: 420)
        .padding(16)
    }

    private func article(_ section: TocSection) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            SwiftUI.Text(section.title)
                .font(.app(size: section.level == .h2 ? 22 : 17, weight: .bold))
                .foregroundStyle(.textPrimary)
            SwiftUI.Text(section.body)
            SwiftUI.Text("Extra copy keeps the column scrollable so the outline rail and scroll spy stay easy to verify in the demo.")
        }
        .font(.app(size: 14))
        .foregroundStyle(.textSecondary)
        .lineSpacing(4)
        .frame(maxWidth: .infinity, minHeight: 220, alignment: .topLeading)
        .padding(.bottom, 24)
    }

    static let flatItems = sections.map { TocItem(href: "#\($0.id)", level: $0.level, title: $0.title) }

    static var anchorItems: [AnchorItem] {
        var tree: [AnchorItem] = []
        for section in sections {
            let item = AnchorItem(key: section.id, href: "#\(section.id)", title: section.title)
            if section.level == .h3, !tree.isEmpty {
                tree[tree.count - 1].children.append(item)
            } else {
                tree.append(item)
            }
        }
        return tree
    }

    static let sections: [TocSection] = [
        .init(id: "introduction", level: .h2, title: "Introduction", body: "The Toc component provides a table of contents with an animated outline rail that bends between different heading levels as you scroll."),
        .init(id: "getting-started", level: .h2, title: "Getting Started", body: "Follow these steps to wire Toc into a documentation layout. The rail and scroll spy need a scroll view tall enough to move through several headings."),
        .init(id: "installation", level: .h3, title: "Installation", body: "Add the UI package to your target, then import UI and place Toc beside the scroll view it follows."),
        .init(id: "configuration", level: .h3, title: "Configuration", body: "Pass a flat TocItem list or an Anchor-compatible tree. Mark the scroll view with tocContainer and each section with tocTarget, and tune offset for headers that stay on top."),
        .init(id: "usage", level: .h2, title: "Usage", body: "Place the article and the Toc side by side. As headings cross the offset line, the highlight moves to the active item."),
        .init(id: "basic-example", level: .h3, title: "Basic Example", body: "A short paragraph under each heading is enough for the demo, as long as every section has enough height for scroll spy to resolve clearly."),
        .init(id: "nested-headings", level: .h3, title: "Nested Headings", body: "When an h3 is active, its parent h2 stays marked so the outline stays readable. Nested bends in the rail follow those level changes."),
        .init(id: "advanced-features", level: .h2, title: "Advanced Features", body: "Click a link to scroll smoothly (at once when motion is reduced). Call preventDefault in onClick if you handle navigation yourself."),
        .init(id: "scroll-spy", level: .h3, title: "Scroll Spy", body: "The active item is the last target whose top has passed the offset. Keep scrolling this column to watch the rail catch up section by section."),
        .init(id: "customization", level: .h3, title: "Customization", body: "The rail is drawn from the items' levels, so nested content keeps producing visible bends."),
    ]
}

/// Toc's parameters, as LobeHub UI's documentation lists them.
private struct TocAPIs: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            SwiftUI.Text("APIs").font(.app(size: 18, weight: .bold)).foregroundStyle(.textPrimary)
            section("Toc", note: "The active item is the last target whose top has passed offset below the top of the scroll view. Clicking a link scrolls its heading to the top and keeps that link active until the scroll ends.") {
                APITable(rows: Self.toc)
            }
            section("TocScroll", note: "Stands in for getContainer: ScrollView { … .tocTarget(id, in: scroll) }.tocContainer(scroll).") {
                APITable(rows: Self.scroll)
            }
            section("TocItem", note: "Or AnchorItem(key:href:title:children:), whose children are nested headings.") {
                APITable(rows: Self.item)
            }
        }
    }

    private func section(_ title: String, note: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            SwiftUI.Text(title).font(.app(size: 14, weight: .semibold)).foregroundStyle(.textPrimary)
            SwiftUI.Text(note).font(.app(size: 12)).foregroundStyle(.textTertiary)
            content()
        }
    }

    static let toc: [APITable.Row] = [
        .init(property: "items", description: "Flat headings, or an Anchor tree", type: "[TocItem] | [AnchorItem]", defaultValue: "-"),
        .init(property: "scroll", description: "The scroll view to follow and scroll", type: "TocScroll?", defaultValue: "-"),
        .init(property: "activeKey", description: "Sets the active item: its id, href or key", type: "String?", defaultValue: "-"),
        .init(property: "offset", description: "Points below the scroll view's top a heading must pass to be active", type: "CGFloat", defaultValue: "96"),
        .init(property: "onChange", description: "Told the id of each newly active item", type: "((String?) -> Void)?", defaultValue: "-"),
        .init(property: "onClick", description: "Told of a click before the scroll; preventDefault() handles it yourself", type: "((TocClickEvent) -> Void)?", defaultValue: "-"),
    ]

    static let scroll: [APITable.Row] = [
        .init(property: "tocContainer(_:)", description: "On the ScrollView whose headings the table follows", type: "View modifier", defaultValue: "-"),
        .init(property: "tocTarget(_:in:)", description: "On each heading's section inside it, by id", type: "View modifier", defaultValue: "-"),
        .init(property: "scroll(to:)", description: "Scrolls a target to the top", type: "(String) -> Void", defaultValue: "-"),
    ]

    static let item: [APITable.Row] = [
        .init(property: "href", description: "The target's id, with or without #", type: "String", defaultValue: "-"),
        .init(property: "level", description: "A section, or a section within one", type: "h2 | h3", defaultValue: "h2"),
        .init(property: "title", description: "The link's text", type: "String", defaultValue: "-"),
    ]
}
