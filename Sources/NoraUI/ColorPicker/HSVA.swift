import Foundation
import SwiftUI

/// The two or three numbers a colour picker writes a colour in.
public enum ColorPickerFormat: String, CaseIterable, Sendable {
    case hex, rgb, hsl
}

/// A colour as the picker moves through it: hue in degrees, the rest 0 to 1. The hue is kept where
/// a grey, which has none, would lose it.
struct HSVA: Hashable, Sendable {
    var h: Double
    var s: Double
    var v: Double
    var a: Double = 1

    /// Reads a hex colour; black for one that is not, and `fallbackHue` for a grey.
    init(hex: String, fallbackHue: Double = 0) {
        guard let digits = Self.normalized(hex)?.dropFirst(), let number = UInt32(Self.long(digits), radix: 16) else {
            self.init(h: fallbackHue, s: 0, v: 0)
            return
        }
        let channel = { (shift: UInt32) in Double((number >> shift) & 0xFF) / 255 }
        self.init(red: channel(24), green: channel(16), blue: channel(8), alpha: channel(0), fallbackHue: fallbackHue)
    }

    init(h: Double, s: Double, v: Double, a: Double = 1) {
        self.h = h
        self.s = s
        self.v = v
        self.a = a
    }

    init(red: Double, green: Double, blue: Double, alpha: Double, fallbackHue: Double) {
        let high = max(red, green, blue), span = high - min(red, green, blue)
        var hue = fallbackHue
        if span > 0 {
            let turn = switch high {
            case red: (green - blue) / span
            case green: (blue - red) / span + 2
            default: (red - green) / span + 4
            }
            hue = (turn * 60 + 360).truncatingRemainder(dividingBy: 360)
        }
        self.init(h: hue, s: high > 0 ? span / high : 0, v: high, a: alpha)
    }

    /// `text` as lowercase hex with its #, when it is 3, 6 or 8 hex digits.
    static func normalized(_ text: String) -> String? {
        var digits = text.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if digits.hasPrefix("#") { digits.removeFirst() }
        guard [3, 6, 8].contains(digits.count), digits.allSatisfy({ $0.isASCII && $0.isHexDigit }) else { return nil }
        return "#" + digits
    }

    private static func long(_ digits: Substring) -> String {
        switch digits.count {
        case 3: digits.map { "\($0)\($0)" }.joined() + "ff"
        case 6: digits + "ff"
        default: String(digits)
        }
    }

    /// Lowercase hex: 8 digits with `alpha`, else 6.
    func hex(alpha: Bool) -> String {
        let bytes = alpha ? rgb + [Int((a * 255).rounded())] : rgb
        return "#" + bytes.map { String(format: "%02x", $0) }.joined()
    }

    private var channels: [Double] {
        [5.0, 3, 1].map { n in
            let k = (n + h / 60).truncatingRemainder(dividingBy: 6)
            return v - v * s * max(0, min(k, 4 - k, 1))
        }
    }

    /// Red, green and blue, 0 to 255.
    var rgb: [Int] { channels.map { Int(($0 * 255).rounded()) } }

    /// Hue in degrees, saturation and lightness in percent.
    var hsl: [Int] {
        let light = v * (1 - s / 2)
        let edge = min(light, 1 - light)
        return [Int(h.rounded()), Int(((edge > 0 ? (v - light) / edge : 0) * 100).rounded()), Int((light * 100).rounded())]
    }

    /// This colour's transparency with red, green and blue of 0 to 255.
    func with(rgb: [Int]) -> HSVA {
        HSVA(red: Double(rgb[0]) / 255, green: Double(rgb[1]) / 255, blue: Double(rgb[2]) / 255, alpha: a, fallbackHue: h)
    }

    func with(hsl: [Int]) -> HSVA {
        let light = Double(hsl[2]) / 100
        let value = light + Double(hsl[1]) / 100 * min(light, 1 - light)
        return HSVA(h: Double(hsl[0]), s: value > 0 ? 2 * (1 - light / value) : 0, v: value, a: a)
    }

    var opaque: HSVA { HSVA(h: h, s: s, v: v) }

    var color: Color {
        let channels = channels
        return Color(.sRGB, red: channels[0], green: channels[1], blue: channels[2], opacity: a)
    }
}
