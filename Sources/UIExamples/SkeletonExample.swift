import SwiftUI
import ThemeKit
import NoraUI

/// Skeleton, laid out as LobeHub UI documents it: the playground, text, avatars, a composed one and
/// the ready-made types, then the parameters.
struct SkeletonExample: View {
    private enum Motion: String, CaseIterable { case fade, sweep, none }

    @State private var motion = Motion.fade
    @State private var height: CGFloat = 32
    @State private var radius: CGFloat = 8
    @State private var width: CGFloat = 1

    private var animated: SkeletonAnimation? { SkeletonAnimation(rawValue: motion.rawValue) }

    var body: some View {
        ExamplePage(title: "Skeleton", summary: "Placeholder blocks that stand in for content while it loads. One block, plus text lines and avatars.") {
            ExampleBlock(
                title: "Default",
                note: "fade, the default, takes the block to half and back; sweep runs a light across it. Every block on screen moves as one, and all stand still when the system asks for less motion.",
                code: SkeletonCode.playground(motion: motion == .none ? "nil" : ".\(motion.rawValue)", height: height, radius: radius, width: width)
            ) {
                ExampleControl(name: "animated", values: Motion.allCases, value: $motion)
                ExampleControl(name: "width", values: [0.3, 0.6, 1], label: { "\(Int($0 * 100))%" }, value: $width)
                ExampleControl(name: "height", values: [14, 32, 64, 120], label: { "\(Int($0))" }, value: $height)
                ExampleControl(name: "radius", values: [0, 4, 8, 16], label: { "\(Int($0))" }, value: $radius)
            } content: {
                Skeleton(width: .fraction(width), height: height, radius: radius, animated: animated)
                    .frame(maxWidth: .infinity, minHeight: 140, alignment: .leading)
            }
            ExampleBlock(
                title: "Text",
                note: "SkeletonText takes the room Text of the same size will, so nothing moves when the words come.",
                code: SkeletonCode.text
            ) {
                VStack(alignment: .leading, spacing: 16) {
                    NoraUI.Text("Title", fontSize: 20, weight: .bold)
                    SkeletonText(fontSize: 20, width: .fraction(0.4))
                    VStack(alignment: .leading, spacing: 0) {
                        ForEach(0 ..< 3, id: \.self) { _ in NoraUI.Text("Paragraph") }
                    }
                    SkeletonText(rows: 3)
                    SkeletonText(rows: 3, width: .fraction(1), .fraction(0.8), .fraction(0.6))
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            ExampleBlock(title: "Avatar", code: SkeletonCode.avatar) {
                HStack(alignment: .bottom, spacing: 16) {
                    Avatar(title: "Nora", size: 40, shape: .circle)
                    SkeletonAvatar(size: 40, shape: .circle)
                    Avatar(title: "Nora", size: 64)
                    SkeletonAvatar(size: 64)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            ExampleBlock(title: "Composed", code: SkeletonCode.composed) {
                HStack(alignment: .top, spacing: 16) {
                    SkeletonAvatar(size: 48, shape: .circle)
                    VStack(alignment: .leading, spacing: 12) {
                        SkeletonText(fontSize: 16, width: .fraction(0.3))
                        SkeletonText(rows: 3)
                        Skeleton(height: 120, radius: 8)
                    }
                }
            }
            ExampleBlock(
                title: "Types",
                note: "type draws a ready-made placeholder from the same block: text, with lines lines, a card, or a chart.",
                code: SkeletonCode.types
            ) {
                VStack(alignment: .leading, spacing: 24) {
                    Skeleton(type: .text)
                    HStack(alignment: .top, spacing: 16) {
                        Skeleton(type: .card)
                        Skeleton(type: .chart)
                    }
                }
            }
            SkeletonAPIs()
        }
    }
}

private struct SkeletonAPIs: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            SwiftUI.Text("APIs").font(.app(size: 18, weight: .bold)).foregroundStyle(.textPrimary)
            section("Skeleton", [
                .init(property: "type", description: "One block, or a placeholder for text, a card or a chart", type: "SkeletonType", defaultValue: ".block"),
                .init(property: "width", description: "Points, or a fraction of the room it is given; all of it without one", type: "SkeletonLength?", defaultValue: "-"),
                .init(property: "height", description: "A block is 14 points high without one, a chart 192", type: "CGFloat?", defaultValue: "-"),
                .init(property: "radius", description: "A block's corners, 8 points without one", type: "CGFloat?", defaultValue: "-"),
                .init(property: "animated", description: "fade or sweep; nil holds it still", type: "SkeletonAnimation?", defaultValue: ".fade"),
                .init(property: "lines", description: "text: how many lines; the last one is 60 % wide", type: "Int", defaultValue: "3"),
            ])
            section("SkeletonText", [
                .init(property: "rows", description: "Number of lines", type: "Int", defaultValue: "1"),
                .init(property: "fontSize", description: "Font size the lines stand in for", type: "CGFloat", defaultValue: "14"),
                .init(property: "lineHeight", description: "Line height the lines stand in for, in font sizes; the font's own without one", type: "CGFloat?", defaultValue: "-"),
                .init(property: "width", description: "Each line's, the last one given going for the rest; all the room without any, 66 % for the last of several", type: "SkeletonLength...", defaultValue: "-"),
                .init(property: "gap", description: "Room between lines, in place of what the line height leaves", type: "CGFloat?", defaultValue: "-"),
                .init(property: "radius", description: "The lines' corners", type: "CGFloat", defaultValue: "8"),
                .init(property: "animated", description: "Motion while loading", type: "SkeletonAnimation?", defaultValue: ".fade"),
            ])
            section("SkeletonAvatar", [
                .init(property: "size", description: "Width and height", type: "CGFloat", defaultValue: "40"),
                .init(property: "shape", description: "Avatar shape", type: "AvatarShape", defaultValue: ".square"),
                .init(property: "animated", description: "Motion while loading", type: "SkeletonAnimation?", defaultValue: ".fade"),
            ])
        }
    }

    @ViewBuilder private func section(_ title: String, _ rows: [APITable.Row]) -> some View {
        SwiftUI.Text(title).font(.app(size: 14, weight: .semibold)).foregroundStyle(.textPrimary).padding(.top, 8)
        APITable(rows: rows)
    }
}
