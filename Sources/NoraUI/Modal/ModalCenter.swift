import SwiftUI

/// One modal a `ModalCenter` opened.
struct ModalEntry: Identifiable {
    let id: Int
    var title: String?
    var width: WindowLength?
    var maskClosable: Bool
    var footerVariant: ModalFooterVariant
    var content: AnyView
    var footer: AnyView?
    var open = true
    var onOpenChange: ((Bool) -> Void)?
    var onOpenChangeComplete: ((Bool) -> Void)?
}

/// Opens modals from code, after LobeHub UI's `createModal` and `confirmModal`: lay
/// `.modalHost()` over the window once, then `modal.create(…)` or `modal.confirm(…)` through
/// `@Environment(\.modal)`. A center of your own, passed to `.modalHost`, keeps its own stack, as
/// LobeHub UI's `createModalSystem`.
@MainActor
@Observable
public final class ModalCenter {
    /// The center `.modalHost()` draws and `@Environment(\.modal)` gives when none is passed.
    public nonisolated static let shared = ModalCenter()

    private(set) var entries: [ModalEntry] = []
    @ObservationIgnored private var counter = 0

    public nonisolated init() {}

    /// Opens a modal with a title bar and `content`, and a footer only when given one.
    @discardableResult
    public func create(
        title: String? = nil,
        width: WindowLength? = nil,
        maskClosable: Bool = true,
        footerVariant: ModalFooterVariant = .filled,
        onOpenChange: ((Bool) -> Void)? = nil,
        onOpenChangeComplete: ((Bool) -> Void)? = nil,
        @ViewBuilder content: () -> some View
    ) -> ModalInstance {
        add(title: title, width: width, maskClosable: maskClosable, footerVariant: footerVariant,
            content: AnyView(content()), footer: nil, onOpenChange: onOpenChange,
            onOpenChangeComplete: onOpenChangeComplete)
    }

    /// Opens a modal with a footer of your own under `content`.
    @discardableResult
    public func create(
        title: String? = nil,
        width: WindowLength? = nil,
        maskClosable: Bool = true,
        footerVariant: ModalFooterVariant = .filled,
        onOpenChange: ((Bool) -> Void)? = nil,
        onOpenChangeComplete: ((Bool) -> Void)? = nil,
        @ViewBuilder content: () -> some View,
        @ViewBuilder footer: () -> some View
    ) -> ModalInstance {
        add(title: title, width: width, maskClosable: maskClosable, footerVariant: footerVariant,
            content: AnyView(content()), footer: AnyView(footer()), onOpenChange: onOpenChange,
            onOpenChangeComplete: onOpenChangeComplete)
    }

    /// Asks to confirm something: Cancel and OK under `content`. An `onOk` that awaits keeps OK
    /// spinning until it is done, then closes the modal. With `cancelHidden` it only tells
    /// something, OK its one button.
    @discardableResult
    public func confirm(
        title: String? = nil,
        content: String? = nil,
        okText: String = "OK",
        cancelText: String = "Cancel",
        cancelHidden: Bool = false,
        okDanger: Bool = false,
        footerVariant: ModalFooterVariant = .filled,
        width: WindowLength? = nil,
        onOk: (@MainActor () async -> Void)? = nil,
        onCancel: (() -> Void)? = nil
    ) -> ModalInstance {
        counter += 1
        let id = counter
        let footer = ModalConfirmFooter(
            okText: okText, cancelText: cancelHidden ? nil : cancelText, okDanger: okDanger
        ) { [weak self] in
            await onOk?()
            self?.close(id)
        } cancel: { [weak self] in
            onCancel?()
            self?.close(id)
        }
        let body = content.map { SwiftUI.Text($0).font(.app(size: 14)).foregroundStyle(.textSecondary) }
        entries.append(ModalEntry(
            id: id, title: title, width: width ?? 420, maskClosable: true, footerVariant: footerVariant,
            content: AnyView(body), footer: AnyView(footer)
        ))
        return instance(id)
    }

    // MARK: An instance

    func close(_ id: Int) {
        guard let index = entries.firstIndex(where: { $0.id == id }), entries[index].open else { return }
        entries[index].open = false
        entries[index].onOpenChange?(false)
    }

    func destroy(_ id: Int) {
        entries.removeAll { $0.id == id }
    }

    /// The modal faded out; it goes.
    func closed(_ id: Int) {
        guard let entry = entries.first(where: { $0.id == id }), !entry.open else { return }
        entry.onOpenChangeComplete?(false)
        destroy(id)
    }

    func update(_ id: Int, _ change: (inout ModalEntry) -> Void) {
        guard let index = entries.firstIndex(where: { $0.id == id }) else { return }
        change(&entries[index])
    }

    private func add(
        title: String?, width: WindowLength?, maskClosable: Bool, footerVariant: ModalFooterVariant,
        content: AnyView, footer: AnyView?, onOpenChange: ((Bool) -> Void)?,
        onOpenChangeComplete: ((Bool) -> Void)?
    ) -> ModalInstance {
        counter += 1
        entries.append(ModalEntry(
            id: counter, title: title, width: width, maskClosable: maskClosable, footerVariant: footerVariant,
            content: content, footer: footer, onOpenChange: onOpenChange, onOpenChangeComplete: onOpenChangeComplete
        ))
        onOpenChange?(true)
        return instance(counter)
    }

    private func instance(_ id: Int) -> ModalInstance {
        ModalInstance(center: self, id: id)
    }
}

/// A modal a `ModalCenter` opened, after LobeHub UI's ModalInstance.
@MainActor
public struct ModalInstance {
    let center: ModalCenter
    let id: Int

    /// Fades it out.
    public func close() {
        center.close(id)
    }

    /// Takes it away at once.
    public func destroy() {
        center.destroy(id)
    }

    /// Changes its title or width; nil leaves one as it is.
    public func update(title: String? = nil, width: WindowLength? = nil) {
        center.update(id) { entry in
            if let title { entry.title = title }
            if let width { entry.width = width }
        }
    }

    /// Lets a click outside close it, or not.
    public func setCanDismissByClickOutside(_ value: Bool) {
        center.update(id) { $0.maskClosable = value }
    }
}

extension EnvironmentValues {
    /// The center modals are opened through: the one `.modalHost` was given, else the shared one.
    @Entry public var modal: ModalCenter = .shared
}

extension View {
    /// Shows the modals `center` opens over this view's window, and hands it to the views inside as
    /// `\.modal`.
    public func modalHost(_ center: ModalCenter = .shared) -> some View {
        background { ModalHost(center: center) }
            .environment(\.modal, center)
    }
}

/// Draws a center's modals, each with its title bar, body and footer.
struct ModalHost: View {
    let center: ModalCenter

    var body: some View {
        ZStack {
            ForEach(center.entries) { entry in
                ModalRoot(
                    open: entry.open,
                    onOpenChange: { if !$0 { center.close(entry.id) } },
                    width: entry.width,
                    maskClosable: entry.maskClosable,
                    afterOpenChange: { isOpen in
                        if isOpen { entry.onOpenChangeComplete?(true) } else { center.closed(entry.id) }
                    }
                ) {
                    ModalHeader {
                        if let title = entry.title { ModalTitle(title) } else { Spacer(minLength: 0) }
                        ModalClose().padding(.trailing, -4)
                    }
                    ModalContent(insets: EdgeInsets(top: 0, leading: 16, bottom: entry.footer != nil && entry.footerVariant == .filled ? 24 : 16, trailing: 16)) {
                        entry.content
                    }
                    if let footer = entry.footer {
                        ModalFooter(variant: entry.footerVariant) { footer }
                    }
                }
            }
        }
        .environment(\.modal, center)
    }
}

/// A confirmation's Cancel and OK, OK spinning while what it started runs.
private struct ModalConfirmFooter: View {
    let okText: String
    /// Nil leaves the Cancel button out.
    let cancelText: String?
    let okDanger: Bool
    let ok: @MainActor () async -> Void
    let cancel: () -> Void

    @State private var running = false

    var body: some View {
        if let cancelText {
            NoraUI.Button(cancelText, disabled: running) { cancel() }
        }
        NoraUI.Button(okText, variant: .primary, danger: okDanger, loading: running) {
            running = true
            Task { @MainActor in
                await ok()
                running = false
            }
        }
        .keyboardShortcut(.defaultAction)
    }
}
