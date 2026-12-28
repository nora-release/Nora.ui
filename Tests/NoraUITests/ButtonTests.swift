import Testing
@testable import NoraUI

struct ButtonAppearanceTests {
    @Test func destructiveIsAlwaysRed() {
        #expect(ButtonAppearance(variant: .destructive, danger: false).danger)
    }

    @Test func dangerKeepsTheVariant() {
        let appearance = ButtonAppearance(variant: .ghost, danger: true)
        #expect(appearance.variant == .ghost)
        #expect(appearance.danger)
    }

    @Test func onlyPrimaryAndDestructiveAreSolid() {
        let solid = ButtonVariant.allCases.filter { ButtonAppearance(variant: $0, danger: false).isSolid }
        #expect(solid == [.primary, .destructive])
    }

    @Test func textAndLinkHaveNoInlinePadding() {
        let flush = ButtonVariant.allCases.filter { ButtonAppearance(variant: $0, danger: false).isFlush }
        #expect(flush == [.text, .link])
    }

    @Test func sizesMatchLobeHubUI() {
        #expect(ButtonSize.allCases.map(\.height) == [24, 32, 40])
        #expect(ButtonSize.allCases.map(\.paddingInline) == [8, 14, 16])
    }
}
