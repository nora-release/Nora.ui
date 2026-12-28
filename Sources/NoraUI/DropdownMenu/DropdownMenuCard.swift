import Hugeicons
import SwiftUI
import ThemeKit

/// What a card tells the menu it belongs to.
struct DropdownMenuActions {
    var hover: @MainActor (_ key: String, _ inside: Bool) -> Void = { _, _ in }
    var choose: @MainActor (_ key: String) -> Void = { _ in }
    var cardHover: @MainActor (_ inside: Bool) -> Void = { _ in }
}

/// One card of a menu: its header, its rows, and its footer.
struct DropdownMenuCard: View {
    let level: DropdownMenuLevel
    let checks: DropdownMenuChecks
    let actions: DropdownMenuActions
    var header: AnyView?
    var footer: AnyView?
    /// The rows' height when they scroll, the card being taller than the screen; nil lays them
    /// out whole, as the card is measured.
    var scrollHeight: CGFloat?
    /// Fades in and out; off shows it at once, as a submenu is.
    var fades = false

    nonisolated static let space = "dropdownMenuCard"

    var body: some View {
        VStack(spacing: 0) {
            if let header {
                DropdownMenuSlot(content: header, edge: .bottom)
            }
            TooltipGroup {
                if let scrollHeight {
                    ScrollView { rows }
                        .frame(height: scrollHeight)
                } else {
                    rows
                }
            }
            if let footer {
                DropdownMenuSlot(content: footer, edge: .top)
            }
        }
        .frame(minWidth: DropdownMenuMetrics.minWidth)
        .coordinateSpace(.named(Self.space))
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(Color.themed { $0.window.toastBackground })
        )
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .strokeBorder(Color.themed { $0.window.toastStroke }, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        .shadow(color: Color.themed { $0.ink.black }.opacity(0.14), radius: 12, y: 6)
        .shadow(color: Color.themed { $0.ink.black }.opacity(0.06), radius: 2, y: 1)
        .opacity(!fades || level.isShown ? 1 : 0)
        .onHover { actions.cardHover($0) }
    }

    private var rows: some View {
        VStack(spacing: 0) {
            if level.rows.isEmpty {
                SwiftUI.Text("Empty")
                    .font(.app(size: 13).italic())
                    .foregroundStyle(.textTertiary)
                    .padding(.horizontal, 12)
                    .frame(maxWidth: .infinity, minHeight: DropdownMenuMetrics.rowHeight, alignment: .leading)
            }
            ForEach(level.rows) { row in
                switch row {
                case let .item(item, reserveIcon, indicatorOnRight):
                    DropdownMenuItemRow(
                        item: item,
                        level: level,
                        checks: checks,
                        actions: actions,
                        reserveIcon: reserveIcon,
                        indicatorOnRight: indicatorOnRight
                    )
                case let .separator(_, dashed):
                    DropdownMenuSeparator(dashed: dashed)
                case let .groupLabel(_, label, isFirst):
                    DropdownMenuGroupLabel(label: label, isFirst: isFirst)
                }
            }
        }
        .padding(DropdownMenuMetrics.padding)
    }
}

/// A header or footer: content that is not a row, with a line between it and the rows.
private struct DropdownMenuSlot: View {
    let content: AnyView
    let edge: VerticalEdge

    var body: some View {
        content
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity, alignment: .leading)
            .overlay(alignment: edge == .top ? .top : .bottom) {
                Rectangle().fill(Color.themed { $0.content.controlHover }).frame(height: 1)
            }
    }
}

private struct DropdownMenuSeparator: View {
    let dashed: Bool

    var body: some View {
        Group {
            if dashed {
                Line()
                    .stroke(Color.themed { $0.content.controlHover }, style: StrokeStyle(lineWidth: 1, dash: [4, 3]))
            } else {
                Rectangle().fill(Color.themed { $0.content.controlHover })
            }
        }
        .frame(height: 1)
        .padding(.vertical, 4)
    }

    private struct Line: Shape {
        func path(in rect: CGRect) -> Path {
            Path { path in
                path.move(to: CGPoint(x: rect.minX, y: rect.midY))
                path.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
            }
        }
    }
}

private struct DropdownMenuGroupLabel: View {
    let label: String
    let isFirst: Bool

    var body: some View {
        SwiftUI.Text(label.uppercased())
            .font(.app(size: 10, weight: .semibold))
            .tracking(0.6)
            .foregroundStyle(.textTertiary)
            .lineLimit(1)
            .padding(.horizontal, 12)
            .padding(.top, isFirst ? 4 : 8)
            .padding(.bottom, 4)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// One row: its icon's room, label and second line, extra text, and a check, switch or arrow.
private struct DropdownMenuItemRow: View {
    let item: DropdownMenuItem
    let level: DropdownMenuLevel
    let checks: DropdownMenuChecks
    let actions: DropdownMenuActions
    let reserveIcon: Bool
    let indicatorOnRight: Bool

    var body: some View {
        let highlighted = level.highlighted == item.key && item.isSelectable
        SwiftUI.Button {
            actions.choose(item.key)
        } label: {
            content
        }
        .buttonStyle(DropdownMenuRowStyle(danger: item.danger, highlighted: highlighted, disabled: item.disabled))
        .disabled(item.disabled)
        .onHover { actions.hover(item.key, $0) }
        .tooltip(item.tooltip, placement: .right)
        .onGeometryChange(for: CGRect.self) { $0.frame(in: .named(DropdownMenuCard.space)) } action: { frame in
            level.rowFrames[item.key] = frame
        }
        .animation(.easeOut(duration: 0.15), value: highlighted)
    }

    private var alignStart: Bool {
        item.desc != nil && level.iconAlign == .start
    }

    private var content: some View {
        HStack(alignment: alignStart ? .top : .center, spacing: 0) {
            if let slot = iconSlot {
                slot
                    .frame(width: DropdownMenuMetrics.iconSize, height: DropdownMenuMetrics.iconSize)
                    .padding(.trailing, 12)
                    .padding(.top, alignStart ? 3 : 0)
            }
            labels
            if let extra = item.extra {
                SwiftUI.Text(extra)
                    .font(.system(size: 12, design: .monospaced))
                    .foregroundStyle(.textTertiary)
                    .padding(.leading, 16)
            }
            trailing
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .frame(maxWidth: .infinity, minHeight: DropdownMenuMetrics.rowHeight, alignment: .leading)
        .contentShape(Rectangle())
    }

    /// What sits in the icon's room: a checkbox's check, else the icon, else the empty room the
    /// other rows keep; nil when there is no room.
    private var iconSlot: AnyView? {
        if item.isCheckbox, !indicatorOnRight {
            return AnyView(check)
        }
        if let icon = item.icon {
            return AnyView(Icon(icon, size: .points(DropdownMenuMetrics.iconSize), color: iconColor))
        }
        return reserveIcon ? AnyView(Color.clear) : nil
    }

    private var check: some View {
        Icon(.tick02, size: .points(DropdownMenuMetrics.iconSize), color: iconColor)
            .opacity(checks.isOn(item) ? 1 : 0)
    }

    private var iconColor: Color {
        item.danger ? .themed { $0.status.error } : .textSecondary
    }

    private var labels: some View {
        VStack(alignment: .leading, spacing: 0) {
            SwiftUI.Text(item.label)
                .font(.app(size: 13))
                .lineLimit(1)
                .truncationMode(.tail)
                .frame(minHeight: 20)
            if let desc = item.desc {
                SwiftUI.Text(desc)
                    .font(.app(size: 12))
                    .foregroundStyle(.textTertiary)
                    .lineLimit(1)
                    .truncationMode(.tail)
                    .frame(minHeight: 16)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder private var trailing: some View {
        switch item.kind {
        case .checkbox where indicatorOnRight:
            check.padding(.leading, 8)
        case .switch:
            DropdownMenuSwitch(on: checks.isOn(item))
                .padding(.leading, 16)
        case .submenu:
            Icon(.arrowRight01, size: .points(12), color: iconColor)
                .frame(width: 16, height: 16)
                .padding(.leading, 8)
        default:
            EmptyView()
        }
    }
}

/// A row's fill: a wash under the pointer or the keyboard's highlight, deeper while pressed, red
/// for a dangerous row.
private struct DropdownMenuRowStyle: ButtonStyle {
    let danger: Bool
    let highlighted: Bool
    let disabled: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(ink)
            .background(
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .fill(fill(pressed: configuration.isPressed))
            )
            .opacity(disabled ? 0.5 : 1)
    }

    private var ink: Color {
        if disabled { return .themed { $0.content.disabledText } }
        return danger ? .themed { $0.status.error } : .textPrimary
    }

    private func fill(pressed: Bool) -> Color {
        guard !disabled else { return .clear }
        if danger {
            return Color.themed { $0.status.error }.opacity(pressed ? 0.16 : highlighted ? 0.1 : 0)
        }
        if pressed { return .themed { $0.content.controlHover } }
        return .themed { $0.content.controlBackground }.opacity(highlighted ? 1 : 0)
    }
}

/// A small switch, as LobeHub UI's menus draw one; the row turns it.
private struct DropdownMenuSwitch: View {
    let on: Bool

    var body: some View {
        Capsule()
            .fill(on ? Color.themed { $0.content.primary } : Color.themed { $0.content.controlActive })
            .frame(width: 28, height: 16)
            .overlay(alignment: on ? .trailing : .leading) {
                Circle()
                    .fill(Color.themed { $0.ink.white })
                    .frame(width: 12, height: 12)
                    .shadow(color: Color.themed { $0.ink.black }.opacity(0.2), radius: 1, y: 0.5)
                    .padding(2)
            }
            .animation(.easeOut(duration: 0.15), value: on)
    }
}
