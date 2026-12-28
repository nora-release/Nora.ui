import Hugeicons
import SwiftUI
import ThemeKit

/// Where a step stands, as LobeHub UI's `StepStatus`.
public enum StepStatus: String, CaseIterable, Sendable {
    case wait, process, finish, error
}

/// Which way the steps run.
public enum StepsOrientation: String, CaseIterable, Sendable {
    case horizontal, vertical
}

/// How each step is marked: a numbered circle, or a small dot.
public enum StepsVariant: String, CaseIterable, Sendable {
    case `default`, dot
}

/// One step of `Steps`, as LobeHub UI's `StepItem`.
public struct StepItem: Identifiable, Sendable {
    public var key: String?
    public var title: String?
    public var description: String?
    /// Shown in the circle in place of the number or the check.
    public var icon: Hugeicon?
    /// Wins over what `current` makes of the step.
    public var status: StepStatus?
    /// A time or date at the end of the title row.
    public var time: String?

    public init(
        key: String? = nil,
        title: String? = nil,
        description: String? = nil,
        icon: Hugeicon? = nil,
        status: StepStatus? = nil,
        time: String? = nil
    ) {
        self.key = key
        self.title = title
        self.description = description
        self.icon = icon
        self.status = status
        self.time = time
    }

    public var id: String { key ?? title ?? "" }
}

/// What `indicatorRender` is told about a step.
public struct StepIndicatorInfo {
    public let index: Int
    public let item: StepItem
    /// `nil` when neither `current` nor the item's `status` sets one.
    public let status: StepStatus?
}

/// A numbered sequence for multi-step flows, or a neutral vertical guide list when no step is
/// current, as LobeHub UI's Steps. With `current`, the steps before it are finished, it is in
/// process and the later ones wait; an item's own `status` wins. Without `current`, every step is
/// a neutral guide step.
public struct Steps: View {
    private let items: [StepItem]
    private let current: Int?
    private let orientation: StepsOrientation
    private let variant: StepsVariant
    private let indicatorRender: ((StepIndicatorInfo) -> AnyView?)?

    public init(
        items: [StepItem],
        current: Int? = nil,
        orientation: StepsOrientation = .horizontal,
        variant: StepsVariant = .default,
        indicatorRender: ((StepIndicatorInfo) -> AnyView?)? = nil
    ) {
        self.items = items
        self.current = current
        self.orientation = orientation
        self.variant = variant
        self.indicatorRender = indicatorRender
    }

    public var body: some View {
        switch orientation {
        case .horizontal: horizontal
        case .vertical: vertical
        }
    }

    /// The steps in a row, a line between each and the next that shares the room left.
    private var horizontal: some View {
        HStack(alignment: .center, spacing: 8) {
            ForEach(Array(items.enumerated()), id: \.offset) { index, item in
                let status = Self.status(index: index, current: current, item: item)
                indicator(item, index: index, status: status)
                if item.title != nil || item.description != nil || item.time != nil {
                    StepBody(item: item, status: status, vertical: false)
                }
                if index < items.count - 1 {
                    Rectangle()
                        .fill(Self.connectorColor(status))
                        .frame(minWidth: 16, maxWidth: .infinity)
                        .frame(height: 1)
                }
            }
        }
        .accessibilityElement(children: .contain)
    }

    /// The steps in a column, a line down from each circle to the next.
    private var vertical: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(items.enumerated()), id: \.offset) { index, item in
                let status = Self.status(index: index, current: current, item: item)
                let isLast = index == items.count - 1
                HStack(alignment: .top, spacing: 12) {
                    indicator(item, index: index, status: status)
                        .padding(.top, variant == .dot ? 8 : 0)
                    StepBody(item: item, status: status, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(.bottom, isLast ? 0 : 18)
                .overlay(alignment: .topLeading) {
                    if !isLast {
                        Rectangle()
                            .fill(Self.connectorColor(status))
                            .frame(width: 1)
                            .frame(maxHeight: .infinity)
                            .padding(.top, variant == .dot ? 20 : 26)
                            .padding(.bottom, 4)
                            .offset(x: variant == .dot ? 3 : 11)
                    }
                }
                .accessibilityAddTraits(index == current ? .isSelected : [])
            }
        }
        .accessibilityElement(children: .contain)
    }

    @ViewBuilder
    private func indicator(_ item: StepItem, index: Int, status: StepStatus?) -> some View {
        if variant == .dot {
            Circle()
                .fill(status == .process || status == .finish ? Color.themed { $0.content.primary } : Color.textQuaternary)
                .frame(width: 7, height: 7)
        } else {
            StepCircle(status: status) {
                if let icon = item.icon {
                    Icon(icon, size: 14, color: StepColors.indicator(status))
                } else if let custom = indicatorRender?(StepIndicatorInfo(index: index, item: item, status: status)) {
                    custom
                } else if status == .finish {
                    Icon(.tick02, size: 12, color: StepColors.indicator(status))
                } else {
                    SwiftUI.Text(verbatim: "\(index + 1)")
                        .font(.app(size: 12, weight: .medium).monospacedDigit())
                        .foregroundStyle(StepColors.indicator(status))
                }
            }
        }
    }

    /// The step's status: its own, else from where it stands against `current`.
    static func status(index: Int, current: Int?, item: StepItem) -> StepStatus? {
        if let status = item.status { return status }
        guard let current else { return nil }
        if index < current { return .finish }
        return index == current ? .process : .wait
    }

    static func connectorColor(_ status: StepStatus?) -> Color {
        status == .finish ? Color.themed { $0.content.primary } : Color.themed { $0.content.divider }
    }
}

/// The 22 pt circle that marks a step, filled while it is in process.
private struct StepCircle<Content: View>: View {
    let status: StepStatus?
    @ViewBuilder let content: Content

    var body: some View {
        content
            .frame(width: 22, height: 22)
            .background(Circle().fill(status == .process ? Color.themed { $0.content.primary } : Color.clear))
            .overlay(Circle().strokeBorder(border, lineWidth: 1))
    }

    private var border: Color {
        switch status {
        case .process, .finish: Color.themed { $0.content.primary }
        case .error: Color.themed { $0.status.error }
        case .wait, nil: Color.themed { $0.content.border }
        }
    }
}

/// The colour of what a step's circle holds, by its status.
enum StepColors {
    static func indicator(_ status: StepStatus?) -> Color {
        switch status {
        case .process: .onAccent
        case .finish: Color.themed { $0.content.primary }
        case .error: Color.themed { $0.status.error }
        case .wait: .textTertiary
        case nil: .textSecondary
        }
    }
}

/// A step's title, with its time at the end of the row, and its description under them.
private struct StepBody: View {
    let item: StepItem
    let status: StepStatus?
    let vertical: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            if let time = item.time {
                HStack(alignment: .firstTextBaseline, spacing: 12) {
                    title ?? AnyView(EmptyView())
                    Spacer(minLength: 0)
                    SwiftUI.Text(verbatim: time)
                        .font(.app(size: 12).monospacedDigit())
                        .foregroundStyle(.textTertiary)
                        .fixedSize()
                }
            } else if let title {
                title
            }
            if let description = item.description {
                SwiftUI.Text(verbatim: description)
                    .font(.app(size: 13))
                    .foregroundStyle(.textSecondary)
                    .lineSpacing(3)
                    .fixedSize(horizontal: false, vertical: vertical)
            }
        }
    }

    private var title: AnyView? {
        guard let text = item.title else { return nil }
        return AnyView(
            SwiftUI.Text(verbatim: text)
                .font(.app(size: 14, weight: status == .process ? .medium : .regular))
                .foregroundStyle(Self.titleColor(status))
                .lineLimit(vertical ? nil : 1)
                .fixedSize(horizontal: !vertical, vertical: vertical)
                .frame(minHeight: 22)
        )
    }

    static func titleColor(_ status: StepStatus?) -> Color {
        switch status {
        case .wait: .textTertiary
        case .error: Color.themed { $0.status.error }
        case .process, .finish, nil: .textPrimary
        }
    }
}
