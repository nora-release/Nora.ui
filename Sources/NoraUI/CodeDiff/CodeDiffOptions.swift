import CodeKit

/// How a diff shows its two sides.
public enum DiffViewMode: String, CaseIterable, Sendable {
    /// The old beside the new.
    case split
    /// One column, what went above what came.
    case unified

    var layout: CodeDiffLayout {
        self == .split ? .split : .unified
    }
}

/// What a CodeDiff's `actionsRender` is told.
public struct CodeDiffActionsContext {
    public let oldContent: String
    public let newContent: String
}

/// What a PatchDiff's `actionsRender` is told.
public struct PatchDiffActionsContext {
    public let patch: String
}

/// Reads a diff once for as long as what it is made from stays the same, however often the view
/// that shows it is drawn again.
@MainActor
final class DiffReader<Source: Equatable> {
    private var last: (source: Source, document: CodeDiffDocument)?

    func document(of source: Source, read: (Source) -> CodeDiffDocument) -> CodeDiffDocument {
        if let last, last.source == source { return last.document }
        let document = read(source)
        last = (source, document)
        return document
    }
}
