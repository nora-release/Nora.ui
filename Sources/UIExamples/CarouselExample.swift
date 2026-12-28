import SwiftUI
import ThemeKit
import NoraUI

/// Carousel, laid out as LobeHub UI documents it: its demo, the scrolling row and arrows of your
/// own it describes, then its parameters.
struct CarouselExample: View {
    var body: some View {
        ExamplePage(title: "Carousel", summary: "Slides with autoplay, looping, adaptive height, pill dots and a handle to move them from outside.") {
            ExampleBlock(
                title: "Basic",
                note: "A swipe with two fingers turns the slides as well. autoplay waits while the pointer is on the carousel unless pauseOnHover is off; adaptiveHeight moves its height to that of the slide that shows.",
                code: CarouselCode.basic
            ) { CarouselBasicDemo() }
            ExampleBlock(
                title: "Scroll",
                note: "layout: .scroll makes a row of slides at their own width that scrolls sideways and snaps. Its arrows, there by default, hide at either end; the index and the handle follow the slide nearest the start.",
                code: CarouselCode.scroll
            ) { CarouselScrollDemo() }
            ExampleBlock(
                title: "Arrows of your own",
                note: "arrowRender is given the direction, whether it can go that way, a label and what to do. Without loop the carousel stops at either end.",
                code: CarouselCode.arrows
            ) {
                Carousel(CarouselSample.all, loop: false, arrows: true) { CarouselCard(sample: $0, height: 160) }
                    .arrowRender { arrow in
                        NoraUI.Button(arrow.direction == .prev ? "Back" : "Next", size: .small, disabled: arrow.disabled, action: arrow.action)
                            .accessibilityLabel(arrow.label)
                    }
                    .frame(maxWidth: 420)
                    .frame(maxWidth: .infinity)
            }
            CarouselAPIs()
        }
    }
}

private struct CarouselSample: Identifiable {
    let id: String
    let color: Color
    let height: CGFloat

    static let all = [
        CarouselSample(id: "Agents", color: .themed { $0.notch.surfaceTop }, height: 160),
        CarouselSample(id: "Plugins", color: .themed { $0.decor.labelPurple }, height: 220),
        CarouselSample(id: "Knowledge", color: .themed { $0.decor.labelTeal }, height: 120),
    ]
}

private struct CarouselCard: View {
    let sample: CarouselSample
    let height: CGFloat

    var body: some View {
        SwiftUI.Text(sample.id)
            .font(.app(size: 24))
            .foregroundStyle(.inkWhite)
            .frame(maxWidth: .infinity)
            .frame(height: height)
            .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(sample.color))
    }
}

private struct CarouselBasicDemo: View {
    @State private var handle = CarouselHandle()
    @State private var index = 0

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Carousel(
                CarouselSample.all, autoplay: .seconds(4), arrows: true, adaptiveHeight: true, handle: handle,
                onIndexChange: { index = $0 }
            ) { CarouselCard(sample: $0, height: $0.height) }
            HStack(spacing: 8) {
                NoraUI.Button("Prev") { handle.prev() }
                NoraUI.Button("Next") { handle.next() }
                NoraUI.Text("Slide \(index + 1)")
            }
        }
        .frame(maxWidth: 420)
        .padding(16)
        .frame(maxWidth: .infinity, minHeight: 330, alignment: .top)
    }
}

private struct CarouselScrollDemo: View {
    @State private var snap = CarouselSnap.proximity
    @State private var index = 0

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Segmented(options: CarouselSnap.allCases.map { SegmentedOption(value: $0, label: $0.rawValue) }, value: $snap)
            Carousel(Array(1 ... 9), id: \.self, layout: .scroll, index: $index, snap: snap) { number in
                Block(variant: .outlined, align: .leading, gap: 4, padding: 16) {
                    NoraUI.Text("Release \(number)", strong: true)
                    NoraUI.Text("What changed, and when.", type: .secondary, fontSize: 12)
                }
                .frame(width: number.isMultiple(of: 3) ? 240 : 180)
            }
            NoraUI.Text("Slide \(index + 1) is at the start", type: .secondary, fontSize: 12)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct CarouselAPIs: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            SwiftUI.Text("APIs").font(.app(size: 18, weight: .bold)).foregroundStyle(.textPrimary)
            section("Carousel", [
                .init(property: "data", description: "What the slides show, one each; with id when it is not Identifiable", type: "Collection", defaultValue: "-"),
                .init(property: "layout", description: "One slide at a time, or slides at their own width in a row that scrolls sideways", type: "CarouselLayout", defaultValue: ".slide"),
                .init(property: "index", description: "The slide that shows (controlled)", type: "Binding<Int>?", defaultValue: "-"),
                .init(property: "defaultIndex", description: "The slide it starts at", type: "Int", defaultValue: "0"),
                .init(property: "autoplay", description: "slide: how long each slide stays before the next comes", type: "Duration?", defaultValue: "-"),
                .init(property: "pauseOnHover", description: "slide: holds autoplay while the pointer is on it", type: "Bool", defaultValue: "true"),
                .init(property: "loop", description: "slide: goes round at either end", type: "Bool", defaultValue: "true"),
                .init(property: "dots", description: "slide: pill dots under the slides", type: "Bool", defaultValue: "true"),
                .init(property: "arrows", description: "Buttons to either side; on by default in a row only, where they hide at its ends", type: "Bool?", defaultValue: "-"),
                .init(property: "adaptiveHeight", description: "slide: moves to the height of the slide that shows, else as tall as the tallest", type: "Bool", defaultValue: "false"),
                .init(property: "slideGap", description: "scroll: the room between slides", type: "CGFloat", defaultValue: "8"),
                .init(property: "snap", description: "scroll: how it comes to rest: none, proximity or mandatory", type: "CarouselSnap", defaultValue: ".proximity"),
                .init(property: "handle", description: "Moves it from outside", type: "CarouselHandle?", defaultValue: "-"),
                .init(property: "onIndexChange", description: "Called as it comes to another slide", type: "((Int) -> Void)?", defaultValue: "-"),
                .init(property: ".arrowRender", description: "Draws the arrows your way, in the places of its own", type: "(CarouselArrow) -> View", defaultValue: "-"),
            ])
            section("CarouselHandle", [
                .init(property: "goTo(_:)", description: "Goes to a slide", type: "(Int) -> Void", defaultValue: "-"),
                .init(property: "next()", description: "Goes to the next slide", type: "() -> Void", defaultValue: "-"),
                .init(property: "prev()", description: "Goes to the one before", type: "() -> Void", defaultValue: "-"),
            ])
        }
    }

    @ViewBuilder private func section(_ title: String, _ rows: [APITable.Row]) -> some View {
        SwiftUI.Text(title).font(.app(size: 14, weight: .semibold)).foregroundStyle(.textPrimary).padding(.top, 8)
        APITable(rows: rows)
    }
}
