import Testing
@testable import NoraUI

@Suite struct TagTests {
    @Test func presetsFollowLobeHubOrder() {
        #expect(TagColor.presets.map(\.name) == [
            "red", "volcano", "orange", "gold", "yellow", "lime", "green", "cyan", "blue", "geekblue", "purple", "magenta", "gray",
        ])
        #expect(TagColor.system.map(\.name) == ["success", "warning", "error", "info", "processing"])
    }

    @Test func darkTextOnLightColours() {
        #expect(TagReadable.wantsDarkText(linearRed: 1, green: 1, blue: 1))
        #expect(TagReadable.wantsDarkText(linearRed: 1, green: 0.8, blue: 0))
    }

    @Test func lightTextOnDarkColours() {
        #expect(!TagReadable.wantsDarkText(linearRed: 0, green: 0, blue: 0))
        #expect(!TagReadable.wantsDarkText(linearRed: 0.01, green: 0.1, blue: 0.6))
    }

    @Test func roundTagsPadMore() {
        #expect(TagSize.small.paddingInline(.normal) == 4)
        #expect(TagSize.middle.paddingInline(.round) == 10)
        #expect(TagSize.large.paddingInline(.round) == 14)
    }
}
