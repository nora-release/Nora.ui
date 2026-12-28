import Hugeicons
import SwiftUI
import ThemeKit

/// Words of your own for a form's footer.
public struct FormSubmitFooterTexts: Hashable, Sendable {
    public var submit: String
    public var reset: String
    public var unsaved: String

    public init(submit: String = "Submit", reset: String = "Reset", unsaved: String = "Unsaved changes") {
        self.submit = submit
        self.reset = reset
        self.unsaved = unsaved
    }
}

/// A form's submit button, with a reset button and a note while there is something unsaved.
///
/// Put it last in the form. A `float` one is a pill that comes up once something is changed: lay it
/// over what the form scrolls in, and give it the form.
///
///     ScrollView { Form(form) { … } }
///         .overlay(alignment: .bottom) { FormSubmitFooter(form: form, float: true) }
public struct FormSubmitFooter<Content: View>: View {
    private let given: FormStatus?
    private let float: Bool
    private let enableReset: Bool
    private let submitDisabled: Bool
    private let texts: FormSubmitFooterTexts
    private let onReset: (() -> Void)?
    private let content: Content

    @Environment(\.formStatus) private var surrounding
    @Environment(\.formLook) private var look
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// - Parameters:
    ///   - enableReset: Offers a reset while there is something unsaved.
    ///   - submitDisabled: Greys the submit button out.
    ///   - texts: Words of your own.
    ///   - onReset: Called after the form went back.
    ///   - content: Before the buttons.
    public init(
        enableReset: Bool = true,
        submitDisabled: Bool = false,
        texts: FormSubmitFooterTexts = FormSubmitFooterTexts(),
        onReset: (() -> Void)? = nil,
        @ViewBuilder content: () -> Content
    ) {
        given = nil
        float = false
        self.enableReset = enableReset
        self.submitDisabled = submitDisabled
        self.texts = texts
        self.onReset = onReset
        self.content = content()
    }

    /// A footer outside its form.
    public init<Values>(
        form: FormModel<Values>,
        float: Bool = false,
        enableReset: Bool = true,
        submitDisabled: Bool = false,
        texts: FormSubmitFooterTexts = FormSubmitFooterTexts(),
        onReset: (() -> Void)? = nil,
        @ViewBuilder content: () -> Content
    ) {
        given = form.status
        self.float = float
        self.enableReset = enableReset
        self.submitDisabled = submitDisabled
        self.texts = texts
        self.onReset = onReset
        self.content = content()
    }

    public var body: some View {
        if let status = given ?? surrounding {
            if float {
                pill(status)
            } else if look.variant == .plain {
                HStack(spacing: 8) {
                    content
                    if enableReset {
                        resetButton(status, variant: .outline)
                        submitButton(status)
                    } else {
                        submitButton(status, block: true)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .trailing)
            } else {
                row(status, showsChanges: status.isDirty)
                    .frame(maxWidth: .infinity, alignment: .trailing)
                    .padding(.top, look.footerGap)
            }
        }
    }

    private func row(_ status: FormStatus, showsChanges: Bool) -> some View {
        HStack(spacing: 8) {
            if showsChanges {
                HStack(spacing: 8) {
                    Icon(.informationCircle, size: 12, color: .textTertiary)
                    SwiftUI.Text(verbatim: texts.unsaved).font(.app(size: 12)).foregroundStyle(.textTertiary).fixedSize()
                }
                .padding(.leading, 8)
                .padding(.trailing, float ? 16 : 4)
            }
            content
            if enableReset, showsChanges { resetButton(status, variant: .secondary) }
            submitButton(status)
        }
    }

    private func pill(_ status: FormStatus) -> some View {
        row(status, showsChanges: true)
            .padding(8)
            .background(Capsule().fill(Color.themed { $0.content.surface }))
            .overlay(Capsule().strokeBorder(Color.themed { $0.label.separator }, lineWidth: 1))
            .shadow(color: Color.themed { $0.ink.black }.opacity(0.14), radius: 14, y: 6)
            .padding(.bottom, 24)
            .opacity(status.isDirty ? 1 : 0)
            .offset(y: status.isDirty || reduceMotion ? 0 : 20)
            .animation(.easeOut(duration: 0.1), value: status.isDirty)
            .allowsHitTesting(status.isDirty)
            .accessibilityHidden(!status.isDirty)
    }

    private func resetButton(_ status: FormStatus, variant: ButtonVariant) -> some View {
        NoraUI.Button(texts.reset, variant: variant, shape: float ? .round : .default) {
            status.reset()
            onReset?()
        }
    }

    private func submitButton(_ status: FormStatus, block: Bool = false) -> some View {
        NoraUI.Button(
            texts.submit, variant: .primary, shape: float ? .round : .default,
            disabled: submitDisabled, loading: status.isSubmitting, block: block, action: status.submit
        )
    }
}

extension FormSubmitFooter where Content == EmptyView {
    public init(
        enableReset: Bool = true,
        submitDisabled: Bool = false,
        texts: FormSubmitFooterTexts = FormSubmitFooterTexts(),
        onReset: (() -> Void)? = nil
    ) {
        self.init(enableReset: enableReset, submitDisabled: submitDisabled, texts: texts, onReset: onReset) { EmptyView() }
    }

    public init<Values>(
        form: FormModel<Values>,
        float: Bool = false,
        enableReset: Bool = true,
        submitDisabled: Bool = false,
        texts: FormSubmitFooterTexts = FormSubmitFooterTexts(),
        onReset: (() -> Void)? = nil
    ) {
        self.init(
            form: form, float: float, enableReset: enableReset, submitDisabled: submitDisabled, texts: texts, onReset: onReset
        ) { EmptyView() }
    }
}

/// A form's own buttons, at its end.
public struct FormFooter<Content: View>: View {
    private let content: Content
    @Environment(\.formLook) private var look

    public init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    public var body: some View {
        HStack(spacing: 8) { content }
            .frame(maxWidth: .infinity, alignment: .trailing)
            .padding(.top, look.footerGap)
    }
}
