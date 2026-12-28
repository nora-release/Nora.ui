import AppKit
import Testing
@testable import NoraUI

struct IconTextTests {
    @Test func textMovesUpToItsLettersMiddleInWholePixels() {
        let body = NSFont.systemFont(ofSize: 13)
        #expect(IconTextMetrics.offset(font: body, scale: 1) == -1)
        #expect(IconTextMetrics.offset(font: body, scale: 2) == -1)

        let small = NSFont.systemFont(ofSize: 10)
        #expect(IconTextMetrics.offset(font: small, scale: 1) == -1)
        #expect(IconTextMetrics.offset(font: small, scale: 2) == -0.5)
    }

    @Test func aFontSetHighOrLowInItsLineEndsUpAtTheSamePlace() throws {
        for name in ["Menlo", "Helvetica", "Times New Roman"] {
            let font = try #require(NSFont(name: name, size: 13))
            let offset = IconTextMetrics.offset(font: font, scale: 2)
            let middle = (font.capHeight + font.xHeight) / 4 - (font.ascender + font.descender) / 2
            #expect(abs(offset - middle) <= 0.25)
        }
    }
}
