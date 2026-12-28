import AppKit
import Hugeicons
import SwiftUI

// After LobeHub UI's Drawer (MIT, see LICENSE): a panel that slides from an edge
// of the window over a mask, with a header, a footer, an optional sidebar, and nested drawers
// pushing their ancestors aside. LobeHub UI's class names, getContainer, zIndex and initialFocus
// belong to the web and are left out.

/// A panel that slides from an edge of the window. Put it anywhere in a view; it shows while
/// `open` is true and asks `onClose` to close it when its close button, its mask or Escape is used.
public struct Drawer<Content: View, Extra: View, Footer: View, Sidebar: View>: View {
    let open: Bool
    let onClose: () -> Void
    let placement: DrawerPlacement
    let width: WindowLength?
    let height: WindowLength?
    let title: String?
    let noHeader: Bool
    let mask: Bool
    let maskClosable: Bool
    let keyboard: Bool
    let closable: Bool
    let closeIcon: Hugeicon?
    let push: DrawerPush
    let containerMaxWidth: CGFloat?
    let sidebarWidth: CGFloat?
    let afterOpenChange: ((Bool) -> Void)?
    let content: Content
    let extra: Extra
    let footer: Footer
    let sidebar: Sidebar

    @Environment(\.drawerPushParent) private var pushParent
    @State private var presenter = DrawerPresenter()

    /// - Parameters:
    ///   - open: Whether it shows.
    ///   - onClose: Asked to close it: set `open` to false.
    ///   - placement: The edge it slides from.
    ///   - width: Its width from the left or right: 378 points unless given.
    ///   - height: Its height from the top or bottom: 378 points unless given.
    ///   - title: The header's title.
    ///   - noHeader: Leaves the header out; the close button and extra float in the corner.
    ///   - mask: Dims the window behind it, which then cannot be used until it closes.
    ///   - maskClosable: A click on the mask closes it.
    ///   - keyboard: Escape closes it.
    ///   - closable: Shows the close button.
    ///   - closeIcon: The close button's icon.
    ///   - push: How far a drawer opened inside this one pushes it aside.
    ///   - containerMaxWidth: Centres the header, body and footer within this width: 1024 unless given.
    ///   - sidebarWidth: The sidebar's width: 280 unless given.
    ///   - afterOpenChange: Called once it has slid in or out.
    ///   - content: The body.
    ///   - extra: Views beside the close button.
    ///   - footer: The footer's views, at its end.
    ///   - sidebar: A column beside the body, scrolling on its own.
    public init(
        open: Bool,
        onClose: @escaping () -> Void,
        placement: DrawerPlacement = .right,
        width: WindowLength? = nil,
        height: WindowLength? = nil,
        title: String? = nil,
        noHeader: Bool = false,
        mask: Bool = true,
        maskClosable: Bool = true,
        keyboard: Bool = true,
        closable: Bool = true,
        closeIcon: Hugeicon? = nil,
        push: DrawerPush = .default,
        containerMaxWidth: CGFloat? = nil,
        sidebarWidth: CGFloat? = nil,
        afterOpenChange: ((Bool) -> Void)? = nil,
        @ViewBuilder content: () -> Content,
        @ViewBuilder extra: () -> Extra = { EmptyView() },
        @ViewBuilder footer: () -> Footer = { EmptyView() },
        @ViewBuilder sidebar: () -> Sidebar = { EmptyView() }
    ) {
        self.open = open
        self.onClose = onClose
        self.placement = placement
        self.width = width
        self.height = height
        self.title = title
        self.noHeader = noHeader
        self.mask = mask
        self.maskClosable = maskClosable
        self.keyboard = keyboard
        self.closable = closable
        self.closeIcon = closeIcon
        self.push = push
        self.containerMaxWidth = containerMaxWidth
        self.sidebarWidth = sidebarWidth
        self.afterOpenChange = afterOpenChange
        self.content = content()
        self.extra = extra()
        self.footer = footer()
        self.sidebar = sidebar()
    }

    public var body: some View {
        DrawerAnchor(presenter: presenter) { environment in
            configure(environment)
        } sync: {
            presenter.sync(open: open, pushParent: pushParent)
        }
        .frame(width: 0, height: 0)
        .accessibilityHidden(true)
        .onDisappear { presenter.tearDown() }
    }

    /// Hands the presenter what to show, keeping the geometry it slid out with while it closes.
    private func configure(_ environment: EnvironmentValues) {
        let model = presenter.model
        if open || !presenter.isOpen {
            model.placement = placement
            model.width = width
            model.height = height
        }
        model.title = title
        model.noHeader = noHeader
        model.mask = mask
        model.maskClosable = maskClosable
        model.closable = closable
        model.closeIcon = closeIcon
        model.push = push
        model.containerMaxWidth = containerMaxWidth
        model.sidebarWidth = sidebarWidth
        model.content = AnyView(content)
        model.extra = Extra.self == EmptyView.self ? nil : AnyView(extra)
        model.footer = Footer.self == EmptyView.self ? nil : AnyView(footer)
        model.sidebar = Sidebar.self == EmptyView.self ? nil : AnyView(sidebar)
        model.environment = environment
        model.onClose = onClose
        presenter.keyboard = keyboard
        presenter.afterOpenChange = afterOpenChange
    }
}

/// The zero-sized view that finds the drawer's window and keeps the presenter in step.
private struct DrawerAnchor: NSViewRepresentable {
    let presenter: DrawerPresenter
    let configure: (EnvironmentValues) -> Void
    let sync: () -> Void

    func makeNSView(context: Context) -> DrawerAnchorView {
        DrawerAnchorView()
    }

    func updateNSView(_ view: DrawerAnchorView, context: Context) {
        presenter.anchor = view
        configure(context.environment)
        view.onWindow = sync
        view.scheduleSync()
    }

    static func dismantleNSView(_ view: DrawerAnchorView, coordinator: ()) {
        view.onWindow = nil
    }

    func makeCoordinator() {}
}

final class DrawerAnchorView: NSView {
    var onWindow: (() -> Void)?
    private var syncScheduled = false

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        scheduleSync()
    }

    /// Runs the presenter after SwiftUI's update rather than in it: what it reads while placing the
    /// drawer would otherwise become this view's dependencies, and what it writes would update the
    /// view again without end.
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
