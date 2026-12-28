import SwiftUI
import ThemeKit

/// One hover layer that glides between the rows inside it instead of blinking on each one, as
/// LobeHub UI's GlideHighlight: mark each row with `glideRow()`. The layer fades in on the first
/// row the pointer meets, then slides to the next, across both axes, so the same container works
/// for a list or a row of tabs; the rows need no hover fill of their own. It goes when the
/// pointer leaves the container or rests on a disabled row, and while `disabled` is set.
public struct GlideHighlight<Content: View>: View {
    private let disabled: Bool
    private let radius: CGFloat
    private let color: Color?
    private let content: Content

    @State private var model = GlideHighlightModel()
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(
        disabled: Bool = false,
        radius: CGFloat = 6,
        color: Color? = nil,
        @ViewBuilder content: () -> Content
    ) {
        self.disabled = disabled
        self.radius = radius
        self.color = color
        self.content = content()
    }

    public var body: some View {
        content
            .coordinateSpace(.named(model.space))
            .environment(\.glideHighlight, model)
            .background(alignment: .topLeading) {
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .fill(color ?? Color.themed { $0.content.controlBackground })
                    .frame(width: model.box.width, height: model.box.height)
                    .offset(x: model.box.minX, y: model.box.minY)
                    .opacity(model.isVisible ? 1 : 0)
                    .allowsHitTesting(false)
            }
            .onHover { inside in
                if !inside { model.hide() }
            }
            .onAppear { configure() }
            .onChange(of: disabled) { _, _ in configure() }
            .onChange(of: reduceMotion) { _, _ in configure() }
    }

    private func configure() {
        model.disabled = disabled
        model.animates = !reduceMotion
        if disabled { model.hide() }
    }
}

extension View {
    /// Marks a row a `GlideHighlight` around it may land on. A disabled row, or one whose
    /// environment is disabled, puts the highlight away instead.
    public func glideRow(disabled: Bool = false) -> some View {
        modifier(GlideRow(disabled: disabled))
    }
}

/// Where the highlight is and whether it shows, which the rows move and the layer follows.
@MainActor @Observable
final class GlideHighlightModel {
    let space = UUID()
    private(set) var box = CGRect.zero
    private(set) var isVisible = false
    private(set) var current: UUID?
    var disabled = false
    var animates = true
    @ObservationIgnored private var frames: [UUID: CGRect] = [:]

    /// The pointer came onto a row: fade in on it, or slide there from the row it was on.
    func enter(_ row: UUID, disabled rowDisabled: Bool) {
        guard !disabled else { return }
        guard !rowDisabled else {
            hide()
            return
        }
        guard let frame = frames[row] else { return }
        current = row
        if isVisible {
            guard frame != box else { return }
            withAnimation(animates ? GlideHighlightMetrics.glide : nil) { box = frame }
            return
        }
        var instant = Transaction()
        instant.disablesAnimations = true
        withTransaction(instant) { box = frame }
        withAnimation(animates ? GlideHighlightMetrics.fade : nil) { isVisible = true }
    }

    func hide() {
        current = nil
        guard isVisible else { return }
        withAnimation(animates ? GlideHighlightMetrics.fade : nil) { isVisible = false }
    }

    /// A row was laid out again; the highlight keeps to the row it is on.
    func update(_ row: UUID, frame: CGRect) {
        frames[row] = frame
        guard current == row, frame != box else { return }
        var instant = Transaction()
        instant.disablesAnimations = true
        withTransaction(instant) { box = frame }
    }

    func remove(_ row: UUID) {
        frames[row] = nil
        if current == row { hide() }
    }
}

enum GlideHighlightMetrics {
    static let glide = Animation.timingCurve(0.23, 1, 0.32, 1, duration: 0.22)
    static let fade = Animation.easeInOut(duration: 0.15)
}

extension EnvironmentValues {
    @Entry var glideHighlight: GlideHighlightModel?
}

private struct GlideRow: ViewModifier {
    let disabled: Bool

    @State private var id = UUID()
    @Environment(\.glideHighlight) private var model
    @Environment(\.isEnabled) private var isEnabled

    func body(content: Content) -> some View {
        if let model {
            content
                .onGeometryChange(for: CGRect.self) { $0.frame(in: .named(model.space)) } action: { frame in
                    model.update(id, frame: frame)
                }
                .onHover { inside in
                    if inside { model.enter(id, disabled: disabled || !isEnabled) }
                }
                .onDisappear { model.remove(id) }
        } else {
            content
        }
    }
}
