import Foundation

public struct SkillTag: Equatable, Sendable {
    public let label: String
    public let name: String
    public let sourceRepo: String?

    public init?(label: String, name: String, sourceRepo: String? = nil) {
        let label = label.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !label.isEmpty else { return nil }
        self.label = label
        self.name = name
        self.sourceRepo = sourceRepo.flatMap { $0.isEmpty ? nil : $0 }
    }

    public init?(htmlLabel: String, htmlName: String, htmlSourceRepo: String? = nil) {
        self.init(label: Self.decodeEntities(htmlLabel), name: Self.decodeEntities(htmlName),
                  sourceRepo: htmlSourceRepo.map(Self.decodeEntities))
    }

    public init?(url: URL) {
        guard url.scheme == "timeline-skill", url.host == "tag",
              let components = URLComponents(url: url, resolvingAgainstBaseURL: false) else { return nil }
        let items = components.queryItems ?? []
        guard let label = items.first(where: { $0.name == "label" })?.value else { return nil }
        self.init(label: label, name: items.first(where: { $0.name == "name" })?.value ?? label,
                  sourceRepo: items.first(where: { $0.name == "source" })?.value)
    }

    public var markdown: String {
        var components = URLComponents()
        components.scheme = "timeline-skill"
        components.host = "tag"
        components.queryItems = [.init(name: "label", value: label), .init(name: "name", value: name)]
        if let sourceRepo { components.queryItems?.append(.init(name: "source", value: sourceRepo)) }
        var escaped = label.replacingOccurrences(of: "\\", with: "\\\\")
        for character in ["[", "]", "*", "_", "`", "<", ">"] {
            escaped = escaped.replacingOccurrences(of: character, with: "\\" + character)
        }
        guard let url = components.url else { return escaped }
        let destination = url.absoluteString.replacingOccurrences(of: "(", with: "%28").replacingOccurrences(of: ")", with: "%29")
        return "[\(escaped)](\(destination))"
    }

    private static let internalLink = try! NSRegularExpression(pattern: #"\[((?:\\.|[^\]\\])*)\]\((timeline-skill://[^\s)]+)\)"#)

    public static func readableSource(_ source: String) -> String {
        guard source.contains("timeline-skill://") else { return source }
        var result = ""
        var index = source.startIndex
        var fence: (marker: Character, count: Int)?
        while index < source.endIndex {
            let lineStart = index == source.startIndex || source[source.index(before: index)] == "\n"
            if lineStart {
                let end = source[index...].firstIndex(of: "\n") ?? source.endIndex
                let next = end < source.endIndex ? source.index(after: end) : end
                let line = source[index..<end]
                let indent = line.prefix { $0 == " " }.count
                let content = line.dropFirst(indent)
                let marker = content.first
                let count = marker.map { marker in content.prefix { $0 == marker }.count } ?? 0
                let closes = fence.map { fence in
                    indent <= 3 && marker == fence.marker && count >= fence.count && content.dropFirst(count).trimmingCharacters(in: .whitespaces).isEmpty
                } ?? false
                if fence != nil || indent >= 4 || line.hasPrefix("\t") {
                    result += source[index..<next]
                    index = next
                    if closes { fence = nil }
                    continue
                }
                if indent <= 3, let marker, ["`", "~"].contains(marker), count >= 3 {
                    fence = (marker, count)
                    result += source[index..<next]
                    index = next
                    continue
                }
            }
            if source[index] == "\\" {
                let next = source.index(after: index)
                let end = next < source.endIndex ? source.index(after: next) : next
                result += source[index..<end]
                index = end
                continue
            }
            if source[index] == "`" {
                let count = source[index...].prefix { $0 == "`" }.count
                let delimiter = String(repeating: "`", count: count)
                let bodyStart = source.index(index, offsetBy: count)
                var candidate = bodyStart
                var closing: Range<String.Index>?
                while let match = source.range(of: delimiter, range: candidate..<source.endIndex) {
                    let run = source[match.lowerBound...].prefix { $0 == "`" }.count
                    if run == count { closing = match; break }
                    candidate = source.index(match.lowerBound, offsetBy: run)
                }
                if let closing {
                    result += source[index..<closing.upperBound]
                    index = closing.upperBound
                    continue
                }
            }
            if source[index] == "[", index == source.startIndex || source[source.index(before: index)] != "!",
               let match = internalLink.firstMatch(in: source, options: .anchored, range: NSRange(index..<source.endIndex, in: source)),
               let urlRange = Range(match.range(at: 2), in: source),
               let url = URL(string: String(source[urlRange])), let tag = SkillTag(url: url),
               let matchedRange = Range(match.range, in: source) {
                result += tag.label
                index = matchedRange.upperBound
                continue
            }
            result.append(source[index])
            index = source.index(after: index)
        }
        return result
    }

    public var tooltip: String {
        [label, name == label ? nil : name, sourceRepo].compactMap { $0 }.joined(separator: "\n")
    }

    private static func decodeEntities(_ value: String) -> String {
        var result = value
        for (entity, replacement) in [("&quot;", "\""), ("&apos;", "'"), ("&lt;", "<"), ("&gt;", ">"), ("&amp;", "&")] {
            result = result.replacingOccurrences(of: entity, with: replacement)
        }
        return result
    }
}
