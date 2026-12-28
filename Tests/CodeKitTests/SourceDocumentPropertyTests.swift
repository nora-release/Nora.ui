import AppKit
@testable import CodeKit
import Testing

/// SplitMix64: the same files from the same seed, on every machine.
private struct Seeded: RandomNumberGenerator {
    var state: UInt64

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var value = state
        value = (value ^ (value >> 30)) &* 0xBF58_476D_1CE4_E5B9
        value = (value ^ (value >> 27)) &* 0x94D0_49BB_1331_11EB
        return value ^ (value >> 31)
    }
}

@MainActor
@Suite("Any source file")
struct SourceDocumentPropertyTests {
    private static let pieces = [
        "let a = 1", " ", "\t", "\n", "\n", "\r\n", "\r", "你好，", "字", "👩🏽‍💻", "😀", "🇯🇵", "✅", "⚠️", "e\u{301}", "①", "★", "→", "“q” — …", "กำ", "नमस्ते", "ഹ", "ж", "א", "├──", "\u{0C}", "\u{2028}", "\u{85}", "\u{FEFF}",
    ]

    private func source(_ random: inout Seeded) -> String {
        (0 ..< Int.random(in: 0 ... 30, using: &random)).map { _ in
            String(repeating: Self.pieces.randomElement(using: &random)!, count: Int.random(in: 0 ..< 8, using: &random) == 0 ? 40 : 1)
        }.joined()
    }

    @Test("has each line where the last one ended")
    func countsLines() {
        var random = Seeded(state: 71)
        for _ in 0 ..< 3000 {
            let source = source(&random), document = SourceDocument(source), text = source as NSString
            // "\r\n" ends one line, and so does either of the two alone.
            let lines = source.replacingOccurrences(of: "\r\n", with: "\n").replacingOccurrences(of: "\r", with: "\n").components(separatedBy: "\n")
            let ends = document.lineStarts.dropFirst() + [text.length]
            let read = zip(document.lineStarts, ends).map { text.substring(with: NSRange(location: $0, length: $1 - $0)).replacingOccurrences(of: "[\r\n]+$", with: "", options: .regularExpression) }
            #expect(read == lines, "\(source.debugDescription)")
            for _ in 0 ..< 5 {
                let offset = Int.random(in: 0 ... text.length + 2, using: &random)
                #expect(document.lineIndex(atUTF16Offset: offset) == document.lineStarts.count { $0 <= offset } - 1, "\(offset) in \(source.debugDescription)")
            }
        }
    }

    /// Fonts for other scripts and emoji draw their characters wider than a column of code.
    @Test("is no wider than its columns")
    func fitsItsColumns() {
        var random = Seeded(state: 72)
        let font = CodeFont.code(ofSize: 13)
        let column = ("0" as NSString).size(withAttributes: [.font: font]).width
        for _ in 0 ..< 1500 {
            let source = source(&random)
            let widest = source.components(separatedBy: CharacterSet(charactersIn: "\r\n")).map { line in
                (line.replacingOccurrences(of: "\t", with: "    ").filter { !$0.isNewline } as NSString).size(withAttributes: [.font: font]).width
            }.max() ?? 0
            let columns = SourceDocument(source).maximumColumns
            #expect(widest <= CGFloat(columns) * column + 1, "\(widest) in \(columns) columns of \(column): \(source.debugDescription)")
        }
    }
}
