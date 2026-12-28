import Hugeicons
import SwiftUI
import ThemeKit

/// A drawer's window: the mask, and the panel sliding from its edge.
struct DrawerRoot: View {
    let model: DrawerModel

    var body: some View {
        ZStack(alignment: model.placement.alignment) {
            if model.mask {
                Color.themed { $0.ink.black }.opacity(0.44)
                    .opacity(model.shown ? 1 : 0)
                    .animation(DrawerMetrics.mask, value: model.shown)
                    .contentShape(Rectangle())
                    .onTapGesture { if model.maskClosable { model.onClose() } }
            }
            DrawerPanel(model: model)
                .frame(
                    width: model.placement.isHorizontal ? model.length : nil,
                    height: model.placement.isHorizontal ? nil : model.length
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: model.placement.alignment)
                .offset(offset)
                .animation(DrawerMetrics.enter, value: model.pushOffset)
        }
        .environment(\.drawerPushParent, model.children)
        .environment(\.self, model.environment)
        .ignoresSafeArea()
    }

    /// Off its edge until shown, then pushed aside while a nested drawer is open.
    private var offset: CGSize {
        let away = model.length + 40
        let along: CGFloat = model.shown ? model.pushOffset : -model.placement.pushSign * away
        return model.placement.isHorizontal ? CGSize(width: along, height: 0) : CGSize(width: 0, height: along)
    }
}

/// The panel: header, body (or sidebar and body) and footer, on the container colour with its edge,
/// rounded corners and shadow towards the window's content.
struct DrawerPanel: View {
    let model: DrawerModel

    var body: some View {
        VStack(spacing: 0) {
            if model.showsHeader { header }
            bodyArea
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            if let footer = model.footer {
                footerBar(footer)
            }
        }
        .overlay(alignment: .topTrailing) {
            if !model.showsHeader { floatingExtra }
        }
        .background(Color.themed { $0.content.surface })
        .clipShape(shape)
        .overlay { if !model.flush { edge } }
        .shadow(color: shadowColor(0.08), radius: 8, x: cast.width * 6, y: cast.height * 6)
        .shadow(color: shadowColor(0.12), radius: 3, x: cast.width * 3, y: cast.height * 3)
        .shadow(color: shadowColor(0.05), radius: 14, x: cast.width * 9, y: cast.height * 9)
    }

    // MARK: Surface

    private var shape: UnevenRoundedRectangle {
        let r = model.flush ? 0 : DrawerMetrics.radius
        switch model.placement {
        case .left: return UnevenRoundedRectangle(bottomTrailingRadius: r, topTrailingRadius: r, style: .continuous)
        case .right: return UnevenRoundedRectangle(topLeadingRadius: r, bottomLeadingRadius: r, style: .continuous)
        case .top: return UnevenRoundedRectangle(bottomLeadingRadius: r, bottomTrailingRadius: r, style: .continuous)
        case .bottom: return UnevenRoundedRectangle(topLeadingRadius: r, topTrailingRadius: r, style: .continuous)
        }
    }

    /// The hairline on the side facing the content.
    private var edge: some View {
        shape.stroke(Color.themed { $0.content.border }, lineWidth: 1)
            .mask(alignment: model.placement.alignment) {
                Rectangle().frame(
                    width: model.placement.isHorizontal ? DrawerMetrics.radius + 1 : nil,
                    height: model.placement.isHorizontal ? nil : DrawerMetrics.radius + 1
                )
            }
    }

    /// The direction the shadow falls: towards the content the drawer covers.
    private var cast: CGSize {
        switch model.placement {
        case .left: CGSize(width: 1, height: 0)
        case .right: CGSize(width: -1, height: 0)
        case .top: CGSize(width: 0, height: 1)
        case .bottom: CGSize(width: 0, height: -1)
        }
    }

    /// LobeHub UI's shadow weight: none when it fills the window, lighter while pushed aside, heavier
    /// with no mask to separate it.
    private func shadowColor(_ alpha: Double) -> Color {
        let weight: Double = model.flush ? 0 : model.children.pushed ? 0.5 : model.mask ? 1 : 1.75
        return Color.themed { $0.ink.black }.opacity(alpha * weight)
    }

    // MARK: Parts

    private var header: some View {
        HStack(spacing: 8) {
            if let title = model.title {
                SwiftUI.Text(title)
                    .font(.app(size: 17, weight: .semibold))
                    .kerning(-0.08)
                    .foregroundStyle(.textPrimary)
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
            extras.padding(.trailing, -4)
        }
        .frame(maxWidth: model.containerMaxWidth ?? DrawerMetrics.containerMaxWidth)
        .frame(maxWidth: .infinity, minHeight: 32)
        .padding(.vertical, 12)
        .padding(.horizontal, 16)
        .frame(minHeight: 56)
        .overlay(alignment: .bottom) { hairline }
    }

    private var floatingExtra: some View {
        extras.padding(12)
    }

    @ViewBuilder private var extras: some View {
        HStack(spacing: 4) {
            if let extra = model.extra { extra }
            if model.closable {
                DrawerCloseButton(icon: model.closeIcon, action: model.onClose)
            }
        }
    }

    @ViewBuilder private var bodyArea: some View {
        if let sidebar = model.sidebar {
            HStack(spacing: 0) {
                ScrollView {
                    sidebar
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.vertical, 12)
                        .padding(.horizontal, 16)
                }
                .frame(width: model.sidebarWidth ?? DrawerMetrics.sidebarWidth)
                .background(Color.themed { $0.content.layoutBackground })
                .overlay(alignment: .trailing) {
                    Rectangle().fill(Color.themed { $0.label.separator }).frame(width: 1)
                }
                ScrollView {
                    model.content
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.vertical, 12)
                        .padding(.horizontal, 16)
                }
            }
        } else {
            ScrollView {
                model.content
                    .frame(maxWidth: model.containerMaxWidth ?? DrawerMetrics.containerMaxWidth, alignment: .leading)
                    .padding(.vertical, 12)
                    .padding(.horizontal, 16)
                    .frame(maxWidth: .infinity)
            }
        }
    }

    private func footerBar(_ footer: AnyView) -> some View {
        HStack(spacing: 8) {
            Spacer(minLength: 0)
            footer
        }
        .frame(maxWidth: model.containerMaxWidth ?? DrawerMetrics.containerMaxWidth)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .padding(.horizontal, 16)
        .overlay(alignment: .top) { hairline }
    }

    private var hairline: some View {
        Rectangle().fill(Color.themed { $0.label.separator }).frame(height: 1)
    }
}

/// The 32-point close button: tertiary until hovered, growing a little under the pointer.
private struct DrawerCloseButton: View {
    let icon: Hugeicon?
    let action: () -> Void

    @State private var hovered = false
    @State private var pressed = false

    var body: some View {
        SwiftUI.Button(action: action) {
            Icon(icon ?? .cancel01, size: 16, color: hovered ? .textPrimary : .textTertiary)
                .frame(width: 32, height: 32)
                .background(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(Color.themed { $0.content.controlHover }.opacity(hovered ? 1 : 0))
                )
                .contentShape(Rectangle().inset(by: -4))
                .scaleEffect(pressed ? 0.96 : hovered ? 1.04 : 1)
        }
        .buttonStyle(DrawerPressStyle(pressed: $pressed))
        .onHover { hovered = $0 }
        .animation(.timingCurve(0.32, 0.72, 0, 1, duration: 0.16), value: hovered)
        .animation(.timingCurve(0.32, 0.72, 0, 1, duration: 0.16), value: pressed)
        .accessibilityLabel("Close")
    }
}

private struct DrawerPressStyle: ButtonStyle {
    @Binding var pressed: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .onChange(of: configuration.isPressed) { _, new in pressed = new }
    }
}
