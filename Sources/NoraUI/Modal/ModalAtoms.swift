import Hugeicons
import SwiftUI
import ThemeKit

// After LobeHub UI's Modal atoms (MIT, see LICENSE). ModalPortal, ModalBackdrop,
// ModalPopup and ModalViewport are one window here: ModalRoot takes the popup's width and whether
// there is a backdrop. Its class names, styles, zIndex and initialFocus belong to the web.

/// A modal built from parts: put a `ModalHeader`, `ModalContent` and `ModalFooter` in it. It
/// shows while `open` is true and asks `onOpenChange(false)` when Escape, a `ModalClose` or a
/// click outside closes it.
public struct ModalRoot<Content: View>: View {
    let open: Bool
    let onOpenChange: (Bool) -> Void
    let width: WindowLength?
    let height: WindowLength?
    let mask: Bool
    let maskClosable: Bool
    let keyboard: Bool
    let draggable: Bool
    let afterOpenChange: ((Bool) -> Void)?
    let content: Content

    @State private var presenter = ModalPresenter()

    /// - Parameters:
    ///   - open: Whether it shows.
    ///   - onOpenChange: Told `false` when it is asked to close: set `open` to false.
    ///   - width: The panel's width: 520 unless given, and never wider than the window less 32.
    ///   - height: The panel's height; its body takes what the header and footer leave.
    ///   - mask: Tints the window behind it.
    ///   - maskClosable: A click outside it closes it; else the panel shakes.
    ///   - keyboard: Escape closes it.
    ///   - draggable: Its header moves it.
    ///   - afterOpenChange: Called once it has grown in or faded out.
    ///   - content: Its parts.
    public init(
        open: Bool,
        onOpenChange: @escaping (Bool) -> Void,
        width: WindowLength? = nil,
        height: WindowLength? = nil,
        mask: Bool = true,
        maskClosable: Bool = true,
        keyboard: Bool = true,
        draggable: Bool = false,
        afterOpenChange: ((Bool) -> Void)? = nil,
        @ViewBuilder content: () -> Content
    ) {
        self.open = open
        self.onOpenChange = onOpenChange
        self.width = width
        self.height = height
        self.mask = mask
        self.maskClosable = maskClosable
        self.keyboard = keyboard
        self.draggable = draggable
        self.afterOpenChange = afterOpenChange
        self.content = content()
    }

    public var body: some View {
        ModalAnchor(presenter: presenter) { environment in
            configure(environment)
        } sync: {
            presenter.sync(open: open)
        }
        .frame(width: 0, height: 0)
        .accessibilityHidden(true)
        .onDisappear { presenter.tearDown() }
    }

    private func configure(_ environment: EnvironmentValues) {
        let model = presenter.model
        model.width = width
        model.height = height
        model.mask = mask
        if open, !presenter.isOpen { model.maskClosable = maskClosable }
        model.draggable = draggable
        // Closing, it keeps what it showed until it is gone.
        if open { model.content = AnyView(content) }
        model.environment = environment
        model.onDismiss = { onOpenChange(false) }
        presenter.keyboard = keyboard
        presenter.afterOpenChange = afterOpenChange
    }
}

/// The modal's window: the backdrop, and the panel at its middle.
struct ModalWindowRoot: View {
    let model: ModalModel

    var body: some View {
        ZStack {
            Color.themed { $0.content.surface }.opacity(model.mask ? 0.6 : 0)
                .opacity(model.shown ? 1 : 0)
                .animation(ModalMetrics.backdrop, value: model.shown)
                .contentShape(Rectangle())
                .onTapGesture { model.outsidePress() }
            ModalPanel(model: model)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .environment(\.modalPanel, model)
        .environment(\.modalContext, model.context)
        .environment(\.self, model.environment)
        .ignoresSafeArea()
    }
}

/// The panel: its parts on the elevated background, in a hairline ring with a soft shadow; it
/// fades in, shakes when a click outside may not close it, and moves where its header drags it.
private struct ModalPanel: View {
    let model: ModalModel

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: model.fullscreen ? 0 : ModalMetrics.radius, style: .continuous)
        VStack(spacing: 0) { model.content }
            .frame(width: model.fullscreen ? model.available.width : ModalMetrics.panelWidth(model.width, in: model.available))
            .frame(height: model.fullscreen ? model.available.height : ModalMetrics.panelHeight(model.height, in: model.available))
            .modalHeightCap(model.fullscreen ? .infinity : ModalMetrics.maxHeight(in: model.available))
            .background(shape.fill(Color.themed { $0.window.panel }))
            .clipShape(shape)
            .overlay { if !model.fullscreen { shape.strokeBorder(Color.themed { $0.content.border }, lineWidth: 1) } }
            .shadow(color: Color.themed { $0.ink.black }.opacity(0.12), radius: 16, y: 8)
            .shadow(color: Color.themed { $0.ink.black }.opacity(0.05), radius: 3, y: 1)
            .onGeometryChange(for: CGSize.self) { $0.size } action: { size in
                if model.panelSize != size { model.panelSize = size }
            }
            .keyframeAnimator(initialValue: CGFloat(0), trigger: model.denials) { panel, x in
                panel.offset(x: x)
            } keyframes: { _ in
                KeyframeTrack {
                    LinearKeyframe(-5, duration: 0.056)
                    LinearKeyframe(5, duration: 0.056)
                    LinearKeyframe(-3, duration: 0.056)
                    LinearKeyframe(2, duration: 0.056)
                    LinearKeyframe(0, duration: 0.056)
                }
            }
            .offset(model.fullscreen ? .zero : model.dragOffset)
            // It fades and does not grow: see PopupGrowth.
            .opacity(model.shown ? 1 : 0)
            .animation(ModalMetrics.enter, value: model.fullscreen)
    }
}

/// A modal's title row: put a `ModalTitle` and a `ModalClose` in it. It moves a draggable modal.
public struct ModalHeader<Content: View>: View {
    let content: Content
    @Environment(\.modalPanel) private var panel

    public init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    public var body: some View {
        HStack(spacing: 8) { content }
            .padding(.vertical, 8)
            .padding(.horizontal, 16)
            .frame(maxWidth: .infinity, minHeight: 48, alignment: .leading)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 2, coordinateSpace: .global)
                    .onChanged { panel?.drag($0.translation) }
                    .onEnded { _ in panel?.dragEnded() }
            )
    }
}

/// A modal's title, taking the header's room up to its buttons.
public struct ModalTitle: View {
    let title: String

    public init(_ title: String) {
        self.title = title
    }

    public var body: some View {
        SwiftUI.Text(title)
            .font(.app(size: 14, weight: .semibold))
            .foregroundStyle(.textPrimary)
            .lineSpacing(2)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityAddTraits(.isHeader)
    }
}

/// Closes the modal it is in: a × button, or around a view of your own, such as a Cancel button.
public struct ModalClose<Label: View>: View {
    let icon: Hugeicon?
    let label: Label?
    @Environment(\.modalContext) private var modal

    public init(@ViewBuilder label: () -> Label) {
        self.icon = nil
        self.label = label()
    }

    public var body: some View {
        if let label {
            label.simultaneousGesture(TapGesture().onEnded { modal.close() })
        } else {
            ModalIconButton(icon: icon ?? .cancel01, side: 32, iconSize: 16, label: "Close") { modal.close() }
        }
    }
}

public extension ModalClose where Label == EmptyView {
    /// The × button, or another icon.
    init(icon: Hugeicon? = nil) {
        self.icon = icon
        self.label = nil
    }
}

/// A modal's body, which scrolls once the window has no more room for it.
public struct ModalContent<Content: View>: View {
    let content: Content
    let insets: EdgeInsets
    @Environment(\.modalPanel) private var panel
    @State private var height: CGFloat = 0
    @State private var viewport: CGFloat = 0

    public init(@ViewBuilder content: () -> Content) {
        self.init(insets: EdgeInsets(top: 0, leading: 16, bottom: 16, trailing: 16), content: content)
    }

    init(insets: EdgeInsets, @ViewBuilder content: () -> Content) {
        self.content = content()
        self.insets = insets
    }

    public var body: some View {
        ScrollView {
            content
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .padding(insets)
                .frame(minHeight: fillHeight)
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { height = $0 }
        }
        .scrollBounceBehavior(.basedOnSize)
        .frame(maxHeight: panel?.fills == true ? .infinity : height)
        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { viewport = $0 }
    }

    /// A body in a panel of fixed height reaches its foot, so what fills it can.
    private var fillHeight: CGFloat? {
        panel?.fills == true ? viewport : nil
    }
}

/// A modal's buttons, at its end.
public struct ModalFooter<Content: View>: View {
    let variant: ModalFooterVariant
    let content: Content

    public init(variant: ModalFooterVariant = .filled, @ViewBuilder content: () -> Content) {
        self.variant = variant
        self.content = content()
    }

    public var body: some View {
        HStack(spacing: 8) { content }
            .frame(maxWidth: .infinity, alignment: .trailing)
            .padding(.vertical, 12)
            .padding(.horizontal, 16)
            .background {
                if variant == .filled { Color.themed { $0.content.controlBackground } }
            }
            .overlay(alignment: .top) {
                if variant == .filled {
                    Rectangle().fill(Color.themed { $0.content.border }).frame(height: 1)
                }
            }
    }
}

/// Fills the window with the modal, or puts it back.
struct ModalFullscreenToggle: View {
    @Environment(\.modalPanel) private var panel

    var body: some View {
        let on = panel?.fullscreen == true
        ModalIconButton(icon: on ? .arrowShrink01 : .arrowExpand01, side: 28, iconSize: 14, label: on ? "Exit fullscreen" : "Fullscreen") {
            panel?.fullscreen.toggle()
        }
    }
}

/// The header's round-cornered icon buttons, tertiary until the pointer is on them.
struct ModalIconButton: View {
    let icon: Hugeicon
    let side: CGFloat
    let iconSize: CGFloat
    let label: String
    let action: () -> Void

    @State private var hovered = false

    var body: some View {
        SwiftUI.Button(action: action) {
            Icon(icon, size: .points(iconSize), color: hovered ? .textPrimary : .textTertiary)
                .frame(width: side, height: side)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(Color.themed { $0.content.controlHover }.opacity(hovered ? 1 : 0))
                )
                .contentShape(Rectangle())
                .scaleEffect(hovered ? 1.04 : 1)
        }
        .buttonStyle(.plain)
        .onHover { hovered = $0 }
        .animation(.timingCurve(0.32, 0.72, 0, 1, duration: 0.16), value: hovered)
        .accessibilityLabel(label)
    }
}

/// Offers the panel no more than `maxHeight` and keeps its own height below that, where a
/// frame with only a maximum would stretch to it.
private struct ModalHeightCap: Layout {
    let maxHeight: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache _: inout ()) -> CGSize {
        guard let panel = subviews.first else { return .zero }
        let size = panel.sizeThatFits(capped(proposal))
        return CGSize(width: size.width, height: min(size.height, maxHeight))
    }

    func placeSubviews(in bounds: CGRect, proposal _: ProposedViewSize, subviews: Subviews, cache _: inout ()) {
        subviews.first?.place(at: bounds.origin, proposal: ProposedViewSize(bounds.size))
    }

    private func capped(_ proposal: ProposedViewSize) -> ProposedViewSize {
        ProposedViewSize(width: proposal.width, height: min(proposal.height ?? maxHeight, maxHeight))
    }
}

private extension View {
    func modalHeightCap(_ maxHeight: CGFloat) -> some View {
        ModalHeightCap(maxHeight: maxHeight) { self }
    }
}
