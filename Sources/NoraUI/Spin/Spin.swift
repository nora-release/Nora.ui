import Hugeicons
import SwiftUI
import ThemeKit

// After LobeHub UI's Spin (MIT, see LICENSE): a loading indicator in three
// sizes, a progress ring, a network glyph for waiting on a model or agent, and a cover over content
// while it loads. Its class names and div attributes belong to the web.

/// A loading indicator. Alone it draws the glyph in place; around content it covers that content
/// with the glyph and a tip while `spinning` is true.
public struct Spin<Content: View, Indicator: View>: View {
    let size: SpinSize
    let percent: Double?
    let variant: SpinVariant
    let spinning: Bool
    let tip: String?
    let indicator: Indicator
    let content: Content
    /// What assistive apps say it is.
    private var label = "Loading"

    /// - Parameters:
    ///   - size: 14, 20 or 32 points, or any.
    ///   - percent: Draws a ring filled this far, 0 to 100, in place of the loader.
    ///   - variant: The loader, or the network for a model or agent.
    ///   - spinning: Shows the glyph; off, only the content shows.
    ///   - tip: A line under the glyph, over content.
    ///   - indicator: A glyph of your own.
    ///   - content: What the glyph covers while it spins.
    public init(
        size: SpinSize = .middle,
        percent: Double? = nil,
        variant: SpinVariant = .default,
        spinning: Bool = true,
        tip: String? = nil,
        @ViewBuilder indicator: () -> Indicator,
        @ViewBuilder content: () -> Content
    ) {
        self.size = size
        self.percent = percent
        self.variant = variant
        self.spinning = spinning
        self.tip = tip
        self.indicator = indicator()
        self.content = content()
    }

    public var body: some View {
        if Content.self == EmptyView.self {
            if spinning { status(glyph) }
        } else {
            content
                .overlay {
                    if spinning { cover }
                }
        }
    }

    private var cover: some View {
        VStack(spacing: 8) {
            glyph
            if let tip {
                SwiftUI.Text(tip).font(.app(size: 12)).foregroundStyle(.textSecondary)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.themed { $0.content.surface }.opacity(0.7))
        .contentShape(Rectangle())
        .modifier(SpinStatus(label: label))
    }

    private func status(_ view: some View) -> some View {
        view.modifier(SpinStatus(label: label))
    }

    @ViewBuilder private var glyph: some View {
        if Indicator.self != EmptyView.self {
            indicator
        } else if variant == .network {
            SpinNetworkGlyph(side: size.side).foregroundStyle(.textSecondary)
        } else if let percent {
            SpinRing(side: size.side, percent: SpinMetrics.clamped(percent))
        } else {
            Icon(.loading03, size: .points(size.side), color: .textSecondary, spin: true)
        }
    }
}

public extension Spin where Indicator == EmptyView, Content == EmptyView {
    /// A spinner on its own.
    init(size: SpinSize = .middle, percent: Double? = nil, variant: SpinVariant = .default, spinning: Bool = true) {
        self.init(size: size, percent: percent, variant: variant, spinning: spinning, indicator: { EmptyView() }, content: { EmptyView() })
    }
}

public extension Spin where Indicator == EmptyView {
    /// A spinner over content, with a tip under it.
    init(
        size: SpinSize = .middle,
        percent: Double? = nil,
        variant: SpinVariant = .default,
        spinning: Bool = true,
        tip: String? = nil,
        @ViewBuilder content: () -> Content
    ) {
        self.init(size: size, percent: percent, variant: variant, spinning: spinning, tip: tip, indicator: { EmptyView() }, content: content)
    }
}

public extension Spin where Content == EmptyView {
    /// A glyph of your own on its own.
    init(spinning: Bool = true, @ViewBuilder indicator: () -> Indicator) {
        self.init(spinning: spinning, indicator: indicator, content: { EmptyView() })
    }
}

public extension Spin where Content == EmptyView {
    /// A loader turning round a small mark of what is being done: a tool's icon, an agent's logo.
    /// - Parameter label: What VoiceOver says is being done.
    init<Mark: View>(size: SpinSize = .middle, label: String = "Loading", @ViewBuilder around mark: () -> Mark)
        where Indicator == SpinOrbit<Mark>
    {
        let mark = mark()
        self.init(size: size, indicator: { SpinOrbit(side: size.side, mark: mark) }, content: { EmptyView() })
        self.label = label
    }
}

/// An arc turning on a faint track, round a mark that stays still.
public struct SpinOrbit<Mark: View>: View {
    let side: CGFloat
    let mark: Mark

    public var body: some View {
        let line = SpinMetrics.orbitLine(side)
        ZStack {
            Circle().inset(by: line / 2).stroke(Color.textSecondary.opacity(0.2), lineWidth: line)
            Circle().inset(by: line / 2)
                .trim(from: 0, to: 0.3)
                .stroke(Color.textSecondary, style: StrokeStyle(lineWidth: line, lineCap: .round))
                .modifier(IconSpin(isOn: true))
            mark.frame(width: SpinMetrics.mark(side), height: SpinMetrics.mark(side))
        }
        .frame(width: side, height: side)
    }
}

/// Tells assistive apps the spinner says something is loading.
private struct SpinStatus: ViewModifier {
    let label: String

    func body(content: Content) -> some View {
        content
            .accessibilityElement(children: .combine)
            .accessibilityLabel(label)
            .accessibilityAddTraits(.updatesFrequently)
    }
}

/// The progress ring: a primary arc over a faint track, starting at the top.
struct SpinRing: View {
    let side: CGFloat
    let percent: Double

    var body: some View {
        let ring = SpinMetrics.ring(side)
        ZStack {
            Circle().stroke(Color.themed { $0.content.controlBackground }, lineWidth: ring.line)
            Circle()
                .trim(from: 0, to: percent / 100)
                .stroke(Color.themed { $0.content.primary }, style: StrokeStyle(lineWidth: ring.line, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(.easeOut(duration: 0.3), value: percent)
        }
        .frame(width: ring.radius * 2, height: ring.radius * 2)
        .frame(width: side, height: side)
        .accessibilityValue("\(Int(percent.rounded())) percent")
    }
}

/// The network: three layers of nodes joined by faint lines, the nodes pulsing one after another,
/// particles flowing across and a breathing core. Still when motion
/// is reduced.
struct SpinNetworkGlyph: View {
    let side: CGFloat
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.animation(paused: reduceMotion)) { timeline in
            let time = reduceMotion ? 0 : timeline.date.timeIntervalSinceReferenceDate
            Canvas { context, _ in
                draw(in: &context, at: time)
            }
        }
        .frame(width: side, height: side)
    }

    private func draw(in context: inout GraphicsContext, at time: Double) {
        context.scaleBy(x: side / 100, y: side / 100)
        let still = reduceMotion
        var lines = Path()
        for (from, to) in SpinNetwork.lines {
            lines.move(to: from)
            lines.addLine(to: to)
        }
        context.opacity = 0.3
        context.stroke(lines, with: .foreground, lineWidth: 0.5)

        let node = SpinNetwork.minimum(6, side: side, floor: 2)
        for (index, point) in SpinNetwork.nodes.enumerated() {
            context.opacity = still ? 1 : SpinNetwork.pulse(SpinNetwork.phase(time, delay: Double(index) * 0.2), low: 0.3)
            context.fill(Path(ellipseIn: square(at: point, side: node)), with: .foreground)
        }

        let particle = SpinNetwork.minimum(3, side: side, floor: 1.5)
        for index in 0 ..< 3 where !still {
            let phase = SpinNetwork.phase(time, delay: Double(index) * 0.6)
            let x = 25 + 50 * SpinNetwork.ease(phase)
            context.opacity = SpinNetwork.pulse(phase, low: 0.5)
            context.fill(Path(ellipseIn: square(at: CGPoint(x: x, y: 50), side: particle)), with: .foreground)
        }

        let breath = still ? 1 : SpinNetwork.pulse(SpinNetwork.phase(time), low: 0)
        let core = 6 * (0.8 + 0.2 * breath)
        context.opacity = 0.5 + 0.5 * breath
        context.fill(Path(square(at: CGPoint(x: 50, y: 50), side: core)), with: .foreground)
    }

    private func square(at center: CGPoint, side: CGFloat) -> CGRect {
        CGRect(x: center.x - side / 2, y: center.y - side / 2, width: side, height: side)
    }
}
