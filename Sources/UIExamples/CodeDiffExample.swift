import SwiftUI
import ThemeKit
import NoraUI

/// CodeDiff, laid out as LobeHub UI documents it: the default, one column, actions, patches and
/// the variants, then the parameters of CodeDiff and PatchDiff.
struct CodeDiffExample: View {
    var body: some View {
        ExamplePage(
            title: "CodeDiff",
            summary: "The CodeDiff component is used to display code differences with syntax highlighting. It supports split and unified view modes, full-featured collapsible headers, patch rendering, custom actions, and visual variants for different display styles."
        ) {
            CodeDiffPlayground(title: "Default", isPatch: false)
            ExampleBlock(title: "Unified View", code: CodeDiffCode.unified) {
                CodeDiff(
                    oldContent: CodeDiffSample.oldApp, newContent: CodeDiffSample.newApp,
                    fileName: "App.tsx", language: "tsx", viewMode: .unified
                )
                .padding(24)
            }
            ExampleBlock(
                title: "Actions Render",
                note: "Customize the header action area with actionsRender. The actions show under the pointer.",
                code: CodeDiffCode.actions
            ) {
                CodeDiffActionsDemo()
            }
            ExampleBlock(title: "Patch Diff", note: "Render from a unified diff patch string.", code: CodeDiffCode.patch) {
                PatchDiff(CodeDiffSample.utilsPatch, language: "typescript").padding(24)
            }
            CodeDiffPlayground(title: "Patch Full Featured", isPatch: true)
            ExampleBlock(title: "Variants", code: CodeDiffCode.variants) {
                VStack(spacing: 16) {
                    ForEach(HighlighterVariant.allCases, id: \.self) { variant in
                        CodeDiff(
                            oldContent: "const x = 1;", newContent: "const x = 2;",
                            fileName: "\(variant.rawValue).ts", language: "typescript", variant: variant
                        )
                    }
                }
                .padding(24)
            }
            ExampleBlock(
                title: "Unmodified Lines",
                note: "Lines away from a change are left out and counted. Click the count to show them; a patch has none to show.",
                code: CodeDiffCode.unmodified
            ) {
                CodeDiff(oldContent: CodeDiffSample.oldList, newContent: CodeDiffSample.newList, fileName: "list.swift").padding(24)
            }
            CodeDiffAPIs()
        }
    }
}

private struct CodeDiffPlayground: View {
    let title: String
    let isPatch: Bool
    @State private var defaultExpand = true
    @State private var fileName = "user.ts"
    @State private var fullFeatured = true
    @State private var language = "typescript"
    @State private var showHeader = true
    @State private var variant = HighlighterVariant.filled
    @State private var viewMode = DiffViewMode.split

    var body: some View {
        ExampleBlock(
            title: title,
            code: CodeDiffCode.playground(
                isPatch: isPatch, fileName: fileName, language: language, viewMode: viewMode, variant: variant,
                showHeader: showHeader, fullFeatured: fullFeatured, defaultExpand: defaultExpand
            )
        ) {
            ExampleControl(name: "defaultExpand", value: $defaultExpand)
            ExampleTextControl(name: "fileName", value: $fileName)
            ExampleControl(name: "fullFeatured", value: $fullFeatured)
            ExampleTextControl(name: "language", value: $language)
            ExampleControl(name: "showHeader", value: $showHeader)
            ExampleControl(name: "variant", values: HighlighterVariant.allCases, value: $variant)
            ExampleControl(name: "viewMode", values: DiffViewMode.allCases, value: $viewMode)
        } content: {
            Group {
                if isPatch {
                    PatchDiff(
                        CodeDiffSample.userPatch, fileName: fileName, language: language, viewMode: viewMode,
                        variant: variant, showHeader: showHeader, fullFeatured: fullFeatured, defaultExpand: defaultExpand
                    )
                } else {
                    CodeDiff(
                        oldContent: CodeDiffSample.oldUser, newContent: CodeDiffSample.newUser, fileName: fileName,
                        language: language, viewMode: viewMode, variant: variant, showHeader: showHeader,
                        fullFeatured: fullFeatured, defaultExpand: defaultExpand
                    )
                }
            }
            .id(defaultExpand)
            .padding(24)
        }
    }
}

private struct CodeDiffActionsDemo: View {
    @State private var said: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            CodeDiff(
                oldContent: CodeDiffSample.oldURL, newContent: CodeDiffSample.newURL,
                fileName: "api.ts", language: "typescript"
            ) { context in
                ActionIcon(icon: .undo02, title: "Restore", size: .small) {
                    said = "old: \(context.oldContent.count), new: \(context.newContent.count)"
                }
            }
            if let said { NoraUI.Text(said, type: .secondary, fontSize: 12) }
        }
        .padding(24)
    }
}

private struct CodeDiffAPIs: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            SwiftUI.Text("APIs").font(.app(size: 18, weight: .bold)).foregroundStyle(.textPrimary)
            table("CodeDiff", first: [
                .init(property: "oldContent", description: "Old content (before changes)", type: "String", defaultValue: "-"),
                .init(property: "newContent", description: "New content (after changes)", type: "String", defaultValue: "-"),
                .init(property: "fileName", description: "File name to display; it gives the header its icon, and the code its language", type: "String?", defaultValue: "-"),
            ], context: "CodeDiffActionsContext")
            table("PatchDiff", first: [
                .init(property: "patch", description: "Unified diff patch string", type: "String", defaultValue: "-"),
                .init(property: "fileName", description: "File name to display (extracted from patch if not provided)", type: "String?", defaultValue: "-"),
            ], context: "PatchDiffActionsContext")
        }
    }

    private func table(_ name: String, first: [APITable.Row], context: String) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            SwiftUI.Text(name).font(.app(size: 14, weight: .semibold)).foregroundStyle(.textPrimary)
            APITable(rows: first + [
                .init(property: "language", description: "Programming language for syntax highlighting, rather than the file name's", type: "String?", defaultValue: "-"),
                .init(property: "viewMode", description: "View mode for diff display: split or unified", type: "DiffViewMode", defaultValue: ".split"),
                .init(property: "variant", description: "Visual style variant: filled, outlined or borderless", type: "HighlighterVariant", defaultValue: ".filled"),
                .init(property: "showHeader", description: "Whether to show file header", type: "Bool", defaultValue: "true"),
                .init(property: "fullFeatured", description: "Whether to enable full-featured mode (collapsible header, richer interactions)", type: "Bool", defaultValue: "true"),
                .init(property: "defaultExpand", description: "Default expansion state when fullFeatured", type: "Bool", defaultValue: "true"),
                .init(property: "actionsRender", description: "Custom render function for header actions", type: "(\(context)) -> View", defaultValue: "-"),
            ])
        }
    }
}
