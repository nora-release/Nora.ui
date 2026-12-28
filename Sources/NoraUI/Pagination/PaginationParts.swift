import Hugeicons
import SwiftUI
import ThemeKit

/// A page number, or the previous or next arrow: a quiet square that fills under the pointer,
/// the current page filled and bolder at rest.
struct PaginationButtonStyle: ButtonStyle {
    let size: PaginationSize
    var isCurrent = false

    func makeBody(configuration: Configuration) -> some View {
        PaginationButtonBody(configuration: configuration, size: size, isCurrent: isCurrent)
    }
}

private struct PaginationButtonBody: View {
    let configuration: ButtonStyle.Configuration
    let size: PaginationSize
    let isCurrent: Bool

    @State private var isHovered = false
    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        let side = PaginationMetrics.side(size)
        configuration.label
            .font(.app(size: size == .small ? 12 : 13, weight: isCurrent ? .semibold : .medium).monospacedDigit())
            .foregroundStyle(foreground)
            .padding(.horizontal, 6)
            .frame(minWidth: side, minHeight: side, maxHeight: side)
            .background(RoundedRectangle(cornerRadius: 6, style: .continuous).fill(fill))
            .contentShape(Rectangle())
            .onHover { isHovered = $0 }
            .animation(.easeOut(duration: 0.15), value: isHovered)
    }

    private var hovering: Bool { isHovered && isEnabled }

    private var foreground: Color {
        if hovering || isCurrent { return .textPrimary }
        return isEnabled ? .textSecondary : .textQuaternary
    }

    private var fill: Color {
        if hovering { return Color.themed { $0.content.controlBackground } }
        if isCurrent { return Color.themed { $0.content.controlHover } }
        return Color.themed { $0.content.controlBackground }.opacity(0)
    }
}

/// The dots between page runs, which turn into a double chevron under the pointer.
struct PaginationJump: View {
    let forward: Bool
    let size: PaginationSize
    let content: (AnyView) -> AnyView
    let action: () -> Void

    @State private var isHovered = false
    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        SwiftUI.Button(action: action) {
            content(AnyView(mark))
                .frame(width: PaginationMetrics.side(size), height: PaginationMetrics.side(size))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
    }

    @ViewBuilder private var mark: some View {
        if isHovered, isEnabled {
            Icon(forward ? .arrowRightDouble : .arrowLeftDouble, size: 14, color: .textPrimary)
        } else {
            SwiftUI.Text(verbatim: "•••")
                .font(.app(size: 8))
                .tracking(2)
                .foregroundStyle(.textQuaternary)
        }
    }
}

/// The small field a page number is typed into, an Input as LobeHub UI's, applied on Return,
/// and when it is left if `appliesOnBlur`.
struct PaginationPageField: View {
    @Binding var text: String
    let label: String
    let size: PaginationSize
    let disabled: Bool
    let appliesOnBlur: Bool
    let apply: () -> Void

    var body: some View {
        Input(
            value: $text,
            size: size == .small ? .small : .middle,
            disabled: disabled,
            onPressEnter: apply,
            onBlur: { if appliesOnBlur { apply() } }
        )
        .frame(width: 50)
        .accessibilityLabel(label)
    }
}

enum PaginationMetrics {
    static func side(_ size: PaginationSize) -> CGFloat {
        size == .small ? 24 : 28
    }
}
