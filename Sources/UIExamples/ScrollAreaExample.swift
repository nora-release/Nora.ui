import SwiftUI
import ThemeKit
import NoraUI

/// ScrollArea, laid out as LobeHub UI documents it: the fade, over a gradient, sideways, both
/// bars, fading every edge, then its parameters.
struct ScrollAreaExample: View {
    var body: some View {
        ExamplePage(
            title: "ScrollArea",
            summary: "A native scroll container with custom scrollbars and gradient scroll fade."
        ) {
            ExampleBlock(title: "Default", code: ScrollAreaCode.default) {
                ScrollArea(scrollFade: true) {
                    Flexbox(gap: 16, padding: 16) {
                        ForEach(ScrollAreaSamples.paragraphs, id: \.self) { paragraph in
                            SwiftUI.Text(paragraph)
                                .font(.app(size: 14))
                                .lineSpacing(5)
                                .foregroundStyle(.textPrimary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
                .frame(height: 192)
            }
            ExampleBlock(
                title: "Mask on gradient background",
                note: "The fade is a mask on the content, not an overlay colour, so the gradient behind shows through it.",
                code: ScrollAreaCode.background
            ) {
                ScrollArea(scrollFade: true) {
                    Flexbox(gap: 16, padding: 16) {
                        ForEach(ScrollAreaSamples.blocks, id: \.title) { block in
                            Flexbox(gap: 6, padding: 16) {
                                SwiftUI.Text(block.title).font(.app(size: 14, weight: .semibold)).foregroundStyle(.textPrimary)
                                SwiftUI.Text(block.text).font(.app(size: 13)).foregroundStyle(.textSecondary)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(RoundedRectangle(cornerRadius: 12).fill(block.tint.opacity(0.16)))
                            .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(block.tint.opacity(0.4), lineWidth: 1))
                        }
                    }
                }
                .frame(height: 280)
                .background(ScrollAreaSamples.backdrop)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
            ExampleBlock(
                title: "Horizontal fade",
                note: "scrollFade: .horizontal fades the start and end of a row that scrolls sideways: tab strips, chip lists.",
                code: ScrollAreaCode.horizontal
            ) {
                ScrollArea(.horizontal, scrollFade: .horizontal) {
                    Flexbox(horizontal: true, align: .center, gap: 8, paddingInline: 12, paddingBlock: 8) {
                        ForEach(ScrollAreaSamples.tags, id: \.self) { Tag($0, size: .large, shape: .round) }
                    }
                }
                .frame(height: 48)
            }
            ExampleBlock(title: "Both scrollbars", code: ScrollAreaCode.both) {
                ScrollArea([.horizontal, .vertical], corner: true) {
                    ScrollAreaCells(columns: 10, side: 100)
                }
                .frame(height: 320)
            }
            ExampleBlock(
                title: "Fade in both directions",
                note: "scrollFade: .both fades every edge with more beyond it; the two masks intersect, so a corner fades only where both directions overflow.",
                code: ScrollAreaCode.fadeBoth
            ) {
                ScrollArea([.horizontal, .vertical], scrollFade: .both) {
                    ScrollAreaCells(columns: 8, side: 96)
                }
                .frame(height: 240)
            }
            ScrollAreaAPIs()
        }
    }
}

/// LobeHub UI's numbered grid of cells.
private struct ScrollAreaCells: View {
    let columns: Int
    let side: CGFloat

    var body: some View {
        SwiftUI.Grid(horizontalSpacing: 12, verticalSpacing: 12) {
            ForEach(0 ..< columns, id: \.self) { row in
                SwiftUI.GridRow {
                    ForEach(0 ..< columns, id: \.self) { column in
                        SwiftUI.Text("\(row * columns + column + 1)")
                            .font(.app(size: 13))
                            .foregroundStyle(.textSecondary)
                            .frame(width: side, height: side)
                            .background(RoundedRectangle(cornerRadius: 8).fill(Color.themed { $0.content.controlBackground }))
                    }
                }
            }
        }
        .padding(20)
    }
}

private enum ScrollAreaSamples {
    static let paragraphs = [
        "Vernacular architecture is building done outside any academic tradition, and without professional guidance. It is not a particular architectural movement or style, but rather a broad category, encompassing a wide range and variety of building types, with differing methods of construction, from around the world, both historical and extant and classical and modern. Vernacular architecture constitutes 95% of the world's built environment, as estimated in 1995 by Amos Rapoport, as measured against the small percentage of new buildings every year designed by architects and built by engineers.",
        "This type of architecture usually serves immediate, local needs, is constrained by the materials available in its particular region and reflects local traditions and cultural practices. The study of vernacular architecture does not examine formally schooled architects, but instead that of the design skills and tradition of local builders, who were rarely given any attribution for the work. More recently, vernacular architecture has been examined by designers and the building industry in an effort to be more energy conscious with contemporary design and construction -- part of a broader interest in sustainable design.",
    ]

    static let blocks: [(title: String, text: String, tint: Color)] = [
        ("Glass / Light", "A translucent block — the fade should reveal the gradient behind, not a fixed background color.", .hueGray),
        ("Mint", "Different block color. The mask fade remains consistent.", .hueGreen),
        ("Azure", "Scroll a bit — the top fade ramps in, bottom ramps out near the end.", .hueBlue),
        ("Rose", "Every block has its own tint; the background stays a multi-stop gradient.", .huePink),
        ("Amber", "This demo highlights that the scroll fade is a mask on content, not an overlay gradient.", .hueOrange),
    ]

    static let tags = [
        "Vernacular", "Architecture", "Vitruvius", "De architectura", "Sustainable design", "Energy conscious",
        "Local traditions", "Cultural practices", "Folk building", "Indigenous design", "Climate-responsive", "Material literacy",
    ]

    static var backdrop: some View {
        ZStack {
            RadialGradient(colors: [Color.hueBlue.opacity(0.28), .clear], center: UnitPoint(x: 0.2, y: 0), startRadius: 0, endRadius: 320)
            RadialGradient(colors: [Color.huePink.opacity(0.22), .clear], center: UnitPoint(x: 0.85, y: 0.1), startRadius: 0, endRadius: 260)
        }
        .background(Color.themed { $0.content.layoutBackground })
    }
}

/// ScrollArea's parameters, as LobeHub UI's documentation lists them.
private struct ScrollAreaAPIs: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            SwiftUI.Text("APIs").font(.app(size: 18, weight: .bold)).foregroundStyle(.textPrimary)
            SwiftUI.Text("The bars are Nora's NoraScroller: thin thumbs over the content that widen while pointed at, shown as the system's \"Show scroll bars\" setting says. LobeHub UI's parts (Root, Viewport, Content, Scrollbar, Thumb, Corner) and disableContentFit are how a web page builds one; here they are the one view.")
                .font(.app(size: 12)).foregroundStyle(.textTertiary)
            APITable(rows: [
                .init(property: "axes", description: "The directions it scrolls, each with its bar (LobeHub UI's Scrollbar orientation)", type: "Axis.Set", defaultValue: ".vertical"),
                .init(property: "scrollFade", description: "Fades the edges with more beyond them, up to 40 deep. true is .vertical; .both intersects the two", type: "ScrollAreaFade", defaultValue: ".none"),
                .init(property: "corner", description: "Fills the corner where the two bars meet", type: "Bool", defaultValue: "false"),
            ])
        }
    }
}
