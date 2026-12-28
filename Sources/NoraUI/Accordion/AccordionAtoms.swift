import Hugeicons
import SwiftUI
import ThemeKit

/// Holds an accordion you compose yourself out of `AccordionItem`s, and which of them are open.
public struct AccordionRoot<Content: View>: View {
    private let value: Binding<[String]>?
    private let context: AccordionContext
    private let multiple: Bool
    private let gap: CGFloat
    private let onValueChange: (([String]) -> Void)?
    private let content: Content

    @State private var own: [String]
    @State private var keys = AccordionKeyList()
    @FocusState private var focused: String?

    /// The parameters are `Accordion`'s.
    public init(
        value: Binding<[String]>? = nil,
        defaultValue: [String] = [],
        variant: AccordionVariant = .borderless,
        indicatorPlacement: AccordionIndicatorPlacement = .start,
        hideIndicator: Bool = false,
        multiple: Bool = true,
        gap: CGFloat = 0,
        hoverInset: CGFloat = 8,
        keepMounted: Bool = false,
        onValueChange: (([String]) -> Void)? = nil,
        @ViewBuilder content: () -> Content
    ) {
        self.value = value
        context = AccordionContext(
            variant: variant, indicatorPlacement: indicatorPlacement, hideIndicator: hideIndicator,
            hoverInset: hoverInset, keepMounted: keepMounted
        )
        self.multiple = multiple
        self.gap = gap
        self.onValueChange = onValueChange
        self.content = content()
        _own = State(initialValue: defaultValue)
    }

    public var body: some View {
        list
            .environment(\.accordion, told)
            // An accordion inside a panel is not the outer one's.
            .environment(\.accordionItem, AccordionItemContext())
            .onPreferenceChange(AccordionKeys.self) { [keys] found in
                MainActor.assumeIsolated { keys.all = found }
            }
            .transformPreference(AccordionKeys.self) { $0 = [] }
    }

    @ViewBuilder private var list: some View {
        let stack = VStack(alignment: .leading, spacing: gap) { content }
            .frame(maxWidth: .infinity, alignment: .leading)
        if context.variant == .outlined {
            let shape = RoundedRectangle(cornerRadius: 12, style: .continuous)
            stack
                // Each item draws the line over it; the first one's falls outside.
                .padding(.top, -1)
                .clipped()
                .padding(1)
                .clipShape(shape)
                .overlay { shape.strokeBorder(Color.separatorLine, lineWidth: 1).allowsHitTesting(false) }
        } else {
            stack
        }
    }

    private var told: AccordionContext {
        var told = context
        told.open = value?.wrappedValue ?? own
        told.toggle = toggle
        told.focus = $focused
        told.move = { [keys] key, move in
            guard let next = AccordionValue.neighbour(of: key, move, in: keys.all) else { return false }
            focused = next
            return true
        }
        return told
    }

    private func toggle(_ key: String) {
        let next = AccordionValue.toggled(key, in: value?.wrappedValue ?? own, multiple: multiple)
        if let value { value.wrappedValue = next } else { own = next }
        onValueChange?(next)
    }
}

/// Kept aside from the views, which do not change with it.
@MainActor private final class AccordionKeyList {
    var all: [String] = []
}

/// One item: an `AccordionHeader`, and the `AccordionPanel` under it.
public struct AccordionItem<Content: View>: View {
    private let value: String
    private let disabled: Bool
    private let variant: AccordionVariant?
    private let content: Content

    @Environment(\.accordion) private var accordion

    /// - Parameters:
    ///   - value: The item's key.
    ///   - variant: How it looks; else as its accordion.
    public init(value: String, disabled: Bool = false, variant: AccordionVariant? = nil, @ViewBuilder content: () -> Content) {
        self.value = value
        self.disabled = disabled
        self.variant = variant
        self.content = content()
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if (variant ?? accordion.variant) == .outlined {
                Rectangle().fill(Color.separatorLine).frame(height: 1)
            }
            content
        }
        .environment(\.accordionItem, AccordionItemContext(
            key: value, isOpen: accordion.open.contains(value), disabled: disabled, variant: variant
        ))
        .preference(key: AccordionKeys.self, value: disabled ? [] : [value])
    }
}

/// An item's header: its `AccordionTrigger`, and actions at its end.
public struct AccordionHeader<Trigger: View, Action: View>: View {
    private let variant: AccordionVariant?
    private let indicatorPlacement: AccordionIndicatorPlacement?
    private let alwaysShowAction: Bool
    private let trigger: Trigger
    private let action: Action

    @State private var isHovered = false
    @State private var isActionOpen = false
    @FocusState private var isActionFocused: Bool
    @Environment(\.accordion) private var accordion
    @Environment(\.accordionItem) private var item
    @Environment(\.accessibilityVoiceOverEnabled) private var isReadAloud

    /// - Parameters:
    ///   - alwaysShowAction: Shows the actions without the pointer on the header.
    ///   - action: Shown while the header is pointed at or has the keyboard, and while a menu opened from it is up.
    public init(
        variant: AccordionVariant? = nil,
        indicatorPlacement: AccordionIndicatorPlacement? = nil,
        alwaysShowAction: Bool = false,
        @ViewBuilder trigger: () -> Trigger,
        @ViewBuilder action: () -> Action
    ) {
        self.variant = variant
        self.indicatorPlacement = indicatorPlacement
        self.alwaysShowAction = alwaysShowAction
        self.trigger = trigger()
        self.action = action()
    }

    public var body: some View {
        HStack(spacing: 0) {
            trigger
            if Action.self != EmptyView.self { actions }
        }
        .background { surface }
        .contentShape(Rectangle())
        .onHover { isHovered = $0 }
        .padding(.horizontal, look == .borderless && !isInline ? -accordion.hoverInset : 0)
        .animation(.easeOut(duration: 0.15), value: isHovered)
    }

    private var look: AccordionVariant { variant ?? item.variant ?? accordion.variant }

    private var isInline: Bool { (indicatorPlacement ?? accordion.indicatorPlacement) == .inline && look != .outlined }

    private var actions: some View {
        let isShown = alwaysShowAction || isHovered || isActionOpen || isActionFocused || isReadAloud
            || accordion.focus?.wrappedValue == item.key
        return HStack(spacing: 4) { action }
            .focused($isActionFocused)
            .fixedSize()
            .padding(.vertical, isInline ? 4 : 0)
            .padding(.trailing, look == .borderless ? accordion.hoverInset : 16)
            .opacity(isShown ? 1 : 0)
            .allowsHitTesting(isShown)
            .animation(.easeOut(duration: 0.15), value: isShown)
            .onPreferenceChange(PopupIsOpen.self) { isOpen in
                MainActor.assumeIsolated { isActionOpen = isOpen }
            }
    }

    @ViewBuilder private var surface: some View {
        let isLit = isHovered && !item.disabled
        let shape = RoundedRectangle(cornerRadius: look == .outlined ? 0 : 8, style: .continuous)
        ZStack {
            // Two tints that fade past each other: one tint going to the other flashes.
            shape.fill(Color.themed { $0.content.controlBackground }).opacity((look == .filled) != isLit ? 1 : 0)
            if look == .filled { shape.fill(Color.themed { $0.content.controlHover }).opacity(isLit ? 1 : 0) }
        }
    }
}

extension AccordionHeader where Action == EmptyView {
    public init(
        variant: AccordionVariant? = nil,
        indicatorPlacement: AccordionIndicatorPlacement? = nil,
        @ViewBuilder trigger: () -> Trigger
    ) {
        self.init(variant: variant, indicatorPlacement: indicatorPlacement, trigger: trigger, action: { EmptyView() })
    }
}

/// The button in a header that opens and closes its item: the title, and the mark that shows which.
public struct AccordionTrigger<Title: View>: View {
    private let variant: AccordionVariant?
    private let indicatorPlacement: AccordionIndicatorPlacement?
    private let hideIndicator: Bool?
    private let title: Title

    @Environment(\.accordion) private var accordion
    @Environment(\.accordionItem) private var item
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// Each is as the accordion says unless given here.
    public init(
        variant: AccordionVariant? = nil,
        indicatorPlacement: AccordionIndicatorPlacement? = nil,
        hideIndicator: Bool? = nil,
        @ViewBuilder title: () -> Title
    ) {
        self.variant = variant
        self.indicatorPlacement = indicatorPlacement
        self.hideIndicator = hideIndicator
        self.title = title()
    }

    public var body: some View {
        SwiftUI.Button { accordion.toggle(item.key) } label: {
            HStack(spacing: 8) {
                if placement == .start { indicator }
                title
                    .font(.app(size: 14))
                    .foregroundStyle(item.disabled ? Color.themed { $0.content.disabledText } : .textPrimary)
                    .multilineTextAlignment(.leading)
                if placement == .inline { indicator }
                Spacer(minLength: 0)
                if placement == .end { indicator }
            }
            .frame(minHeight: 22)
            .padding(.vertical, look == .outlined ? 12 : 8)
            .padding(.horizontal, look == .borderless ? accordion.hoverInset : 16)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(item.disabled)
        .modifier(AccordionFocus(key: item.key, binding: accordion.focus))
        .onKeyPress(keys: [.upArrow, .downArrow, .home, .end]) { accordion.move(item.key, $0.key) ? .handled : .ignored }
        .onHover { inside in
            if inside { (item.disabled ? NSCursor.operationNotAllowed : NSCursor.pointingHand).push() } else { NSCursor.pop() }
        }
        .accessibilityValue(item.isOpen ? "Expanded" : "Collapsed")
    }

    private var look: AccordionVariant { variant ?? item.variant ?? accordion.variant }
    private var placement: AccordionIndicatorPlacement { indicatorPlacement ?? accordion.indicatorPlacement }

    @ViewBuilder private var indicator: some View {
        if !(hideIndicator ?? accordion.hideIndicator) {
            Group {
                switch placement {
                case .start: Icon(.chevronRight, size: 16, color: .textTertiary)
                case .inline:
                    Icon(.play, size: .custom(size: 7, strokeWidth: 1), color: .textTertiary, fill: .textTertiary)
                        .frame(width: 18, height: 18)
                case .end: Icon(.chevronDown, size: 16, color: .textTertiary)
                }
            }
            .rotationEffect(.degrees(item.isOpen ? (placement == .end ? 180 : 90) : 0))
            .animation(reduceMotion ? nil : CollapsibleMotion.ease, value: item.isOpen)
            .padding(.leading, placement == .inline ? -6 : 0)
            .accessibilityHidden(true)
        }
    }
}

private struct AccordionFocus: ViewModifier {
    let key: String
    let binding: FocusState<String?>.Binding?

    func body(content: Content) -> some View {
        if let binding { content.focused(binding, equals: key) } else { content }
    }
}

/// What opens under an item's header.
public struct AccordionPanel<Content: View>: View {
    private let variant: AccordionVariant?
    private let indicatorPlacement: AccordionIndicatorPlacement?
    private let hideIndicator: Bool?
    private let keepMounted: Bool?
    private let content: Content

    @Environment(\.accordion) private var accordion
    @Environment(\.accordionItem) private var item

    /// Each is as the accordion says unless given here.
    public init(
        variant: AccordionVariant? = nil,
        indicatorPlacement: AccordionIndicatorPlacement? = nil,
        hideIndicator: Bool? = nil,
        keepMounted: Bool? = nil,
        @ViewBuilder content: () -> Content
    ) {
        self.variant = variant
        self.indicatorPlacement = indicatorPlacement
        self.hideIndicator = hideIndicator
        self.keepMounted = keepMounted
        self.content = content()
    }

    public var body: some View {
        Collapsible(open: item.isOpen, keepMounted: keepMounted ?? accordion.keepMounted) {
            VStack(alignment: .leading, spacing: 0) { content }
                .font(.app(size: 14))
                .lineSpacing(5)
                .foregroundStyle(.textPrimary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(insets)
        }
    }

    private var insets: EdgeInsets {
        AccordionPanelInsets.of(
            variant ?? item.variant ?? accordion.variant,
            indicatorPlacement ?? accordion.indicatorPlacement,
            hidesIndicator: hideIndicator ?? accordion.hideIndicator
        )
    }
}

/// The room around a panel's content, which lines up with the title when a chevron stands before it.
enum AccordionPanelInsets {
    static func of(_ variant: AccordionVariant, _ placement: AccordionIndicatorPlacement, hidesIndicator: Bool) -> EdgeInsets {
        let isIndented = placement == .start && !hidesIndicator
        if variant == .outlined { return EdgeInsets(top: 0, leading: isIndented ? 40 : 16, bottom: 14, trailing: 16) }
        let bottom: CGFloat = placement == .inline && variant == .borderless ? 0 : 12
        return EdgeInsets(top: 0, leading: isIndented ? 24 : 0, bottom: bottom, trailing: 0)
    }
}
