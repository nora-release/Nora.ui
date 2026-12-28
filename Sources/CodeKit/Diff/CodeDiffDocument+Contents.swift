import Foundation

public extension CodeDiffDocument {
    /// What changed from `old` to `new`, two versions of the file at `fileName`, with `context`
    /// unchanged lines around each change. The rest of the file is kept, to open where it is left out.
    init(old: String, new: String, fileName: String = "", context: Int = 4) {
        let oldLines = SourceLine.lines(of: old)
        let newLines = SourceLine.lines(of: new)
        let lines = Self.compare(oldLines, newLines)
        var file = File(oldPath: fileName, newPath: fileName)
        let changes = lines.indices.filter { lines[$0].kind != .context }
        var shownEnd = 0
        var index = 0
        while index < changes.count {
            let start = max(shownEnd, changes[index] - context)
            while index + 1 < changes.count, changes[index + 1] - changes[index] <= context * 2 + 1 { index += 1 }
            let end = min(lines.count, changes[index] + context + 1)
            let before = Array(lines[shownEnd ..< start])
            var hunk = Hunk(header: Self.header(lines, start ..< end), unmodifiedBefore: before.count, linesBefore: before)
            hunk.lines = Self.annotated(lines, start ..< end, old: oldLines, new: newLines)
            file.hunks.append(hunk)
            shownEnd = end
            index += 1
        }
        if !changes.isEmpty { file.linesAfter = Array(lines[shownEnd...]) }
        let columns = lines.lazy.map { SourceDocument($0.content).maximumColumns }.max() ?? 0
        self.init(files: changes.isEmpty ? [] : [file], maximumColumns: columns)
    }

    /// A line and whether a line break ends it, which a file's last may lack.
    private struct SourceLine: Hashable {
        let content: Substring
        let isTerminated: Bool

        static func lines(of source: String) -> [Self] {
            guard !source.isEmpty else { return [] }
            var parts = source.split(omittingEmptySubsequences: false) { $0 == "\n" || $0 == "\r\n" }
            let endsWithBreak = parts.last?.isEmpty == true
            if endsWithBreak { parts.removeLast() }
            return parts.enumerated().map { offset, content in
                Self(content: content, isTerminated: endsWithBreak || offset < parts.count - 1)
            }
        }
    }

    /// Past this many changed lines on both sides multiplied, finding which are shared takes too long.
    private static let largestComparison = 4_000_000

    /// Every line of both versions, those only in the old before those only in the new.
    private static func compare(_ old: [SourceLine], _ new: [SourceLine]) -> [Line] {
        // A last line without a break is a change only beside one that has it.
        let ignoresBreaks = old.last?.isTerminated == new.last?.isTerminated
        func same(_ left: SourceLine, _ right: SourceLine) -> Bool {
            left.content == right.content && (ignoresBreaks || left.isTerminated == right.isTerminated)
        }
        var prefix = 0
        while prefix < min(old.count, new.count), same(old[prefix], new[prefix]) { prefix += 1 }
        var suffix = 0
        while suffix < min(old.count, new.count) - prefix, same(old[old.count - suffix - 1], new[new.count - suffix - 1]) { suffix += 1 }
        let oldMiddle = Array(old[prefix ..< old.count - suffix])
        let newMiddle = Array(new[prefix ..< new.count - suffix])
        var removed = Set(oldMiddle.indices)
        var inserted = Set(newMiddle.indices)
        if oldMiddle.count * newMiddle.count <= largestComparison {
            removed.removeAll()
            inserted.removeAll()
            for change in newMiddle.difference(from: oldMiddle, by: same) {
                switch change {
                case let .remove(offset, _, _): removed.insert(offset)
                case let .insert(offset, _, _): inserted.insert(offset)
                }
            }
        }
        func context(_ oldIndex: Int, _ newIndex: Int) -> Line {
            Line(kind: .context, content: String(new[newIndex].content), oldNumber: oldIndex + 1, newNumber: newIndex + 1)
        }
        var lines = (0 ..< prefix).map { context($0, $0) }
        var left = 0
        var right = 0
        while left < oldMiddle.count || right < newMiddle.count {
            if left < oldMiddle.count, removed.contains(left) {
                lines.append(Line(kind: .deletion, content: String(oldMiddle[left].content), oldNumber: prefix + left + 1, newNumber: nil))
                left += 1
            } else if right < newMiddle.count, inserted.contains(right) {
                lines.append(Line(kind: .addition, content: String(newMiddle[right].content), oldNumber: nil, newNumber: prefix + right + 1))
                right += 1
            } else {
                lines.append(context(prefix + left, prefix + right))
                left += 1
                right += 1
            }
        }
        return lines + (0 ..< suffix).map { context(old.count - suffix + $0, new.count - suffix + $0) }
    }

    private static func header(_ lines: [Line], _ range: Range<Int>) -> String {
        func side(_ number: (Line) -> Int?) -> String {
            let numbers = lines[range].compactMap(number)
            // A side with no line in the hunk names the line before it, as Git does.
            let start = numbers.first ?? lines[..<range.lowerBound].reversed().lazy.compactMap(number).first ?? 0
            return "\(start),\(numbers.count)"
        }
        return "@@ -\(side(\.oldNumber)) +\(side(\.newNumber)) @@"
    }

    /// The hunk's lines, saying which version's last line has no break when only one has none.
    private static func annotated(_ lines: [Line], _ range: Range<Int>, old: [SourceLine], new: [SourceLine]) -> [Line] {
        guard let oldLast = old.last, let newLast = new.last, oldLast.isTerminated != newLast.isTerminated else { return Array(lines[range]) }
        return lines[range].flatMap { line -> [Line] in
            let isUnbroken = line.oldNumber == old.count && !oldLast.isTerminated && line.kind == .deletion
                || line.newNumber == new.count && !newLast.isTerminated && line.kind == .addition
            guard isUnbroken else { return [line] }
            return [line, Line(kind: .annotation, content: #"\ No newline at end of file"#, oldNumber: nil, newNumber: nil)]
        }
    }
}
