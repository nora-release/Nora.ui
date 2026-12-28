import CodeKit
import SwiftUI

// After LobeHub UI's PatchDiff (MIT, see LICENSE): the same as CodeDiff, from a
// patch. One that changes several files shows each under its own name.

/// The changes a unified diff says.
public struct PatchDiff<Actions: View>: View {
    private let patch: String
    private let language: String?
    private let options: (CodeDiffDocument) -> DiffPanelOptions
    private let actions: Actions
    @State private var reader = DiffReader<String>()

    /// - Parameters:
    ///   - patch: A unified diff, Git's or a plain one.
    ///   - fileName: The file's name, or the patch's own without one.
    ///   - language: The language to highlight in, by id or alias, rather than the name's.
    ///   - viewMode: Side by side, or in one column.
    ///   - variant: filled, outlined or borderless.
    ///   - showHeader: Shows the header, or the name in a tag when not full featured.
    ///   - fullFeatured: Puts the diff under a header that folds it.
    ///   - defaultExpand: Full featured, whether the diff starts unfolded.
    ///   - actionsRender: The header's actions, shown under the pointer.
    public init(
        _ patch: String,
        fileName: String? = nil,
        language: String? = nil,
        viewMode: DiffViewMode = .split,
        variant: HighlighterVariant = .filled,
        showHeader: Bool = true,
        fullFeatured: Bool = true,
        defaultExpand: Bool = true,
        @ViewBuilder actionsRender: (PatchDiffActionsContext) -> Actions
    ) {
        self.patch = patch
        let name = fileName.flatMap { $0.isEmpty ? nil : $0 }
        let language = language.flatMap { $0.isEmpty ? nil : $0 }
        self.language = language
        options = { document in
            DiffPanelOptions(
                fileName: name ?? Self.name(of: document), fallbackName: language ?? "patch", viewMode: viewMode,
                variant: variant, showHeader: showHeader, fullFeatured: fullFeatured, defaultExpand: defaultExpand
            )
        }
        actions = actionsRender(PatchDiffActionsContext(patch: patch))
    }

    public var body: some View {
        let document = reader.document(of: patch) { .parse($0) }
        DiffPanel(document: document, language: language, options: options(document), actions: actions)
    }

    private static func name(of document: CodeDiffDocument) -> String? {
        guard document.files.count == 1, let title = document.files.first?.title, !title.isEmpty else {
            return document.files.count > 1 ? "\(document.files.count) files" : nil
        }
        return title
    }
}

public extension PatchDiff where Actions == EmptyView {
    /// A PatchDiff without actions.
    init(
        _ patch: String,
        fileName: String? = nil,
        language: String? = nil,
        viewMode: DiffViewMode = .split,
        variant: HighlighterVariant = .filled,
        showHeader: Bool = true,
        fullFeatured: Bool = true,
        defaultExpand: Bool = true
    ) {
        self.init(
            patch, fileName: fileName, language: language, viewMode: viewMode, variant: variant,
            showHeader: showHeader, fullFeatured: fullFeatured, defaultExpand: defaultExpand
        ) { _ in EmptyView() }
    }
}
