import Hugeicons
import SwiftUI

// After LobeHub UI's Modal (MIT, see LICENSE): a dialog over a tinted window,
// with a title bar it is dragged by, an optional fullscreen toggle, OK and Cancel at its foot,
// and a shake when a click outside may not close it. LobeHub UI's class names, styles,
// getContainer, zIndex, destroyOnHidden and initialFocus belong to the web; its button props are
// the OK button's danger and disabled here.

/// A dialog over the window. Put it anywhere in a view; it shows while `open` is true and asks
/// `onCancel` to close it when Cancel, its close button, a click outside or Escape is used.
public struct Modal<Content: View, Footer: View>: View {
    let open: Bool
    let title: String?
    let width: WindowLength?
    let height: WindowLength?
    let okText: String
    let cancelText: String
    let cancelHidden: Bool
    let okDanger: Bool
    let okDisabled: Bool
    let confirmLoading: Bool
    let noFooter: Bool
    let footerVariant: ModalFooterVariant
    let closable: Bool
    let closeIcon: Hugeicon?
    let mask: Bool
    let maskClosable: Bool
    let keyboard: Bool
    let draggable: Bool
    let allowFullscreen: Bool
    let loading: Bool
    let contentPadding: EdgeInsets?
    let afterClose: (() -> Void)?
    let afterOpenChange: ((Bool) -> Void)?
    let onOk: (() -> Void)?
    let onCancel: (() -> Void)?
    let content: Content
    let footer: (ModalFooterButtons) -> Footer

    /// - Parameters:
    ///   - open: Whether it shows.
    ///   - title: The title bar's title.
    ///   - width: Its width: 520 unless given, and never wider than the window less 32.
    ///   - height: Its height; the body takes what the title bar and footer leave.
    ///   - okText: The OK button's label.
    ///   - cancelText: The Cancel button's label.
    ///   - cancelHidden: Leaves the Cancel button out.
    ///   - okDanger: The OK button is red, for something that cannot be undone.
    ///   - okDisabled: The OK button cannot be used.
    ///   - confirmLoading: The OK button spins, while what it started runs.
    ///   - noFooter: Leaves the footer out.
    ///   - footerVariant: The footer on a tinted band, or plain.
    ///   - closable: Shows the close button.
    ///   - closeIcon: The close button's icon.
    ///   - mask: Tints the window behind it.
    ///   - maskClosable: A click outside closes it; else it shakes.
    ///   - keyboard: Escape closes it.
    ///   - draggable: The title bar moves it.
    ///   - allowFullscreen: Shows a button that fills the window with it.
    ///   - loading: A spinner in place of the body.
    ///   - contentPadding: The body's padding, in place of 16 at its sides and foot.
    ///   - afterClose: Called once it has faded out.
    ///   - afterOpenChange: Called once it has faded in or out.
    ///   - onOk: The OK button.
    ///   - onCancel: Asked to close it: set `open` to false.
    ///   - content: The body.
    ///   - footer: The footer, given the OK and Cancel buttons to place among your own.
    public init(
        open: Bool,
        title: String? = nil,
        width: WindowLength? = nil,
        height: WindowLength? = nil,
        okText: String = "OK",
        cancelText: String = "Cancel",
        cancelHidden: Bool = false,
        okDanger: Bool = false,
        okDisabled: Bool = false,
        confirmLoading: Bool = false,
        noFooter: Bool = false,
        footerVariant: ModalFooterVariant = .filled,
        closable: Bool = true,
        closeIcon: Hugeicon? = nil,
        mask: Bool = true,
        maskClosable: Bool = true,
        keyboard: Bool = true,
        draggable: Bool = true,
        allowFullscreen: Bool = false,
        loading: Bool = false,
        contentPadding: EdgeInsets? = nil,
        afterClose: (() -> Void)? = nil,
        afterOpenChange: ((Bool) -> Void)? = nil,
        onOk: (() -> Void)? = nil,
        onCancel: (() -> Void)? = nil,
        @ViewBuilder content: () -> Content,
        @ViewBuilder footer: @escaping (ModalFooterButtons) -> Footer
    ) {
        self.open = open
        self.title = title
        self.width = width
        self.height = height
        self.okText = okText
        self.cancelText = cancelText
        self.cancelHidden = cancelHidden
        self.okDanger = okDanger
        self.okDisabled = okDisabled
        self.confirmLoading = confirmLoading
        self.noFooter = noFooter
        self.footerVariant = footerVariant
        self.closable = closable
        self.closeIcon = closeIcon
        self.mask = mask
        self.maskClosable = maskClosable
        self.keyboard = keyboard
        self.draggable = draggable
        self.allowFullscreen = allowFullscreen
        self.loading = loading
        self.contentPadding = contentPadding
        self.afterClose = afterClose
        self.afterOpenChange = afterOpenChange
        self.onOk = onOk
        self.onCancel = onCancel
        self.content = content()
        self.footer = footer
    }

    public var body: some View {
        ModalRoot(
            open: open,
            onOpenChange: { if !$0 { onCancel?() } },
            width: width,
            height: height,
            mask: mask,
            maskClosable: maskClosable,
            keyboard: keyboard,
            draggable: draggable,
            afterOpenChange: { isOpen in
                if !isOpen { afterClose?() }
                afterOpenChange?(isOpen)
            }
        ) {
            if showsHeader { header }
            ModalContent(insets: contentInsets) {
                if loading {
                    Icon(.loading03, size: 24, color: .textTertiary, spin: true)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 32)
                } else {
                    content
                }
            }
            if showsFooter {
                ModalFooter(variant: footerVariant) {
                    if Footer.self == EmptyView.self {
                        if !cancelHidden { buttons.cancel }
                        buttons.ok.keyboardShortcut(.defaultAction)
                    } else {
                        footer(buttons)
                    }
                }
            }
        }
    }

    private var showsHeader: Bool { title != nil || closable || allowFullscreen }
    private var showsFooter: Bool { !noFooter }

    /// 16 around the body, none above it under a title bar, and 24 below it over a filled footer.
    private var contentInsets: EdgeInsets {
        contentPadding ?? EdgeInsets(
            top: showsHeader ? 0 : 16, leading: 16,
            bottom: showsFooter && footerVariant == .filled ? 24 : 16, trailing: 16
        )
    }

    private var header: some View {
        ModalHeader {
            if let title {
                ModalTitle(title)
            } else {
                Spacer(minLength: 0)
            }
            HStack(spacing: 4) {
                if allowFullscreen { ModalFullscreenToggle() }
                if closable { ModalClose(icon: closeIcon) }
            }
            .padding(.trailing, -4)
        }
    }

    private var buttons: ModalFooterButtons {
        ModalFooterButtons(
            ok: NoraUI.Button(okText, variant: .primary, danger: okDanger, disabled: okDisabled, loading: confirmLoading) { onOk?() },
            cancel: NoraUI.Button(cancelText) { onCancel?() }
        )
    }
}

public extension Modal where Footer == EmptyView {
    /// A modal with OK and Cancel at its foot, or none with `noFooter`.
    init(
        open: Bool,
        title: String? = nil,
        width: WindowLength? = nil,
        height: WindowLength? = nil,
        okText: String = "OK",
        cancelText: String = "Cancel",
        cancelHidden: Bool = false,
        okDanger: Bool = false,
        okDisabled: Bool = false,
        confirmLoading: Bool = false,
        noFooter: Bool = false,
        footerVariant: ModalFooterVariant = .filled,
        closable: Bool = true,
        closeIcon: Hugeicon? = nil,
        mask: Bool = true,
        maskClosable: Bool = true,
        keyboard: Bool = true,
        draggable: Bool = true,
        allowFullscreen: Bool = false,
        loading: Bool = false,
        contentPadding: EdgeInsets? = nil,
        afterClose: (() -> Void)? = nil,
        afterOpenChange: ((Bool) -> Void)? = nil,
        onOk: (() -> Void)? = nil,
        onCancel: (() -> Void)? = nil,
        @ViewBuilder content: () -> Content
    ) {
        self.init(
            open: open, title: title, width: width, height: height, okText: okText, cancelText: cancelText,
            cancelHidden: cancelHidden,
            okDanger: okDanger, okDisabled: okDisabled, confirmLoading: confirmLoading, noFooter: noFooter,
            footerVariant: footerVariant, closable: closable, closeIcon: closeIcon, mask: mask,
            maskClosable: maskClosable, keyboard: keyboard, draggable: draggable,
            allowFullscreen: allowFullscreen, loading: loading, contentPadding: contentPadding, afterClose: afterClose,
            afterOpenChange: afterOpenChange, onOk: onOk, onCancel: onCancel, content: content,
            footer: { _ in EmptyView() }
        )
    }
}

/// A modal's own OK and Cancel buttons, for a footer that places them among its own, as LobeHub
/// UI's footer function is given `OkBtn` and `CancelBtn`.
public struct ModalFooterButtons {
    public let ok: NoraUI.Button<SwiftUI.Text>
    public let cancel: NoraUI.Button<SwiftUI.Text>
}
