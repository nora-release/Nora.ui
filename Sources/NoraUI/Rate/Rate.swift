import AppKit
import Hugeicons
import SwiftUI
import ThemeKit

// After LobeHub UI's Rate (MIT, see LICENSE). Its class names and skins belong to
// the web.

/// Which glyph of a star a `Rate` asks for.
public struct RateCharacter: Hashable, Sendable {
    public enum Part: Hashable, Sendable {
        /// The faint glyph behind.
        case empty
        /// The coloured glyph over it, cut to the value.
        case fill
    }

    public var index: Int
    public var part: Part
}

/// A rating in stars: any fraction of them read only, or whole or half ones picked with the pointer
/// or the arrow keys.
public struct Rate<Character: View>: View {
    private let binding: Binding<Double>?
    private let options: RateOptions
    private let onChange: ((Double) -> Void)?
    private let character: (RateCharacter) -> Character

    @State private var own: Double
    /// What the stars would be if the pointer pressed here; it stays while the pointer crosses a gap.
    @State private var hoverValue: Double?
    /// The star under the pointer, which grows a little.
    @State private var hoverStar: Int?
    @State private var usedKeys = false
    @FocusState private var focused: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// - Parameters:
    ///   - value: The rating, kept by you.
    ///   - count: How many stars.
    ///   - allowHalf: Lets half stars be picked.
    ///   - readOnly: Only shows the value, any fraction of a star; give it `.constant(4.3)`.
    ///   - disabled: Greys the stars out and stops them.
    ///   - size: A star's side.
    ///   - gap: The space between stars; half of `size` when nil.
    ///   - color: The filled stars' colour.
    ///   - label: A caption above the stars, which also names them for assistive apps.
    ///   - showValue: Shows the value after the stars, to one decimal.
    ///   - reviewCount: A number of reviews after the stars, as "1,284 reviews".
    ///   - onChange: Called with a new rating.
    ///   - character: Draws a star's empty and filled glyph, in the foreground style it is given.
    public init(
        value: Binding<Double>,
        count: Int = 5,
        allowHalf: Bool = false,
        readOnly: Bool = false,
        disabled: Bool = false,
        size: CGFloat = 20,
        gap: CGFloat? = nil,
        color: Color = .hueGold,
        label: String? = nil,
        showValue: Bool = false,
        reviewCount: Int? = nil,
        onChange: ((Double) -> Void)? = nil,
        @ViewBuilder character: @escaping (RateCharacter) -> Character
    ) {
        binding = value
        options = RateOptions(
            count: max(0, count), allowHalf: allowHalf, readOnly: readOnly, disabled: disabled, size: size,
            gap: gap ?? size / 2, color: color, label: label, showValue: showValue, reviewCount: reviewCount
        )
        self.onChange = onChange
        self.character = character
        _own = State(initialValue: value.wrappedValue)
    }

    /// A rating that keeps its own value, starting at `defaultValue`.
    public init(
        defaultValue: Double = 0,
        count: Int = 5,
        allowHalf: Bool = false,
        readOnly: Bool = false,
        disabled: Bool = false,
        size: CGFloat = 20,
        gap: CGFloat? = nil,
        color: Color = .hueGold,
        label: String? = nil,
        showValue: Bool = false,
        reviewCount: Int? = nil,
        onChange: ((Double) -> Void)? = nil,
        @ViewBuilder character: @escaping (RateCharacter) -> Character
    ) {
        binding = nil
        options = RateOptions(
            count: max(0, count), allowHalf: allowHalf, readOnly: readOnly, disabled: disabled, size: size,
            gap: gap ?? size / 2, color: color, label: label, showValue: showValue, reviewCount: reviewCount
        )
        self.onChange = onChange
        self.character = character
        _own = State(initialValue: defaultValue)
    }

    public var body: some View {
        if options.label != nil || options.showValue || options.reviewCount != nil {
            VStack(alignment: .leading, spacing: 6) {
                if let label = options.label {
                    SwiftUI.Text(verbatim: label)
                        .font(.app(size: 12, weight: .medium))
                        .foregroundStyle(.textSecondary)
                        .accessibilityHidden(true)
                }
                HStack(spacing: 8) {
                    stars
                    if options.showValue {
                        SwiftUI.Text(verbatim: String(format: "%.1f", RateMath.clamped(value, count: options.count)))
                            .font(.app(size: 13, weight: .semibold).monospacedDigit())
                            .foregroundStyle(.textPrimary)
                            .accessibilityHidden(true)
                    }
                    if let reviews = options.reviewCount {
                        SwiftUI.Text(verbatim: RateMath.reviews(reviews))
                            .font(.app(size: 12).monospacedDigit())
                            .foregroundStyle(.textTertiary)
                    }
                }
            }
        } else {
            stars
        }
    }

    private var stars: some View {
        HStack(spacing: options.gap) {
            ForEach(0 ..< options.count, id: \.self) { star($0) }
        }
        .contentShape(Rectangle())
        .onContinuousHover { hover($0) }
        .onTapGesture { point in
            guard isInteractive, let picked = target(at: point) else { return }
            set(picked)
        }
        .onHover { inside in
            guard !options.readOnly else { return }
            if inside { (options.disabled ? NSCursor.operationNotAllowed : NSCursor.pointingHand).push() } else { NSCursor.pop() }
        }
        .opacity(options.disabled && !options.readOnly ? 0.5 : 1)
        .overlay {
            RoundedRectangle(cornerRadius: 4, style: .continuous)
                .inset(by: -4)
                .strokeBorder(Color.textPrimary, lineWidth: 2)
                .opacity(focused && usedKeys ? 1 : 0)
                .allowsHitTesting(false)
        }
        .focusable(isInteractive)
        .focused($focused)
        .focusEffectDisabled()
        .onChange(of: focused) { _, now in if !now { usedKeys = false } }
        .onKeyPress(keys: [.leftArrow, .downArrow, .rightArrow, .upArrow, .home, .end], action: press)
        .modifier(RateAccessibility(
            label: options.label, value: RateMath.spoken(value, count: options.count),
            readOnly: options.readOnly, adjust: isInteractive ? { step(by: $0) } : nil
        ))
    }

    private func star(_ index: Int) -> some View {
        let fill = RateMath.fill(of: index, value: hoverValue ?? value)
        return character(RateCharacter(index: index, part: .empty))
            .frame(width: options.size, height: options.size)
            .foregroundStyle(.textPrimary)
            // One faint star, not a faint line over a faint fill.
            .compositingGroup()
            .opacity(0.12)
            .overlay {
                character(RateCharacter(index: index, part: .fill))
                    .frame(width: options.size, height: options.size)
                    .foregroundStyle(options.color)
                    .mask(alignment: .leading) { Rectangle().frame(width: options.size * fill) }
            }
            .scaleEffect(hoverStar == index ? 1.1 : 1)
            .animation(reduceMotion ? nil : .easeInOut(duration: 0.15), value: hoverStar == index)
    }

    private var isInteractive: Bool { !options.readOnly && !options.disabled }

    private var value: Double { binding?.wrappedValue ?? own }

    private func target(at point: CGPoint) -> Double? {
        RateMath.value(at: point.x, size: options.size, gap: options.gap, count: options.count, allowHalf: options.allowHalf)
    }

    private func hover(_ phase: HoverPhase) {
        guard isInteractive, case let .active(point) = phase else {
            hoverValue = nil
            hoverStar = nil
            return
        }
        let target = target(at: point)
        if let target, target != hoverValue { hoverValue = target }
        let star = target.map { Int($0.rounded(.up)) - 1 }
        if star != hoverStar { hoverStar = star }
    }

    private func press(_ press: KeyPress) -> KeyPress.Result {
        guard isInteractive else { return .ignored }
        usedKeys = true
        switch press.key {
        case .leftArrow, .downArrow: step(by: -1)
        case .rightArrow, .upArrow: step(by: 1)
        case .home: set(0)
        default: set(Double(options.count))
        }
        return .handled
    }

    private func step(by steps: Double) {
        set(RateMath.stepped(value, by: steps, allowHalf: options.allowHalf, count: options.count))
    }

    private func set(_ new: Double) {
        guard new != value else { return }
        if let binding { binding.wrappedValue = new } else { own = new }
        onChange?(new)
    }
}

public extension Rate where Character == RateGlyph {
    /// A rating drawn with one icon, a star unless told otherwise.
    init(
        value: Binding<Double>,
        icon: Hugeicon = .star,
        count: Int = 5,
        allowHalf: Bool = false,
        readOnly: Bool = false,
        disabled: Bool = false,
        size: CGFloat = 20,
        gap: CGFloat? = nil,
        color: Color = .hueGold,
        label: String? = nil,
        showValue: Bool = false,
        reviewCount: Int? = nil,
        onChange: ((Double) -> Void)? = nil
    ) {
        self.init(
            value: value, count: count, allowHalf: allowHalf, readOnly: readOnly, disabled: disabled, size: size, gap: gap,
            color: color, label: label, showValue: showValue, reviewCount: reviewCount, onChange: onChange
        ) { _ in RateGlyph(icon: icon) }
    }

    /// A rating drawn with one icon that keeps its own value, starting at `defaultValue`.
    init(
        defaultValue: Double = 0,
        icon: Hugeicon = .star,
        count: Int = 5,
        allowHalf: Bool = false,
        readOnly: Bool = false,
        disabled: Bool = false,
        size: CGFloat = 20,
        gap: CGFloat? = nil,
        color: Color = .hueGold,
        label: String? = nil,
        showValue: Bool = false,
        reviewCount: Int? = nil,
        onChange: ((Double) -> Void)? = nil
    ) {
        self.init(
            defaultValue: defaultValue, count: count, allowHalf: allowHalf, readOnly: readOnly, disabled: disabled, size: size,
            gap: gap, color: color, label: label, showValue: showValue, reviewCount: reviewCount, onChange: onChange
        ) { _ in RateGlyph(icon: icon) }
    }
}

/// An icon filled with the colour it is drawn in.
public struct RateGlyph: View {
    let icon: Hugeicon

    public var body: some View {
        HugeiconView(icon, fill: AnyShapeStyle(.foreground))
    }
}

private struct RateOptions {
    let count: Int
    let allowHalf: Bool
    let readOnly: Bool
    let disabled: Bool
    let size: CGFloat
    let gap: CGFloat
    let color: Color
    let label: String?
    let showValue: Bool
    let reviewCount: Int?
}

/// Read only it is a picture that says its value; else a value that can be adjusted.
private struct RateAccessibility: ViewModifier {
    let label: String?
    let value: String
    let readOnly: Bool
    let adjust: ((Double) -> Void)?

    func body(content: Content) -> some View {
        if readOnly {
            content
                .accessibilityElement()
                .accessibilityAddTraits(.isImage)
                .accessibilityLabel(label.map { "\($0), \(value)" } ?? value)
        } else {
            content
                .accessibilityElement()
                .accessibilityLabel(label ?? "Rating")
                .accessibilityValue(value)
                .accessibilityAdjustableAction { direction in adjust?(direction == .increment ? 1 : -1) }
        }
    }
}
