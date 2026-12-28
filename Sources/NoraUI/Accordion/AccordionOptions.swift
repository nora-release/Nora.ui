import SwiftUI

// After LobeHub UI's Accordion (MIT, see LICENSE).

/// How an accordion looks.
public enum AccordionVariant: String, CaseIterable, Sendable {
    /// Flush with the text around it; the highlight under the pointer reaches out past it.
    case borderless
    /// Filled headers, with their panels outside the fill.
    case filled
    /// One rounded border, with a line between items.
    case outlined
}

/// Where the mark that shows whether an item is open sits.
public enum AccordionIndicatorPlacement: String, CaseIterable, Sendable {
    /// A chevron at the far end of the header.
    case end
    /// A small filled arrow right after the title.
    case inline
    /// A chevron before the title, which the panel then lines up with.
    case start
}

/// An item of an accordion: its title, what opens under it, and actions at the end of its header.
public struct AccordionItemType: Identifiable {
    let key: String
    let title: AnyView
    let disabled: Bool
    let alwaysShowAction: Bool
    let action: AnyView?
    let content: AnyView

    public var id: String { key }

    /// - Parameters:
    ///   - key: Tells the item from the others.
    ///   - disabled: Greys it out and keeps it as it is.
    ///   - alwaysShowAction: Shows the actions without the pointer on the header.
    ///   - content: What opens under the header.
    ///   - title: The header's title.
    ///   - action: Buttons at the end of the header, shown while it is pointed at.
    public init(
        key: String,
        disabled: Bool = false,
        alwaysShowAction: Bool = false,
        @ViewBuilder content: () -> some View,
        @ViewBuilder title: () -> some View,
        @ViewBuilder action: () -> some View = { EmptyView() }
    ) {
        self.key = key
        self.title = AnyView(title())
        self.disabled = disabled
        self.alwaysShowAction = alwaysShowAction
        let action = action()
        self.action = action is EmptyView ? nil : AnyView(action)
        self.content = AnyView(content())
    }

    public init(
        key: String,
        title: String,
        disabled: Bool = false,
        alwaysShowAction: Bool = false,
        @ViewBuilder content: () -> some View,
        @ViewBuilder action: () -> some View = { EmptyView() }
    ) {
        self.init(
            key: key, disabled: disabled, alwaysShowAction: alwaysShowAction,
            content: content, title: { SwiftUI.Text(verbatim: title) }, action: action
        )
    }

    public init(key: String, title: String, content: String, disabled: Bool = false) {
        self.init(key: key, title: title, disabled: disabled) { SwiftUI.Text(verbatim: content) }
    }
}

/// Which items are open.
enum AccordionValue {
    /// The items open once `key` is opened or closed, the last opened last.
    static func toggled(_ key: String, in open: [String], multiple: Bool) -> [String] {
        if open.contains(key) { return multiple ? open.filter { $0 != key } : [] }
        return multiple ? open + [key] : [key]
    }

    /// The header an arrow, Home or End goes to from `key`, round past either end.
    static func neighbour(of key: String, _ move: KeyEquivalent, in keys: [String]) -> String? {
        guard let index = keys.firstIndex(of: key) else { return nil }
        return switch move {
        case .downArrow: keys[(index + 1) % keys.count]
        case .upArrow: keys[(index + keys.count - 1) % keys.count]
        case .home: keys.first
        case .end: keys.last
        default: nil
        }
    }
}

/// What an accordion tells its parts.
struct AccordionContext {
    var variant = AccordionVariant.borderless
    var indicatorPlacement = AccordionIndicatorPlacement.start
    var hideIndicator = false
    var hoverInset: CGFloat = 8
    var keepMounted = false
    var open: [String] = []
    var toggle: (String) -> Void = { _ in }
    var focus: FocusState<String?>.Binding?
    var move: (String, KeyEquivalent) -> Bool = { _, _ in false }
}

/// What an item tells its header and panel.
struct AccordionItemContext {
    var key = ""
    var isOpen = false
    var disabled = false
    var variant: AccordionVariant?
}

extension EnvironmentValues {
    @Entry var accordion = AccordionContext()
    @Entry var accordionItem = AccordionItemContext()
}

/// The headers that can be used, from the first, for the arrow keys.
struct AccordionKeys: PreferenceKey {
    static let defaultValue: [String] = []
    static func reduce(value: inout [String], nextValue: () -> [String]) { value += nextValue() }
}
