import CodeKit
import SwiftUI

// After LobeHub UI's CodeDiff (MIT, see LICENSE): what changed between two
// versions of a file, side by side or in one column, under a header that folds it. The diff is
// CodeKit's, as Nora's Git panel shows it, rather than Pierre's, so `diffOptions` is left out.

/// What changed between two versions of a file.
public struct CodeDiff<Actions: View>: View {
    private struct Source: Equatable {
        let old: String
        let new: String
        let fileName: String
    }

    private let source: Source
    private let language: String?
    private let options: DiffPanelOptions
    private let actions: Actions
    @State private var reader = DiffReader<Source>()

    /// - Parameters:
    ///   - oldContent: The file before.
    ///   - newContent: The file after.
    ///   - fileName: The file's name, for the header, its icon and its language.
    ///   - language: The language to highlight in, by id or alias, rather than the name's.
    ///   - viewMode: Side by side, or in one column.
    ///   - variant: filled, outlined or borderless.
    ///   - showHeader: Shows the header, or the name in a tag when not full featured.
    ///   - fullFeatured: Puts the diff under a header that folds it.
    ///   - defaultExpand: Full featured, whether the diff starts unfolded.
    ///   - actionsRender: The header's actions, shown under the pointer.
    public init(
        oldContent: String,
        newContent: String,
        fileName: String? = nil,
        language: String? = nil,
        viewMode: DiffViewMode = .split,
        variant: HighlighterVariant = .filled,
        showHeader: Bool = true,
        fullFeatured: Bool = true,
        defaultExpand: Bool = true,
        @ViewBuilder actionsRender: (CodeDiffActionsContext) -> Actions
    ) {
        let name = fileName.flatMap { $0.isEmpty ? nil : $0 }
        source = Source(old: oldContent, new: newContent, fileName: name ?? "")
        self.language = language.flatMap { $0.isEmpty ? nil : $0 }
        options = DiffPanelOptions(
            fileName: name, fallbackName: self.language ?? "diff", viewMode: viewMode, variant: variant,
            showHeader: showHeader, fullFeatured: fullFeatured, defaultExpand: defaultExpand
        )
        actions = actionsRender(CodeDiffActionsContext(oldContent: oldContent, newContent: newContent))
    }

    public var body: some View {
        DiffPanel(
            document: reader.document(of: source) { .init(old: $0.old, new: $0.new, fileName: $0.fileName) },
            language: language, options: options, actions: actions
        )
    }
}

public extension CodeDiff where Actions == EmptyView {
    /// A CodeDiff without actions.
    init(
        oldContent: String,
        newContent: String,
        fileName: String? = nil,
        language: String? = nil,
        viewMode: DiffViewMode = .split,
        variant: HighlighterVariant = .filled,
        showHeader: Bool = true,
        fullFeatured: Bool = true,
        defaultExpand: Bool = true
    ) {
        self.init(
            oldContent: oldContent, newContent: newContent, fileName: fileName, language: language,
            viewMode: viewMode, variant: variant, showHeader: showHeader, fullFeatured: fullFeatured,
            defaultExpand: defaultExpand
        ) { _ in EmptyView() }
    }
}
