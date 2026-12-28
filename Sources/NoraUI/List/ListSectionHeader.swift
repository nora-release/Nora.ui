import Hugeicons
import SwiftUI
import ThemeKit

/// The heading of a part of a dense list that folds away: an arrow that turns, the title, how
/// many rows it has, then facts of your own and actions that show while the pointer is on it.
public struct ListSectionHeader<Extra: View, Actions: View>: View {
    private let title: String
    private let count: Int?
    private let expanded: Bool
    private let onToggle: () -> Void
    private let extra: Extra
    private let actions: Actions

    public init(
        _ title: String,
        count: Int? = nil,
        expanded: Bool,
        onToggle: @escaping () -> Void,
        @ViewBuilder extra: () -> Extra = { EmptyView() },
        @ViewBuilder actions: () -> Actions = { EmptyView() }
    ) {
        self.title = title
        self.count = count
        self.expanded = expanded
        self.onToggle = onToggle
        self.extra = extra()
        self.actions = actions()
    }

    public var body: some View {
        ListCustomRow(onClick: onToggle) { _ in
            Icon(.chevronRight, size: 14, color: .textTertiary)
                .rotationEffect(.degrees(expanded ? 90 : 0))
                .animation(CollapsibleMotion.ease, value: expanded)
                .accessibilityHidden(true)
            SwiftUI.Text(verbatim: title)
                .font(.app(size: 13, weight: .medium))
                .foregroundStyle(.textPrimary)
                .lineLimit(1)
            if let count {
                Tag("\(count)", size: .small)
            }
            Spacer(minLength: 4)
            extra
        } actions: {
            actions
        }
        .accessibilityElement(children: .contain)
        .accessibilityValue(expanded ? "Expanded" : "Collapsed")
    }
}
