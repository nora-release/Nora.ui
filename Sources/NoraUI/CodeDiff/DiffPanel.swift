import CodeKit
import SwiftUI
import ThemeKit

/// What a diff's panel shows beside the diff.
struct DiffPanelOptions {
    let fileName: String?
    /// The header's name without a file's.
    let fallbackName: String
    let viewMode: DiffViewMode
    let variant: HighlighterVariant
    let showHeader: Bool
    let fullFeatured: Bool
    let defaultExpand: Bool

    var name: String { fileName ?? fallbackName }
}

/// A diff under a header with its file's icon and name, its actions, how many lines went and came,
/// and a toggle that folds it; or, not full featured, the diff alone with them over its corners.
struct DiffPanel<Actions: View>: View {
    let document: CodeDiffDocument
    let language: String?
    let options: DiffPanelOptions
    let actions: Actions

    @State private var expanded: Bool
    @State private var hovered = false

    init(document: CodeDiffDocument, language: String?, options: DiffPanelOptions, actions: Actions) {
        self.document = document
        self.language = language
        self.options = options
        self.actions = actions
        _expanded = State(initialValue: options.defaultExpand)
    }

    var body: some View {
        Group {
            if options.fullFeatured { fullFeaturedLayout } else { compactLayout }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .clipShape(RoundedRectangle(cornerRadius: HighlighterSurface.radius, style: .continuous))
        .background { HighlighterSurface(variant: options.variant, shadow: false) }
        .contentShape(Rectangle())
        .onHover { hovered = $0 }
    }

    // MARK: - Compact

    private var compactLayout: some View {
        diff
            .overlay(alignment: .topTrailing) { hoverActions.padding(8) }
            .overlay(alignment: .bottomTrailing) {
                if options.showHeader {
                    Tag {
                        SwiftUI.Text(options.name)
                            .font(.system(size: 12, design: .monospaced))
                            .foregroundStyle(.textSecondary)
                    }
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 4, style: .continuous))
                    .padding(8)
                    .opacity(hovered ? 1 : 0)
                    .animation(.linear(duration: 0.1), value: hovered)
                    .allowsHitTesting(false)
                }
            }
    }

    // MARK: - Full featured

    private var isExpanded: Bool {
        // Without a header nothing could unfold it.
        expanded || !options.showHeader
    }

    private var fullFeaturedLayout: some View {
        VStack(spacing: 0) {
            if options.showHeader { header }
            diff
                .frame(height: isExpanded ? nil : 0, alignment: .top)
                .clipped()
                .opacity(isExpanded ? 1 : 0)
                .overlay(alignment: .top) {
                    if isExpanded, options.showHeader, options.variant != .borderless {
                        Rectangle().fill(HighlighterSurface.fillQuaternary).frame(height: 1)
                    }
                }
                .animation(.easeOut(duration: 0.25), value: isExpanded)
        }
    }

    private var header: some View {
        HStack(spacing: 8) {
            HStack(spacing: 4) {
                FileTypeIcon(filename: iconName, size: 18)
                Text(options.name, fontSize: 13, ellipsis: true)
            }
            .padding(.horizontal, 8)
            .saturation(hovered ? 1 : 0)
            .opacity(hovered ? 1 : 0.5)
            .animation(.easeInOut(duration: 0.2), value: hovered)
            Spacer(minLength: 0)
            hoverActions
            changes
            ActionIcon(icon: expanded ? .arrowDown01 : .arrowRight01, size: .small) { expanded.toggle() }
        }
        .padding(.vertical, 4)
        .padding(.horizontal, options.variant == .borderless ? 0 : 4)
        .contentShape(Rectangle())
        .onTapGesture { expanded.toggle() }
    }

    private var iconName: String {
        options.fileName ?? language.map(HighlighterLanguage.filename) ?? options.fallbackName
    }

    @ViewBuilder private var changes: some View {
        let deletions = document.deletions
        let additions = document.additions
        if deletions > 0 || additions > 0 {
            HStack(spacing: 8) {
                if deletions > 0 { SwiftUI.Text(verbatim: "-\(deletions)").foregroundStyle(.hueRed) }
                if additions > 0 { SwiftUI.Text(verbatim: "+\(additions)").foregroundStyle(.hueGreen) }
            }
            .font(.system(size: 12, design: .monospaced))
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(deletions) deleted, \(additions) added")
        }
    }

    // MARK: - Shared

    private var hoverActions: some View {
        HStack(spacing: 4) { actions }
            .opacity(hovered ? 1 : 0)
            .animation(.easeInOut(duration: 0.2), value: hovered)
    }

    @ViewBuilder private var diff: some View {
        if document.files.isEmpty {
            Text("No changes", type: .secondary, fontSize: 13)
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
        } else {
            DiffRows(document: document, language: language, layout: options.viewMode.layout)
        }
    }
}

/// CodeKit's diff, as tall as its rows.
private struct DiffRows: NSViewControllerRepresentable {
    let document: CodeDiffDocument
    let language: String?
    let layout: CodeDiffLayout
    /// The height the rows took when lines left out were opened.
    @State private var openedHeight: CGFloat = 0

    func makeNSViewController(context _: Context) -> CodeDiffViewController {
        let controller = CodeDiffViewController(presentation: .embedded)
        controller.backgroundColor = .clear
        return controller
    }

    func updateNSViewController(_ controller: CodeDiffViewController, context _: Context) {
        // Setting what to call says the height at once; only what comes later changes the page.
        _ = openedHeight
        controller.onContentHeightChange = nil
        controller.language = language
        controller.configure(document: document, layout: layout, showsFileHeaders: document.files.count > 1)
        controller.onContentHeightChange = { height in
            guard height != openedHeight else { return }
            Task { openedHeight = height }
        }
    }

    func sizeThatFits(_ proposal: ProposedViewSize, nsViewController: CodeDiffViewController, context _: Context) -> CGSize? {
        CGSize(width: proposal.replacingUnspecifiedDimensions(by: CGSize(width: 480, height: 0)).width, height: nsViewController.contentHeight)
    }

    static func dismantleNSViewController(_ controller: CodeDiffViewController, coordinator _: ()) {
        controller.invalidate()
    }
}
