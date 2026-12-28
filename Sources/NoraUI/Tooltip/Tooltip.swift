import AppKit
import SwiftUI

/// Extra information about a view, shown in a small card beside it while the pointer rests on
/// it, after LobeHub UI's Tooltip.
public struct Tooltip<Trigger: View>: View {
    private let title: AnyView
    private var titleKey: String?
    private let arrow: Bool?
    private let placement: TooltipPlacement?
    private let hotkey: String?
    private let openDelay: Int?
    private let closeDelay: Int?
    private let disabled: Bool?
    private let open: Binding<Bool>?
    private let defaultOpen: Bool
    private let standalone: Bool
    private let onOpenChange: ((Bool) -> Void)?
    private let trigger: Trigger

    @Environment(\.tooltipGroup) private var group
    @State private var own = TooltipPresenter()
    @State private var id = UUID()
    @State private var anchor: NSView?

    /// A tooltip whose content is a view.
    public init(
        arrow: Bool? = nil,
        placement: TooltipPlacement? = nil,
        hotkey: String? = nil,
        openDelay: Int? = nil,
        closeDelay: Int? = nil,
        disabled: Bool? = nil,
        open: Binding<Bool>? = nil,
        defaultOpen: Bool = false,
        standalone: Bool = false,
        onOpenChange: ((Bool) -> Void)? = nil,
        @ViewBuilder title: () -> some View,
        @ViewBuilder trigger: () -> Trigger
    ) {
        self.title = AnyView(title())
        titleKey = nil
        self.arrow = arrow
        self.placement = placement
        self.hotkey = hotkey
        self.openDelay = openDelay
        self.closeDelay = closeDelay
        self.disabled = disabled
        self.open = open
        self.defaultOpen = defaultOpen
        self.standalone = standalone
        self.onOpenChange = onOpenChange
        self.trigger = trigger()
    }

    /// A tooltip that says `title`.
    public init(
        _ title: String,
        arrow: Bool? = nil,
        placement: TooltipPlacement? = nil,
        hotkey: String? = nil,
        openDelay: Int? = nil,
        closeDelay: Int? = nil,
        disabled: Bool? = nil,
        open: Binding<Bool>? = nil,
        defaultOpen: Bool = false,
        standalone: Bool = false,
        onOpenChange: ((Bool) -> Void)? = nil,
        @ViewBuilder trigger: () -> Trigger
    ) {
        self.init(
            arrow: arrow, placement: placement, hotkey: hotkey, openDelay: openDelay, closeDelay: closeDelay,
            disabled: disabled, open: open, defaultOpen: defaultOpen, standalone: standalone,
            onOpenChange: onOpenChange, title: { SwiftUI.Text(title) }, trigger: trigger
        )
        titleKey = title
    }

    public var body: some View {
        trigger
            .background(TooltipAnchor { view in
                anchor = view
                if defaultOpen || open?.wrappedValue == true { setOpen(true) }
            })
            .onHover { inside in
                guard open == nil, !isDisabled else { return }
                if inside {
                    presenter.enter(request)
                } else {
                    presenter.leave(id, closeDelay: shared.closeDelay ?? closeDelay ?? TooltipMetrics.closeDelay)
                }
            }
            .onChange(of: open?.wrappedValue) { _, isOpen in
                guard let isOpen else { return }
                setOpen(isOpen)
            }
            .onChange(of: titleKey) { _, _ in presenter.update(request) }
            .onDisappear { presenter.remove(id) }
            .accessibilityHint(titleKey ?? "")
    }

    private func setOpen(_ isOpen: Bool) {
        if isOpen, !isDisabled {
            presenter.show(request)
        } else if presenter.visibleID == id {
            presenter.hide()
        }
    }

    private var presenter: TooltipPresenter {
        standalone ? own : group?.presenter ?? own
    }

    private var shared: TooltipShared {
        standalone ? TooltipShared() : group?.shared ?? TooltipShared()
    }

    private var isDisabled: Bool {
        disabled ?? shared.disabled ?? false
    }

    private var request: TooltipRequest {
        let shared = shared
        return TooltipRequest(
            id: id,
            anchor: anchor,
            content: TooltipContent(
                title: title,
                hotkey: hotkey ?? shared.hotkey,
                arrow: arrow ?? shared.arrow ?? false,
                placement: placement ?? shared.placement ?? .top
            ),
            openDelay: openDelay ?? shared.openDelay ?? TooltipMetrics.openDelay,
            closeDelay: closeDelay ?? shared.closeDelay ?? TooltipMetrics.closeDelay,
            onHide: { [open, onOpenChange] in
                if open?.wrappedValue == true { open?.wrappedValue = false }
                onOpenChange?(false)
            },
            onShow: { [onOpenChange] in onOpenChange?(true) }
        )
    }
}

/// Tooltips inside share one floating card, so moving from one trigger to the next while a
/// tooltip is up shows the next at once, and take the group's props unless they set their own.
public struct TooltipGroup<Content: View>: View {
    private let shared: TooltipShared
    private let content: Content

    @State private var presenter = TooltipPresenter()

    public init(
        arrow: Bool? = nil,
        placement: TooltipPlacement? = nil,
        hotkey: String? = nil,
        openDelay: Int? = nil,
        closeDelay: Int? = nil,
        disabled: Bool? = nil,
        @ViewBuilder content: () -> Content
    ) {
        shared = TooltipShared(arrow: arrow, placement: placement, hotkey: hotkey, openDelay: openDelay, closeDelay: closeDelay, disabled: disabled)
        self.content = content()
    }

    public var body: some View {
        content.environment(\.tooltipGroup, TooltipGroupContext(presenter: presenter, shared: shared))
    }
}

/// The presenter and props a `TooltipGroup` hands the tooltips inside it.
struct TooltipGroupContext {
    let presenter: TooltipPresenter
    let shared: TooltipShared
}

extension EnvironmentValues {
    @Entry var tooltipGroup: TooltipGroupContext?
}

extension View {
    /// Shows `title` in a tooltip while the pointer rests on this view; nothing when it is nil.
    @ViewBuilder
    public func tooltip(
        _ title: String?,
        arrow: Bool? = nil,
        placement: TooltipPlacement? = nil,
        hotkey: String? = nil,
        disabled: Bool? = nil
    ) -> some View {
        if let title, !title.isEmpty {
            Tooltip(title, arrow: arrow, placement: placement, hotkey: hotkey, disabled: disabled) { self }
        } else {
            self
        }
    }
}
