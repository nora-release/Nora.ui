import SwiftUI
import Testing
@testable import NoraUI

@MainActor
struct MathFormulaTests {
    private func size(_ view: some View, width: CGFloat = 400) -> CGSize {
        NSHostingController(rootView: view).sizeThatFits(in: CGSize(width: width, height: 2000))
    }

    @Test func aBlockIsAsWideAsItsRoomAndALineApartFromWhatIsAroundIt() {
        let apart = size(MathFormula("x^2", block: true))
        let flush = size(MathFormula("x^2", block: true, displayMargin: false))
        #expect(apart.width == 400)
        #expect(flush.width == 400)
        #expect(apart.height == flush.height + 28)
    }

    @Test func aBlockWiderThanItsRoomKeepsItsSizeAndScrolls() throws {
        let long = Array(repeating: "x", count: 100).joined(separator: "+")
        let formula = try #require(MathFormula(long).formula(isInline: false))
        #expect(formula.size.width > 400)
        let shown = size(MathFormula(long, block: true, displayMargin: false))
        #expect(shown.width == 400)
        #expect(abs(shown.height - formula.size.height) < 1)
    }

    @Test func aFormulaThatCannotBeSetHasNoImage() {
        #expect(MathFormula(#"\frac{1"#).formula(isInline: true) == nil)
        #expect(MathFormula(#"\frac{1}{2}"#).formula(isInline: true) != nil)
        #expect(size(MathFormula(#"\frac{1"#)).width > 20)
    }

    @Test func itsLettersGrowWithTheTextAroundIt() throws {
        let small = try #require(MathFormula("x").formula(isInline: true))
        let large = try #require(MathFormula("x", fontSize: 28).formula(isInline: true))
        #expect(large.size.height > small.size.height * 1.5)
    }
}
