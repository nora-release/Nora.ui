import Testing
@testable import ThemeKit

struct ThemeTests {
    @Test func colorSpellsItsHexWithLeadingZeros() {
        #expect(ThemeColor(0x0072F5).hex == "#0072f5")
        #expect(ThemeColor.gray(0x0D).rgb == 0x0D0D0D)
    }

    /// Each appearance picks its own palette, and a chart always has a series to draw.
    @Test func vitessePicksThePaletteForTheAppearance() {
        let theme = Theme.vitesse
        #expect(theme.palette(isDark: true) == theme.dark)
        #expect(theme.palette(isDark: false) == theme.light)
        #expect(!theme.light.chart.isEmpty)
        #expect(!theme.dark.chart.isEmpty)
    }

    /// Every theme can be told apart and draws a full terminal and a chart in both appearances.
    @Test func everyThemeIsComplete() {
        #expect(Set(Theme.all.map(\.id)).count == Theme.all.count)
        for theme in Theme.all {
            for palette in [theme.light, theme.dark] {
                #expect(palette.terminal.ansi.count == 16, "\(theme.id)")
                #expect(!palette.chart.isEmpty, "\(theme.id)")
            }
            #expect(theme.code.light != theme.code.dark, "\(theme.id)")
        }
    }

    /// Picking a theme by id draws with it; an id no theme has falls back to the first.
    @Test func selectFallsBackToTheFirstTheme() {
        defer { Theme.select(Theme.all[0].id) }
        Theme.select("github")
        #expect(Theme.current == .github)
        Theme.select("no-such-theme")
        #expect(Theme.current == Theme.all[0])
    }
}
