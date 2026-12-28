import AppKit
import Hugeicons
import SwiftUI

// After LobeHub UI's FloatingPanel (MIT, see LICENSE): a panel anchored to a
// corner of the window for side conversations, task runs and inspectors, resizable from its free
// edges, with no mask by default so the window behind stays usable. A bottom-right panel moves the
// bottom-right toasts out of its way. LobeHub UI's class names, getContainer, zIndex, ariaLabel,
// modal and motionProps belong to the web and are left out.

/// A panel floating in a corner of the window. Put it anywhere in a view; it shows while `open` is
/// true and asks `onClose` to close it when its close button, Escape or its mask is used.
public struct FloatingPanel<Content: View, Actions: View, Footer: View>: View {
    let open: Bool
    let onClose: () -> Void
    let placement: FloatingPanelPlacement
    let offset: CGSize
    let title: String?
    let width: CGFloat?
    let height: CGFloat?
    let minWidth: CGFloat?
    let minHeight: CGFloat?
    let maxWidth: CGFloat?
    let maxHeight: CGFloat?
    let resizable: Bool
    let closable: Bool
    let closeIcon: Hugeicon?
    let keyboard: Bool
    let mask: Bool
    let maskClosable: Bool
    let onResize: ((FloatingPanelSize) -> Void)?
    let onResizeEnd: ((FloatingPanelSize) -> Void)?
    let afterClose: (() -> Void)?
    let content: Content
    let actions: Actions
    let footer: Footer

    @Environment(\.toast) private var toasts
    @State private var presenter = FloatingPanelPresenter()

    /// - Parameters:
    ///   - open: Whether it shows.
    ///   - onClose: Asked to close it: set `open` to false.
    ///   - placement: The window corner it is anchored to.
    ///   - offset: Its distance from that corner: 8 points each way unless given.
    ///   - title: The header's title.
    ///   - width: Its width: up to 640 points unless given.
    ///   - height: Its height: what its parts ask for unless given.
    ///   - minWidth: The narrowest a drag makes it: 320 unless given.
    ///   - minHeight: The shortest a drag makes it: 180 unless given.
    ///   - maxWidth: The widest a drag makes it: the window less 16 points unless given.
    ///   - maxHeight: The tallest a drag makes it: the window less 16 points unless given.
    ///   - resizable: Its free edges and corner resize it.
    ///   - closable: Shows the close button.
    ///   - closeIcon: The close button's icon.
    ///   - keyboard: Escape closes it.
    ///   - mask: Dims the window behind it, which then cannot be used until it closes.
    ///   - maskClosable: A click on the mask closes it.
    ///   - onResize: Called as a drag resizes it.
    ///   - onResizeEnd: Called with its size when a drag ends.
    ///   - afterClose: Called once it has faded out.
    ///   - content: The body, which scrolls when taller than the panel.
    ///   - actions: Views in the header, before the close button.
    ///   - footer: The footer's views, at its end.
    public init(
        open: Bool,
        onClose: @escaping () -> Void,
        placement: FloatingPanelPlacement = .bottomRight,
        offset: CGSize = CGSize(width: 8, height: 8),
        title: String? = nil,
        width: CGFloat? = nil,
        height: CGFloat? = nil,
        minWidth: CGFloat? = nil,
        minHeight: CGFloat? = nil,
        maxWidth: CGFloat? = nil,
        maxHeight: CGFloat? = nil,
        resizable: Bool = true,
        closable: Bool = true,
        closeIcon: Hugeicon? = nil,
        keyboard: Bool = true,
        mask: Bool = false,
        maskClosable: Bool = true,
        onResize: ((FloatingPanelSize) -> Void)? = nil,
        onResizeEnd: ((FloatingPanelSize) -> Void)? = nil,
        afterClose: (() -> Void)? = nil,
        @ViewBuilder content: () -> Content,
        @ViewBuilder actions: () -> Actions = { EmptyView() },
        @ViewBuilder footer: () -> Footer = { EmptyView() }
    ) {
        self.open = open
        self.onClose = onClose
        self.placement = placement
        self.offset = offset
        self.title = title
        self.width = width
        self.height = height
        self.minWidth = minWidth
        self.minHeight = minHeight
        self.maxWidth = maxWidth
        self.maxHeight = maxHeight
        self.resizable = resizable
        self.closable = closable
        self.closeIcon = closeIcon
        self.keyboard = keyboard
        self.mask = mask
        self.maskClosable = maskClosable
        self.onResize = onResize
        self.onResizeEnd = onResizeEnd
        self.afterClose = afterClose
        self.content = content()
        self.actions = actions()
        self.footer = footer()
    }

    public var body: some View {
        FloatingPanelAnchor { environment in
            configure(environment)
        } sync: { view in
            presenter.anchor = view
            presenter.sync(open: open)
        }
        .frame(width: 0, height: 0)
        .accessibilityHidden(true)
        .onDisappear { presenter.tearDown() }
    }

    private func configure(_ environment: EnvironmentValues) {
        let model = presenter.model
        model.placement = placement
        model.offset = offset
        model.title = title
        model.width = width
        model.height = height
        model.minWidth = minWidth
        model.minHeight = minHeight
        model.maxWidth = maxWidth
        model.maxHeight = maxHeight
        model.resizable = resizable
        model.closable = closable
        model.closeIcon = closeIcon
        model.mask = mask
        model.maskClosable = maskClosable
        model.content = AnyView(content)
        model.actions = Actions.self == EmptyView.self ? nil : AnyView(actions)
        model.footer = Footer.self == EmptyView.self ? nil : AnyView(footer)
        model.environment = environment
        model.onClose = onClose
        presenter.keyboard = keyboard
        presenter.onResize = onResize
        presenter.onResizeEnd = onResizeEnd
        presenter.afterClose = afterClose
        presenter.toasts = toasts
    }
}

/// The zero-sized view that finds the panel's window and keeps the presenter in step.
private struct FloatingPanelAnchor: NSViewRepresentable {
    let configure: (EnvironmentValues) -> Void
    let sync: (NSView) -> Void

    func makeNSView(context: Context) -> FloatingPanelAnchorView {
        FloatingPanelAnchorView()
    }

    func updateNSView(_ view: FloatingPanelAnchorView, context: Context) {
        configure(context.environment)
        view.onWindow = { [weak view] in if let view { sync(view) } }
        view.scheduleSync()
    }
}

final class FloatingPanelAnchorView: NSView {
    var onWindow: (() -> Void)?
    private var syncScheduled = false

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        scheduleSync()
    }

    /// Runs the presenter after SwiftUI's update rather than in it: what it reads while placing and
    /// measuring the panel would otherwise become this view's dependencies, and what it writes
    /// would update the view again without end.
    func scheduleSync() {
        guard !syncScheduled else { return }
        syncScheduled = true
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            self.syncScheduled = false
            if self.window != nil { self.onWindow?() }
        }
    }
}
