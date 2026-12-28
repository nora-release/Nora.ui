import Hugeicons
import SwiftUI
import ThemeKit

// After LobeHub UI's Tabs (MIT, see LICENSE): the same props, variants, sizes
// and measures, drawn in the theme's colours. No hover background, a little give when pressed,
// and an indicator that slides from tab to tab.

public enum TabsVariant: String, CaseIterable, Sendable {
    /// A raised card slides between tabs in a soft track.
    case rounded
    /// A bar with square ends under the selected tab, on a hairline under the list.
    case square
    /// A small dot under the selected tab.
    case point
}

public enum TabsSize: String, CaseIterable, Sendable {
    case small
    case middle
    case large
}

public enum TabsOrientation: String, CaseIterable, Sendable {
    case horizontal
    case vertical
}

/// One tab: its key, label and icone, whether it can be chosen, and the panel it shows.
public struct TabsItem<Key: Hashable>: Identifiable {
    public var key: Key
    public var label: String
    public var icon: Hugeicon?
    public var disabled: Bool
    public var children: AnyView?

    public var id: Key { key }

    public init(key: Key, label: String, icon: Hugeicon? = nil, disabled: Bool = false) {
        self.key = key
        self.label = label
        self.icon = icon
        self.disabled = disabled
        children = nil
    }

    public init(
        key: Key,
        label: String,
        icon: Hugeicon? = nil,
        disabled: Bool = false,
        @ViewBuilder children: () -> some View
    ) {
        self.key = key
        self.label = label
        self.icon = icon
        self.disabled = disabled
        self.children = AnyView(children())
    }
}

/// A list of tabs, and the panel of the selected one when the items carry panels.
///
/// Controlled when given `activeKey`; otherwise it keeps its own selection, starting at
/// `defaultActiveKey` or else the first tab that is not disabled.
public struct Tabs<Key: Hashable>: View {
    private let items: [TabsItem<Key>]
    private let activeKey: Binding<Key>?
    private let onChange: ((Key) -> Void)?
    private let orientation: TabsOrientation
    private let size: TabsSize
    private let variant: TabsVariant

    @State private var uncontrolledKey: Key?

    public init(
        items: [TabsItem<Key>],
        activeKey: Binding<Key>? = nil,
        defaultActiveKey: Key? = nil,
        onChange: ((Key) -> Void)? = nil,
        orientation: TabsOrientation = .horizontal,
        size: TabsSize = .middle,
        variant: TabsVariant = .rounded
    ) {
        self.items = items
        self.activeKey = activeKey
        self.onChange = onChange
        self.orientation = orientation
        self.size = size
        self.variant = variant
        _uncontrolledKey = State(initialValue: Self.initialKey(items: items, defaultActiveKey: defaultActiveKey))
    }

    /// The tab selected before any choice: `defaultActiveKey`, else the first that is not disabled.
    public static func initialKey(items: [TabsItem<Key>], defaultActiveKey: Key?) -> Key? {
        defaultActiveKey ?? items.first { !$0.disabled }?.key
    }

    private var current: Key? {
        activeKey?.wrappedValue ?? uncontrolledKey
    }

    public var body: some View {
        if orientation == .vertical {
            HStack(alignment: .top, spacing: 0) {
                list
                panel.padding(.leading, 12)
            }
        } else {
            VStack(alignment: .leading, spacing: 0) {
                list
                panel.padding(.top, 12)
            }
        }
    }

    // MARK: List

    private var list: some View {
        stack {
            ForEach(items) { item in
                TabsTab(
                    item: item,
                    isActive: item.key == current,
                    orientation: orientation,
                    size: size,
                    variant: variant
                ) { select(item.key) }
                    .anchorPreference(key: TabsFrames.self, value: .bounds) { [AnyHashable(item.key): $0] }
            }
        }
        .padding(variant == .rounded ? 3 : 0)
        .backgroundPreferenceValue(TabsFrames.self) { frames in
            GeometryReader { proxy in
                if let current, let anchor = frames[AnyHashable(current)] {
                    TabsIndicator(rect: proxy[anchor], orientation: orientation, variant: variant)
                }
            }
            .animation(.easeOut(duration: 0.24), value: current)
        }
        .background { listBackground }
    }

    @ViewBuilder private func stack(@ViewBuilder content: () -> some View) -> some View {
        let gap: CGFloat = switch variant {
        case .rounded: 4
        case .square: 16
        case .point: 2
        }
        if orientation == .vertical {
            VStack(alignment: .leading, spacing: variant == .square ? 0 : gap, content: content)
                .fixedSize(horizontal: true, vertical: false)
        } else {
            HStack(spacing: gap, content: content)
        }
    }

    @ViewBuilder private var listBackground: some View {
        switch variant {
        case .rounded:
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(Color.themed { $0.content.richTrack })
        case .square:
            if orientation == .vertical {
                Rectangle().fill(Color.separatorLine).frame(width: 1)
                    .frame(maxWidth: .infinity, alignment: .trailing)
            } else {
                Rectangle().fill(Color.separatorLine).frame(height: 1)
                    .frame(maxHeight: .infinity, alignment: .bottom)
            }
        case .point:
            EmptyView()
        }
    }

    // MARK: Panel

    @ViewBuilder private var panel: some View {
        if let children = items.first(where: { $0.key == current })?.children {
            children.frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func select(_ key: Key) {
        guard key != current else { return }
        if let activeKey {
            activeKey.wrappedValue = key
        } else {
            uncontrolledKey = key
        }
        onChange?(key)
    }
}

/// Where each tab is, by its key, so one indicator can move to the selected one.
private struct TabsFrames: PreferenceKey {
    static var defaultValue: [AnyHashable: Anchor<CGRect>] { [:] }

    static func reduce(value: inout [AnyHashable: Anchor<CGRect>], nextValue: () -> [AnyHashable: Anchor<CGRect>]) {
        value.merge(nextValue()) { $1 }
    }
}

/// The one mark of the selected tab, drawn at its frame: a raised card, a bar or a dot.
private struct TabsIndicator: View {
    let rect: CGRect
    let orientation: TabsOrientation
    let variant: TabsVariant

    var body: some View {
        switch variant {
        case .rounded:
            RoundedRectangle(cornerRadius: 7, style: .continuous)
                .fill(Color.themed { $0.content.richSelected })
                .shadow(color: Color.themed { $0.ink.black }.opacity(0.08), radius: 2, y: 1)
                .frame(width: rect.width, height: rect.height)
                .position(x: rect.midX, y: rect.midY)
        case .square:
            if orientation == .vertical {
                Rectangle().fill(Color.textPrimary)
                    .frame(width: 2, height: rect.height)
                    .position(x: rect.maxX - 1, y: rect.midY)
            } else {
                Rectangle().fill(Color.textPrimary)
                    .frame(width: rect.width, height: 2)
                    .position(x: rect.midX, y: rect.maxY - 1)
            }
        case .point:
            Circle().fill(Color.textPrimary)
                .frame(width: 5, height: 5)
                .position(x: rect.midX, y: rect.maxY - 8.5)
        }
    }
}

/// One tab. It keeps its own hover, so the pointer moving over it redraws only this tab.
private struct TabsTab<Key: Hashable>: View {
    let item: TabsItem<Key>
    let isActive: Bool
    let orientation: TabsOrientation
    let size: TabsSize
    let variant: TabsVariant
    let action: () -> Void

    @State private var isHovered = false

    var body: some View {
        SwiftUI.Button(action: action) {
            HStack(spacing: 6) {
                if let icon = item.icon {
                    Icon(icon, size: .points(size.iconSize))
                }
                SwiftUI.Text(item.label)
            }
            .font(.app(size: size.fontSize, weight: .medium))
            .lineLimit(1)
            .fixedSize()
            .foregroundStyle(ink)
            .padding(insets)
            .frame(minHeight: variant == .rounded ? size.height : nil)
            .frame(maxWidth: orientation == .vertical ? .infinity : nil, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(TabsPressStyle())
        .disabled(item.disabled)
        .onHover { isHovered = $0 }
        .animation(.easeOut(duration: 0.12), value: isHovered)
        .animation(.easeOut(duration: 0.12), value: isActive)
        .accessibilityAddTraits(isActive ? .isSelected : [])
    }

    private var ink: Color {
        if item.disabled { return .themed { $0.content.disabledText } }
        return isActive || isHovered ? .textPrimary : .textSecondary
    }

    private var insets: EdgeInsets {
        let inline = size.paddingInline
        switch variant {
        case .rounded:
            return EdgeInsets(top: 0, leading: inline, bottom: 0, trailing: inline)
        case .square:
            let side: CGFloat = orientation == .vertical ? inline : 0
            return EdgeInsets(top: 8, leading: side, bottom: 8, trailing: side)
        case .point:
            return EdgeInsets(top: 8, leading: inline, bottom: 14, trailing: inline)
        }
    }
}

/// No hover background; a little give when pressed. Segmented's options share it.
struct TabsPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

private extension TabsSize {
    var height: CGFloat {
        switch self {
        case .small: 26
        case .middle: 32
        case .large: 36
        }
    }

    var paddingInline: CGFloat {
        switch self {
        case .small: 10
        case .middle: 12
        case .large: 16
        }
    }

    var fontSize: CGFloat {
        switch self {
        case .small: 12
        case .middle: 13
        case .large: 14
        }
    }

    var iconSize: CGFloat {
        fontSize + 1
    }
}
