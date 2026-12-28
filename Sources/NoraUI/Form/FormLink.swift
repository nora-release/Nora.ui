import AppKit
import SwiftUI

/// What a field and the control in it tell each other: the control is redrawn as its value or its
/// error changes, and says when it loses the focus.
@MainActor
@Observable
final class FormLink {
    fileprivate(set) var revision = 0
    var error: String?
    var isTouched = false
    var isValidating = false
    /// Counts up each time the form wants the control focused.
    private(set) var focusRequest = 0
    /// Set by a control that can be focused; any other is done with as soon as it changes.
    @ObservationIgnored var tracksFocus = false
    @ObservationIgnored var blurred: () -> Void = {}
    @ObservationIgnored weak var anchor: NSView?

    func valueChanged() { revision += 1 }

    func requestFocus() {
        if let anchor { anchor.scrollToVisible(anchor.bounds.insetBy(dx: 0, dy: -48)) }
        focusRequest += 1
    }

    /// How far down its window the field is.
    var top: CGFloat? {
        guard let anchor, let window = anchor.window else { return nil }
        return window.frame.height - anchor.convert(anchor.bounds, to: nil).maxY
    }
}

extension EnvironmentValues {
    /// The form field a control is in.
    @Entry var formLink: FormLink?
    /// Whether it is a cell of a form list's table, where an input shows its frame only in use.
    @Entry var isFormTableCell = false
}

/// Ties a control's focus to the form field it is in.
private struct FormFocus: ViewModifier {
    let focused: FocusState<Bool>.Binding
    @Environment(\.formLink) private var link

    func body(content: Content) -> some View {
        content
            .onAppear { link?.tracksFocus = true }
            .onChange(of: focused.wrappedValue) { _, now in
                guard !now, let link else { return }
                // After what the control itself does then, such as reading a number.
                DispatchQueue.main.async { link.blurred() }
            }
            .onChange(of: link?.focusRequest) { _, _ in focused.wrappedValue = true }
    }
}

extension View {
    func formFocus(_ focused: FocusState<Bool>.Binding) -> some View {
        modifier(FormFocus(focused: focused))
    }
}
