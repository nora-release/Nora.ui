import SwiftUI
import ThemeKit

/// Slides shown one at a time, with dots, arrows and turning on its own, or in a row that scrolls
/// sideways.
public struct Carousel<Data: RandomAccessCollection, ID: Hashable, Slide: View>: View {
    private let slides: [CarouselSlide<Data.Element, ID>]
    private let options: CarouselSettings
    private let index: Binding<Int>?
    private let defaultIndex: Int
    private let handle: CarouselHandle?
    private let onIndexChange: ((Int) -> Void)?
    private let content: (Data.Element) -> Slide
    private var arrow: ((CarouselArrow) -> AnyView)?

    @State private var own: Int
    @State private var isHovered = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// - Parameters:
    ///   - data: What the slides show, one each.
    ///   - id: Tells the slides apart.
    ///   - layout: One slide at a time, or a scrolling row.
    ///   - index: The slide that shows, kept by you; in a row, the one nearest its start.
    ///   - defaultIndex: The slide it starts at.
    ///   - autoplay: How long each slide stays before the next comes; nil leaves that to the person.
    ///   - pauseOnHover: Holds `autoplay` while the pointer is on the carousel.
    ///   - loop: Goes round at either end.
    ///   - dots: A dot for each slide under them.
    ///   - arrows: Buttons to either side; nil is for a row only, where they hide at its ends.
    ///   - adaptiveHeight: As tall as the slide that shows, else as the tallest.
    ///   - slideGap: The room between a row's slides.
    ///   - snap: How a row comes to rest.
    ///   - handle: Moves it from outside.
    ///   - onIndexChange: Called as it comes to another slide.
    public init(
        _ data: Data,
        id: KeyPath<Data.Element, ID>,
        layout: CarouselLayout = .slide,
        index: Binding<Int>? = nil,
        defaultIndex: Int = 0,
        autoplay: Duration? = nil,
        pauseOnHover: Bool = true,
        loop: Bool = true,
        dots: Bool = true,
        arrows: Bool? = nil,
        adaptiveHeight: Bool = false,
        slideGap: CGFloat = 8,
        snap: CarouselSnap = .proximity,
        handle: CarouselHandle? = nil,
        onIndexChange: ((Int) -> Void)? = nil,
        @ViewBuilder content: @escaping (Data.Element) -> Slide
    ) {
        slides = data.enumerated().map { CarouselSlide(index: $0.offset, id: $0.element[keyPath: id], element: $0.element) }
        options = CarouselSettings(
            layout: layout, autoplay: autoplay, pauseOnHover: pauseOnHover, loop: loop, dots: dots,
            arrows: arrows ?? (layout == .scroll), adaptiveHeight: adaptiveHeight, slideGap: slideGap, snap: snap
        )
        self.index = index
        self.defaultIndex = defaultIndex
        self.handle = handle
        self.onIndexChange = onIndexChange
        self.content = content
        _own = State(initialValue: defaultIndex)
    }

    /// Draws the arrows your way, in the places of its own.
    public func arrowRender(@ViewBuilder _ render: @escaping (CarouselArrow) -> some View) -> Self {
        var copy = self
        copy.arrow = { AnyView(render($0)) }
        return copy
    }

    public var body: some View {
        Group {
            if options.layout == .scroll {
                CarouselRow(
                    slides: slides, gap: options.slideGap, snap: options.snap, index: index?.wrappedValue,
                    defaultIndex: index?.wrappedValue ?? defaultIndex, handle: handle, settled: set, content: content
                ) { direction, disabled, action in
                    arrow(direction, disabled: disabled, hides: true, action: action)
                }
            } else {
                stage
            }
        }
        .accessibilityElement(children: .contain)
        .onHover { isHovered = $0 }
        .task(id: turn) { await waitToTurn() }
    }

    // MARK: - One slide at a time

    private var current: Int { CarouselMath.target(index?.wrappedValue ?? own, count: slides.count, loop: false) }

    private var stage: some View {
        let _ = connect()
        return VStack(spacing: 0) {
            CarouselTrack(index: current, isAdaptive: options.adaptiveHeight) {
                ForEach(slides, id: \.id) { slide in
                    let isShown = slide.index == current
                    content(slide.element)
                        .allowsHitTesting(isShown)
                        .accessibilityElement(children: .contain)
                        .accessibilityLabel("\(slide.index + 1) of \(slides.count)")
                        .accessibilityHidden(!isShown)
                }
            }
            .clipped()
            .contentShape(Rectangle())
            .background(CarouselSwipeReader { turned in step(turned == .next ? 1 : -1) })
            .overlay { stageArrows }
            if options.dots, slides.count > 1 { dots }
        }
        .animation(motion, value: current)
    }

    @ViewBuilder private var stageArrows: some View {
        if options.arrows, slides.count > 1 {
            HStack(spacing: 0) {
                arrow(.prev, disabled: !options.loop && current == 0, hides: false) { step(-1) }
                Spacer(minLength: 0)
                arrow(.next, disabled: !options.loop && current == slides.count - 1, hides: false) { step(1) }
            }
            .padding(.horizontal, 8)
        }
    }

    private var dots: some View {
        HStack(spacing: 0) {
            ForEach(slides, id: \.id) { slide in
                CarouselDot(isCurrent: slide.index == current, label: "Go to slide \(slide.index + 1)") { go(to: slide.index) }
            }
        }
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.2), value: current)
        // They move down with the slides as one, however fast each stretches.
        .geometryGroup()
        // The dots' own room, which takes clicks, is taken off.
        .padding(.vertical, 10 - CarouselDot.room)
        .frame(maxWidth: .infinity)
    }

    private func connect() {
        handle?.go = go
        handle?.step = step
    }

    private func step(_ by: Int) { go(to: current + by) }

    private func go(to target: Int) {
        guard !slides.isEmpty else { return }
        let next = CarouselMath.target(target, count: slides.count, loop: options.loop)
        if next != current { set(next) }
    }

    private func set(_ next: Int) {
        // What stands under the carousel moves with its height.
        withAnimation(options.layout == .slide ? motion : nil) {
            if let index { index.wrappedValue = next } else { own = next }
        }
        onIndexChange?(next)
    }

    private var motion: Animation? { reduceMotion ? nil : .timingCurve(0.2, 0.8, 0.2, 1, duration: 0.4) }

    // MARK: - Turning on its own

    /// What starts the wait for the next slide again.
    private struct Turn: Equatable {
        var index: Int
        var wait: Duration?
    }

    private var turn: Turn {
        let isHeld = options.pauseOnHover && isHovered
        let isAtEnd = !options.loop && current >= slides.count - 1
        let waits = options.layout == .slide && slides.count > 1 && !isHeld && !isAtEnd
        return Turn(index: current, wait: waits ? options.autoplay : nil)
    }

    private func waitToTurn() async {
        guard let wait = turn.wait, wait > .zero else { return }
        try? await Task.sleep(for: wait)
        if !Task.isCancelled { step(1) }
    }

    // MARK: - Arrows

    @ViewBuilder
    private func arrow(_ direction: CarouselDirection, disabled: Bool, hides: Bool, action: @escaping () -> Void) -> some View {
        let label = direction == .prev ? "Previous slide" : "Next slide"
        if let arrow {
            arrow(CarouselArrow(direction: direction, disabled: disabled, label: label, action: action))
        } else {
            ActionIcon(
                icon: direction == .prev ? .chevronLeft : .chevronRight,
                size: .custom(blockSize: 28, borderRadius: 14, size: 16), disabled: disabled, action: action
            )
            .accessibilityLabel(label)
            .background {
                Circle().fill(Color.themed { $0.content.surface })
                    .shadow(color: .themed { $0.ink.black }.opacity(0.12), radius: 2, y: 1)
            }
            .opacity(hides && disabled ? 0 : 1)
            .accessibilityHidden(hides && disabled)
        }
    }
}

extension Carousel where Data.Element: Identifiable, ID == Data.Element.ID {
    public init(
        _ data: Data,
        layout: CarouselLayout = .slide,
        index: Binding<Int>? = nil,
        defaultIndex: Int = 0,
        autoplay: Duration? = nil,
        pauseOnHover: Bool = true,
        loop: Bool = true,
        dots: Bool = true,
        arrows: Bool? = nil,
        adaptiveHeight: Bool = false,
        slideGap: CGFloat = 8,
        snap: CarouselSnap = .proximity,
        handle: CarouselHandle? = nil,
        onIndexChange: ((Int) -> Void)? = nil,
        @ViewBuilder content: @escaping (Data.Element) -> Slide
    ) {
        self.init(
            data, id: \.id, layout: layout, index: index, defaultIndex: defaultIndex, autoplay: autoplay,
            pauseOnHover: pauseOnHover, loop: loop, dots: dots, arrows: arrows, adaptiveHeight: adaptiveHeight,
            slideGap: slideGap, snap: snap, handle: handle, onIndexChange: onIndexChange, content: content
        )
    }
}

struct CarouselSettings {
    var layout: CarouselLayout
    var autoplay: Duration?
    var pauseOnHover: Bool
    var loop: Bool
    var dots: Bool
    var arrows: Bool
    var adaptiveHeight: Bool
    var slideGap: CGFloat
    var snap: CarouselSnap
}

struct CarouselSlide<Element, ID: Hashable> {
    let index: Int
    let id: ID
    let element: Element
}

/// A dot, which stretches into a pill for the slide that shows.
private struct CarouselDot: View {
    /// The room around it that takes clicks as well: half of what lies between two.
    static let room: CGFloat = 3

    let isCurrent: Bool
    let label: String
    let action: () -> Void

    @State private var isHovered = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        SwiftUI.Button(action: action) {
            ZStack {
                // Three tints that fade past one another: one tint going to another flashes.
                Capsule().fill(Color.themed { $0.content.controlActive }).opacity(isCurrent || isHovered ? 0 : 1)
                Capsule().fill(.textQuaternary).opacity(isHovered && !isCurrent ? 1 : 0)
                Capsule().fill(.textPrimary).opacity(isCurrent ? 1 : 0)
            }
            .frame(width: isCurrent ? 18 : 6, height: 6)
            .padding(Self.room)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { inside in
            isHovered = inside
            if inside { NSCursor.pointingHand.push() } else { NSCursor.pop() }
        }
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.2), value: isHovered)
        .accessibilityLabel(label)
        .accessibilityAddTraits(isCurrent ? .isSelected : [])
    }
}
