import AppKit
import SwiftUI

/// What a context menu opens with, besides its items, as LobeHub UI's `ShowContextMenuOptions`.
public struct ContextMenuOptions {
    public var iconAlign: DropdownMenuIconAlign
    public var iconSpaceMode: DropdownMenuIconSpaceMode
    public var header: AnyView?
    public var footer: AnyView?

    public init(
        iconAlign: DropdownMenuIconAlign = .center,
        iconSpaceMode: DropdownMenuIconSpaceMode = .global,
        header: AnyView? = nil,
        footer: AnyView? = nil
    ) {
        self.iconAlign = iconAlign
        self.iconSpaceMode = iconSpaceMode
        self.header = header
        self.footer = footer
    }
}

/// Opens a context menu of `items` at the pointer, in the window in front. Its rows are a
/// `DropdownMenu`'s. Unlike LobeHub UI's there is no host to render: the menu floats above the
/// window by itself.
@MainActor
public func showContextMenu(_ items: [DropdownMenuItem], options: ContextMenuOptions = .init()) {
    ContextMenuCenter.shared.show(items, options: options)
}

/// Closes the context menu, as a row that keeps it open does once its work is done.
@MainActor
public func closeContextMenu() {
    ContextMenuCenter.shared.close()
}

/// The one context menu there is, and which trigger it opened from.
@MainActor
@Observable
final class ContextMenuCenter {
    static let shared = ContextMenuCenter()

    /// The trigger whose menu is open.
    private(set) var owner: UUID?
    /// The trigger that was just right-clicked, which a menu opened now belongs to.
    @ObservationIgnored var pendingOwner: UUID?
    @ObservationIgnored private let presenter = DropdownMenuPresenter()

    func show(_ items: [DropdownMenuItem], options: ContextMenuOptions) {
        let window = NSApp.keyWindow ?? NSApp.mainWindow
        guard let content = window?.contentView else { return }
        let opener = pendingOwner
        pendingOwner = nil
        presenter.anchor = content
        presenter.onClose = { [weak self] in self?.owner = nil }
        presenter.open(
            DropdownMenuConfiguration(
                items: items,
                placement: .bottomLeft,
                iconAlign: options.iconAlign,
                iconSpaceMode: options.iconSpaceMode,
                header: options.header,
                footer: options.footer
            ),
            at: .point(NSEvent.mouseLocation)
        )
        owner = presenter.isOpen ? opener : nil
    }

    func close() {
        presenter.close()
        owner = nil
    }

    /// Closes the menu if it belongs to `trigger`, as the trigger goes.
    func release(_ trigger: UUID) {
        guard owner == trigger else { return }
        close()
    }
}

/// A view that opens a context menu when right-clicked, or clicked with Control held, as LobeHub
/// UI's ContextMenuTrigger: with its `items`, or by calling `onContextMenu`, which may call
/// `showContextMenu` itself. Inside, `contextMenuIsOpen` says whether its menu is open.
public struct ContextMenuTrigger<Content: View>: View {
    private let items: (@MainActor () -> [DropdownMenuItem])?
    private let options: ContextMenuOptions
    private let onContextMenu: (@MainActor () -> Void)?
    private let content: Content

    @State private var id = UUID()
    private var center: ContextMenuCenter { .shared }

    /// Opens `items`, read as the menu opens.
    public init(
        items: @escaping @MainActor () -> [DropdownMenuItem],
        iconAlign: DropdownMenuIconAlign = .center,
        iconSpaceMode: DropdownMenuIconSpaceMode = .global,
        onContextMenu: (@MainActor () -> Void)? = nil,
        @ViewBuilder content: () -> Content
    ) {
        self.items = items
        options = ContextMenuOptions(iconAlign: iconAlign, iconSpaceMode: iconSpaceMode)
        self.onContextMenu = onContextMenu
        self.content = content()
    }

    public init(
        items: [DropdownMenuItem],
        iconAlign: DropdownMenuIconAlign = .center,
        iconSpaceMode: DropdownMenuIconSpaceMode = .global,
        onContextMenu: (@MainActor () -> Void)? = nil,
        @ViewBuilder content: () -> Content
    ) {
        self.init(items: { items }, iconAlign: iconAlign, iconSpaceMode: iconSpaceMode, onContextMenu: onContextMenu, content: content)
    }

    /// Opens `items` with content pinned above and below them.
    public init(
        items: [DropdownMenuItem],
        iconAlign: DropdownMenuIconAlign = .center,
        iconSpaceMode: DropdownMenuIconSpaceMode = .global,
        @ViewBuilder content: () -> Content,
        @ViewBuilder header: () -> some View,
        @ViewBuilder footer: () -> some View = { EmptyView() }
    ) {
        self.items = { items }
        let footer = footer()
        options = ContextMenuOptions(
            iconAlign: iconAlign,
            iconSpaceMode: iconSpaceMode,
            header: AnyView(header()),
            footer: footer is EmptyView ? nil : AnyView(footer)
        )
        onContextMenu = nil
        self.content = content()
    }

    /// Calls `onContextMenu` when right-clicked, which opens a menu with `showContextMenu`.
    public init(onContextMenu: @escaping @MainActor () -> Void, @ViewBuilder content: () -> Content) {
        items = nil
        options = .init()
        self.onContextMenu = onContextMenu
        self.content = content()
    }

    public var body: some View {
        content
            .overlay(ContextMenuCatcher { open() })
            .accessibilityAction(.showMenu) { open() }
            .environment(\.contextMenuIsOpen, center.owner == id)
            .onDisappear { center.release(id) }
    }

    private func open() {
        center.pendingOwner = id
        if let items { showContextMenu(items(), options: options) }
        onContextMenu?()
        center.pendingOwner = nil
    }
}

public extension EnvironmentValues {
    /// Whether the menu of the `ContextMenuTrigger` this view is in is open, which it shows.
    @Entry var contextMenuIsOpen = false
}

// MARK: AppKit

/// Takes the right-clicks, and Control-clicks, on the view it covers and lets every other event
/// through to the view below.
private struct ContextMenuCatcher: NSViewRepresentable {
    let open: @MainActor () -> Void

    func makeNSView(context _: Context) -> ContextMenuCatcherView {
        let view = ContextMenuCatcherView()
        view.open = open
        return view
    }

    func updateNSView(_ view: ContextMenuCatcherView, context _: Context) {
        view.open = open
    }
}

final class ContextMenuCatcherView: NSView {
    var open: @MainActor () -> Void = {}

    override func hitTest(_ point: NSPoint) -> NSView? {
        guard let event = NSApp.currentEvent, event.isContextClick else { return nil }
        return super.hitTest(point)
    }

    override func rightMouseDown(with _: NSEvent) {
        open()
    }

    override func mouseDown(with event: NSEvent) {
        guard event.isContextClick else {
            super.mouseDown(with: event)
            return
        }
        open()
    }

    override func menu(for _: NSEvent) -> NSMenu? { nil }
}
