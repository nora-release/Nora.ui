import Foundation

/// How a diff is laid out: one column, or the old and the new beside each other.
public enum CodeDiffLayout: Equatable, Sendable { case unified, split }

/// A row of a diff as it is shown.
struct CodeDiffRow: Sendable {
    enum Kind: Sendable { case file, hunk, line, annotation, unmodified }

    /// The unchanged lines before a file's hunk, or those under its last one.
    struct Gap: Hashable, Sendable {
        let file: Int
        let hunk: Int
    }

    /// What says where a hunk is.
    enum HunkHeaders: Sendable {
        /// The line Git writes, `@@ -1,3 +1,4 @@`.
        case ranges
        /// How many unchanged lines are left out, which open when they are known; the gaps named
        /// are open.
        case unmodified(open: Set<Gap>)
    }

    let kind: Kind
    let fileIndex: Int
    var title = ""
    var left: CodeDiffDocument.Line?
    var right: CodeDiffDocument.Line?
    var leftChange: NSRange?
    var rightChange: NSRange?
    /// The gap an `unmodified` row opens.
    var gap: Gap?

    static func rows(
        document: CodeDiffDocument, split: Bool, collapsedFiles: Set<Int>, showsFileHeaders: Bool,
        hunkHeaders: HunkHeaders = .ranges
    ) -> [Self] {
        var rows: [Self] = []
        for (index, file) in document.files.enumerated() {
            if Task.isCancelled { return [] }
            if showsFileHeaders { rows.append(Self(kind: .file, fileIndex: index, title: file.title)) }
            if showsFileHeaders, collapsedFiles.contains(index) { continue }
            for metadata in file.metadata { rows.append(Self(kind: .annotation, fileIndex: index, title: metadata)) }
            for (hunkIndex, hunk) in file.hunks.enumerated() {
                switch hunkHeaders {
                case .ranges:
                    rows.append(Self(kind: .hunk, fileIndex: index, title: hunk.header))
                case let .unmodified(open):
                    appendGap(.init(file: index, hunk: hunkIndex), count: hunk.unmodifiedBefore,
                              lines: hunk.linesBefore, open: open, split: split, to: &rows)
                }
                append(hunk, fileIndex: index, split: split, to: &rows)
                if Task.isCancelled { return [] }
            }
            if case let .unmodified(open) = hunkHeaders {
                appendGap(.init(file: index, hunk: file.hunks.count), count: file.linesAfter.count,
                          lines: file.linesAfter, open: open, split: split, to: &rows)
            }
        }
        return rows
    }

    private static func appendGap(
        _ gap: Gap, count: Int, lines: [CodeDiffDocument.Line], open: Set<Gap>, split: Bool, to rows: inout [Self]
    ) {
        guard count > 0 else { return }
        // A line of its own says no more than the one line it would leave out.
        if lines.count == 1 || open.contains(gap) && !lines.isEmpty {
            rows += lines.map { Self(kind: .line, fileIndex: gap.file, left: $0, right: split ? $0 : nil) }
            return
        }
        let title = count == 1 ? "1 unmodified line" : "\(count) unmodified lines"
        rows.append(Self(kind: .unmodified, fileIndex: gap.file, title: title, gap: lines.isEmpty ? nil : gap))
    }

    private static func append(_ hunk: CodeDiffDocument.Hunk, fileIndex: Int, split: Bool, to rows: inout [Self]) {
        var lineIndex = 0
        while lineIndex < hunk.lines.count {
            if Task.isCancelled { return }
            let line = hunk.lines[lineIndex]
            if line.kind == .annotation {
                rows.append(Self(kind: .annotation, fileIndex: fileIndex, title: line.content))
                lineIndex += 1
                continue
            }
            if line.kind == .context {
                rows.append(Self(kind: .line, fileIndex: fileIndex, left: line, right: split ? line : nil))
                lineIndex += 1
                continue
            }
            var deletions: [CodeDiffDocument.Line] = []
            var additions: [CodeDiffDocument.Line] = []
            while lineIndex < hunk.lines.count, [.deletion, .addition].contains(hunk.lines[lineIndex].kind) {
                let changed = hunk.lines[lineIndex]
                if changed.kind == .deletion { deletions.append(changed) } else { additions.append(changed) }
                lineIndex += 1
            }
            rows += split
                ? splitRows(deletions, additions, fileIndex: fileIndex)
                : unifiedRows(deletions, additions, fileIndex: fileIndex)
        }
    }

    private static func splitRows(_ deletions: [CodeDiffDocument.Line], _ additions: [CodeDiffDocument.Line], fileIndex: Int) -> [Self] {
        (0 ..< max(deletions.count, additions.count)).map { offset in
            let left = deletions.indices.contains(offset) ? deletions[offset] : nil
            let right = additions.indices.contains(offset) ? additions[offset] : nil
            let ranges = changedRanges(left?.content, right?.content)
            return Self(kind: .line, fileIndex: fileIndex, left: left, right: right, leftChange: ranges.0, rightChange: ranges.1)
        }
    }

    private static func unifiedRows(_ deletions: [CodeDiffDocument.Line], _ additions: [CodeDiffDocument.Line], fileIndex: Int) -> [Self] {
        deletions.enumerated().map { offset, left in
            let right = additions.indices.contains(offset) ? additions[offset] : nil
            return Self(kind: .line, fileIndex: fileIndex, left: left, leftChange: changedRanges(left.content, right?.content).0)
        } + additions.enumerated().map { offset, right in
            let left = deletions.indices.contains(offset) ? deletions[offset] : nil
            return Self(kind: .line, fileIndex: fileIndex, left: right, leftChange: changedRanges(left?.content, right.content).1)
        }
    }

    private static func changedRanges(_ left: String?, _ right: String?) -> (NSRange?, NSRange?) {
        guard let left, let right, left.utf16.count <= 4096, right.utf16.count <= 4096 else { return (nil, nil) }
        let old = Array(left), new = Array(right)
        var prefix = 0
        while prefix < min(old.count, new.count), old[prefix] == new[prefix] { prefix += 1 }
        var suffix = 0
        while suffix < min(old.count, new.count) - prefix, old[old.count - suffix - 1] == new[new.count - suffix - 1] { suffix += 1 }
        func range(_ characters: [Character]) -> NSRange {
            let location = String(characters.prefix(prefix)).utf16.count
            let length = String(characters[prefix ..< characters.count - suffix]).utf16.count
            return NSRange(location: location, length: length)
        }
        return (range(old), range(new))
    }
}
