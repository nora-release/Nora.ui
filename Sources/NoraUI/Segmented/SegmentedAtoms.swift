import AppKit
import SwiftUI
import ThemeKit

/// What a segmented control's items take from the root round them.
struct SegmentedContext {
    var selection: AnyHashable?
    var disabled = false
    /// Items share the width evenly.
    var stretches = false
    var styles = SegmentedStyles()
    var select: (AnyHashable) -> Void = { _ in }
}

extension EnvironmentValues {
    @Entry var segmented = SegmentedContext()
}

/// The track of a segmented control made by hand: put `SegmentedItem`s in it. It draws the
/// indicator under the chosen one and slides it from item to item; while it has focus the arrow
/// keys move the choice.
public struct SegmentedRoot<Content: View>: View {
    private let context: SegmentedContext
    private let variant: SegmentedVariant
    private let block: Bool
    private let glass: Bool
    private let shadow: Bool
    private let vertical: Bool
    private let content: Content

    @State private var entries: [SegmentedEntry] = []
    @State private var usedKeys = false
    @FocusState private var focused: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// - Parameters:
    ///   - value: The chosen item's value.
    ///   - variant: A filled or an outlined track.
    ///   - block: Fills the width, the items sharing it evenly.
    ///   - glass: Blurs what is behind the track.
    ///   - shadow: A shadow under the track.
    ///   - vertical: Stacks the items.
    ///   - disabled: Stops every item.
    ///   - styles: Measures of your own.
    ///   - content: The items.
    public init<Value: Hashable>(
        value: Binding<Value>,
        variant: SegmentedVariant = .filled,
        block: Bool = false,
        glass: Bool = false,
        shadow: Bool = false,
        vertical: Bool = false,
        disabled: Bool = false,
        styles: SegmentedStyles = SegmentedStyles(),
        @ViewBuilder content: () -> Content
    ) {
        self.init(
            selection: AnyHashable(value.wrappedValue), variant: variant, block: block, glass: glass, shadow: shadow,
            vertical: vertical, disabled: disabled, styles: styles,
            select: { if let new = $0.base as? Value { value.wrappedValue = new } }, content: content
        )
    }

    init(
        selection: AnyHashable?, variant: SegmentedVariant, block: Bool, glass: Bool, shadow: Bool, vertical: Bool,
        disabled: Bool, styles: SegmentedStyles, select: @escaping (AnyHashable) -> Void, @ViewBuilder content: () -> Content
    ) {
        context = SegmentedContext(
            selection: selection, disabled: disabled, stretches: block || vertical, styles: styles,
            select: { if $0 != selection { select($0) } }
        )
        self.variant = variant
        self.block = block
        self.glass = glass
        self.shadow = shadow
        self.vertical = vertical
        self.content = content()
    }

    public var body: some View {
        items
            .environment(\.segmented, context)
            .padding(context.styles.rootPadding ?? 4)
            .backgroundPreferenceValue(SegmentedFrames.self) { frames in
                GeometryReader { proxy in
                    if let selection = context.selection, let anchor = frames[selection] {
                        indicator(at: proxy[anchor])
                    }
                }
                .animation(reduceMotion ? nil : .easeOut(duration: 0.24), value: context.selection)
            }
            .background { SegmentedTrack(variant: variant, radius: trackRadius, glass: glass, shadow: shadow) }
            .overlay {
                RoundedRectangle(cornerRadius: trackRadius, style: .continuous)
                    .strokeBorder(Color.themed { $0.content.primary }.opacity(focused && usedKeys ? 0.4 : 0), lineWidth: 2)
                    .allowsHitTesting(false)
            }
            .onPreferenceChange(SegmentedEntries.self) { new in
                MainActor.assumeIsolated { entries = new }
            }
            .focusable(!context.disabled)
            .focused($focused)
            .focusEffectDisabled()
            .onChange(of: focused) { _, now in if !now { usedKeys = false } }
            .onKeyPress(keys: [.leftArrow, .rightArrow, .upArrow, .downArrow]) { press in
                let step = press.key == .leftArrow || press.key == .upArrow ? -1 : 1
                guard let next = SegmentedLogic.step(from: context.selection, by: step, in: entries) else { return .ignored }
                usedKeys = true
                context.select(next)
                return .handled
            }
            .accessibilityElement(children: .contain)
    }

    @ViewBuilder private var items: some View {
        if vertical {
            VStack(spacing: 4) { content }
                .fixedSize(horizontal: !block, vertical: false)
        } else {
            HStack(spacing: 4) { content }
        }
    }

    private var trackRadius: CGFloat { context.styles.rootRadius ?? 8 }

    private func indicator(at rect: CGRect) -> some View {
        RoundedRectangle(cornerRadius: context.styles.itemRadius ?? 6, style: .continuous)
            .fill(variant == .filled ? Color.themed { $0.content.richSelected } : .themed { $0.content.controlHover })
            .frame(width: rect.width, height: rect.height)
            .position(x: rect.midX, y: rect.midY)
    }
}

/// The track a segmented control's options sit in: solid with a faint edge, or an outline.
struct SegmentedTrack: View {
    let variant: SegmentedVariant
    var radius: CGFloat = 8
    var glass = false
    var shadow = false

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        ZStack {
            if glass { shape.fill(.ultraThinMaterial) }
            switch variant {
            case .filled:
                // Glass shows through a track that is not solid.
                shape.fill(Color.themed { $0.content.layoutBackground }.opacity(glass ? 0.6 : 1))
                shape.strokeBorder(Color.themed { $0.content.controlBackground }, lineWidth: 1)
            case .outlined:
                shape.strokeBorder(Color.themed { $0.content.border }, lineWidth: 1)
            }
        }
        .compositingGroup()
        .shadow(color: shadow ? Color.themed { $0.content.border } : .clear, radius: 1.5, y: 1)
    }
}

/// One choice in a `SegmentedRoot`: an icon, a text or both, spaced as the control spaces them.
public struct SegmentedItem<Content: View>: View {
    private let value: AnyHashable
    private let size: SegmentedSize
    private let disabled: Bool
    private let title: String?
    private let content: Content

    @Environment(\.segmented) private var context
    @State private var hovered = false

    public init(
        value: some Hashable,
        size: SegmentedSize = .middle,
        disabled: Bool = false,
        title: String? = nil,
        @ViewBuilder content: () -> Content
    ) {
        self.value = AnyHashable(value)
        self.size = size
        self.disabled = disabled
        self.title = title
        self.content = content()
    }

    public var body: some View {
        let styles = context.styles
        SwiftUI.Button { context.select(value) } label: {
            HStack(spacing: 6) { content }
                .font(.app(size: styles.itemFontSize ?? size.fontSize, weight: .medium))
                .lineLimit(1)
                .fixedSize(horizontal: !context.stretches, vertical: true)
                .foregroundStyle(ink)
                .padding(.horizontal, styles.itemPaddingInline ?? size.paddingInline)
                .frame(height: styles.itemHeight ?? size.height)
                .frame(maxWidth: context.stretches ? .infinity : nil)
                .contentShape(Rectangle())
        }
        .buttonStyle(TabsPressStyle())
        .disabled(isOff)
        .modifier(OptionalHelp(title: title))
        .onHover { inside in
            hovered = inside
            if inside { (isOff ? NSCursor.operationNotAllowed : NSCursor.pointingHand).push() } else { NSCursor.pop() }
        }
        .animation(.easeOut(duration: 0.12), value: hovered)
        .animation(.easeOut(duration: 0.12), value: isOn)
        .accessibilityAddTraits(isOn ? .isSelected : [])
        .anchorPreference(key: SegmentedFrames.self, value: .bounds) { [value: $0] }
        .preference(key: SegmentedEntries.self, value: [SegmentedEntry(value: value, disabled: isOff)])
    }

    private var isOn: Bool { context.selection == value }
    private var isOff: Bool { disabled || context.disabled }

    private var ink: Color {
        if isOff { return .themed { $0.content.disabledText } }
        return isOn || hovered ? .textPrimary : .textSecondary
    }
}

/// A tooltip only when there is a title: an empty one still shows as an empty box.
struct OptionalHelp: ViewModifier {
    let title: String?

    func body(content: Content) -> some View {
        if let title { content.help(title) } else { content }
    }
}

/// Where each item is, by its value, so one indicator can move to the chosen one.
private struct SegmentedFrames: PreferenceKey {
    static var defaultValue: [AnyHashable: Anchor<CGRect>] { [:] }

    static func reduce(value: inout [AnyHashable: Anchor<CGRect>], nextValue: () -> [AnyHashable: Anchor<CGRect>]) {
        value.merge(nextValue()) { $1 }
    }
}

/// The items in their order, for the arrow keys.
private struct SegmentedEntries: PreferenceKey {
    static var defaultValue: [SegmentedEntry] { [] }

    static func reduce(value: inout [SegmentedEntry], nextValue: () -> [SegmentedEntry]) {
        value += nextValue()
    }
}
