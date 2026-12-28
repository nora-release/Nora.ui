import Hugeicons
import SwiftUI
import ThemeKit

/// A floating panel's window: the mask when it has one, and the panel at its place.
struct FloatingPanelRoot: View {
    let model: FloatingPanelModel
    let presenter: FloatingPanelPresenter

    var body: some View {
        ZStack(alignment: .topLeading) {
            if model.mask {
                Color.themed { $0.content.surface }.opacity(0.6)
                    .opacity(model.shown ? 1 : 0)
                    .animation(.timingCurve(0.32, 0.72, 0, 1, duration: 0.18), value: model.shown)
                    .contentShape(Rectangle())
                    .onTapGesture { if model.maskClosable { model.onClose() } }
            }
            FloatingPanelSurface(model: model, measuring: false)
                .frame(width: model.panelFrame.width, height: model.panelFrame.height)
                .overlay { if model.resizable { handles } }
                .opacity(model.shown ? 1 : 0)
                .offset(x: model.panelFrame.minX, y: model.panelFrame.minY)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .environment(\.self, model.environment)
        .ignoresSafeArea()
    }

    private var handles: some View {
        ZStack {
            ForEach(model.placement.resizeHandles, id: \.self) { handle in
                FloatingPanelHandle(handle: handle) {
                    presenter.resizeChanged(handle)
                } ended: {
                    presenter.resizeEnded()
                }
            }
        }
    }
}

/// The panel: header with its title, actions and close button, the body, and the footer, on the
/// elevated surface with a hairline ring and a soft shadow.
struct FloatingPanelSurface: View {
    let model: FloatingPanelModel
    /// Laid out at its natural height, with the body unscrolled, to measure it.
    let measuring: Bool

    var body: some View {
        VStack(spacing: 0) {
            if model.showsHeader { header }
            if measuring {
                model.content.frame(maxWidth: .infinity, alignment: .leading)
            } else {
                ScrollView {
                    model.content.frame(maxWidth: .infinity, alignment: .leading)
                }
                .frame(maxHeight: .infinity)
            }
            if let footer = model.footer {
                HStack(spacing: 8) { footer }
                    .frame(maxWidth: .infinity, alignment: .trailing)
                    .padding(.vertical, 12)
                    .padding(.horizontal, 16)
                    .overlay(alignment: .top) { hairline }
            }
        }
        .fixedSize(horizontal: false, vertical: measuring)
        .background(Color.themed { $0.window.panel })
        .clipShape(RoundedRectangle(cornerRadius: FloatingPanelMetrics.radius, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: FloatingPanelMetrics.radius, style: .continuous)
                .strokeBorder(Color.themed { $0.content.border }, lineWidth: 1)
        }
        .shadow(color: Color.themed { $0.ink.black }.opacity(measuring ? 0 : 0.12), radius: 12, y: 6)
        .shadow(color: Color.themed { $0.ink.black }.opacity(measuring ? 0 : 0.05), radius: 3, y: 1)
    }

    private var header: some View {
        HStack(spacing: 8) {
            if let title = model.title {
                SwiftUI.Text(title)
                    .font(.app(size: 14, weight: .semibold))
                    .foregroundStyle(.textPrimary)
                    .lineLimit(1)
                    .truncationMode(.tail)
            }
            Spacer(minLength: 0)
            HStack(spacing: 4) {
                if let actions = model.actions {
                    HStack(spacing: 4) { actions }
                }
                if model.closable {
                    FloatingPanelCloseButton(icon: model.closeIcon, action: model.onClose)
                }
            }
            .padding(.trailing, -4)
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 16)
        .frame(minHeight: 48)
        .overlay(alignment: .bottom) { hairline }
    }

    private var hairline: some View {
        Rectangle().fill(Color.themed { $0.label.separator }).frame(height: 1)
    }
}

/// An edge or corner that resizes the panel: an invisible strip just outside its edge, showing a
/// thin primary line under the pointer.
private struct FloatingPanelHandle: View {
    let handle: FloatingPanelResizeHandle
    let changed: () -> Void
    let ended: () -> Void

    @State private var hovered = false
    @State private var dragging = false

    var body: some View {
        strip
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: handle.alignment)
    }

    private var strip: some View {
        ZStack {
            if !handle.isCorner {
                Capsule()
                    .fill(Color.themed { $0.content.primary })
                    .frame(width: handle.growsTop || handle.growsBottom ? nil : 2, height: handle.growsTop || handle.growsBottom ? 2 : nil)
                    .opacity(hovered || dragging ? 0.55 : 0)
                    .animation(.easeOut(duration: 0.12), value: hovered || dragging)
            }
            Color.clear.contentShape(Rectangle())
        }
        .frame(width: width, height: height)
        .padding(edgeInsets)
        .offset(outward)
        .onHover { inside in
            hovered = inside
            if inside { handle.cursor.push() } else if !dragging { NSCursor.pop() }
        }
        .gesture(
            DragGesture(minimumDistance: 0, coordinateSpace: .global)
                .onChanged { _ in
                    dragging = true
                    changed()
                }
                .onEnded { _ in
                    dragging = false
                    if !hovered { NSCursor.pop() }
                    ended()
                }
        )
    }

    private var width: CGFloat? {
        if handle.isCorner { return 16 }
        return handle.growsLeft || handle.growsRight ? 8 : nil
    }

    private var height: CGFloat? {
        if handle.isCorner { return 16 }
        return handle.growsTop || handle.growsBottom ? 8 : nil
    }

    /// Edges stop 16 points short of the corners.
    private var edgeInsets: EdgeInsets {
        if handle.isCorner { return EdgeInsets() }
        return handle.growsTop || handle.growsBottom
            ? EdgeInsets(top: 0, leading: 16, bottom: 0, trailing: 16)
            : EdgeInsets(top: 16, leading: 0, bottom: 16, trailing: 0)
    }

    /// Edges sit 4 points outside the panel, corners 5.
    private var outward: CGSize {
        let reach: CGFloat = handle.isCorner ? 5 : 4
        let x: CGFloat = handle.growsLeft ? -reach : handle.growsRight ? reach : 0
        let y: CGFloat = handle.growsTop ? -reach : handle.growsBottom ? reach : 0
        return CGSize(width: x, height: y)
    }
}

/// The 32-point close button: tertiary until hovered.
private struct FloatingPanelCloseButton: View {
    let icon: Hugeicon?
    let action: () -> Void

    @State private var hovered = false

    var body: some View {
        SwiftUI.Button(action: action) {
            Icon(icon ?? .cancel01, size: 16, color: hovered ? .textPrimary : .textTertiary)
                .frame(width: 32, height: 32)
                .background(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(Color.themed { $0.content.controlHover }.opacity(hovered ? 1 : 0))
                )
                .contentShape(Rectangle())
                .scaleEffect(hovered ? 1.04 : 1)
        }
        .buttonStyle(.plain)
        .onHover { hovered = $0 }
        .animation(.timingCurve(0.32, 0.72, 0, 1, duration: 0.16), value: hovered)
        .accessibilityLabel("Close")
    }
}
