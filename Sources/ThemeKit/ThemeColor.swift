import CoreGraphics

/// One colour of a theme: an sRGB `0xRRGGBB` with an opacity.
public struct ThemeColor: Sendable, Equatable {
    public var rgb: UInt32
    public var alpha: CGFloat

    public init(_ rgb: UInt32, alpha: CGFloat = 1) {
        self.rgb = rgb
        self.alpha = alpha
    }

    /// A gray whose three channels are all `level`.
    public static func gray(_ level: UInt8, alpha: CGFloat = 1) -> ThemeColor {
        let value = UInt32(level)
        return ThemeColor(value << 16 | value << 8 | value, alpha: alpha)
    }

    /// Black or white at `alpha`: a wash of ink laid over whatever is beneath it.
    public static func ink(white: Bool, alpha: CGFloat) -> ThemeColor {
        ThemeColor(white ? 0xFFFFFF : 0x000000, alpha: alpha)
    }

    public var red: CGFloat {
        CGFloat((rgb >> 16) & 0xFF) / 255
    }

    public var green: CGFloat {
        CGFloat((rgb >> 8) & 0xFF) / 255
    }

    public var blue: CGFloat {
        CGFloat(rgb & 0xFF) / 255
    }

    public func opacity(_ alpha: CGFloat) -> ThemeColor {
        ThemeColor(rgb, alpha: alpha)
    }

    /// `#rrggbb`, without the opacity.
    public var hex: String {
        let digits = String(rgb & 0xFFFFFF, radix: 16)
        return "#" + String(repeating: "0", count: max(0, 6 - digits.count)) + digits
    }
}
