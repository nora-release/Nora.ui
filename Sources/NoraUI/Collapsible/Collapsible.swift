import SwiftUI

// After LobeHub UI's Collapsible (MIT, see LICENSE).

/// Shows and hides its content with a height, a fade and a small slide, for a section that has a
/// header of its own. One that starts open is there at once.
public struct Collapsible<Content: View>: View {
    private let open: Bool
    private let keepMounted: Bool
    private let content: Content

    /// How much of the content shows, from 0 to 1.
    @State private var progress: CGFloat
    /// Whether the content is there: from when it starts to open until it has closed.
    @State private var isPresent: Bool
    /// Whether it last set out from closed, which is when it slides up into place.
    @State private var isEntering = true
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// - Parameters:
    ///   - open: Whether the content shows.
    ///   - keepMounted: Keeps the content, and what has been typed or picked in it, while it is closed.
    public init(open: Bool, keepMounted: Bool = false, @ViewBuilder content: () -> Content) {
        self.open = open
        self.keepMounted = keepMounted
        self.content = content()
        _progress = State(initialValue: open ? 1 : 0)
        _isPresent = State(initialValue: open)
    }

    public var body: some View {
        // The fade and the slide are outside the condition: on content just put in, they would have
        // nothing to move from.
        VStack(alignment: .leading, spacing: 0) {
            if isPresent || keepMounted { content.disabled(!isPresent) }
        }
        .modifier(CollapsibleSlide(progress: progress, isEntering: isEntering))
        .opacity(progress)
        .fixedSize(horizontal: false, vertical: true)
        .frame(height: progress == 0 ? 0 : nil, alignment: .top)
        .clipShape(CollapsibleClip(progress: progress))
        .allowsHitTesting(open)
        .accessibilityHidden(!open)
        .onChange(of: open) { _, open in move(to: open) }
    }

    private func move(to open: Bool) {
        // One turned round halfway goes back the way it came.
        if progress == (open ? 0 : 1), isPresent != open { isEntering = open }
        if open { isPresent = true }
        guard !reduceMotion else {
            progress = open ? 1 : 0
            isPresent = open
            return
        }
        withAnimation(CollapsibleMotion.ease) {
            progress = open ? 1 : 0
        } completion: {
            // Opened again meanwhile, it stays.
            if progress == 0 { isPresent = false }
        }
    }
}

enum CollapsibleMotion {
    /// LobeHub UI's `motionEaseOut`, over the time a panel takes.
    static let ease = Animation.timingCurve(0.215, 0.61, 0.355, 1, duration: 0.2)
}

/// Slides the content up from under its place as it comes, and on up as it goes.
struct CollapsibleSlide: GeometryEffect {
    var progress: CGFloat
    let isEntering: Bool

    var animatableData: CGFloat {
        get { progress }
        set { progress = newValue }
    }

    func effectValue(size _: CGSize) -> ProjectionTransform {
        ProjectionTransform(CGAffineTransform(translationX: 0, y: (1 - progress) * (isEntering ? 6 : -6)))
    }
}

/// Cuts the content at its height while it moves; open, it leaves room for a focus ring or a shadow.
struct CollapsibleClip: Shape {
    var progress: CGFloat

    var animatableData: CGFloat {
        get { progress }
        set { progress = newValue }
    }

    func path(in rect: CGRect) -> Path {
        Path(progress < 1 ? rect.insetBy(dx: -100, dy: 0) : rect.insetBy(dx: -100, dy: -100))
    }
}
