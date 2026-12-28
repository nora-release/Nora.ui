import Testing
@testable import NoraUI

struct HSVATests {
    @Test func readsAndWritesEveryHex() {
        for number in stride(from: 0, through: 0xFFFFFF, by: 4099) {
            let hex = "#" + String(repeating: "0", count: 6 - String(number, radix: 16).count) + String(number, radix: 16)
            #expect(HSVA(hex: hex).hex(alpha: false) == hex)
        }
        #expect(HSVA(hex: "#0072F5CC").hex(alpha: true) == "#0072f5cc")
        #expect(HSVA(hex: "0af").hex(alpha: true) == "#00aaffff")
        #expect(HSVA(hex: "#0072f5cc").hex(alpha: false) == "#0072f5")
    }

    @Test func takesOnlyHexFromAField() {
        #expect(HSVA.normalized(" #FFF ") == "#fff")
        #expect(HSVA.normalized("379D4A") == "#379d4a")
        for text in ["", "12345", "ggg", "red", "+12", "１２３"] { #expect(HSVA.normalized(text) == nil) }
    }

    @Test func writesChannels() {
        let blue = HSVA(hex: "#0072f5cc")
        #expect(blue.rgb == [0, 114, 245])
        #expect(blue.hsl == [212, 100, 48])
        #expect(blue.with(rgb: [255, 0, 0]).hex(alpha: true) == "#ff0000cc")
        #expect(blue.with(hsl: [120, 100, 50]).hex(alpha: true) == "#00ff00cc")
        #expect(HSVA(hex: "#ffffff").hsl == [0, 0, 100])
        #expect(blue.with(hsl: [212, 100, 0]).hex(alpha: false) == "#000000")
        #expect(HSVA(h: 360, s: 1, v: 1).rgb == [255, 0, 0])
    }

    @Test func aGreyKeepsTheHue() {
        let blue = HSVA(hex: "#0072f5")
        #expect(blue.with(rgb: [80, 80, 80]).h == blue.h)
        #expect(blue.with(hsl: [90, 0, 50]).h == 90)
        #expect(HSVA(hex: "#808080", fallbackHue: 200).h == 200)
    }
}

@MainActor
struct ColorPickerModelTests {
    private func model(_ hex: String, presets: [String] = [], alpha: Bool = false) -> (ColorPickerModel, () -> [String]) {
        let model = ColorPickerModel(hex: hex, recents: ColorPickerRecents())
        model.presets = presets
        model.alpha = alpha
        var told: [String] = []
        model.changed = { told.append("change " + $0) }
        model.completed = { told.append("complete " + $0) }
        return (model, { told })
    }

    @Test func dragsTellEachColourAndEndOnce() {
        let (model, told) = model("#ff0000")
        model.update(HSVA(h: 120, s: 1, v: 1))
        model.update(HSVA(h: 120, s: 1, v: 1))
        model.update(HSVA(h: 240, s: 1, v: 1))
        model.commit()
        #expect(told() == ["change #00ff00", "change #0000ff", "complete #0000ff"])
    }

    @Test func alphaMakesEightDigits() {
        let (model, told) = model("#0072f5", alpha: true)
        model.apply(HSVA(hex: "#ff0000"))
        #expect(told() == ["change #ff0000ff", "complete #ff0000ff"])
        #expect(model.isCurrent("#FF0000"))
    }

    @Test func aColourGivenBackInCapitalsKeepsTheHueOfAGrey() {
        let (model, _) = model("#0072f5")
        let hue = model.hsva.h
        model.update(HSVA(h: hue, s: 0, v: 0.5))
        model.take("#808080")
        #expect(model.hsva.h == hue)
        model.take("#ABCDEF")
        #expect(model.hsva.hex(alpha: false) == "#abcdef")
    }

    @Test func goesBackToTheColourItOpenedWith() {
        let (model, told) = model("#379d4a")
        model.open()
        model.apply(HSVA(hex: "#ff0000"))
        model.restore()
        #expect(model.hex == "#379d4a" && told().last == "complete #379d4a")

        let (empty, emptyTold) = self.model("")
        empty.open()
        empty.restore()
        #expect(emptyTold().isEmpty)
        empty.apply(HSVA(hex: "#ff0000"))
        empty.restore()
        #expect(empty.hex.isEmpty && emptyTold().last == "complete ")
    }

    @Test func swatchesHaveTabsOnlyWhenThereAreBoth() {
        let (model, _) = model("#ff0000")
        #expect(model.shownTab == nil)
        model.commit()
        #expect(model.shownTab == .recent && model.swatches == ["#ff0000"])
        model.presets = ["#00ff00"]
        #expect(model.tabs == [.presets, .recent] && model.swatches == ["#00ff00"])
        model.tab = .recent
        #expect(model.swatches == ["#ff0000"])
        model.showsRecent = false
        #expect(model.shownTab == .presets)
    }

    @Test func keepsTheLastNineColoursOnce() {
        let recents = ColorPickerRecents()
        for index in 0 ..< 12 { recents.add("#0000\(index + 10)") }
        recents.add("#000015")
        #expect(recents.colors.count == 9)
        #expect(recents.colors.first == "#000015" && recents.colors.filter { $0 == "#000015" }.count == 1)
    }
}
