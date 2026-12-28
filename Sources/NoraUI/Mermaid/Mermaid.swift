import SwiftUI

// After LobeHub UI's Mermaid (MIT, see LICENSE): a diagram in a Highlighter's
// container, with its copy button and language, or its header when full featured. Diagrams take the
// current theme's colours, as code does, so LobeHub UI's `theme` presets are left out, and so is
// `language`, which only renames the tag.

/// A Mermaid diagram with a copy button for its source, or under a header that folds it.
public struct Mermaid: View {
    private let panel: Highlighter

    /// - Parameters:
    ///   - children: The diagram's Mermaid source; leading and trailing whitespace is trimmed.
    ///   - animated: The source is still being written: what is not a diagram yet leaves the last
    ///     one drawn on screen.
    ///   - copyable: Shows a button that copies the source.
    ///   - showLanguage: Shows "Mermaid": a tag on hover, or the header's title when full featured.
    ///   - variant: filled, outlined or borderless.
    ///   - shadow: Lifts the container with a shadow.
    ///   - actionIconSize: The size of the actions' icons.
    ///   - fullFeatured: Puts the diagram under a header with its actions and a fold toggle.
    ///   - defaultExpand: Full featured, whether the diagram starts unfolded.
    ///   - fileName: The title in place of "Mermaid".
    ///   - actionsRender: Builds the actions from the copy button and the source.
    ///   - bodyRender: Builds the body from the diagram.
    public init<Actions: View, Body: View>(
        _ children: String,
        animated: Bool = false,
        copyable: Bool = true,
        showLanguage: Bool = true,
        variant: HighlighterVariant = .filled,
        shadow: Bool = false,
        actionIconSize: ActionIconSize? = nil,
        fullFeatured: Bool = false,
        defaultExpand: Bool = true,
        fileName: String? = nil,
        @ViewBuilder actionsRender: @escaping (HighlighterActionsContext) -> Actions,
        @ViewBuilder bodyRender: @escaping (MermaidBodyContext) -> Body
    ) {
        panel = Highlighter(
            children, language: "mermaid", copyable: copyable, showLanguage: showLanguage, variant: variant, shadow: shadow,
            actionIconSize: actionIconSize, fullFeatured: fullFeatured, defaultExpand: defaultExpand, fileName: fileName,
            actionsRender: actionsRender
        ) { context in
            bodyRender(MermaidBodyContext(
                content: context.content,
                originalNode: SyntaxMermaid(context.content, animated: animated, variant: variant)
            ))
        }
    }

    /// A Mermaid whose actions are built by `actionsRender`.
    public init<Actions: View>(
        _ children: String,
        animated: Bool = false,
        copyable: Bool = true,
        showLanguage: Bool = true,
        variant: HighlighterVariant = .filled,
        shadow: Bool = false,
        actionIconSize: ActionIconSize? = nil,
        fullFeatured: Bool = false,
        defaultExpand: Bool = true,
        fileName: String? = nil,
        @ViewBuilder actionsRender: @escaping (HighlighterActionsContext) -> Actions
    ) {
        self.init(
            children, animated: animated, copyable: copyable, showLanguage: showLanguage, variant: variant, shadow: shadow,
            actionIconSize: actionIconSize, fullFeatured: fullFeatured, defaultExpand: defaultExpand, fileName: fileName,
            actionsRender: actionsRender
        ) { $0.originalNode }
    }

    /// A Mermaid with its own actions and body.
    public init(
        _ children: String,
        animated: Bool = false,
        copyable: Bool = true,
        showLanguage: Bool = true,
        variant: HighlighterVariant = .filled,
        shadow: Bool = false,
        actionIconSize: ActionIconSize? = nil,
        fullFeatured: Bool = false,
        defaultExpand: Bool = true,
        fileName: String? = nil
    ) {
        self.init(
            children, animated: animated, copyable: copyable, showLanguage: showLanguage, variant: variant, shadow: shadow,
            actionIconSize: actionIconSize, fullFeatured: fullFeatured, defaultExpand: defaultExpand, fileName: fileName
        ) { $0.originalNode }
    }

    public var body: some View { panel }
}

/// What `bodyRender` is told: the source, and the diagram the Mermaid would show by itself.
public struct MermaidBodyContext {
    public let content: String
    public let originalNode: SyntaxMermaid
}
