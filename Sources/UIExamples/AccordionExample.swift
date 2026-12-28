import SwiftUI
import ThemeKit
import NoraUI

/// Accordion, laid out as LobeHub UI documents it: its looks, the inline mark, opening at once,
/// the parts to compose your own, then the parameters.
struct AccordionExample: View {
    var body: some View {
        ExamplePage(title: "Accordion", summary: "Sections that open and close under their headers, borderless, with filled headers or outlined.") {
            ExampleBlock(
                title: "Default",
                note: "The title lines up with the text around it: the highlight under the pointer reaches 8 points out past the component without moving anything.",
                code: AccordionCode.basic
            ) { AccordionColumn { AccordionBasicDemo() } }
            ExampleBlock(title: "Filled", note: "Compact filled headers, with the panels outside the fill.", code: AccordionCode.filled) {
                AccordionColumn {
                    Accordion(
                        items: [
                            AccordionItemType(key: "active", title: "Active tasks", content: "The panel stays outside the filled header surface."),
                            AccordionItemType(key: "completed", title: "Completed tasks", content: "Each header keeps the compact list-group treatment."),
                        ],
                        defaultValue: ["active"], variant: .filled, gap: 8
                    )
                }
            }
            ExampleBlock(
                title: "Outlined",
                note: "One border, with lines between the items. The first keeps a single item open; the second has its mark at the end.",
                code: AccordionCode.outlined
            ) {
                AccordionColumn {
                    Accordion(items: Self.questions, defaultValue: ["what"], variant: .outlined, multiple: false)
                    Accordion(items: Self.questions, defaultValue: ["what"], variant: .outlined, indicatorPlacement: .end)
                }
            }
            ExampleBlock(title: "Inline indicator", code: AccordionCode.inline) {
                Accordion(
                    items: [
                        AccordionItemType(key: "today", title: "Today", content: "Design review · Roadmap sync · Retro"),
                        AccordionItemType(key: "yesterday", title: "Yesterday", content: "Perf audit · Release notes"),
                        AccordionItemType(key: "week", title: "This week", content: "Onboarding revamp"),
                    ],
                    defaultValue: ["today", "yesterday"], indicatorPlacement: .inline, gap: 4
                )
            }
            ExampleBlock(
                title: "Default-open mount",
                note: "Sections that start open are there at once, with no motion. Remount to see the first drawing again; click Pricing to compare.",
                code: AccordionCode.defaultOpen
            ) { AccordionColumn { AccordionMountDemo() } }
            ExampleBlock(title: "Atom Components", note: "The arrow keys, Home and End still go between the headers of one you compose yourself.", code: AccordionCode.atoms) {
                AccordionColumn {
                    AccordionRoot(defaultValue: ["a"]) {
                        AccordionItem(value: "a") {
                            AccordionHeader { AccordionTrigger { SwiftUI.Text("Composed with atoms") } }
                            AccordionPanel {
                                SwiftUI.Text("Build custom layouts with AccordionRoot / Item / Header / Trigger / Panel while keeping keyboard navigation, accessibility and the height animation.")
                            }
                        }
                        AccordionItem(value: "b") {
                            AccordionHeader { AccordionTrigger(hideIndicator: true) { SwiftUI.Text("No indicator on this one") } }
                            AccordionPanel(hideIndicator: true) { SwiftUI.Text("What a part is given wins over what its root says.") }
                        }
                    }
                }
            }
            AccordionAPIs()
        }
    }

    private static let questions = [
        AccordionItemType(key: "what", title: "What is this?", content: "A library of controls for Mac apps, with the colours, icons and Markdown they are drawn with."),
        AccordionItemType(key: "models", title: "Which systems does it run on?", content: "macOS 14 or later. The colours and icons also build for iOS."),
        AccordionItemType(key: "selfhost", title: "How do I add it?", content: "As a Swift package, by its address."),
    ]
}

private struct AccordionColumn<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 24) { content }
            .frame(maxWidth: 480)
            .padding(16)
            .frame(maxWidth: .infinity)
    }
}

private struct AccordionBasicDemo: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            SwiftUI.Text("A paragraph of regular body text, as an alignment reference for the accordion titles below.")
                .font(.app(size: 14))
                .lineSpacing(5)
                .foregroundStyle(.textSecondary)
            Accordion(
                items: [
                    AccordionItemType(
                        key: "advanced", title: "Advanced options",
                        content: "The title text is flush with the body text above, while the hover highlight extends 8 points beyond it — no layout shift, larger hit area."
                    ),
                    AccordionItemType(key: "publish", title: "Publish settings") {
                        SwiftUI.Text("Hover the header or focus it with the keyboard to reveal the actions on the right. They stay visible while the More menu is open, and hide once the pointer leaves.")
                    } action: {
                        ActionIcon(icon: .pencilEdit02, title: "Edit", size: .small)
                        ActionIcon(icon: .delete02, title: "Delete", size: .small)
                        DropdownMenu(items: [
                            DropdownMenuItem(key: "duplicate", label: "Duplicate"),
                            DropdownMenuItem(key: "archive", label: "Archive"),
                        ]) {
                            ActionIcon(icon: .moreHorizontal, title: "More", size: .small)
                        }
                    },
                    AccordionItemType(key: "danger", title: "Danger zone", content: "This item cannot be toggled.", disabled: true),
                ],
                defaultValue: ["advanced"]
            )
        }
    }
}

private struct AccordionMountDemo: View {
    @State private var mount = 0

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                NoraUI.Button("Remount", size: .small) { mount += 1 }
                NoraUI.Text("Sections open from the start appear at once. A closed one still moves on a click.", type: .secondary, fontSize: 12)
            }
            Accordion(
                items: [
                    AccordionItemType(key: "rating", title: "Benchmarks") {
                        lines(["Intelligence 100 · Agentic 99 · Writing 78", "Design 75 · Speed 53 · Price 31"])
                    },
                    AccordionItemType(key: "context", title: "Context length", content: "1M tokens"),
                    AccordionItemType(key: "abilities", title: "Abilities") { lines(["Vision", "Tool calling", "Reasoning"]) },
                    AccordionItemType(key: "pricing", title: "Pricing", content: "Collapsed on purpose — click to compare the expand motion."),
                ],
                defaultValue: ["rating", "context", "abilities"], indicatorPlacement: .inline, gap: 8
            )
            .id(mount)
        }
    }

    private func lines(_ lines: [String]) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            ForEach(lines, id: \.self) { SwiftUI.Text($0) }
        }
        .font(.app(size: 13))
        .foregroundStyle(.textSecondary)
    }
}

private struct AccordionAPIs: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            SwiftUI.Text("APIs").font(.app(size: 18, weight: .bold)).foregroundStyle(.textPrimary)
            section("Accordion", nil, [
                .init(property: "items", description: "The sections", type: "[AccordionItemType]", defaultValue: "-"),
                .init(property: "value", description: "The keys of the open items (controlled)", type: "Binding<[String]>?", defaultValue: "-"),
                .init(property: "defaultValue", description: "The keys of the items open at first", type: "[String]", defaultValue: "[]"),
                .init(property: "variant", description: "How it looks", type: "AccordionVariant", defaultValue: ".borderless"),
                .init(property: "indicatorPlacement", description: "Where the mark that shows whether an item is open sits", type: "AccordionIndicatorPlacement", defaultValue: ".start"),
                .init(property: "hideIndicator", description: "Leaves the mark out", type: "Bool", defaultValue: "false"),
                .init(property: "multiple", description: "Lets several items be open", type: "Bool", defaultValue: "true"),
                .init(property: "gap", description: "The room between items", type: "CGFloat", defaultValue: "0"),
                .init(property: "hoverInset", description: "How far a borderless header's highlight reaches out", type: "CGFloat", defaultValue: "8"),
                .init(property: "keepMounted", description: "Keeps what a closed panel holds", type: "Bool", defaultValue: "false"),
                .init(property: "onValueChange", description: "Called with the keys of the open items", type: "([String]) -> Void", defaultValue: "-"),
            ])
            section("AccordionItemType", nil, [
                .init(property: "key", description: "Tells the item from the others", type: "String", defaultValue: "-"),
                .init(property: "title", description: "The header's title", type: "String / () -> View", defaultValue: "-"),
                .init(property: "content", description: "What opens under it", type: "String / () -> View", defaultValue: "-"),
                .init(property: "action", description: "Buttons at the header's end, shown while it is pointed at", type: "() -> View", defaultValue: "-"),
                .init(property: "alwaysShowAction", description: "Shows the actions all the time", type: "Bool", defaultValue: "false"),
                .init(property: "disabled", description: "Greys the item out and keeps it as it is", type: "Bool", defaultValue: "false"),
            ])
            section("Indicator placement", "What each AccordionIndicatorPlacement does.", [
                .init(property: ".start", description: "A chevron before the title; the panel lines up with the title", type: "-", defaultValue: "default"),
                .init(property: ".inline", description: "A small filled arrow right after the title; no indent and no reaching out, for a compact sidebar", type: "-", defaultValue: "-"),
                .init(property: ".end", description: "A chevron at the far end of the header", type: "-", defaultValue: "-"),
            ])
            section("Variants", "What each AccordionVariant looks like.", [
                .init(property: ".borderless", description: "Flush with the text around it; the highlight reaches out past it", type: "-", defaultValue: "default"),
                .init(property: ".filled", description: "Compact filled headers, with the content outside the fill", type: "-", defaultValue: "-"),
                .init(property: ".outlined", description: "A rounded border with lines between the items", type: "-", defaultValue: "-"),
            ])
        }
    }

    @ViewBuilder private func section(_ title: String, _ note: String?, _ rows: [APITable.Row]) -> some View {
        SwiftUI.Text(title).font(.app(size: 14, weight: .semibold)).foregroundStyle(.textPrimary).padding(.top, 8)
        if let note { SwiftUI.Text(note).font(.app(size: 12)).foregroundStyle(.textTertiary) }
        APITable(rows: rows)
    }
}
