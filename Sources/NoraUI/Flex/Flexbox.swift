import SwiftUI

/// A view that lays out its views as CSS's flexbox does, as LobeHub UI's Flexbox: in a column by
/// default, or a row with `horizontal`, `gap` apart, placed across by `align` and spread along by
/// `justify`, wrapping onto more lines with `wrap`. Like a block it takes the whole width it is
/// offered unless given a `width`, and as tall as its views unless given a `height`;
/// `.infinity` takes all that is offered. A view in it takes a share of the room left with
/// `.flex(_:)`.
public struct Flexbox<Content: View>: View {
    private let layout: FlexLayout
    private let flex: CGFloat?
    private let padding: EdgeInsets
    private let visible: Bool
    private let content: Content

    public init(
        direction: FlexDirection = .vertical,
        horizontal: Bool = false,
        align: FlexAlign = .stretch,
        justify: FlexJustify = .start,
        gap: CGFloat = 0,
        wrap: FlexWrap = .noWrap,
        width: CGFloat? = nil,
        height: CGFloat? = nil,
        flex: CGFloat? = nil,
        padding: CGFloat = 0,
        paddingInline: CGFloat? = nil,
        paddingBlock: CGFloat? = nil,
        visible: Bool = true,
        @ViewBuilder content: () -> Content
    ) {
        let direction = horizontal ? .horizontal : direction
        let inline = paddingInline ?? padding
        let block = paddingBlock ?? padding
        layout = FlexLayout(
            direction: direction,
            align: align,
            justify: justify,
            wrap: wrap,
            gap: gap,
            width: width.map { $0.isInfinite ? $0 : max($0 - inline * 2, 0) },
            height: height.map { $0.isInfinite ? $0 : max($0 - block * 2, 0) }
        )
        self.flex = flex
        self.padding = EdgeInsets(top: block, leading: inline, bottom: block, trailing: inline)
        self.visible = visible
        self.content = content()
    }

    public var body: some View {
        if visible {
            layout { content }
                .padding(padding)
                .layoutValue(key: FlexGrow.self, value: flex ?? 0)
        }
    }
}

/// A `Flexbox` that puts its views in its middle both ways, as LobeHub UI's Center.
public struct Center<Content: View>: View {
    private let flexbox: Flexbox<Content>

    public init(
        horizontal: Bool = false,
        gap: CGFloat = 0,
        wrap: FlexWrap = .noWrap,
        width: CGFloat? = nil,
        height: CGFloat? = nil,
        flex: CGFloat? = nil,
        padding: CGFloat = 0,
        paddingInline: CGFloat? = nil,
        paddingBlock: CGFloat? = nil,
        visible: Bool = true,
        @ViewBuilder content: () -> Content
    ) {
        flexbox = Flexbox(
            horizontal: horizontal,
            align: .center,
            justify: .center,
            gap: gap,
            wrap: wrap,
            width: width,
            height: height,
            flex: flex,
            padding: padding,
            paddingInline: paddingInline,
            paddingBlock: paddingBlock,
            visible: visible,
            content: content
        )
    }

    public var body: some View { flexbox }
}
