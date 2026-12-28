import CodeKit
import Hugeicons
import SwiftUI
import ThemeKit

// After LobeHub UI's Highlighter (MIT, see LICENSE): syntax-highlighted code
// with a copy button and its language shown on hover, or, full featured, under a header with the
// language's icon and name, a language select, the actions and a toggle that folds the code.
// The code takes the current theme's code theme, as all of Nora's code does, so LobeHub UI's
// `theme` is left out, and so are `animated` (a streaming fade) and the deprecated
// `enableTransformer`.

/// Syntax-highlighted code with a copy button, or a full-featured code panel.
public struct Highlighter: View {
    let code: String
    let language: String
    let copyable: Bool
    let showLanguage: Bool
    let variant: HighlighterVariant
    let shadow: Bool
    let wrap: Bool
    let actionIconSize: ActionIconSize?
    let fullFeatured: Bool
    let allowChangeLanguage: Bool
    let collapsible: Bool
    let fileName: String?
    let icon: Hugeicon?
    let actionsRender: ((HighlighterActionsContext) -> AnyView)?
    let bodyRender: ((HighlighterBodyContext) -> AnyView)?

    @State private var lang: String
    @State private var expanded: Bool
    @State private var hovered = false

    /// - Parameters:
    ///   - code: The code; leading and trailing whitespace is trimmed.
    ///   - language: Its language by id or alias.
    ///   - copyable: Shows a copy button.
    ///   - showLanguage: Shows the language: a tag on hover, or the header's title when full featured.
    ///   - variant: filled, outlined or borderless.
    ///   - shadow: Lifts the container with a shadow.
    ///   - wrap: Wraps long lines rather than scrolling sideways.
    ///   - actionIconSize: The size of the actions' icons.
    ///   - fullFeatured: Puts the code under a header.
    ///   - allowChangeLanguage: Full featured, the header's title is a select of the languages.
    ///   - collapsible: Full featured, the header folds and unfolds the code.
    ///   - defaultExpand: Full featured, whether the code starts unfolded.
    ///   - fileName: Full featured, the header's title in place of the language's name.
    ///   - icon: Full featured, the header's icon in place of the language's file icon.
    ///   - actionsRender: Builds the actions from the copy button and the code.
    ///   - bodyRender: Builds the body from the highlighted code.
    public init<Actions: View, Body: View>(
        _ code: String,
        language: String = "markdown",
        copyable: Bool = true,
        showLanguage: Bool = true,
        variant: HighlighterVariant = .filled,
        shadow: Bool = false,
        wrap: Bool = false,
        actionIconSize: ActionIconSize? = nil,
        fullFeatured: Bool = false,
        allowChangeLanguage: Bool = false,
        collapsible: Bool = true,
        defaultExpand: Bool = true,
        fileName: String? = nil,
        icon: Hugeicon? = nil,
        @ViewBuilder actionsRender: @escaping (HighlighterActionsContext) -> Actions,
        @ViewBuilder bodyRender: @escaping (HighlighterBodyContext) -> Body
    ) {
        self.init(
            code, language: language, copyable: copyable, showLanguage: showLanguage, variant: variant,
            shadow: shadow, wrap: wrap, actionIconSize: actionIconSize, fullFeatured: fullFeatured,
            allowChangeLanguage: allowChangeLanguage, collapsible: collapsible, defaultExpand: defaultExpand,
            fileName: fileName, icon: icon,
            actions: { AnyView(actionsRender($0)) }, body: { AnyView(bodyRender($0)) }
        )
    }

    /// A Highlighter whose actions are built by `actionsRender`.
    public init<Actions: View>(
        _ code: String,
        language: String = "markdown",
        copyable: Bool = true,
        showLanguage: Bool = true,
        variant: HighlighterVariant = .filled,
        shadow: Bool = false,
        wrap: Bool = false,
        actionIconSize: ActionIconSize? = nil,
        fullFeatured: Bool = false,
        allowChangeLanguage: Bool = false,
        collapsible: Bool = true,
        defaultExpand: Bool = true,
        fileName: String? = nil,
        icon: Hugeicon? = nil,
        @ViewBuilder actionsRender: @escaping (HighlighterActionsContext) -> Actions
    ) {
        self.init(
            code, language: language, copyable: copyable, showLanguage: showLanguage, variant: variant,
            shadow: shadow, wrap: wrap, actionIconSize: actionIconSize, fullFeatured: fullFeatured,
            allowChangeLanguage: allowChangeLanguage, collapsible: collapsible, defaultExpand: defaultExpand,
            fileName: fileName, icon: icon, actions: { AnyView(actionsRender($0)) }, body: nil
        )
    }

    /// A Highlighter with its own actions and body.
    public init(
        _ code: String,
        language: String = "markdown",
        copyable: Bool = true,
        showLanguage: Bool = true,
        variant: HighlighterVariant = .filled,
        shadow: Bool = false,
        wrap: Bool = false,
        actionIconSize: ActionIconSize? = nil,
        fullFeatured: Bool = false,
        allowChangeLanguage: Bool = false,
        collapsible: Bool = true,
        defaultExpand: Bool = true,
        fileName: String? = nil,
        icon: Hugeicon? = nil
    ) {
        self.init(
            code, language: language, copyable: copyable, showLanguage: showLanguage, variant: variant,
            shadow: shadow, wrap: wrap, actionIconSize: actionIconSize, fullFeatured: fullFeatured,
            allowChangeLanguage: allowChangeLanguage, collapsible: collapsible, defaultExpand: defaultExpand,
            fileName: fileName, icon: icon, actions: nil, body: nil
        )
    }

    private init(
        _ code: String,
        language: String,
        copyable: Bool,
        showLanguage: Bool,
        variant: HighlighterVariant,
        shadow: Bool,
        wrap: Bool,
        actionIconSize: ActionIconSize?,
        fullFeatured: Bool,
        allowChangeLanguage: Bool,
        collapsible: Bool,
        defaultExpand: Bool,
        fileName: String?,
        icon: Hugeicon?,
        actions: ((HighlighterActionsContext) -> AnyView)?,
        body: ((HighlighterBodyContext) -> AnyView)?
    ) {
        self.code = code.trimmingCharacters(in: .whitespacesAndNewlines)
        self.language = language
        self.copyable = copyable
        self.showLanguage = showLanguage
        self.variant = variant
        self.shadow = shadow
        self.wrap = wrap
        self.actionIconSize = actionIconSize
        self.fullFeatured = fullFeatured
        self.allowChangeLanguage = allowChangeLanguage
        self.collapsible = collapsible
        self.fileName = fileName.flatMap { $0.isEmpty ? nil : $0 }
        self.icon = icon
        actionsRender = actions
        bodyRender = body
        _lang = State(initialValue: language)
        _expanded = State(initialValue: defaultExpand)
    }

    public var body: some View {
        Group {
            if fullFeatured { fullFeaturedLayout } else { simpleLayout }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .clipShape(RoundedRectangle(cornerRadius: HighlighterSurface.radius, style: .continuous))
        // Outside the clip, which would cut its shadow off.
        .background { HighlighterSurface(variant: variant, shadow: shadow) }
        .contentShape(Rectangle())
        .onHover { hovered = $0 }
        .onChange(of: language) { _, new in lang = new }
    }

    // MARK: - Simple

    private var simpleLayout: some View {
        codeBody
            .overlay(alignment: .topTrailing) {
                HStack(spacing: 4) { actions(size: actionIconSize ?? .custom(blockSize: 28, size: 16)) }
                    .padding(8)
                    .opacity(hovered ? 1 : 0)
            }
            .overlay(alignment: .bottomTrailing) {
                if showLanguage, !language.isEmpty {
                    languageTag
                        .padding(8)
                        .opacity(hovered ? 1 : 0)
                        .animation(.linear(duration: 0.1), value: hovered)
                }
            }
    }

    private var languageTag: some View {
        Tag {
            SwiftUI.Text(fileName ?? HighlighterLanguage.displayName(language))
                .font(.system(size: 12, design: .monospaced))
                .foregroundStyle(.textSecondary)
        }
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 4, style: .continuous))
    }

    // MARK: - Full featured

    private var isExpanded: Bool {
        !collapsible || expanded
    }

    private var fullFeaturedLayout: some View {
        VStack(spacing: 0) {
            header
            codeBody
                .frame(height: isExpanded ? nil : 0, alignment: .top)
                .clipped()
                .opacity(isExpanded ? 1 : 0)
                .overlay(alignment: .top) {
                    if isExpanded, variant != .borderless {
                        Rectangle().fill(HighlighterSurface.fillQuaternary).frame(height: 1)
                    }
                }
                .animation(.easeOut(duration: 0.25), value: isExpanded)
        }
    }

    private var header: some View {
        HStack(spacing: 4) {
            headerTitle
            Spacer(minLength: 0)
            HStack(spacing: 4) { actions(size: .small) }
                .opacity(hovered ? 1 : 0)
                .animation(.easeInOut(duration: 0.2), value: hovered)
            if collapsible {
                ActionIcon(icon: isExpanded ? .arrowDown01 : .arrowRight01, size: .small) { expanded.toggle() }
            }
        }
        .padding(.vertical, 4)
        .padding(.horizontal, variant == .borderless ? 0 : 4)
        .contentShape(Rectangle())
        .onTapGesture { if collapsible { expanded.toggle() } }
    }

    @ViewBuilder private var headerTitle: some View {
        if showLanguage {
            if allowChangeLanguage, fileName == nil {
                HighlighterLanguageSelect(language: $lang)
                    .frame(maxWidth: 240)
            } else {
                HStack(spacing: 4) {
                    if let icon {
                        Icon(icon, size: 18)
                    } else {
                        FileTypeIcon(filename: fileName ?? HighlighterLanguage.filename(language), size: 18)
                    }
                    SwiftUI.Text(fileName ?? HighlighterLanguage.displayName(language))
                        .font(.app(size: 13))
                        .foregroundStyle(.textPrimary)
                        .lineLimit(1)
                        .truncationMode(.tail)
                }
                .padding(.horizontal, 8)
                .saturation(hovered ? 1 : 0)
                .opacity(hovered ? 1 : 0.5)
                .animation(.easeInOut(duration: 0.2), value: hovered)
            }
        }
    }

    // MARK: - Shared

    @ViewBuilder private func actions(size: ActionIconSize) -> some View {
        let original = copyable ? CopyButton(content: { [code] in code }, size: size) : nil
        if let actionsRender {
            actionsRender(HighlighterActionsContext(actionIconSize: size, content: code, language: lang, originalNode: original))
        } else if let original {
            original
        }
    }

    @ViewBuilder private var codeBody: some View {
        let original = SyntaxHighlighter(code, language: lang, variant: variant, wrap: wrap)
        if let bodyRender {
            bodyRender(HighlighterBodyContext(content: code, language: lang, originalNode: original))
        } else {
            original
        }
    }
}

/// The surface under a Highlighter: LobeHub UI's filled, outlined or borderless container.
struct HighlighterSurface: View {
    static let radius: CGFloat = 8
    /// LobeHub UI's fillQuaternary: half its fillTertiary.
    static let fillQuaternary = Color.themed { $0.content.controlBackground }.opacity(0.5)

    let variant: HighlighterVariant
    let shadow: Bool
    var fill = Self.fillQuaternary

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: Self.radius, style: .continuous)
        ZStack {
            switch variant {
            case .filled:
                shape.fill(fill)
            case .outlined:
                shape.fill(Color.themed { $0.content.surface })
                shape.strokeBorder(Color.themed { $0.content.controlHover }, lineWidth: 1)
            case .borderless:
                Color.clear
            }
        }
        .background { if shadow { lift(shape) } }
    }

    /// The shadow alone, as CSS draws one: what lies under the surface is cut out, or it would show
    /// through a faint fill.
    private func lift(_ shape: RoundedRectangle) -> some View {
        shape
            .fill(Color.themed { $0.content.border })
            .blur(radius: 3)
            .offset(y: 2)
            .overlay { shape.fill(.inkBlack).blendMode(.destinationOut) }
            .compositingGroup()
            .allowsHitTesting(false)
    }
}
