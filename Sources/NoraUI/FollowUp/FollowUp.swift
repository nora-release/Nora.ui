import SwiftUI
import ThemeKit

/// One suggested next prompt, as LobeHub UI's `FollowUpItem`: a string literal is both the pill's
/// text and the message it sends.
public struct FollowUpItem: Sendable, Hashable, ExpressibleByStringLiteral {
    public var key: String?
    /// The pill's text.
    public var label: String
    /// The message sent when the pill is clicked, `label` when there is none.
    public var message: String?

    public init(key: String? = nil, label: String, message: String? = nil) {
        self.key = key
        self.label = label
        self.message = message
    }

    public init(stringLiteral value: String) {
        self.init(label: value, message: value)
    }

    var sends: String { message ?? label }
}

/// Suggested next prompts shown as pills under an answer, as LobeHub UI's FollowUp: clicking one
/// hands its message to `onFollowUp`, with the item and its index, to send as the next turn. Put
/// two to four short ones at the end of an answer; with none it shows nothing.
public struct FollowUp: View {
    private let items: [FollowUpItem]
    private let title: String?
    private let onFollowUp: (String, FollowUpItem, Int) -> Void

    public init(
        items: [FollowUpItem],
        title: String? = nil,
        onFollowUp: @escaping (_ message: String, _ item: FollowUpItem, _ index: Int) -> Void = { _, _, _ in }
    ) {
        self.items = items
        self.title = title
        self.onFollowUp = onFollowUp
    }

    public var body: some View {
        if !items.isEmpty {
            Flexbox(align: .start, gap: 8) {
                if let title {
                    SwiftUI.Text(verbatim: title)
                        .font(.app(size: 12))
                        .foregroundStyle(.textTertiary)
                }
                Flexbox(horizontal: true, gap: 8, wrap: .wrap) {
                    ForEach(Array(items.enumerated()), id: \.offset) { index, item in
                        FollowUpPill(label: item.label) { onFollowUp(item.sends, item, index) }
                    }
                }
            }
        }
    }
}

/// A bordered pill that fills in while the pointer is on it.
private struct FollowUpPill: View {
    let label: String
    let action: () -> Void

    @State private var isHovered = false

    var body: some View {
        SwiftUI.Button(action: action) {
            SwiftUI.Text(verbatim: label)
                .font(.app(size: 14))
                .foregroundStyle(.textPrimary)
                .multilineTextAlignment(.leading)
                .padding(.vertical, 4)
                .padding(.horizontal, 12)
                .background(CrossfadeFill(shape: Capsule(), tint: Color.themed { $0.content.controlBackground }, showsTint: isHovered))
                .overlay(Capsule().strokeBorder(Color.themed { $0.content.border }, lineWidth: 1))
                .contentShape(Capsule())
                .animation(.easeOut(duration: 0.15), value: isHovered)
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
    }
}
