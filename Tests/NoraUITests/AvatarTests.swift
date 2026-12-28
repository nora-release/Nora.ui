import Testing
@testable import NoraUI

struct AvatarTests {
    @Test func stringsThatAreImages() {
        #expect(AvatarMetrics.isImage("https://example.com/a.png"))
        #expect(AvatarMetrics.isImage("/tmp/a.png"))
        #expect(AvatarMetrics.isImage("data:image/png;base64,AAAA"))
        #expect(!AvatarMetrics.isImage("Nora"))
    }

    @Test func stringsThatAreEmoji() {
        #expect(AvatarMetrics.isEmoji("😀"))
        #expect(AvatarMetrics.isEmoji("✍️"))
        #expect(AvatarMetrics.isEmoji("🧑‍💻"))
        #expect(!AvatarMetrics.isEmoji("AI"))
        #expect(!AvatarMetrics.isEmoji("1"))
        #expect(!AvatarMetrics.isEmoji("😀😀"))
    }

    @Test func textIsCapitalsCutToTwo() {
        #expect(AvatarMetrics.text("Full Text", slice: true) == "FU")
        #expect(AvatarMetrics.text("Full Text", slice: false) == "FULL TEXT")
        #expect(AvatarMetrics.text(nil, slice: true) == "")
    }

    @Test func initialsTakeFirstAndLastWords() {
        #expect(AvatarMetrics.initials("Ada Lovelace") == "AL")
        #expect(AvatarMetrics.initials("Design System Kit") == "DK")
        #expect(AvatarMetrics.initials("Nora") == "N")
        #expect(AvatarMetrics.initials("  ") == "?")
    }

    @Test func aNameAlwaysPicksTheSamePalette() {
        #expect(AvatarMetrics.initialsPalette("Ada Lovelace") == AvatarMetrics.initialsPalette("Ada Lovelace"))
        #expect(AvatarMetrics.initialsPalette("") == .red)
    }

    @Test func aNameMakesTheNumbersBoringAvatarsMakes() {
        // Read off boring-avatars 2.0.4.
        #expect(AvatarSeed("Nora").number == 2434000)
        #expect(AvatarSeed("Ada_Lovelace").number == 1215599050)
        #expect(AvatarSeed("Design_System").number == 117770288)
        #expect(AvatarSeed("https://example.com/a/very/long/address.png").number == 1838196634)
        #expect(AvatarSeed("李雷").number == 858473)
    }

    @Test func aPictureIsMadeFromTheTitleFirst() {
        #expect(AvatarSeed.name(title: "Ada Lovelace", alt: "a", avatar: "b") == "Ada_Lovelace")
        #expect(AvatarSeed.name(title: "", alt: nil, avatar: " it's (me) ") == "it_s_me_")
        #expect(AvatarSeed.name(title: nil, alt: nil, avatar: nil) == nil)
        #expect(AvatarSeed.name(title: nil, alt: nil, avatar: "  ") == nil)
    }

    @Test func aNumberTurnsNegativeWhenItsDigitIsEven() {
        let seed = AvatarSeed("a") // 97
        #expect(seed.number == 97)
        #expect(seed.unit(10, 1) == 7)
        #expect(seed.unit(10, 2) == -7)
        #expect(seed.unit(times: 2, 360, 1) == 194)
        #expect(seed.isEven(2) && !seed.isEven(1))
    }

    @Test func radiusFollowsSizeAndShape() {
        #expect(AvatarMetrics.radius(size: 48, shape: .circle) == 24)
        #expect(AvatarMetrics.radius(size: 48, shape: .square) == 8)
        #expect(AvatarMetrics.radius(size: 20, shape: .square) == 6.6000000000000005)
        #expect(AvatarMetrics.radius(size: 24, shape: .square) == 4)
    }

    @Test func emojiShrinksOnABackground() {
        #expect(AvatarMetrics.emojiSize(size: 40, hasBackground: false, scaleWithBackground: true) == 40)
        #expect(AvatarMetrics.emojiSize(size: 40, hasBackground: true, scaleWithBackground: true) == 34)
        #expect(AvatarMetrics.emojiSize(size: 40, hasBackground: false, scaleWithBackground: false) == 34)
    }

    @Test func groupShowsMaxAndOverlapsByAQuarter() {
        let layout = AvatarGroupLayout(count: 5, max: 3, size: 44, gap: nil)
        #expect(layout.shown == 3)
        #expect(layout.hidden == 2)
        #expect(layout.gapValue == -11)
        #expect(AvatarGroupLayout(count: 5, max: nil, size: 30, gap: nil).gapValue == -8)
        #expect(AvatarGroupLayout(count: 2, max: 3, size: 30, gap: 4).hidden == 0)
    }

    @Test func groupStacking() {
        let layout = AvatarGroupLayout(count: 4, max: nil, size: 32, gap: nil)
        #expect(layout.zIndex(index: 1, badge: false, reverse: false) == 1)
        #expect(layout.zIndex(index: 1, badge: false, reverse: true) == 3)
        #expect(layout.zIndex(index: 1, badge: true, reverse: false) == 5)
    }
}
