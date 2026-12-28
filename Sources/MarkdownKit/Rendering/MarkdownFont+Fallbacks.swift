import AppKit
import CoreText

extension MarkdownFont {
    static func applyMarkdownFallbacks(to text: NSMutableAttributedString) {
        guard text.length > 0 else { return }
        var replacements: [(NSRange, [NSAttributedString.Key: Any])] = []
        text.enumerateAttributes(in: NSRange(location: 0, length: text.length)) { attributes, range, _ in
            guard let originalFont = attributes[.font] as? NSFont,
                  attributes[.markdownInlineCode] == nil,
                  attributes[.markdownCodeBlock] == nil,
                  attributes[.markdownCodeBody] == nil,
                  attributes[.attachment] == nil else { return }
            let line = CTLineCreateWithAttributedString(text.attributedSubstring(from: range) as CFAttributedString)
            for run in CTLineGetGlyphRuns(line) as! [CTRun] {
                let runAttributes = CTRunGetAttributes(run) as NSDictionary
                guard let fontValue = runAttributes[kCTFontAttributeName],
                      let replacement = markdownFallback(for: fontValue as! CTFont, originalFont: originalFont) else { continue }
                let characters = CTRunGetStringRange(run)
                guard characters.location != kCFNotFound, characters.length > 0 else { continue }
                var replacementAttributes: [NSAttributedString.Key: Any] = [.font: replacement]
                if NSFontManager.shared.traits(of: originalFont).contains(.italicFontMask),
                   !NSFontManager.shared.traits(of: replacement).contains(.italicFontMask),
                   attributes[.obliqueness] == nil {
                    // PingFang SC has no italic face; keep Markdown emphasis with TextKit's synthetic slant.
                    replacementAttributes[.obliqueness] = CGFloat(0.2)
                }
                replacements.append((NSRange(location: range.location + characters.location, length: characters.length), replacementAttributes))
            }
        }
        for (range, attributes) in replacements { text.addAttributes(attributes, range: range) }
    }

    private static func markdownFallback(for fallback: CTFont, originalFont: NSFont) -> NSFont? {
        let prefix = ".PingFangUITextSC-"
        let name = CTFontCopyPostScriptName(fallback) as String
        guard name.hasPrefix(prefix) else { return nil }
        // CSS selects the public family from its font stack; TextKit's UI cascade
        // instead scales private PingFang glyph advances to the system font's metrics.
        let face = "PingFangSC-" + name.dropFirst(prefix.count)
        if let font = NSFont(name: face, size: originalFont.pointSize) { return font }
        guard let regular = NSFont(name: "PingFangSC-Regular", size: originalFont.pointSize) else { return nil }
        let bold = CTFontGetSymbolicTraits(fallback).contains(.traitBold)
        return bold ? NSFontManager.shared.convert(regular, toHaveTrait: .boldFontMask) : regular
    }
}
