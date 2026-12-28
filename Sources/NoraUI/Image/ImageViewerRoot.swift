import Hugeicons
import SwiftUI
import ThemeKit

/// The viewer's window: the window behind tinted and blurred, the pictures, and the controls over them.
struct ImageViewerRoot: View {
    let model: ImageViewerModel

    var body: some View {
        ZStack {
            ImageViewerBackdrop()
                .overlay(Color.themed { $0.content.layoutBackground }.opacity(0.9))
                .opacity(model.isShown ? 1 : 0)
            ImageViewerStageView(model: model)
            if model.failed.contains(model.index) {
                ImageFallback()
                    .frame(width: ImageFallback.side, height: ImageFallback.side)
                    .clipShape(RoundedRectangle(cornerRadius: ImageMetrics.radius, style: .continuous))
                    .allowsHitTesting(false)
                    .opacity(model.isShown ? 1 : 0)
            }
            ImageViewerChrome(model: model)
                .opacity(model.isShown && !model.isIdle ? 1 : 0)
                .allowsHitTesting(model.isShown && !model.isIdle)
        }
        .ignoresSafeArea()
        .toastHost(model.toasts)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(model.item?.alt.isEmpty == false ? model.item?.alt ?? "" : "Image Preview")
    }
}

/// Blurs the window under the viewer's.
private struct ImageViewerBackdrop: NSViewRepresentable {
    func makeNSView(context _: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = .underWindowBackground
        view.blendingMode = .behindWindow
        view.state = .active
        return view
    }

    func updateNSView(_: NSVisualEffectView, context _: Context) {}
}

/// Close at the top, the arrows at the sides with where it is in the row, and the toolbar at the foot.
private struct ImageViewerChrome: View {
    let model: ImageViewerModel

    private static let icon = ActionIconSize.custom(blockSize: 36, borderRadius: 18, size: 20)
    private static let arrow = ActionIconSize.custom(blockSize: 44, borderRadius: 22, size: 24)

    var body: some View {
        ZStack {
            Color.clear.allowsHitTesting(false)
            control(.cancel01, "Close", placement: .bottom) { model.close() }
                .viewerGlass()
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
            if model.items.count > 1 { row }
            toolbar.frame(maxHeight: .infinity, alignment: .bottom)
        }
        .padding(16)
    }

    @ViewBuilder private var row: some View {
        SwiftUI.Text("\(model.index + 1) / \(model.items.count)")
            .font(.app(size: 12, weight: .medium))
            .monospacedDigit()
            .foregroundStyle(.textSecondary)
            .padding(.horizontal, 12)
            .padding(.vertical, 4)
            .viewerGlass()
            .allowsHitTesting(false)
            .frame(maxHeight: .infinity, alignment: .top)
        HStack {
            if model.index > 0 {
                control(.arrowLeft01, "Previous", size: Self.arrow, placement: .right) { model.go(-1) }.viewerGlass()
            }
            Spacer().allowsHitTesting(false)
            if model.index < model.items.count - 1 {
                control(.arrowRight01, "Next", size: Self.arrow, placement: .left) { model.go(1) }.viewerGlass()
            }
        }
    }

    private var toolbar: some View {
        let viewport = model.viewport
        // Only when it goes back: a picture that fits at 100% is at both.
        let goesToFit = viewport.canToggleActualSize && viewport.percentage == 100
        return HStack(spacing: 2) {
            control(.zoomOut, "Zoom Out", disabled: viewport.isAtFit) { model.zoomOut() }
            SwiftUI.Text("\(viewport.percentage)%")
                .font(.app(size: 12, weight: .medium))
                .monospacedDigit()
                .foregroundStyle(.textSecondary)
                // As wide as four digits, so the controls beside it stay where they are.
                .frame(width: 56, height: 36)
            control(.zoomIn, "Zoom In", disabled: viewport.isAtMost) { model.zoomIn() }
            control(
                goesToFit ? .arrowShrink02 : .arrowExpand02, goesToFit ? "Fit to Screen" : "Actual Size",
                disabled: !viewport.canToggleActualSize
            ) { model.toggleActualSize() }
            control(.download04, "Download", loading: model.isDownloading) { Task { await model.download() } }
            DropdownMenu(items: more, placement: .top, onOpenChange: { model.menu(isOpen: $0) }) {
                control(.moreHorizontal, "More", loading: model.isCopying) {}
            }
            model.item?.options.toolbarAddon
        }
        .padding(4)
        .viewerGlass()
    }

    private func control(
        _ icon: Hugeicon, _ title: String, size: ActionIconSize = icon, disabled: Bool = false, loading: Bool = false,
        placement: TooltipPlacement = .top, action: @escaping () -> Void
    ) -> some View {
        ActionIcon(
            icon: icon, title: title, size: size, disabled: disabled, loading: loading, color: .textPrimary,
            tooltipPlacement: placement, action: action
        )
        .onHover { model.pointer(onControls: $0) }
    }

    private var more: [DropdownMenuItem] {
        [
            DropdownMenuItem(key: "flip-horizontal", label: "Flip Horizontal", icon: .flipHorizontal) { model.flip(horizontally: true) },
            DropdownMenuItem(key: "flip-vertical", label: "Flip Vertical", icon: .flipVertical) { model.flip(horizontally: false) },
            DropdownMenuItem(key: "rotate-left", label: "Rotate Left", icon: .rotateCcw) { model.turn(-1) },
            DropdownMenuItem(key: "rotate-right", label: "Rotate Right", icon: .rotateCw) { model.turn(1) },
            DropdownMenuItem(key: "copy", label: "Copy", icon: .copy01) { Task { await model.copy() } },
        ]
    }
}

private extension View {
    /// The see-through ground the viewer's controls lie on.
    func viewerGlass() -> some View {
        background {
            Capsule().fill(.ultraThinMaterial)
            Capsule().fill(Color.themed { $0.window.panel }.opacity(0.86))
        }
        .overlay { Capsule().strokeBorder(Color.themed { $0.content.controlHover }, lineWidth: 1).allowsHitTesting(false) }
        .background { Capsule().fill(Color.themed { $0.window.panel }).shadow(color: Color.themed { $0.ink.black }.opacity(0.16), radius: 10, y: 6) }
    }
}
