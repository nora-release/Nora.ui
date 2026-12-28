import Hugeicons
import SwiftUI
import ThemeKit

/// A form after LobeHub UI's: groups of labelled fields bound to a `FormModel`, which checks them
/// and keeps what was changed. Return in a text field submits it.
public struct Form<Values: Equatable, Content: View>: View {
    private let form: FormModel<Values>
    private let variant: FormVariant
    private let layout: FormLayout
    private let gap: CGFloat?
    private let itemMinWidth: CGFloat?
    private let submitsOnReturn: Bool
    private let onValuesChange: (@MainActor (Set<PartialKeyPath<Values>>, Values) -> Void)?
    private let onSubmit: (@MainActor (Values) async -> Void)?
    private let content: Content

    /// - Parameters:
    ///   - form: The values, kept by you in `@State`.
    ///   - variant: How its groups are drawn.
    ///   - layout: Labels beside their controls, or above them.
    ///   - gap: The space between groups; nil is 48 when borderless, none when vertical, else 16.
    ///   - itemMinWidth: The width of the controls beside a label.
    ///   - submitsOnReturn: Whether Return in a text field submits it.
    ///   - onSubmit: Called with the values once nothing is wrong with them. The form is submitting
    ///     until it returns, and then no longer counts as changed.
    ///   - onValuesChange: Called after the person's edits with the fields changed and all values.
    public init(
        _ form: FormModel<Values>,
        variant: FormVariant = .borderless,
        layout: FormLayout = .horizontal,
        gap: CGFloat? = nil,
        itemMinWidth: CGFloat? = nil,
        submitsOnReturn: Bool = true,
        onSubmit: (@MainActor (Values) async -> Void)? = nil,
        onValuesChange: (@MainActor (Set<PartialKeyPath<Values>>, Values) -> Void)? = nil,
        @ViewBuilder content: () -> Content
    ) {
        self.form = form
        self.variant = variant
        self.layout = layout
        self.gap = gap
        self.itemMinWidth = itemMinWidth
        self.submitsOnReturn = submitsOnReturn
        self.onValuesChange = onValuesChange
        self.onSubmit = onSubmit
        self.content = content()
    }

    public var body: some View {
        form.onSubmit = onSubmit
        form.onValuesChange = onValuesChange
        return VStack(alignment: .leading, spacing: spacing) { content }
            .frame(maxWidth: .infinity, alignment: .leading)
            .environment(form)
            .environment(\.formStatus, form.status)
            .environment(\.formLook, FormLook(
                variant: variant, layout: layout, itemMinWidth: itemMinWidth, footerGap: spacing == 0 ? 16 : 0
            ))
            .onSubmit { if submitsOnReturn { form.status.submit() } }
    }

    private var spacing: CGFloat {
        if let gap { return gap }
        if variant == .plain { return 16 }
        if layout == .vertical { return 0 }
        return variant == .borderless ? 48 : 16
    }
}

/// A titled group of a form's fields. A card's folds away unless told not to.
public struct FormGroup<Extra: View, Content: View>: View {
    private let title: String?
    private let desc: String?
    private let icon: Hugeicon?
    private let variant: FormVariant?
    private let collapsible: Bool?
    private let active: Binding<Bool>?
    private let onCollapse: ((Bool) -> Void)?
    private let extra: Extra
    private let content: Content

    @State private var own: Bool
    @Environment(\.formLook) private var look
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// - Parameters:
    ///   - title: The group's name.
    ///   - desc: A line under it.
    ///   - icon: Before the title.
    ///   - variant: How it is drawn; nil is as its form.
    ///   - collapsible: Whether it folds away; nil is for a card only. Fields folded away are not
    ///     checked by their own rules, only by the form's schema.
    ///   - defaultActive: Whether it starts open.
    ///   - active: Whether it is open, kept by you.
    ///   - onCollapse: Called as it opens or folds away.
    ///   - extra: At the end of the title's row.
    public init(
        _ title: String? = nil,
        desc: String? = nil,
        icon: Hugeicon? = nil,
        variant: FormVariant? = nil,
        collapsible: Bool? = nil,
        defaultActive: Bool = true,
        active: Binding<Bool>? = nil,
        onCollapse: ((Bool) -> Void)? = nil,
        @ViewBuilder content: () -> Content,
        @ViewBuilder extra: () -> Extra
    ) {
        self.title = title
        self.desc = desc
        self.icon = icon
        self.variant = variant
        self.collapsible = collapsible
        self.active = active
        self.onCollapse = onCollapse
        self.content = content()
        self.extra = extra()
        _own = State(initialValue: defaultActive)
    }

    public var body: some View {
        if resolved == .plain {
            VStack(alignment: .leading, spacing: 16) { content }
        } else {
            card.environment(\.formLook, inner)
        }
    }

    private var resolved: FormVariant { variant ?? look.variant }

    private var inner: FormLook {
        var inner = look
        inner.variant = resolved
        return inner
    }

    private var canCollapse: Bool { title != nil && (collapsible ?? (resolved.isBoxed && look.collapses)) }

    private var isOpen: Bool { !canCollapse || (active?.wrappedValue ?? own) }

    @ViewBuilder private var card: some View {
        let stack = VStack(alignment: .leading, spacing: 0) {
            if title != nil { header }
            if isOpen { fields.transition(.opacity) }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        if resolved.isBoxed {
            let shape = RoundedRectangle(cornerRadius: 12, style: .continuous)
            stack
                .clipShape(shape)
                .background(shape.fill(resolved == .filled ? cardTint : .themed { $0.content.surface }))
                .overlay {
                    if resolved == .outlined { shape.strokeBorder(Color.themed { $0.content.controlHover }, lineWidth: 1) }
                }
        } else {
            stack
        }
    }

    private var cardTint: Color {
        colorScheme == .dark ? .themed { $0.content.layoutBackground } : .themed { $0.content.controlBackground }.opacity(0.5)
    }

    private var header: some View {
        HStack(spacing: 12) {
            if canCollapse {
                SwiftUI.Button(action: toggle) {
                    HStack(spacing: 12) {
                        titles
                        Icon(.chevronDown, size: 16, color: .textTertiary)
                            .rotationEffect(.degrees(isOpen ? 180 : 0))
                        Spacer(minLength: 0)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .onHover { $0 ? NSCursor.pointingHand.push() : NSCursor.pop() }
                .accessibilityValue(isOpen ? "Expanded" : "Collapsed")
            } else {
                titles
                Spacer(minLength: 0)
            }
            extra
        }
        .padding(resolved.isBoxed ? .all : .bottom, 16)
        .overlay(alignment: .bottom) {
            if !resolved.isBoxed { FormDivider() }
        }
    }

    private var titles: some View {
        HStack(spacing: 8) {
            let size: CGFloat = resolved.isBoxed ? 16 : 18
            if let icon { Icon(icon, size: .points(size)) }
            VStack(alignment: .leading, spacing: 2) {
                SwiftUI.Text(verbatim: title ?? "").font(.app(size: size, weight: .bold))
                if let desc {
                    SwiftUI.Text(verbatim: desc)
                        .font(.app(size: 12))
                        .foregroundStyle(.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .foregroundStyle(.textPrimary)
    }

    @ViewBuilder private var fields: some View {
        let stack = VStack(alignment: .leading, spacing: 0) { content }
            .frame(maxWidth: .infinity, alignment: .leading)
            .coordinateSpace(.formRows)
            .padding(.horizontal, resolved.isBoxed ? 16 : 0)
        if resolved == .filled {
            let shape = RoundedRectangle(cornerRadius: 8, style: .continuous)
            stack
                .background {
                    shape.fill(Color.themed { $0.content.surface })
                        .shadow(color: colorScheme == .dark ? .clear : .themed { $0.ink.black }.opacity(0.08), radius: 2, y: 1)
                }
                .overlay { shape.strokeBorder(Color.themed { $0.content.controlHover }, lineWidth: 1) }
                .padding(title == nil ? .all : [.horizontal, .bottom], 3)
        } else {
            stack
        }
    }

    private func toggle() {
        let next = !isOpen
        withAnimation(reduceMotion ? nil : .easeOut(duration: 0.2)) {
            if let active { active.wrappedValue = next } else { own = next }
        }
        onCollapse?(next)
    }
}

extension FormGroup where Extra == EmptyView {
    public init(
        _ title: String? = nil,
        desc: String? = nil,
        icon: Hugeicon? = nil,
        variant: FormVariant? = nil,
        collapsible: Bool? = nil,
        defaultActive: Bool = true,
        active: Binding<Bool>? = nil,
        onCollapse: ((Bool) -> Void)? = nil,
        @ViewBuilder content: () -> Content
    ) {
        self.init(
            title, desc: desc, icon: icon, variant: variant, collapsible: collapsible, defaultActive: defaultActive,
            active: active, onCollapse: onCollapse, content: content, extra: { EmptyView() }
        )
    }
}

/// Fields together with no title.
public struct FormFlatGroup<Content: View>: View {
    private let variant: FormVariant?
    private let content: Content
    @Environment(\.formLook) private var look

    public init(variant: FormVariant? = nil, @ViewBuilder content: () -> Content) {
        self.variant = variant
        self.content = content()
    }

    public var body: some View {
        let variant = variant ?? look.variant
        let shape = RoundedRectangle(cornerRadius: 12, style: .continuous)
        VStack(alignment: .leading, spacing: variant == .plain ? 16 : 0) { content }
            .frame(maxWidth: .infinity, alignment: .leading)
            .coordinateSpace(.formRows)
            .padding(.horizontal, variant.isBoxed ? 16 : 0)
            .background {
                if variant == .filled {
                    shape.fill(Color.themed { $0.content.controlBackground }.opacity(0.5))
                } else if variant == .outlined {
                    shape.fill(Color.themed { $0.content.surface })
                    shape.strokeBorder(Color.themed { $0.content.controlHover }, lineWidth: 1)
                }
            }
            .environment(\.formLook, inner(variant))
    }

    private func inner(_ variant: FormVariant) -> FormLook {
        var inner = look
        inner.variant = variant
        return inner
    }
}

/// The line between two fields.
public struct FormDivider: View {
    private let visible: Bool

    public init(visible: Bool = true) {
        self.visible = visible
    }

    public var body: some View {
        Rectangle()
            .fill(Color.themed { $0.label.separator })
            .frame(height: 1)
            .opacity(visible ? 1 : 0)
            .accessibilityHidden(true)
    }
}
