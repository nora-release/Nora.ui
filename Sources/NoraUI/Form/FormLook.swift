import SwiftUI

public enum FormVariant: String, CaseIterable, Sendable {
    /// Groups under a title and a line, with nothing around them.
    case borderless
    /// Groups on a tinted card.
    case filled
    /// Groups on a bordered card.
    case outlined
    /// A bare column: each label above its control, and groups without a title.
    case plain

    var isBoxed: Bool { self == .filled || self == .outlined }
}

public enum FormLayout: String, CaseIterable, Sendable {
    case horizontal, vertical
}

/// How the form, or the group in it, draws what is inside.
struct FormLook {
    var variant = FormVariant.borderless
    var layout = FormLayout.horizontal
    var itemMinWidth: CGFloat?
    /// The space above the submit footer, where the form itself leaves none.
    var footerGap: CGFloat = 0
    /// Whether every row but a group's first has a line above it, with no `divider` asked for.
    var divides = false
    /// Whether a card with a title folds away when its group does not say.
    var collapses = true
}

extension EnvironmentValues {
    @Entry var formLook = FormLook()
    /// The name of the field a control is in, which it is read out by when it has none of its own.
    @Entry var formFieldLabel: String?
    /// Where a field's control and its error line up: at the end of a row, else at the start.
    @Entry var formControlAlignment = HorizontalAlignment.leading
}

/// A label with its control at the end of the row. A control that takes all the width it is given
/// gets a fixed one, and any other its own.
struct FormRowLayout: Layout {
    var controlWidth: CGFloat?

    static let spacing: CGFloat = 12
    /// As wide as a browser draws a text field.
    static let fieldWidth: CGFloat = 200

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache _: inout Void) -> CGSize {
        guard let (label, control) = sizes(proposal.width, subviews) else { return .zero }
        return CGSize(
            width: proposal.width ?? label.width + Self.spacing + control.width, height: max(label.height, control.height)
        )
    }

    func placeSubviews(in bounds: CGRect, proposal _: ProposedViewSize, subviews: Subviews, cache _: inout Void) {
        guard let (label, control) = sizes(bounds.width, subviews) else { return }
        subviews[0].place(at: CGPoint(x: bounds.minX, y: bounds.midY), anchor: .leading, proposal: .init(label))
        subviews[1].place(at: CGPoint(x: bounds.maxX, y: bounds.midY), anchor: .trailing, proposal: .init(control))
    }

    private func sizes(_ width: CGFloat?, _ subviews: Subviews) -> (label: CGSize, control: CGSize)? {
        guard subviews.count == 2 else { return nil }
        let available = width ?? 640
        let limit = max(0, available - Self.spacing)
        let controlSide = min(controlWidth ?? natural(subviews[1], limit: limit * 0.7), limit)
        let control = subviews[1].sizeThatFits(.init(width: controlSide, height: nil))
        let label = subviews[0].sizeThatFits(.init(width: max(0, limit - controlSide), height: nil))
        return (label, CGSize(width: controlSide, height: control.height))
    }

    private func natural(_ control: LayoutSubview, limit: CGFloat) -> CGFloat {
        let huge: CGFloat = 10000
        let wanted = control.sizeThatFits(.init(width: huge, height: nil)).width
        return wanted >= huge ? min(Self.fieldWidth, limit) : min(wanted, limit)
    }
}

/// The columns of a form list's table, sharing the width by weight, with a narrow one at the end.
struct FormColumnsLayout: Layout {
    let weights: [CGFloat]
    static let spacing: CGFloat = 4
    static let lastWidth: CGFloat = 36

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache _: inout Void) -> CGSize {
        let width = proposal.width ?? 480
        let height = zip(subviews, widths(width)).map { $0.sizeThatFits(.init(width: $1, height: nil)).height }.max() ?? 0
        return CGSize(width: width, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal _: ProposedViewSize, subviews: Subviews, cache _: inout Void) {
        var x = bounds.minX
        for (index, (view, width)) in zip(subviews, widths(bounds.width)).enumerated() {
            if index == weights.count {
                view.place(at: CGPoint(x: x + width / 2, y: bounds.midY), anchor: .center, proposal: .init(width: width, height: nil))
            } else {
                view.place(at: CGPoint(x: x, y: bounds.midY), anchor: .leading, proposal: .init(width: width, height: nil))
            }
            x += width + Self.spacing
        }
    }

    private func widths(_ width: CGFloat) -> [CGFloat] {
        let shared = max(0, width - Self.lastWidth - Self.spacing * CGFloat(weights.count))
        let total = max(weights.reduce(0, +), 0.01)
        return weights.map { shared * $0 / total } + [Self.lastWidth]
    }
}
