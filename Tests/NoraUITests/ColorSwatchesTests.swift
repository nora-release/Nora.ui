import Testing
@testable import NoraUI

struct ColorSwatchesTests {
    private let colors = [ColorSwatchesItem("#f4416c"), ColorSwatchesItem("red", fill: .hueRed), ColorSwatchesItem("")]

    @Test func aSwatchIsChosenByItsColourInAnyCase() {
        #expect(ColorSwatchesChoice.isActive(colors[0], value: "#F4416C"))
        #expect(!ColorSwatchesChoice.isActive(colors[0], value: nil))
        #expect(ColorSwatchesChoice.isActive(colors[1], value: "red"))
        #expect(ColorSwatchesChoice.isActive(colors[2], value: nil))
    }

    @Test func onlyAColourOfNoSwatchIsCustom() {
        #expect(ColorSwatchesChoice.custom("#7c5cff", among: colors) == "#7c5cff")
        for value in ["#F4416C", "red", "", nil] { #expect(ColorSwatchesChoice.custom(value, among: colors) == nil) }
    }

    @Test func aColourThatCannotBeSeenHasNoPaint() {
        #expect(ColorSwatchesItem("#00000000").paint == nil)
        #expect(ColorSwatchesItem("#00000001").paint != nil)
        #expect(colors.allSatisfy { $0.paint != nil })
    }
}
