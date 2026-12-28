import Hugeicons
import SwiftUI
import ThemeKit

/// How a row is drawn, which the list works out for each.
struct ListRowStyle {
    var active = false
    var compact = false
    var connector = false
    var extraPlacement = ListExtraPlacement.end
    var glide = false
    var indent: CGFloat = 0
    var interactive = true
    var markerSize: CGFloat?
}

/// One row of a `List` on its own: its leading column, label, description and extra, a button or
/// plain content, with its actions over its end. A `List` lays all its rows out at once; a long
/// list, such as a window's sidebar, puts these in a lazy stack instead.
///
/// The actions show while the pointer is on the row, while a menu opened from one of them is up,
/// while one has the keyboard's focus, and always with VoiceOver or Switch Control on.
public struct ListRow: View {
    private let item: ListItem
    private let extra: String?
    private let style: ListRowStyle
    private let select: () -> Void

    @State private var isHovered = false
    @State private var popupIsOpen = false
    @State private var actionsWidth: CGFloat = 0
    @FocusState private var actionsFocused: Bool
    @Environment(\.openURL) private var openURL
    @Environment(\.contextMenuIsOpen) private var contextMenuIsOpen
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOverEnabled
    @Environment(\.accessibilitySwitchControlEnabled) private var switchControlEnabled

    /// - Parameters:
    ///   - item: What the row shows, and what choosing it does; a row that does nothing is not a
    ///     button.
    ///   - active: Whether the row is the one chosen.
    ///   - compact: Less space at the row's ends.
    ///   - indent: How far the content is set in, for a row under another.
    public init(_ item: ListItem, active: Bool = false, compact: Bool = false, indent: CGFloat = 0) {
        self.init(
            item: item,
            extra: item.extra ?? item.value,
            style: ListRowStyle(
                active: active, compact: compact, indent: indent,
                interactive: item.onClick != nil || item.href != nil, markerSize: item.markerSize
            )
        ) {
            item.onClick?(ListClickInfo(item: item, key: item.key ?? item.label))
        }
    }

    init(item: ListItem, extra: String?, style: ListRowStyle, select: @escaping () -> Void) {
        self.item = item
        self.extra = extra
        self.style = style
        self.select = select
    }

    public var body: some View {
        row
            .overlay(alignment: .trailing) { actions }
            .onHover { isHovered = $0 }
            .onPreferenceChange(PopupIsOpen.self) { isOpen in
                MainActor.assumeIsolated { popupIsOpen = isOpen }
            }
    }

    @ViewBuilder private var actions: some View {
        if let actions = item.actions {
            HStack(spacing: 4) { actions }
                .focused($actionsFocused)
                .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { actionsWidth = $0 }
                .padding(.trailing, 8)
                .opacity(showsActions ? 1 : 0)
                .allowsHitTesting(showsActions)
                // Unseen ones are still there for what reads the screen, which has no pointer.
                .accessibilityHidden(false)
        }
    }

    @ViewBuilder private var row: some View {
        if style.interactive {
            SwiftUI.Button(action: press) { content }
                .buttonStyle(.plain)
                .disabled(item.disabled)
                .modifier(GlideRowIf(on: style.glide))
                .accessibilityAddTraits(style.active ? .isSelected : [])
                .accessibilityValue(item.expanded.map { $0 ? "Expanded" : "Collapsed" } ?? "")
        } else {
            content
        }
    }

    private func press() {
        select()
        if let href = item.href { openURL(href) }
    }

    private var content: some View {
        HStack(spacing: 12) {
            leading
            VStack(alignment: .leading, spacing: 1) {
                if style.extraPlacement == .label {
                    HStack(alignment: .firstTextBaseline, spacing: 12) {
                        label
                        Spacer(minLength: 0)
                        trailing
                    }
                } else {
                    label
                }
                if let description = item.description {
                    SwiftUI.Text(verbatim: description)
                        .font(.app(size: 12))
                        .foregroundStyle(.textTertiary)
                        .lineLimit(1)
                        .truncationMode(.tail)
                }
                if let children = item.children { children }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if style.extraPlacement == .end { trailing }
        }
        .font(.app(size: 14, weight: style.active ? .medium : .regular))
        .foregroundStyle(foreground)
        .padding(.vertical, 6)
        .padding(.leading, style.indent)
        .padding(.horizontal, inset)
        .frame(minHeight: 32)
        .background(RoundedRectangle(cornerRadius: 6, style: .continuous).fill(fill))
        .overlay(alignment: .leading) {
            if style.connector {
                Rectangle().fill(Color.themed { $0.content.divider }).frame(width: 2)
            }
        }
        .contentShape(Rectangle())
        .opacity(item.disabled ? 0.45 : 1)
        .animation(.easeOut(duration: 0.12), value: isHovered)
    }

    @ViewBuilder private var leading: some View {
        if let column = leadingContent {
            column
                .frame(minWidth: style.markerSize, maxWidth: style.markerSize)
                .accessibilityHidden(true)
        }
    }

    private var leadingContent: AnyView? {
        if item.loading, item.avatar != nil || item.icon != nil { return AnyView(Spin(size: 16)) }
        if let avatar = item.avatar { return avatar }
        if let icon = item.icon { return AnyView(Icon(icon, size: 16, color: foreground)) }
        if let marker = item.marker { return AnyView(SwiftUI.Text(verbatim: marker)) }
        return nil
    }

    private var label: some View {
        SwiftUI.Text(verbatim: item.label)
            .lineLimit(1)
            .truncationMode(.tail)
    }

    /// The row's end: a loader when the row has no icon for it to take the place of, then the
    /// extra, or the room its actions take while they show.
    @ViewBuilder private var trailing: some View {
        if item.loading, item.avatar == nil, item.icon == nil {
            if let mark = item.loadingMark {
                Spin(label: item.loadingLabel, around: { mark })
            } else {
                Spin(size: .small)
            }
        }
        if showsActions {
            Color.clear.frame(width: max(0, actionsWidth + 8 - inset), height: 1)
        } else if let extra {
            SwiftUI.Text(verbatim: extra)
                .font(.app(size: 12).monospacedDigit())
                .foregroundStyle(.textTertiary)
                .fixedSize()
        }
    }

    private var inset: CGFloat { style.compact ? 8 : 12 }

    private var showsActions: Bool {
        guard item.actions != nil else { return false }
        return item.showAction || isHovered || popupIsOpen || actionsFocused || voiceOverEnabled || switchControlEnabled
    }

    private var hovering: Bool { (isHovered || popupIsOpen || contextMenuIsOpen) && style.interactive && !item.disabled }

    private var foreground: Color {
        if item.danger { return Color.themed { $0.status.error } }
        if style.active || hovering { return .textPrimary }
        return .textSecondary
    }

    private var fill: Color {
        if style.active { return Color.themed { $0.content.controlHover } }
        if hovering, !style.glide { return Color.themed { $0.content.controlBackground } }
        return Color.themed { $0.content.controlBackground }.opacity(0)
    }
}

/// Marks the row for the list's shared hover layer while it glides.
private struct GlideRowIf: ViewModifier {
    let on: Bool

    func body(content: Content) -> some View {
        if on { content.glideRow() } else { content }
    }
}
