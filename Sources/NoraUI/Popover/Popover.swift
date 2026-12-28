import AppKit
import SwiftUI

/// A floating card of more content beside its trigger, opened by hover or click, after LobeHub
/// UI's Popover. Inside a `PopoverGroup` the popovers share one card that moves between their
/// triggers; content can close it through `@Environment(\.popoverContext)`. With `nativeButton` a
/// `NoraUI.Button` or an `ActionIcon` inside opens it when pressed, by the keyboard and VoiceOver as
/// well, and stays active while it is up; otherwise the popover takes the clicks on any view.
public struct Popover<Content: View, Label: View>: View {
    private let trigger: PopoverTrigger
    private let placement: Placement
    private let arrow: Bool
    private let open: Binding<Bool>?
    private let defaultOpen: Bool
    private let disabled: Bool
    private let openDelay: Int
    private let closeDelay: Int
    private let standalone: Bool
    private let padding: CGFloat
    private let nativeButton: Bool
    private let onOpenChange: ((Bool) -> Void)?
    private let content: Content
    private let label: Label

    @Environment(\.popoverGroup) private var group
    @State private var own = PopupCardPresenter()
    @State private var anchor: NSView?
    @State private var pendingOpen: Task<Void, Never>?

    public init(
        trigger: PopoverTrigger = .hover,
        placement: Placement = .top,
        arrow: Bool = false,
        open: Binding<Bool>? = nil,
        defaultOpen: Bool = false,
        disabled: Bool = false,
        mouseEnterDelay: Double = 0.1,
        mouseLeaveDelay: Double = 0.1,
        openDelay: Int? = nil,
        closeDelay: Int? = nil,
        standalone: Bool = false,
        padding: CGFloat = 12,
        nativeButton: Bool = false,
        onOpenChange: ((Bool) -> Void)? = nil,
        @ViewBuilder content: () -> Content,
        @ViewBuilder label: () -> Label
    ) {
        self.trigger = trigger
        self.placement = placement
        self.arrow = arrow
        self.open = open
        self.defaultOpen = defaultOpen
        self.disabled = disabled
        self.openDelay = PopoverMetrics.delay(milliseconds: openDelay, seconds: mouseEnterDelay)
        self.closeDelay = PopoverMetrics.delay(milliseconds: closeDelay, seconds: mouseLeaveDelay)
        self.standalone = standalone
        self.padding = padding
        self.nativeButton = nativeButton
        self.onOpenChange = onOpenChange
        self.content = content()
        self.label = label()
    }

    public var body: some View {
        label
            .background(PopoverAnchor(resolve: { view in
                anchor = view
                if defaultOpen || open?.wrappedValue == true { show() }
            }, update: {
                // What the content was made from changed while the card is up.
                if isShowingHere { show() }
            }))
            .tellsPopupIsOpen(presenter.model.isShown && isShowingHere)
            .onHover(perform: hover)
            .simultaneousGesture(TapGesture().onEnded { click() }, isEnabled: !nativeButton)
            .environment(\.dropdownMenuTrigger, nativeButton && trigger.opensOnClick ? DropdownMenuTrigger { click() } : nil)
            .environment(\.dropdownMenuIsOpen, nativeButton && presenter.model.isShown && isShowingHere)
            .onChange(of: open?.wrappedValue) { _, isOpen in
                guard let isOpen else { return }
                if isOpen { show() } else if isShowingHere { presenter.dismiss() }
            }
            .onChange(of: disabled) { _, isDisabled in
                if isDisabled, isShowingHere { presenter.close() }
            }
            .onDisappear {
                pendingOpen?.cancel()
                if isShowingHere { presenter.dismiss() }
            }
    }

    private var presenter: PopupCardPresenter {
        standalone ? own : group?.presenter ?? own
    }

    /// Whether the card up is this popover's, which in a group it may not be.
    private var isShowingHere: Bool {
        presenter.isOpen && presenter.anchor === anchor
    }

    private func hover(_ inside: Bool) {
        guard trigger.opensOnHover, !disabled, let anchor else { return }
        pendingOpen?.cancel()
        presenter.hoverCloseDelay = closeDelay
        if inside {
            presenter.triggerHover(true, from: anchor)
            // In a group whose card is up, the card moves to this trigger at once.
            if presenter.isOpen {
                show()
                return
            }
            pendingOpen = Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(openDelay))
                guard !Task.isCancelled else { return }
                show()
            }
        } else {
            presenter.triggerHover(false, from: anchor)
        }
    }

    private func click() {
        guard trigger.opensOnClick, !disabled else { return }
        if isShowingHere {
            presenter.close()
        } else {
            show()
        }
    }

    private func context(of presenter: PopupCardPresenter) -> PopoverContext {
        var context = PopoverContext { [weak presenter] in presenter?.close() }
        context.hold = { [weak presenter] in presenter?.isHeld = $0 }
        context.stayForOtherApps = { [weak presenter] in presenter?.staysForOtherApps = $0 }
        return context
    }

    private func show() {
        guard !disabled, let anchor else { return }
        let presenter = presenter
        let wasShowingHere = isShowingHere
        presenter.anchor = anchor
        presenter.acceptsKey = trigger.opensOnClick
        presenter.closesOnHoverEnd = trigger.opensOnHover
        presenter.hoverCloseDelay = closeDelay
        presenter.onClose = { [open, onOpenChange] in
            if open?.wrappedValue == true { open?.wrappedValue = false }
            onOpenChange?(false)
        }
        let card = PopoverCard(content: content, arrow: arrow, model: presenter.model, padding: padding)
            .environment(\.popoverContext, context(of: presenter))
        presenter.open(
            AnyView(card),
            placement: placement,
            gap: arrow ? PopoverMetrics.arrowGap : PopoverMetrics.gap,
            arrowInset: PopupArrow.size.width / 2 + PopoverMetrics.radius
        )
        guard !wasShowingHere else { return }
        if open?.wrappedValue == false { open?.wrappedValue = true }
        onOpenChange?(true)
    }
}

extension Popover where Content == SwiftUI.Text {
    /// A popover that says `content`.
    public init(
        _ content: String,
        trigger: PopoverTrigger = .hover,
        placement: Placement = .top,
        arrow: Bool = false,
        open: Binding<Bool>? = nil,
        defaultOpen: Bool = false,
        disabled: Bool = false,
        onOpenChange: ((Bool) -> Void)? = nil,
        @ViewBuilder label: () -> Label
    ) {
        self.init(
            trigger: trigger, placement: placement, arrow: arrow, open: open, defaultOpen: defaultOpen,
            disabled: disabled, onOpenChange: onOpenChange,
            content: { SwiftUI.Text(content).font(.app(size: 14)) }, label: label
        )
    }
}

/// Popovers inside share one card, which moves between their triggers and swaps its content,
/// after LobeHub UI's PopoverGroup. A popover with `standalone` keeps its own.
public struct PopoverGroup<Content: View>: View {
    @State private var presenter = PopupCardPresenter()
    private let content: Content

    public init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    public var body: some View {
        content.environment(\.popoverGroup, PopoverGroupContext(presenter: presenter))
    }
}

struct PopoverGroupContext {
    let presenter: PopupCardPresenter
}

/// Hands the trigger's own view to the popover, which places the card against it.
private struct PopoverAnchor: NSViewRepresentable {
    let resolve: (NSView) -> Void
    let update: () -> Void

    func makeNSView(context _: Context) -> NSView {
        let view = PopoverAnchorView()
        view.enteredWindow = resolve
        return view
    }

    func updateNSView(_: NSView, context _: Context) {
        DispatchQueue.main.async { update() }
    }
}

private final class PopoverAnchorView: NSView {
    /// Told once, when the view first has a window: a card cannot open before that.
    var enteredWindow: ((NSView) -> Void)?

    override func hitTest(_: NSPoint) -> NSView? { nil }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        guard window != nil, let enteredWindow else { return }
        self.enteredWindow = nil
        DispatchQueue.main.async { enteredWindow(self) }
    }
}
