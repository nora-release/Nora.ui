import SwiftUI

/// A list of sections that open and close under their headers.
public struct Accordion: View {
    private let items: [AccordionItemType]
    private let value: Binding<[String]>?
    private let defaultValue: [String]
    private let variant: AccordionVariant
    private let indicatorPlacement: AccordionIndicatorPlacement
    private let hideIndicator: Bool
    private let multiple: Bool
    private let gap: CGFloat
    private let hoverInset: CGFloat
    private let keepMounted: Bool
    private let onValueChange: (([String]) -> Void)?

    /// - Parameters:
    ///   - value: The keys of the items that are open, kept by you; else it starts at `defaultValue`.
    ///   - indicatorPlacement: Where the mark that shows whether an item is open sits.
    ///   - hideIndicator: Leaves the mark out.
    ///   - multiple: Lets several items be open; else opening one closes the other.
    ///   - gap: The room between items.
    ///   - hoverInset: How far a borderless header's highlight reaches out past the title.
    ///   - keepMounted: Keeps what a closed panel holds.
    ///   - onValueChange: Called with the keys of the open items as one opens or closes.
    public init(
        items: [AccordionItemType],
        value: Binding<[String]>? = nil,
        defaultValue: [String] = [],
        variant: AccordionVariant = .borderless,
        indicatorPlacement: AccordionIndicatorPlacement = .start,
        hideIndicator: Bool = false,
        multiple: Bool = true,
        gap: CGFloat = 0,
        hoverInset: CGFloat = 8,
        keepMounted: Bool = false,
        onValueChange: (([String]) -> Void)? = nil
    ) {
        self.items = items
        self.value = value
        self.defaultValue = defaultValue
        self.variant = variant
        self.indicatorPlacement = indicatorPlacement
        self.hideIndicator = hideIndicator
        self.multiple = multiple
        self.gap = gap
        self.hoverInset = hoverInset
        self.keepMounted = keepMounted
        self.onValueChange = onValueChange
    }

    public var body: some View {
        AccordionRoot(
            value: value, defaultValue: defaultValue, variant: variant, indicatorPlacement: indicatorPlacement,
            hideIndicator: hideIndicator, multiple: multiple, gap: gap, hoverInset: hoverInset,
            keepMounted: keepMounted, onValueChange: onValueChange
        ) {
            ForEach(items) { item in
                AccordionItem(value: item.key, disabled: item.disabled) {
                    if let action = item.action {
                        AccordionHeader(alwaysShowAction: item.alwaysShowAction) {
                            AccordionTrigger { item.title }
                        } action: {
                            action
                        }
                    } else {
                        AccordionHeader { AccordionTrigger { item.title } }
                    }
                    AccordionPanel { item.content }
                }
            }
        }
    }
}
