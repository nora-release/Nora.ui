import AppKit
import Hugeicons
import SwiftUI
import ThemeKit

/// The words a `Citation` says, which `texts` replaces, as LobeHub UI's `citation.*` texts.
public struct CitationTexts: Sendable {
    /// The link at the bottom of the card.
    public var openSource: String
    /// The marker's accessible name; `{marker}` is replaced by what the marker shows.
    public var source: String

    public init(openSource: String = "Open source", source: String = "Source {marker}") {
        self.openSource = openSource
        self.source = source
    }
}

/// A source marker such as [1], placed right after the sentence it supports, as LobeHub UI's
/// Citation: resting the pointer on it, or clicking it, opens a card with the source (the `url`'s
/// host and its icon unless `source` is given), the `title`, a `snippet` and an "Open source"
/// link; Escape or a click elsewhere closes it. `label` shows in place of the number. Only `http`
/// and `https` addresses get a link. SwiftUI lays views beside text rather than in it, so it goes
/// after the sentence in a row, or in a wrapping `Flexbox`.
public struct Citation: View {
    private let index: Int
    private let label: String?
    private let title: String?
    private let snippet: String?
    private let source: String?
    private let url: String?
    private let texts: CitationTexts

    @State private var presenter = PopupCardPresenter()
    @State private var isOpen = false
    @State private var isHovered = false

    public init(
        index: Int = 1,
        label: String? = nil,
        title: String? = nil,
        snippet: String? = nil,
        source: String? = nil,
        url: String? = nil,
        texts: CitationTexts = CitationTexts()
    ) {
        self.index = index
        self.label = label
        self.title = title
        self.snippet = snippet
        self.source = source
        self.url = url
        self.texts = texts
    }

    public var body: some View {
        SwiftUI.Button(action: toggle) {
            SwiftUI.Text(verbatim: marker)
                .font(.app(size: 10, weight: .medium, design: .monospaced))
                .foregroundStyle(.textSecondary)
                .padding(.vertical, 2)
                .padding(.horizontal, 5)
                .background(
                    RoundedRectangle(cornerRadius: 4, style: .continuous)
                        .fill(isHovered ? Color.themed { $0.content.controlHover } : Color.themed { $0.content.controlBackground })
                )
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 2)
        .alignmentGuide(.firstTextBaseline) { $0[.bottom] }
        .alignmentGuide(.lastTextBaseline) { $0[.bottom] }
        .accessibilityLabel(texts.source.replacingOccurrences(of: "{marker}", with: marker))
        .background(CitationAnchor(presenter: presenter))
        .onHover { inside in
            isHovered = inside
            if inside { setOpen(true) }
            presenter.triggerHover(inside)
        }
        .onAppear { presenter.onClose = { isOpen = false } }
        .onDisappear { presenter.dismiss() }
    }

    var marker: String { label ?? String(index) }

    private func toggle() {
        setOpen(!isOpen)
    }

    private func setOpen(_ open: Bool) {
        isOpen = open
        guard open else {
            presenter.dismiss()
            return
        }
        presenter.open(AnyView(card), placement: .bottomLeft, gap: CitationMetrics.gap)
    }

    private var card: CitationCard {
        let link = Self.safeURL(url)
        return CitationCard(
            source: source ?? link.flatMap(Self.host),
            iconHost: link.flatMap(Self.host),
            title: title,
            snippet: snippet,
            link: link,
            openSource: texts.openSource
        )
    }

    /// `url`, if it is an `http` or `https` address.
    static func safeURL(_ url: String?) -> URL? {
        guard let url, let parsed = URL(string: url), let scheme = parsed.scheme?.lowercased(),
              scheme == "http" || scheme == "https", parsed.host() != nil else { return nil }
        return parsed
    }

    /// The address's host without `www.`.
    static func host(_ url: URL) -> String? {
        guard let host = url.host() else { return nil }
        return host.hasPrefix("www.") ? String(host.dropFirst(4)) : host
    }
}

enum CitationMetrics {
    static let gap: CGFloat = 6
    static let cardWidth: CGFloat = 280
}

/// The card a citation opens: where it is from, its title, the passage, and a link to it.
struct CitationCard: View {
    let source: String?
    let iconHost: String?
    let title: String?
    let snippet: String?
    let link: URL?
    let openSource: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            if let source, !source.isEmpty {
                HStack(spacing: 6) {
                    if let iconHost { CitationFavicon(host: iconHost) }
                    SwiftUI.Text(verbatim: source)
                }
                .font(.app(size: 12))
                .foregroundStyle(.textTertiary)
            }
            if let title {
                SwiftUI.Text(verbatim: title)
                    .font(.app(size: 14, weight: .medium))
                    .foregroundStyle(.textPrimary)
            }
            if let snippet {
                SwiftUI.Text(verbatim: snippet)
                    .font(.app(size: 12))
                    .foregroundStyle(.textSecondary)
            }
            if let link {
                CitationLink(title: openSource, url: link)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .frame(width: CitationMetrics.cardWidth - 24, alignment: .leading)
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(Color.themed { $0.window.toastBackground }))
        .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).strokeBorder(Color.themed { $0.window.toastStroke }, lineWidth: 1))
        .shadow(color: .black.opacity(0.12), radius: 12, y: 6)
    }
}

/// The "Open source" link, underlined while the pointer is on it.
private struct CitationLink: View {
    let title: String
    let url: URL

    @State private var isHovered = false
    @Environment(\.openURL) private var openURL

    var body: some View {
        SwiftUI.Button { openURL(url) } label: {
            SwiftUI.Text(verbatim: title)
                .font(.app(size: 12))
                .underline(isHovered)
                .foregroundStyle(Color.themed { $0.hue.blue })
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
    }
}

/// The site's own icon, asked of the site itself and of no one else, or a globe until it comes.
private struct CitationFavicon: View {
    let host: String

    var body: some View {
        AsyncImage(url: URL(string: "https://\(host)/favicon.ico")) { phase in
            if let image = phase.image {
                image.resizable().interpolation(.high)
            } else {
                Icon(.globe02, size: 14)
            }
        }
        .frame(width: 16, height: 16)
    }
}

/// Hands the marker's own view to the presenter, which places the card against it.
private struct CitationAnchor: NSViewRepresentable {
    let presenter: PopupCardPresenter

    func makeNSView(context _: Context) -> NSView {
        let view = CitationAnchorView()
        presenter.anchor = view
        return view
    }

    func updateNSView(_ view: NSView, context _: Context) {
        presenter.anchor = view
    }
}

private final class CitationAnchorView: NSView {
    override func hitTest(_: NSPoint) -> NSView? { nil }
}
