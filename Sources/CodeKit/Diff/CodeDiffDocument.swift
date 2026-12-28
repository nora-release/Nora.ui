import Foundation

/// The files a unified diff changes, or what changed between two versions of one.
public struct CodeDiffDocument: Equatable, Sendable {
    enum LineKind: Sendable { case context, addition, deletion, annotation }

    struct Line: Equatable, Sendable {
        let kind: LineKind
        let content: String
        let oldNumber: Int?
        let newNumber: Int?
    }

    struct Hunk: Equatable, Sendable {
        let header: String
        var lines: [Line] = []
        /// How many lines that did not change lie between the hunk before, or the top, and this one.
        var unmodifiedBefore = 0
        /// Those lines, when the whole file is known.
        var linesBefore: [Line] = []
    }

    public struct File: Equatable, Sendable {
        var oldPath = ""
        var newPath = ""
        var hunks: [Hunk] = []
        var metadata: [String] = []
        /// The lines under the last hunk, when the whole file is known.
        var linesAfter: [Line] = []

        public var title: String {
            if oldPath.isEmpty || oldPath == "/dev/null" { return newPath }
            if newPath.isEmpty || newPath == "/dev/null" || newPath == oldPath { return oldPath }
            return oldPath + " → " + newPath
        }

        public var additions: Int { hunks.reduce(0) { $0 + $1.lines.filter { $0.kind == .addition }.count } }
        public var deletions: Int { hunks.reduce(0) { $0 + $1.lines.filter { $0.kind == .deletion }.count } }
    }

    public let files: [File]
    var maximumColumns = 0

    public var additions: Int { files.reduce(0) { $0 + $1.additions } }
    public var deletions: Int { files.reduce(0) { $0 + $1.deletions } }

    /// Reads a unified diff, Git's or a plain one. One it cannot read has no files.
    public static func parse(_ patch: String) -> Self {
        let expression = try! NSRegularExpression(pattern: #"^@@ -(\d+)(?:,(\d+))? \+(\d+)(?:,(\d+))? @@"#)
        var files: [File] = []
        var file: File?
        var oldNumber = 0
        var newNumber = 0
        var remainingOld = 0
        var remainingNew = 0
        var inHunk = false
        var nextNew = 1
        for raw in patch.split(omittingEmptySubsequences: false, whereSeparator: { $0 == "\n" || $0 == "\r\n" }) {
            if Task.isCancelled { return Self(files: []) }
            let line = raw.hasSuffix("\r") ? String(raw.dropLast()) : String(raw)
            if line.hasPrefix("diff --git ") {
                if let file { files.append(file) }
                let paths = gitPaths(String(line.dropFirst(11)))
                file = File(oldPath: paths.first.map(normalizedPath) ?? "", newPath: paths.last.map(normalizedPath) ?? "")
                inHunk = false
                nextNew = 1
                continue
            }
            if let match = expression.firstMatch(in: line, range: NSRange(line.startIndex..., in: line)) {
                let source = line as NSString
                let oldCount = match.range(at: 2).location == NSNotFound ? 1 : Int(source.substring(with: match.range(at: 2)))
                let newCount = match.range(at: 4).location == NSNotFound ? 1 : Int(source.substring(with: match.range(at: 4)))
                guard let oldStart = Int(source.substring(with: match.range(at: 1))),
                      let newStart = Int(source.substring(with: match.range(at: 3))),
                      let oldCount, let newCount,
                      !oldStart.addingReportingOverflow(oldCount).overflow,
                      !newStart.addingReportingOverflow(newCount).overflow else {
                    return Self(files: [])
                }
                if file == nil { file = File() }
                oldNumber = oldStart
                newNumber = newStart
                remainingOld = oldCount
                remainingNew = newCount
                // A hunk without lines of one side names the line before it on that side.
                let firstNew = newCount == 0 && newStart < Int.max ? newStart + 1 : newStart
                file?.hunks.append(Hunk(header: line, unmodifiedBefore: max(0, firstNew - nextNew)))
                nextNew = firstNew + newCount
                inHunk = true
                continue
            }
            if inHunk, let index = file?.hunks.indices.last {
                if line.hasPrefix("\\ No newline at end of file") {
                    file?.hunks[index].lines.append(Line(kind: .annotation, content: line, oldNumber: nil, newNumber: nil))
                    continue
                }
                if remainingOld > 0 || remainingNew > 0 {
                    if line.hasPrefix("-") {
                        guard oldNumber < Int.max else { return Self(files: []) }
                        file?.hunks[index].lines.append(Line(kind: .deletion, content: String(line.dropFirst()), oldNumber: oldNumber, newNumber: nil))
                        oldNumber += 1
                        remainingOld -= 1
                    } else if line.hasPrefix("+") {
                        guard newNumber < Int.max else { return Self(files: []) }
                        file?.hunks[index].lines.append(Line(kind: .addition, content: String(line.dropFirst()), oldNumber: nil, newNumber: newNumber))
                        newNumber += 1
                        remainingNew -= 1
                    } else if line.hasPrefix(" ") {
                        guard oldNumber < Int.max, newNumber < Int.max else { return Self(files: []) }
                        file?.hunks[index].lines.append(Line(kind: .context, content: String(line.dropFirst()), oldNumber: oldNumber, newNumber: newNumber))
                        oldNumber += 1
                        newNumber += 1
                        remainingOld -= 1
                        remainingNew -= 1
                    }
                    continue
                }
                inHunk = false
            }
            if line.hasPrefix("--- ") {
                if let previous = file, !previous.hunks.isEmpty { files.append(previous); file = nil; nextNew = 1 }
                if file == nil { file = File() }
                file?.oldPath = normalizedPath(String(line.dropFirst(4)).components(separatedBy: "\t")[0])
            } else if line.hasPrefix("+++ ") {
                file?.newPath = normalizedPath(String(line.dropFirst(4)).components(separatedBy: "\t")[0])
            } else if line.hasPrefix("rename from ") {
                file?.oldPath = decodedPath(String(line.dropFirst(12)))
            } else if line.hasPrefix("rename to ") {
                file?.newPath = decodedPath(String(line.dropFirst(10)))
            } else if line.hasPrefix("Binary files ") || line == "GIT binary patch" {
                file?.metadata.append("Binary files differ")
            } else if line.hasPrefix("old mode ") || line.hasPrefix("new mode ") || line.hasPrefix("new file mode ") || line.hasPrefix("deleted file mode ") {
                file?.metadata.append(line)
            }
        }
        if let file { files.append(file) }
        let visible = files.filter { !$0.oldPath.isEmpty || !$0.newPath.isEmpty || !$0.hunks.isEmpty }
        let columns = visible.lazy.flatMap(\.hunks).flatMap(\.lines).map { SourceDocument($0.content).maximumColumns }.max() ?? 0
        return Self(files: visible, maximumColumns: columns)
    }

    private static func normalizedPath(_ path: String) -> String {
        let decoded = decodedPath(path)
        if decoded.hasPrefix("a/") || decoded.hasPrefix("b/") { return String(decoded.dropFirst(2)) }
        return decoded
    }

    private static func gitPaths(_ value: String) -> [String] {
        if !value.contains("\""), value.hasPrefix("a/") {
            var candidate = value.startIndex
            var boundaries: [Range<String.Index>] = []
            while let boundary = value.range(of: " b/", range: candidate ..< value.endIndex) {
                boundaries.append(boundary)
                candidate = boundary.upperBound
            }
            let matching = boundaries.first { boundary in
                value[value.index(value.startIndex, offsetBy: 2) ..< boundary.lowerBound]
                    == value[boundary.upperBound ..< value.endIndex]
            }
            if let boundary = matching ?? boundaries.last {
                return [String(value[..<boundary.lowerBound]), String(value[value.index(after: boundary.lowerBound)...])]
            }
        }
        var paths: [String] = []
        var current = ""
        var quoted = false
        var escaped = false
        for character in value {
            if escaped { current.append(character); escaped = false; continue }
            if character == "\\", quoted { current.append(character); escaped = true; continue }
            if character == "\"" { quoted.toggle(); current.append(character); continue }
            if character == " ", !quoted {
                if !current.isEmpty { paths.append(current); current = "" }
            } else { current.append(character) }
        }
        if !current.isEmpty { paths.append(current) }
        return paths
    }

    private static func decodedPath(_ path: String) -> String {
        guard path.hasPrefix("\""), path.hasSuffix("\"") else { return path }
        let characters = Array(path.dropFirst().dropLast())
        var bytes: [UInt8] = []
        var index = 0
        while index < characters.count {
            if characters[index] == "\\", index + 1 < characters.count {
                index += 1
                if ("0" ... "7").contains(String(characters[index])) {
                    var octal = ""
                    while index < characters.count, octal.count < 3, ("0" ... "7").contains(String(characters[index])) {
                        octal.append(characters[index]); index += 1
                    }
                    if let byte = UInt8(octal, radix: 8) { bytes.append(byte) }
                    continue
                }
                let escaped = [Character("t"): "\t", "n": "\n", "r": "\r"]
                bytes.append(contentsOf: (escaped[characters[index]] ?? String(characters[index])).utf8)
            } else { bytes.append(contentsOf: String(characters[index]).utf8) }
            index += 1
        }
        return String(decoding: bytes, as: UTF8.self)
    }
}
