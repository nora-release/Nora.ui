import SwiftUI
import ThemeKit

/// How a block's container looks.
public enum BlockVariant: String, CaseIterable, Sendable {
    case filled
    case outlined
    case borderless
}

/// A container after LobeHub UI's Block: a stack of its content on a filled, outlined or
/// borderless surface, with a shadow, glass, and a look under the pointer when it is clickable.
public struct Block<Content: View>: View {
    private let variant: BlockVariant
    private let clickable: Bool
    private let glass: Bool
    private let shadow: Bool
    private let horizontal: Bool
    private let align: Alignment
    private let gap: CGFloat
    private let padding: CGFloat
    private let onClick: (() -> Void)?
    private let content: Content

    @State private var isHovered = false

    public init(
        variant: BlockVariant = .filled,
        clickable: Bool = false,
        glass: Bool = false,
        shadow: Bool = false,
        horizontal: Bool = false,
        align: Alignment = .topLeading,
        gap: CGFloat = 0,
        padding: CGFloat = 0,
        onClick: (() -> Void)? = nil,
        @ViewBuilder content: () -> Content
    ) {
        self.variant = variant
        self.clickable = clickable
        self.glass = glass
        self.shadow = shadow
        self.horizontal = horizontal
        self.align = align
        self.gap = gap
        self.padding = padding
        self.onClick = onClick
        self.content = content()
    }

    public var body: some View {
        stack
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: align)
            .background {
                BlockSurface(
                    variant: variant,
                    lit: clickable && isHovered,
                    hoverWash: clickable,
                    glass: glass,
                    shadow: shadow
                )
            }
            .contentShape(RoundedRectangle(cornerRadius: BlockSurface.radius, style: .continuous))
            .onHover { isHovered = $0 }
            .onTapGesture { onClick?() }
            .accessibilityAddTraits(clickable ? .isButton : [])
    }

    private var stack: some View {
        let layout = horizontal
            ? AnyLayout(HStackLayout(alignment: align.vertical, spacing: gap))
            : AnyLayout(VStackLayout(alignment: align.horizontal, spacing: gap))
        return layout { content }
    }
}

/// The surface Block and ActionIconGroup sit on: the faintest fill, a bordered container
/// surface, or nothing, each a step stronger while `lit`.
struct BlockSurface: View {
    static let radius: CGFloat = 8

    let variant: BlockVariant
    /// The pointer is over a surface that answers it.
    let lit: Bool
    /// A borderless surface shows the faintest fill while lit.
    let hoverWash: Bool
    let glass: Bool
    let shadow: Bool

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: Self.radius, style: .continuous)
        ZStack {
            if glass { shape.fill(.ultraThinMaterial) }
            switch variant {
            case .filled:
                shape.fill(lit ? Color.themed { $0.content.controlHover } : Color.themed { $0.content.controlBackground })
            case .outlined:
                shape.fill(Color.themed { $0.content.surface })
                shape.strokeBorder(
                    lit ? Color.themed { $0.content.controlActive } : Color.themed { $0.content.controlHover },
                    lineWidth: 1
                )
            case .borderless:
                shape.fill(Color.themed { $0.content.controlBackground }.opacity(lit && hoverWash ? 1 : 0))
            }
        }
        .shadow(color: shadow ? Color.themed { $0.content.border } : .clear, radius: 1.5, y: 1)
        .animation(.easeOut(duration: 0.16), value: lit)
    }
}
