import AppKit
import ThemeKit

/// A diagram's colours, taken from the theme's Base16 so diagrams match the code around them.
struct MarkdownDiagramPalette {
    let background: UInt32
    let foreground: UInt32
    let line: UInt32
    let accent: UInt32
    let muted: UInt32
    let surface: UInt32
    let border: UInt32
    let series: [UInt32]

    init(dark: Bool, theme: Theme = .current) {
        let base = theme.palette(isDark: dark).base16
        background = base.base00.rgb
        foreground = base.base05.rgb
        line = base.base04.rgb
        accent = base.base0B.rgb
        muted = base.base03.rgb
        surface = base.base01.rgb
        border = base.base02.rgb
        series = [base.base0B, base.base0A, base.base0D, base.base08, base.base0E, base.base0C].map(\.rgb)
    }

    static func color(_ value: UInt32) -> NSColor {
        NSColor(ThemeColor(value))
    }

    static func hex(_ value: UInt32) -> String {
        ThemeColor(value).hex
    }
}
