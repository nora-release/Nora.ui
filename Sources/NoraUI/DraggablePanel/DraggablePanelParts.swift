import SwiftUI
import ThemeKit

// The parts LobeHub UI composes a DraggablePanel's content from. Its container is a `VStack` without
// spacing here.

/// A panel's heading: a button that folds the panel, the title at the other end, and what goes after it.
public struct DraggablePanelHeader<Extra: View>: View {
    private let title: String?
    private let onCollapse: (() -> Void)?
    private let extra: Extra

    @Environment(\.draggablePanel) private var panel

    /// - Parameters:
    ///   - title: What the panel is called.
    ///   - onCollapse: What the button does in place of folding the panel.
    ///   - extra: What comes after the title.
    public init(_ title: String? = nil, onCollapse: (() -> Void)? = nil, @ViewBuilder extra: () -> Extra = { EmptyView() }) {
        self.title = title
        self.onCollapse = onCollapse
        self.extra = extra()
    }

    public var body: some View {
        HStack(spacing: 8) {
            ActionIcon(icon: .arrowLeft01, title: "Collapse panel", size: .small) {
                if let onCollapse { onCollapse() } else { panel?.toggle() }
            }
            Spacer(minLength: 0)
            if let title {
                SwiftUI.Text(title)
                    .font(.app(size: 14, weight: .medium))
                    .foregroundStyle(.textPrimary)
                    .lineLimit(1)
                    .truncationMode(.tail)
            }
            if Extra.self != EmptyView.self {
                Spacer(minLength: 0)
                extra
            }
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 16)
        .overlay(alignment: .bottom) { DraggablePanelRule() }
    }
}

/// What a panel is for, which scrolls when it is longer than the panel.
public struct DraggablePanelBody<Content: View>: View {
    private let content: Content

    public init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    public var body: some View {
        ScrollArea {
            VStack(alignment: .leading, spacing: 0) { content }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(maxHeight: .infinity)
    }
}

/// A row at a panel's end.
public struct DraggablePanelFooter<Content: View>: View {
    private let content: Content

    public init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    public var body: some View {
        HStack(spacing: 8) { content }
            .padding(.vertical, 8)
            .padding(.horizontal, 16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .overlay(alignment: .top) { DraggablePanelRule() }
    }
}

private struct DraggablePanelRule: View {
    var body: some View {
        Rectangle().fill(Color.themed { $0.content.border }).frame(height: 1)
    }
}
