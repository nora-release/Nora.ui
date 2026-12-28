import AppKit

/// The colour a piece of code names, as GitHub and LobeHub show one: `#0969DA`, `rgb(9, 105, 218)`
/// or `hsl(212, 92%, 45%)`.
enum MarkdownColorModel {
    static func color(in code: String) -> NSColor? {
        let code = code.trimmingCharacters(in: .whitespaces)
        return hex(code) ?? rgb(code) ?? hsl(code)
    }

    private static func hex(_ code: String) -> NSColor? {
        guard code.hasPrefix("#"), let value = Int(code.dropFirst(), radix: 16), code.dropFirst().allSatisfy(\.isHexDigit) else { return nil }
        switch code.count {
        case 4: return srgb((value >> 8 & 15) * 17, (value >> 4 & 15) * 17, (value & 15) * 17)
        case 7: return srgb(value >> 16 & 255, value >> 8 & 255, value & 255)
        default: return nil
        }
    }

    private static func rgb(_ code: String) -> NSColor? {
        let numbers = numbers(#"^rgb\s*\(\s*(\d{1,3})\s*,\s*(\d{1,3})\s*,\s*(\d{1,3})\s*\)$"#, in: code)
        guard numbers.count == 3, numbers.allSatisfy({ $0 <= 255 }) else { return nil }
        return srgb(numbers[0], numbers[1], numbers[2])
    }

    private static func hsl(_ code: String) -> NSColor? {
        let numbers = numbers(#"^hsl\s*\(\s*(\d{1,3})\s*,\s*(\d{1,3})%\s*,\s*(\d{1,3})%\s*\)$"#, in: code)
        guard numbers.count == 3, numbers[0] <= 360, numbers[1] <= 100, numbers[2] <= 100 else { return nil }
        let (saturation, lightness) = (CGFloat(numbers[1]) / 100, CGFloat(numbers[2]) / 100)
        let brightness = lightness + saturation * min(lightness, 1 - lightness)
        return NSColor(colorSpace: .sRGB, hue: CGFloat(numbers[0] % 360) / 360,
                       saturation: brightness == 0 ? 0 : 2 * (1 - lightness / brightness), brightness: brightness, alpha: 1)
    }

    private static func srgb(_ red: Int, _ green: Int, _ blue: Int) -> NSColor {
        NSColor(srgbRed: CGFloat(red) / 255, green: CGFloat(green) / 255, blue: CGFloat(blue) / 255, alpha: 1)
    }

    private static func numbers(_ pattern: String, in code: String) -> [Int] {
        guard let expression = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive),
              let match = expression.firstMatch(in: code, range: NSRange(code.startIndex..., in: code)) else { return [] }
        return (1 ..< match.numberOfRanges).compactMap { Range(match.range(at: $0), in: code).flatMap { Int(code[$0]) } }
    }
}
