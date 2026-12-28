import Foundation

/// Where the lines of a text begin, and how many columns its widest may take. A line ends as editors
/// and compilers count them: at a line feed, a carriage return or the two together.
public struct SourceDocument: Sendable {
    public let lineStarts: [Int]
    public let maximumColumns: Int

    public init(_ source: String) {
        var starts = [0]
        var columns = 0
        var maximum = 0
        var isAfterReturn = false
        func endLine(before offset: Int) {
            starts.append(offset)
            maximum = max(maximum, columns)
            columns = 0
        }
        var length = 0
        for unit in source.utf16 {
            if isAfterReturn, unit != 10 { endLine(before: length) }
            isAfterReturn = unit == 13
            length += 1
            if unit == 10 { endLine(before: length) } else if unit != 13 { columns += Self.columns(of: unit) }
        }
        if isAfterReturn { endLine(before: length) }
        lineStarts = starts
        maximumColumns = max(maximum, columns)
    }

    /// The most columns a character takes. The code font draws Latin and what is near it in one, and
    /// another font what it lacks in up to two; an emoji is wider still.
    private static func columns(of unit: UInt16) -> Int {
        switch unit {
        case 9: 4
        case 0 ... 0x08FF, 0xDC00 ... 0xDFFF: 1
        case 0xD800 ... 0xDBFF, 0xFE0F: 2
        case _ where Unicode.Scalar(unit)?.properties.isEmojiPresentation == true: 3
        // Thai and Lao, punctuation, and the lines and blocks drawings are made of.
        case 0x0E00 ... 0x0EFF, 0x2000 ... 0x214F, 0x2500 ... 0x25FF: 1
        default: 2
        }
    }

    public func lineIndex(atUTF16Offset offset: Int) -> Int {
        var lower = 0
        var upper = lineStarts.count
        while lower < upper {
            let middle = (lower + upper) / 2
            if lineStarts[middle] <= offset { lower = middle + 1 }
            else { upper = middle }
        }
        return max(0, lower - 1)
    }

    /// The language of a file by its name.
    public static func language(fileName: String) -> String? {
        let name = (fileName as NSString).lastPathComponent.lowercased()
        if name == "dockerfile" || name.hasPrefix("dockerfile.") { return "dockerfile" }
        if name == "makefile" || name == "gnumakefile" { return "makefile" }
        if name == ".env" || name.hasPrefix(".env.") { return "dotenv" }
        let extensionName = (name as NSString).pathExtension
        let aliases = [
            "cc": "cpp", "cxx": "cpp", "hpp": "cpp", "h": "c", "cs": "csharp",
            "js": "javascript", "mjs": "javascript", "cjs": "javascript", "ts": "typescript",
            "py": "python", "rs": "rust", "rb": "ruby", "sh": "bash", "zsh": "bash",
            "m": "objective-c", "mm": "objective-cpp", "yml": "yaml", "plist": "xml",
            "conf": "ini", "cfg": "ini", "kt": "kotlin", "kts": "kotlin", "md": "markdown",
        ]
        guard !extensionName.isEmpty else { return nil }
        return aliases[extensionName] ?? extensionName
    }
}
