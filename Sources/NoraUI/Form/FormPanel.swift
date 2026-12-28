import SwiftUI

/// Groups of rows whose controls each keep a value of their own, such as a page of settings: a
/// form's look with no `FormModel`. Its rows are divided, and its cards stay open.
///
///     FormPanel {
///         FormGroup("Replies") {
///             FormField(label: "Stream responses") { Switch(isOn: $streams) }
///         }
///     }
public struct FormPanel<Content: View>: View {
    private let look: FormLook
    private let gap: CGFloat
    private let content: Content

    /// - Parameters:
    ///   - variant: How its groups are drawn.
    ///   - layout: Labels beside their controls, or above them.
    ///   - gap: The space between groups.
    ///   - itemMinWidth: The width of the controls beside a label.
    ///   - dividers: A line above every row but a group's first.
    ///   - collapsible: Whether a card with a title folds away when its group does not say.
    public init(
        variant: FormVariant = .filled,
        layout: FormLayout = .horizontal,
        gap: CGFloat = 16,
        itemMinWidth: CGFloat? = nil,
        dividers: Bool = true,
        collapsible: Bool = false,
        @ViewBuilder content: () -> Content
    ) {
        look = FormLook(
            variant: variant, layout: layout, itemMinWidth: itemMinWidth, divides: dividers, collapses: collapsible
        )
        self.gap = gap
        self.content = content()
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: gap) { content }
            .frame(maxWidth: .infinity, alignment: .leading)
            .environment(\.formLook, look)
    }
}

/// A row with a layout of its own, spaced and divided as the fields around it are.
public struct FormRow<Content: View>: View {
    private let divider: Bool
    private let content: Content
    @Environment(\.formLook) private var look

    public init(divider: Bool = false, @ViewBuilder content: () -> Content) {
        self.divider = divider
        self.content = content()
    }

    public var body: some View {
        let row = content.frame(maxWidth: .infinity, alignment: .leading)
        if look.variant == .plain {
            row
        } else {
            row.formRow(look, divider: divider)
        }
    }
}

extension CoordinateSpaceProtocol where Self == NamedCoordinateSpace {
    /// Where a group's rows are laid out.
    static var formRows: NamedCoordinateSpace { .named("ui.form.rows") }
}

extension View {
    /// A form's row: its padding, and the line above it. In a panel every row has the line and the
    /// first in its group hides it, so rows can come and go with no one counting them.
    func formRow(_ look: FormLook, divider: Bool) -> some View {
        padding(.vertical, 16)
            .overlay(alignment: .top) {
                if look.divides {
                    FormDivider().visualEffect { line, row in
                        line.opacity(row.frame(in: .formRows).minY > 0.5 ? 1 : 0)
                    }
                } else if divider {
                    FormDivider(visible: look.variant.isBoxed)
                }
            }
    }
}
