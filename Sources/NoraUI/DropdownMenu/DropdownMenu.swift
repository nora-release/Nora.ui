import AppKit
import SwiftUI

/// Where a dropdown menu opens against its trigger.
public typealias DropdownMenuPlacement = Placement

/// A menu that opens from the view inside it, as LobeHub UI's DropdownMenu wraps its trigger.
/// A `NoraUI.Button` or an `ActionIcon` inside opens it when pressed; any other view does when
/// `nativeButton` is off, the menu then taking its clicks.
public struct DropdownMenu<Content: View>: View {
    private let items: @MainActor () -> [DropdownMenuItem]
    private let placement: DropdownMenuPlacement
    private let trigger: DropdownMenuTriggerAction
    private let iconAlign: DropdownMenuIconAlign
    private let iconSpaceMode: DropdownMenuIconSpaceMode
    private let nativeButton: Bool
    private let open: Binding<Bool>?
    private let defaultOpen: Bool
    private let onOpenChange: ((Bool) -> Void)?
    private let header: AnyView?
    private let footer: AnyView?
    private let content: Content

    private var maxWidth: CGFloat?
    private var maxHeight: CGFloat?

    @State private var presenter = DropdownMenuPresenter()
    @State private var isOpen = false

    /// A menu of `items`, read each time it opens, as LobeHub UI's lazy items are.
    public init(
        items: @escaping @MainActor () -> [DropdownMenuItem],
        placement: DropdownMenuPlacement = .bottomLeft,
        trigger: DropdownMenuTriggerAction = .click,
        iconAlign: DropdownMenuIconAlign = .center,
        iconSpaceMode: DropdownMenuIconSpaceMode = .global,
        nativeButton: Bool = true,
        open: Binding<Bool>? = nil,
        defaultOpen: Bool = false,
        onOpenChange: ((Bool) -> Void)? = nil,
        @ViewBuilder content: () -> Content
    ) {
        self.init(
            items: items, placement: placement, trigger: trigger, iconAlign: iconAlign,
            iconSpaceMode: iconSpaceMode, nativeButton: nativeButton, open: open,
            defaultOpen: defaultOpen, onOpenChange: onOpenChange, content: content,
            slots: (nil, nil)
        )
    }

    public init(
        items: [DropdownMenuItem],
        placement: DropdownMenuPlacement = .bottomLeft,
        trigger: DropdownMenuTriggerAction = .click,
        iconAlign: DropdownMenuIconAlign = .center,
        iconSpaceMode: DropdownMenuIconSpaceMode = .global,
        nativeButton: Bool = true,
        open: Binding<Bool>? = nil,
        defaultOpen: Bool = false,
        onOpenChange: ((Bool) -> Void)? = nil,
        @ViewBuilder content: () -> Content
    ) {
        self.init(
            items: { items }, placement: placement, trigger: trigger, iconAlign: iconAlign,
            iconSpaceMode: iconSpaceMode, nativeButton: nativeButton, open: open,
            defaultOpen: defaultOpen, onOpenChange: onOpenChange, content: content,
            slots: (nil, nil)
        )
    }

    /// A menu with content pinned above and below its rows, which scroll between them. The
    /// content is not a row: clicking it leaves the menu open.
    public init(
        items: [DropdownMenuItem],
        placement: DropdownMenuPlacement = .bottomLeft,
        trigger: DropdownMenuTriggerAction = .click,
        iconAlign: DropdownMenuIconAlign = .center,
        iconSpaceMode: DropdownMenuIconSpaceMode = .global,
        nativeButton: Bool = true,
        open: Binding<Bool>? = nil,
        defaultOpen: Bool = false,
        onOpenChange: ((Bool) -> Void)? = nil,
        @ViewBuilder content: () -> Content,
        @ViewBuilder header: () -> some View,
        @ViewBuilder footer: () -> some View = { EmptyView() }
    ) {
        self.init(
            items: { items }, placement: placement, trigger: trigger, iconAlign: iconAlign,
            iconSpaceMode: iconSpaceMode, nativeButton: nativeButton, open: open,
            defaultOpen: defaultOpen, onOpenChange: onOpenChange, content: content,
            slots: (Self.slot(header()), Self.slot(footer()))
        )
    }

    private init(
        items: @escaping @MainActor () -> [DropdownMenuItem],
        placement: DropdownMenuPlacement,
        trigger: DropdownMenuTriggerAction,
        iconAlign: DropdownMenuIconAlign,
        iconSpaceMode: DropdownMenuIconSpaceMode,
        nativeButton: Bool,
        open: Binding<Bool>?,
        defaultOpen: Bool,
        onOpenChange: ((Bool) -> Void)?,
        content: () -> Content,
        slots: (header: AnyView?, footer: AnyView?)
    ) {
        self.items = items
        self.placement = placement
        self.trigger = trigger
        self.iconAlign = iconAlign
        self.iconSpaceMode = iconSpaceMode
        self.nativeButton = nativeButton
        self.open = open
        self.defaultOpen = defaultOpen
        self.onOpenChange = onOpenChange
        header = slots.header
        footer = slots.footer
        self.content = content()
    }

    /// Keeps the menu's cards within a size: longer labels end in an ellipsis, and more rows scroll.
    public func menuSize(maxWidth: CGFloat? = nil, maxHeight: CGFloat? = nil) -> Self {
        var sized = self
        sized.maxWidth = maxWidth
        sized.maxHeight = maxHeight
        return sized
    }

    private static func slot(_ view: some View) -> AnyView? {
        view is EmptyView ? nil : AnyView(view)
    }

    public var body: some View {
        content
            .modifier(DropdownMenuClickTarget(enabled: !nativeButton) { setOpen(!isOpen) })
            .background(DropdownMenuAnchorView(presenter: presenter))
            .environment(\.dropdownMenuTrigger, nativeButton ? DropdownMenuTrigger { setOpen(!isOpen) } : nil)
            .environment(\.dropdownMenuIsOpen, isOpen)
            .tellsPopupIsOpen(isOpen)
            .onHover { inside in
                guard trigger != .click else { return }
                presenter.triggerHover(inside) { setOpen(true) }
            }
            .onAppear {
                if defaultOpen || open?.wrappedValue == true {
                    DispatchQueue.main.async { setOpen(true) }
                }
            }
            .onChange(of: open?.wrappedValue) { _, value in
                guard let value, value != isOpen else { return }
                apply(value)
            }
            .onDisappear { presenter.dismiss() }
    }

    private func setOpen(_ value: Bool) {
        guard value != isOpen else { return }
        if let open { open.wrappedValue = value }
        apply(value)
    }

    private func apply(_ value: Bool) {
        isOpen = value
        onOpenChange?(value)
        guard value else {
            presenter.dismiss()
            return
        }
        presenter.onClose = { [open, onOpenChange] in
            isOpen = false
            if let open { open.wrappedValue = false }
            onOpenChange?(false)
        }
        presenter.open(DropdownMenuConfiguration(
            items: items(),
            placement: placement,
            iconAlign: iconAlign,
            iconSpaceMode: iconSpaceMode,
            openOnHover: trigger != .click,
            maxWidth: maxWidth,
            maxHeight: maxHeight,
            header: header,
            footer: footer
        ))
    }
}

/// Takes a trigger's clicks when it is not a button of its own.
private struct DropdownMenuClickTarget: ViewModifier {
    let enabled: Bool
    let toggle: () -> Void

    func body(content: Content) -> some View {
        if enabled {
            content
                .contentShape(Rectangle())
                .onTapGesture(perform: toggle)
        } else {
            content
        }
    }
}

/// What a button inside a `DropdownMenu` calls to open it.
public struct DropdownMenuTrigger: Sendable {
    let open: @MainActor @Sendable () -> Void

    @MainActor public func callAsFunction() {
        open()
    }
}

public extension EnvironmentValues {
    /// Opens the `DropdownMenu` this view is inside, if any.
    @Entry var dropdownMenuTrigger: DropdownMenuTrigger?
    /// Whether the `DropdownMenu` this view opens is open, which its trigger shows.
    @Entry var dropdownMenuIsOpen = false
}

// MARK: AppKit

/// Hands the trigger's own view to the presenter, which opens the menu against it.
struct DropdownMenuAnchorView: NSViewRepresentable {
    let presenter: DropdownMenuPresenter

    func makeNSView(context _: Context) -> NSView {
        let view = DropdownMenuAnchorNSView()
        presenter.anchor = view
        return view
    }

    func updateNSView(_ nsView: NSView, context _: Context) {
        presenter.anchor = nsView
    }
}

private final class DropdownMenuAnchorNSView: NSView {
    override var isFlipped: Bool { true }

    override func hitTest(_: NSPoint) -> NSView? { nil }
}
