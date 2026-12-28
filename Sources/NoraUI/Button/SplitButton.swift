import Hugeicons
import SwiftUI

/// A main action and a menu of others beside it, sharing one variant, size and state, as
/// LobeHub UI's SplitButton composes them. With `block` the main action fills the width.
public struct SplitButton: View {
    private let title: String
    private let mainIcon: Hugeicon?
    private let menu: [DropdownMenuItem]
    private let menuIcon: Hugeicon
    private let variant: ButtonVariant
    private let size: ButtonSize
    private let danger: Bool
    private let disabled: Bool
    private let loading: Bool
    private let block: Bool
    private let action: () -> Void

    @State private var mainState = ButtonInteraction.rest
    @State private var menuState = ButtonInteraction.rest

    public init(
        _ title: String,
        icon: Hugeicon? = nil,
        menu: [DropdownMenuItem],
        menuIcon: Hugeicon = .chevronDown,
        variant: ButtonVariant = .outline,
        size: ButtonSize = .middle,
        danger: Bool = false,
        disabled: Bool = false,
        loading: Bool = false,
        block: Bool = false,
        action: @escaping () -> Void = {}
    ) {
        self.title = title
        mainIcon = icon
        self.menu = menu
        self.menuIcon = menuIcon
        self.variant = variant
        self.size = size
        self.danger = danger
        self.disabled = disabled
        self.loading = loading
        self.block = block
        self.action = action
    }

    public var body: some View {
        HStack(spacing: isSolid ? 0 : -1) {
            Button(
                title, variant: variant, size: size, icon: mainIcon, danger: danger,
                disabled: disabled, loading: loading, block: block, action: action
            )
            .splitHalf(ButtonSplit(flatEdges: .trailing, sharedInteraction: shared, report: { mainState = $0 }))
            DropdownMenu(items: menu) {
                Button(
                    icon: menuIcon, variant: variant, size: size, danger: danger,
                    disabled: disabled, loading: loading
                )
                .splitHalf(ButtonSplit(flatEdges: .leading, sharedInteraction: shared, report: { menuState = $0 }))
            }
            .overlay(alignment: .leading) { seam }
        }
        .fixedSize(horizontal: !block, vertical: true)
    }

    private var isSolid: Bool {
        ButtonAppearance(variant: variant, danger: danger).isSolid
    }

    /// Inside a solid split button both halves take the state either is in.
    private var shared: ButtonInteraction? {
        isSolid ? max(mainState, menuState) : nil
    }

    @ViewBuilder private var seam: some View {
        if isSolid {
            Rectangle()
                .fill(ButtonPalette(appearance: ButtonAppearance(variant: variant, danger: danger), interaction: .rest).ink)
                .opacity(0.2)
                .frame(width: 1)
                .allowsHitTesting(false)
        }
    }
}
