import SwiftUI
import ThemeKit

/// What a tooltip shows: its title, and a hotkey after it.
struct TooltipContent {
    var title: AnyView
    var hotkey: String?
    var arrow: Bool
    var placement: TooltipPlacement
}

/// The card a tooltip floats: the title in a small label face on the elevated surface, with the
/// hotkey's keys after it and an arrow to the trigger when asked.
struct TooltipCard: View {
    let content: TooltipContent

    var body: some View {
        HStack(spacing: 6) {
            content.title
                .font(.app(size: 12))
                .foregroundStyle(.textPrimary)
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
            if let hotkey = content.hotkey {
                Hotkey(hotkey, compact: true)
            }
        }
        .lineSpacing(2)
        .padding(.vertical, 4)
        .padding(.horizontal, 8)
    }
}

/// A shown card: its surface, border and shadow, the arrow on the side it ended on, and how it
/// eases in and out.
struct TooltipBubble: View {
    let model: TooltipBubbleModel

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 6, style: .continuous)
        TooltipCard(content: model.content)
            .id(model.contentID)
            .transition(.asymmetric(
                insertion: .opacity.combined(with: .offset(x: 0, y: 0)).animation(.easeOut(duration: 0.16).delay(0.06)),
                removal: .opacity.animation(.easeIn(duration: 0.12))
            ))
            .frame(width: model.size.width, height: model.size.height, alignment: .leading)
            .background(shape.fill(Color.themed { $0.window.toastBackground }))
            .overlay(shape.strokeBorder(Color.themed { $0.window.toastStroke }, lineWidth: 1))
            .overlay(alignment: PopupArrow.alignment(model.side)) {
                if model.content.arrow { arrow }
            }
            .shadow(color: Color.themed { $0.ink.black }.opacity(0.12), radius: 6, y: 3)
            .shadow(color: Color.themed { $0.ink.black }.opacity(0.05), radius: 1, y: 1)
            .scaleEffect(model.isShown ? 1 : 0.97, anchor: growAnchor)
            .offset(model.isShown ? .zero : entryOffset)
            .opacity(model.isShown ? 1 : 0)
            .padding(TooltipMetrics.margin)
    }

    private var arrow: some View {
        PopupArrow(
            side: model.side,
            offset: model.arrowOffset,
            cardSize: model.size,
            fill: Color.themed { $0.window.toastBackground },
            stroke: Color.themed { $0.window.toastStroke }
        )
    }

    private var growAnchor: UnitPoint {
        switch model.side {
        case .top: .bottom
        case .bottom: .top
        case .left: .trailing
        case .right: .leading
        }
    }

    /// It rises 3 pt toward the side it opens on.
    private var entryOffset: CGSize {
        switch model.side {
        case .top: CGSize(width: 0, height: 3)
        case .bottom: CGSize(width: 0, height: -3)
        case .left: CGSize(width: 3, height: 0)
        case .right: CGSize(width: -3, height: 0)
        }
    }
}
