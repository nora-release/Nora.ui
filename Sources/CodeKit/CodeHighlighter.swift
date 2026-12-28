import AppKit
import Shiki
import ThemeKit

/// Highlights code with Shiki in every theme's code themes at once, so drawn code takes a new
/// theme's or appearance's colours without being tokenized again.
@MainActor
public final class CodeHighlighter {
    private struct CacheKey: Hashable {
        let code: String
        let language: String

        static func == (lhs: Self, rhs: Self) -> Bool {
            lhs.language == rhs.language && lhs.code.utf16.elementsEqual(rhs.code.utf16)
        }

        func hash(into hasher: inout Hasher) {
            hasher.combine(language)
            for unit in code.utf16 {
                hasher.combine(unit)
            }
        }
    }

    private struct CachedHighlight {
        let text: NSAttributedString
        let length: Int
    }

    /// A token's colour under every theme and appearance, keyed by its Shiki variant name.
    private struct TokenColors: Hashable {
        let hexes: [String: String]
    }

    private let fontSize: CGFloat
    private var font: NSFont
    private var engine: ShikiHighlighter?
    private var attemptedInitialization = false
    private var cache: [CacheKey: CachedHighlight] = [:]
    private var cacheOrder: [CacheKey] = []
    private var cachedLength = 0
    /// The app font `font` is made from and the cached highlights were drawn in.
    private var typography = ThemeTypography.shared.choice

    /// Draws in the app's new font once it changes, and drops what was drawn in the last one.
    private func followTypography() {
        let current = ThemeTypography.shared.choice
        guard current != typography else { return }
        typography = current
        font = CodeFont.code(ofSize: fontSize)
        cache.removeAll()
        cacheOrder.removeAll()
        cachedLength = 0
    }
    private var colors: [TokenColors: NSColor] = [:]
    /// The languages whose grammar is loaded. Loading one takes most of a line's usual time, and a
    /// line out of time keeps its rest uncoloured, in the cache too, so its first code gets longer.
    private var loadedLanguages: Set<String> = []
    private let maximumCodeLength = 24000
    private let maximumLineCount = 500
    private let maximumCacheLength = 192_000
    private let maximumCacheEntries = 32
    /// Every theme's code themes, so code drawn earlier takes a new theme's colours as it redraws.
    private let themes = ThemeKit.Theme.all.flatMap { theme in
        [false, true].map { isDark in
            ShikiThemeVariant(colorName: CodeHighlighter.variant(theme, isDark: isDark), themeName: theme.code.name(isDark: isDark))
        }
    }

    /// The colour of code no theme colours: plain text, and what a token without a colour keeps.
    public static let plainText = NSColor.themed("CodeText") { $0.content.text }

    public init(fontSize: CGFloat = 13) {
        self.fontSize = fontSize
        font = CodeFont.code(ofSize: fontSize)
    }

    public func attributedString(code: String, language: String?) -> NSAttributedString {
        followTypography()
        let plain = NSAttributedString(string: code, attributes: [.font: font, .foregroundColor: Self.plainText])
        guard !code.isEmpty, let name = normalizedLanguage(language),
              code.utf16.count <= maximumCodeLength,
              code.utf16.lazy.filter({ $0 == 10 }).prefix(maximumLineCount).count < maximumLineCount,
              let engine = highlighter(),
              let canonical = engine.assets.canonicalLanguageID(for: name)
        else { return plain }

        let key = CacheKey(code: code, language: canonical)
        if let cached = cache[key] {
            cacheOrder.removeAll { $0 == key }
            cacheOrder.append(key)
            return cached.text
        }

        let lineTime = loadedLanguages.insert(canonical).inserted ? 1000 : 32
        guard let tokens = try? engine.codeToTokensWithThemes(
            code,
            language: canonical,
            themes: themes,
            options: .init(tokenizeMaxLineLength: 4096, tokenizeTimeLimit: lineTime),
        ) else { return plain }

        let styled = NSMutableAttributedString(attributedString: plain)
        let source = code as NSString
        for line in tokens {
            for token in line {
                let range = NSRange(location: token.offset, length: token.content.utf16.count)
                guard range.location >= 0, range.length <= source.length,
                      range.location <= source.length - range.length,
                      source.substring(with: range).utf16.elementsEqual(token.content.utf16)
                else { return plain }
                guard range.length > 0 else { continue }

                var attributes: [NSAttributedString.Key: Any] = [:]
                if let color = dynamicColor(token.variants.compactMapValues { $0.color }) {
                    attributes[.foregroundColor] = color
                }
                let current = token.variants[Self.variant(ThemeKit.Theme.current, isDark: false)]
                let style = current?.fontStyle ?? token.variants.values.first?.fontStyle ?? .none
                var tokenFont = font
                if style != .notSet {
                    if style.contains(.bold) {
                        tokenFont = NSFontManager.shared.convert(tokenFont, toHaveTrait: .boldFontMask)
                    }
                    if style.contains(.italic) {
                        tokenFont = NSFontManager.shared.convert(tokenFont, toHaveTrait: .italicFontMask)
                    }
                    if style.contains(.underline) {
                        attributes[.underlineStyle] = NSUnderlineStyle.single.rawValue
                    }
                    if style.contains(.strikethrough) {
                        attributes[.strikethroughStyle] = NSUnderlineStyle.single.rawValue
                    }
                }
                attributes[.font] = tokenFont
                styled.addAttributes(attributes, range: range)
            }
        }

        let result = NSAttributedString(attributedString: styled)
        cache[key] = CachedHighlight(text: result, length: source.length)
        cacheOrder.append(key)
        cachedLength += source.length
        trimCache()
        return result
    }

    private func normalizedLanguage(_ language: String?) -> String? {
        guard let language else { return nil }
        let name = language.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !name.isEmpty, !["text", "txt", "plain", "plaintext", "ansi"].contains(name) else { return nil }
        return name
    }

    private func highlighter() -> ShikiHighlighter? {
        if !attemptedInitialization {
            attemptedInitialization = true
            engine = try? ShikiHighlighter(defaultTheme: themes[0].themeName)
            if let engine {
                try? engine.loadThemes(Self.bundledThemes(missingFrom: engine.assets))
            }
        }
        return engine
    }

    private static func variant(_ theme: ThemeKit.Theme, isDark: Bool) -> String {
        "\(theme.id)-\(isDark ? "dark" : "light")"
    }

    /// The code themes Shiki does not bundle, which Nora carries itself.
    private static func bundledThemes(missingFrom assets: BundledShikiAssets) -> [ShikiTheme] {
        let names = Set(ThemeKit.Theme.all.flatMap { [$0.code.light, $0.code.dark] }).filter { assets.themeInfo(named: $0) == nil }
        return names.sorted().compactMap { name in
            guard let url = Bundle.module.url(forResource: name, withExtension: "json", subdirectory: "CodeThemes"),
                  let data = try? Data(contentsOf: url)
            else { return nil }
            return try? ShikiTheme.decodePreservingKeyOrder(from: data)
        }
    }

    private func dynamicColor(_ hexes: [String: String]) -> NSColor? {
        guard !hexes.isEmpty else { return nil }
        let key = TokenColors(hexes: hexes)
        if let cached = colors[key] {
            return cached
        }
        let resolved = hexes.compactMapValues(color(hex:))
        guard resolved.count == hexes.count else { return nil }
        let fallback = Self.plainText
        let dynamic = NSColor(name: nil) { appearance in
            resolved[Self.variant(ThemeKit.Theme.current, isDark: appearance.isDarkTheme)] ?? fallback
        }
        colors[key] = dynamic
        return dynamic
    }

    private func color(hex: String) -> NSColor? {
        let digits = hex.hasPrefix("#") ? String(hex.dropFirst()) : hex
        guard [6, 8].contains(digits.count), let value = UInt32(digits, radix: 16) else { return nil }
        let rgba = digits.count == 6 ? value << 8 | 0xFF : value
        return NSColor(
            srgbRed: CGFloat((rgba >> 24) & 0xFF) / 255,
            green: CGFloat((rgba >> 16) & 0xFF) / 255,
            blue: CGFloat((rgba >> 8) & 0xFF) / 255,
            alpha: CGFloat(rgba & 0xFF) / 255,
        )
    }

    private func trimCache() {
        while cache.count > maximumCacheEntries || cachedLength > maximumCacheLength {
            let key = cacheOrder.removeFirst()
            if let removed = cache.removeValue(forKey: key) {
                cachedLength -= removed.length
            }
        }
    }
}
