import CoreGraphics

/// Where a tooltip sits against its trigger.
public typealias TooltipPlacement = Placement

/// What a tooltip takes from the `TooltipGroup` it is in unless it sets its own.
public struct TooltipShared: Sendable {
    public var arrow: Bool?
    public var placement: TooltipPlacement?
    public var hotkey: String?
    public var openDelay: Int?
    public var closeDelay: Int?
    public var disabled: Bool?

    public init(
        arrow: Bool? = nil,
        placement: TooltipPlacement? = nil,
        hotkey: String? = nil,
        openDelay: Int? = nil,
        closeDelay: Int? = nil,
        disabled: Bool? = nil
    ) {
        self.arrow = arrow
        self.placement = placement
        self.hotkey = hotkey
        self.openDelay = openDelay
        self.closeDelay = closeDelay
        self.disabled = disabled
    }
}

/// The sizes and timings LobeHub UI's tooltip is drawn with.
enum TooltipMetrics {
    static let openDelay = 400
    static let closeDelay = 100
    static let maxWidth: CGFloat = 320
    static let gap: CGFloat = 6
    static let arrowGap: CGFloat = 8
    /// A group re-pops rather than morphs between triggers farther apart than this.
    static let morphDistance: CGFloat = 280
    /// The room round the card for its shadow.
    static let margin: CGFloat = 12
}

/// Where a tooltip's card goes: further from its trigger when it has an arrow, which keeps clear
/// of the card's rounded corners.
enum TooltipLayout {
    static func place(
        _ size: CGSize,
        against trigger: CGRect,
        placement: TooltipPlacement,
        arrow: Bool,
        in screen: CGRect
    ) -> PopupLayout {
        PopupLayout.place(
            size,
            against: trigger,
            placement: placement,
            gap: arrow ? TooltipMetrics.arrowGap : TooltipMetrics.gap,
            arrowInset: PopupArrow.size.width / 2 + 6,
            in: screen
        )
    }
}
