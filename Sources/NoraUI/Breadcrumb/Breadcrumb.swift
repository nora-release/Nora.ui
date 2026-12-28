import Hugeicons
import SwiftUI
import ThemeKit

/// One step of a `Breadcrumb`, as LobeHub UI's `BreadcrumbItem`: a step with an `href` opens it,
/// one with only `onClick` is a button, and one with neither is plain text.
public struct BreadcrumbItem: Identifiable {
    public var key: String?
    public var title: String
    public var href: URL?
    public var onClick: (() -> Void)?

    public init(key: String? = nil, title: String, href: URL? = nil, onClick: (() -> Void)? = nil) {
        self.key = key
        self.title = title
        self.href = href
        self.onClick = onClick
    }

    public var id: String { key ?? title }

    var isLink: Bool { href != nil || onClick != nil }
}

/// A trail of links to the current page, as LobeHub UI's Breadcrumb: the steps run in a line that
/// wraps, a chevron (or `separator`) between them, the last one the page itself, in the primary
/// colour and medium weight; the ones before brighten under the pointer.
public struct Breadcrumb: View {
    private let items: [BreadcrumbItem]
    private let separator: String?
    private let fontSize: CGFloat

    public init(items: [BreadcrumbItem], separator: String? = nil, fontSize: CGFloat = 14) {
        self.items = items
        self.separator = separator
        self.fontSize = fontSize
    }

    public var body: some View {
        Flexbox(horizontal: true, align: .center, gap: 4, wrap: .wrap) {
            ForEach(Array(items.enumerated()), id: \.offset) { index, item in
                let isLast = index == items.count - 1
                HStack(spacing: 4) {
                    BreadcrumbStep(item: item, isCurrent: isLast, fontSize: fontSize)
                    if !isLast { separatorView.accessibilityHidden(true) }
                }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("breadcrumb")
    }

    @ViewBuilder private var separatorView: some View {
        if let separator {
            SwiftUI.Text(verbatim: separator)
                .font(.app(size: fontSize))
                .foregroundStyle(.textQuaternary)
        } else {
            Icon(.arrowRight01, size: 14, color: .textQuaternary)
        }
    }
}

private struct BreadcrumbStep: View {
    let item: BreadcrumbItem
    let isCurrent: Bool
    let fontSize: CGFloat

    @State private var isHovered = false
    @Environment(\.openURL) private var openURL

    var body: some View {
        if item.isLink {
            SwiftUI.Button(action: open) { label }
                .buttonStyle(.plain)
                .onHover { isHovered = $0 }
                .accessibilityAddTraits(isCurrent ? [.isLink, .isSelected] : .isLink)
        } else {
            label.accessibilityAddTraits(isCurrent ? .isSelected : [])
        }
    }

    private var label: some View {
        SwiftUI.Text(verbatim: item.title)
            .font(.app(size: fontSize, weight: isCurrent ? .medium : .regular))
            .foregroundStyle(isCurrent || isHovered ? Color.textPrimary : Color.textTertiary)
            .contentShape(Rectangle())
    }

    private func open() {
        item.onClick?()
        if let href = item.href { openURL(href) }
    }
}
