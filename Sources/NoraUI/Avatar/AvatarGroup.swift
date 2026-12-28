import SwiftUI
import ThemeKit

/// One avatar of an `AvatarGroup`.
public struct AvatarGroupItem: Identifiable {
    public var key: String
    public var avatar: String?
    public var title: String?
    public var alt: String?
    public var loading: Bool
    /// Overrides the group's fallback for this item.
    public var fallbackVariant: AvatarFallbackVariant?
    /// A 2-point ring outside the separator border, such as a collaborator's cursor colour.
    public var ringColor: Color?
    /// The item's accessible name and tooltip.
    public var label: String?
    /// Announces a clickable item as pressed, such as the person being followed.
    public var pressed: Bool
    /// Not clickable.
    public var disabled: Bool
    /// Shown at the avatar's bottom trailing corner, outside its clipping, lifted above its neighbours.
    public var badge: AnyView?
    public var onClick: (() -> Void)?

    public var id: String { key }

    public init(
        key: String,
        avatar: String? = nil,
        title: String? = nil,
        alt: String? = nil,
        loading: Bool = false,
        fallbackVariant: AvatarFallbackVariant? = nil,
        ringColor: Color? = nil,
        label: String? = nil,
        pressed: Bool = false,
        disabled: Bool = false,
        badge: AnyView? = nil,
        onClick: (() -> Void)? = nil
    ) {
        self.key = key
        self.avatar = avatar
        self.title = title
        self.alt = alt
        self.loading = loading
        self.fallbackVariant = fallbackVariant
        self.ringColor = ringColor
        self.label = label
        self.pressed = pressed
        self.disabled = disabled
        self.badge = badge
        self.onClick = onClick
    }
}

/// Overlapping avatars with a `+N` count for those past `max`, after LobeHub UI's AvatarGroup.
public struct AvatarGroup: View {
    private let items: [AvatarGroupItem]
    private let max: Int?
    private let label: String?
    private let gap: CGFloat?
    private let zIndexReverse: Bool
    private let size: CGFloat
    private let shape: AvatarShape
    private let variant: AvatarVariant
    private let bordered: Bool
    private let shadow: Bool
    private let background: Color?
    private let fallbackVariant: AvatarFallbackVariant
    private let fallbackColors: [Color]
    private let onClick: ((_ item: AvatarGroupItem, _ key: String) -> Void)?

    public init(
        items: [AvatarGroupItem],
        max: Int? = nil,
        label: String? = nil,
        gap: CGFloat? = nil,
        zIndexReverse: Bool = false,
        size: CGFloat = 48,
        shape: AvatarShape = .square,
        variant: AvatarVariant = .borderless,
        bordered: Bool = false,
        shadow: Bool = false,
        background: Color? = nil,
        fallbackVariant: AvatarFallbackVariant = .marble,
        fallbackColors: [Color] = [],
        onClick: ((_ item: AvatarGroupItem, _ key: String) -> Void)? = nil
    ) {
        self.items = items
        self.max = max
        self.label = label
        self.gap = gap
        self.zIndexReverse = zIndexReverse
        self.size = size
        self.shape = shape
        self.variant = variant
        self.bordered = bordered
        self.shadow = shadow
        self.background = background
        self.fallbackVariant = fallbackVariant
        self.fallbackColors = fallbackColors
        self.onClick = onClick
    }

    public var body: some View {
        let layout = AvatarGroupLayout(count: items.count, max: max, size: size, gap: gap)
        HStack(spacing: 0) {
            HStack(spacing: layout.gapValue) {
                ForEach(Array(items.prefix(layout.shown).enumerated()), id: \.element.key) { index, item in
                    avatar(item)
                        .zIndex(layout.zIndex(index: index, badge: item.badge != nil, reverse: zIndexReverse))
                }
                if layout.hidden > 0 {
                    count.zIndex(zIndexReverse ? 0 : Double(items.count))
                }
            }
            if let label {
                SwiftUI.Text(label)
                    .font(.app(size: 12))
                    .foregroundStyle(.textSecondary)
                    .lineLimit(1)
                    .truncationMode(.tail)
                    .padding(.leading, 8)
            }
        }
    }

    private func avatar(_ item: AvatarGroupItem) -> some View {
        let action = item.disabled ? nil : item.onClick ?? onClick.map { onClick in { onClick(item, item.key) } }
        return Avatar(
            item.avatar,
            title: item.title,
            alt: item.alt,
            size: size,
            shape: shape,
            background: background,
            variant: variant,
            shadow: shadow,
            bordered: bordered,
            loading: item.loading,
            fallbackVariant: item.fallbackVariant ?? fallbackVariant,
            fallbackColors: fallbackColors,
            onClick: action
        )
        .grouped(ring: item.ringColor)
        .tooltip(item.label)
        .overlay(alignment: .bottomTrailing) {
            if let badge = item.badge {
                // Out past the corner by its own size.
                badge
                    .fixedSize()
                    .visualEffect { badge, geometry in
                        badge.offset(x: geometry.size.width * 0.4, y: geometry.size.height * 0.3)
                    }
                    .allowsHitTesting(false)
            }
        }
        .accessibilityLabel(item.label ?? item.title ?? item.alt ?? "avatar")
        .accessibilityAddTraits(action != nil && item.pressed ? .isSelected : [])
    }

    private var count: some View {
        let hidden = items.dropFirst(max ?? items.count)
        let names = hidden.compactMap { $0.title ?? $0.label ?? $0.alt }.joined(separator: ", ")
        return Avatar(
            "+\(hidden.count)",
            size: size,
            shape: shape,
            variant: variant,
            shadow: shadow,
            bordered: bordered,
            sliceText: false,
            fallbackVariant: .text
        )
        .grouped(ring: nil, count: true)
        .tooltip(names.isEmpty ? nil : names)
        .accessibilityLabel(names)
    }
}

/// How many avatars a group shows, how far they overlap, and which sits on top.
struct AvatarGroupLayout: Equatable {
    let count: Int
    let max: Int?
    let size: CGFloat
    let gap: CGFloat?

    init(count: Int, max: Int?, size: CGFloat, gap: CGFloat?) {
        self.count = count
        self.max = max
        self.size = size
        self.gap = gap
    }

    var shown: Int { min(count, max ?? count) }
    var hidden: Int { count - shown }
    /// The overlap: a quarter of the size, rounded down, unless the group gives one.
    var gapValue: CGFloat { gap ?? (-size / 4).rounded(.down) }

    func zIndex(index: Int, badge: Bool, reverse: Bool) -> Double {
        if badge { return Double(count + 1) }
        return reverse ? Double(count - index) : Double(index)
    }
}

extension Avatar {
    /// The avatar as a group draws it: a border in the container colour, an optional ring, and
    /// for the `+N` count, dark text on the text colour.
    func grouped(ring: Color?, count: Bool = false) -> Self {
        var copy = self
        copy.groupBorder = true
        copy.groupRing = ring
        copy.countStyle = count
        return copy
    }
}
