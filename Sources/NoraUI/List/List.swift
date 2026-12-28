import Hugeicons
import SwiftUI
import ThemeKit

/// A list of selectable rows with icons or avatars, descriptions, trailing extras, hover actions
/// and dividers, as LobeHub UI's List: a menu, a navigation list, or with `interactive: .auto` or
/// `false` a list of content. With `selectable`, clicking a row makes it active; bind `activeKey`
/// to hold it yourself (nil for none). With `glide` the rows share one hover layer that slides
/// between them. `marker` draws bullets or numbers (from `start`), `connector` a line down the
/// rows' start edge, and `direction: .horizontal` lays them in a row that scrolls sideways. This
/// is not SwiftUI's `List`, which this module's code names `SwiftUI.List`.
public struct List: View {
    private let items: [ListEntry]
    private let activeKey: Binding<String?>?
    private let onActiveChange: ((String) -> Void)?
    private let onClick: ((ListClickInfo) -> Void)?
    private let options: Options

    @State private var ownKey: String?

    struct Options {
        var selectable: Bool
        var compact: Bool
        var connector: ListConnector
        var direction: ListDirection
        var extraPlacement: ListExtraPlacement
        var extraRender: ((ListExtraRenderInfo) -> String?)?
        var glide: Bool
        var interactive: ListInteractive
        var marker: ListMarker
        var maxMarkerSize: CGFloat?
        var start: Int
        var variant: ListVariant
    }

    public init(
        items: [ListEntry],
        selectable: Bool = false,
        activeKey: Binding<String?>? = nil,
        defaultActiveKey: String? = nil,
        onActiveChange: ((String) -> Void)? = nil,
        onClick: ((ListClickInfo) -> Void)? = nil,
        interactive: ListInteractive = .on,
        glide: Bool = false,
        compact: Bool = false,
        variant: ListVariant = .borderless,
        marker: ListMarker = .none,
        start: Int = 1,
        maxMarkerSize: CGFloat? = nil,
        connector: ListConnector = .none,
        direction: ListDirection = .vertical,
        extraPlacement: ListExtraPlacement = .end,
        extraRender: ((ListExtraRenderInfo) -> String?)? = nil
    ) {
        self.items = items
        self.activeKey = activeKey
        self.onActiveChange = onActiveChange
        self.onClick = onClick
        options = Options(
            selectable: selectable, compact: compact, connector: connector, direction: direction,
            extraPlacement: extraPlacement, extraRender: extraRender, glide: glide, interactive: interactive,
            marker: marker, maxMarkerSize: maxMarkerSize, start: start, variant: variant
        )
        _ownKey = State(initialValue: defaultActiveKey)
    }

    public var body: some View {
        framed
            .accessibilityElement(children: .contain)
    }

    @ViewBuilder private var framed: some View {
        switch options.variant {
        case .borderless:
            rows
        case .filled:
            rows
                .padding(4)
                .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(Color.themed { $0.content.controlBackground }.opacity(0.5)))
        case .outlined:
            rows
                .padding(4)
                .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).strokeBorder(Color.themed { $0.content.divider }, lineWidth: 1))
        }
    }

    @ViewBuilder private var rows: some View {
        if options.direction == .horizontal {
            ScrollView(.horizontal, showsIndicators: false) {
                GlideHighlight(disabled: !options.glide) {
                    HStack(spacing: 2) { entries }
                }
            }
        } else {
            GlideHighlight(disabled: !options.glide) {
                VStack(alignment: .leading, spacing: 2) { entries }
            }
        }
    }

    private var entries: some View {
        ForEach(Array(numbered.enumerated()), id: \.offset) { _, entry in
            switch entry {
            case .divider:
                Rectangle()
                    .fill(Color.themed { $0.content.divider })
                    .frame(width: options.direction == .horizontal ? 1 : nil, height: options.direction == .horizontal ? nil : 1)
                    .frame(maxWidth: options.direction == .horizontal ? nil : .infinity, maxHeight: options.direction == .horizontal ? 20 : nil)
                    .padding(options.direction == .horizontal ? .horizontal : .vertical, 4)
            case let .row(item, key, number):
                HStack(alignment: .center, spacing: 0) {
                    if let bullet = nativeMarker(item, number: number) {
                        SwiftUI.Text(verbatim: bullet)
                            .font(.app(size: 14).monospacedDigit())
                            .foregroundStyle(.textSecondary)
                            .frame(width: 21, alignment: .leading)
                            .accessibilityHidden(true)
                    }
                    ListRow(item: item, extra: extra(item), style: style(item, key: key)) {
                        select(item, key: key)
                    }
                }
            }
        }
    }

    // MARK: Rows

    /// The entries with each row's key and its place among the rows, which numbers count.
    var numbered: [ListNumberedEntry] {
        var rowIndex = 0
        return items.enumerated().map { index, entry in
            switch entry {
            case .divider:
                return .divider
            case let .item(item):
                defer { rowIndex += 1 }
                return .row(item, key: item.key ?? "\(index)", number: options.start + rowIndex)
            }
        }
    }

    private var currentKey: String? { activeKey?.wrappedValue ?? (activeKey == nil ? ownKey : nil) }

    private func nativeMarker(_ item: ListItem, number: Int) -> String? {
        guard options.direction == .vertical, item.marker == nil else { return nil }
        switch options.marker {
        case .bullet: return "•"
        case .number: return "\(number)."
        case .rich, .none: return nil
        }
    }

    func isInteractive(_ item: ListItem) -> Bool {
        switch options.interactive {
        case .on: true
        case .off: false
        case .auto: !item.disabled && (options.selectable || onClick != nil || item.onClick != nil || item.href != nil)
        }
    }

    private func extra(_ item: ListItem) -> String? {
        guard let render = options.extraRender else { return item.extra ?? item.value }
        return render(ListExtraRenderInfo(interactive: isInteractive(item), item: item))
    }

    private func style(_ item: ListItem, key: String) -> ListRowStyle {
        ListRowStyle(
            active: currentKey == key,
            compact: options.compact,
            connector: options.connector == .solid,
            extraPlacement: options.extraPlacement,
            glide: options.glide,
            interactive: isInteractive(item),
            markerSize: item.markerSize ?? options.maxMarkerSize
        )
    }

    private func select(_ item: ListItem, key: String) {
        guard !item.disabled else { return }
        let info = ListClickInfo(item: item, key: key)
        item.onClick?(info)
        onClick?(info)
        guard options.selectable, key != currentKey else { return }
        if let activeKey { activeKey.wrappedValue = key } else { ownKey = key }
        onActiveChange?(key)
    }
}

/// An entry with what the list worked out for it.
enum ListNumberedEntry {
    case divider
    case row(ListItem, key: String, number: Int)
}
