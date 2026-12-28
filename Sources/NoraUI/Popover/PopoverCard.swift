import SwiftUI
import ThemeKit

/// A popover's card: the content with LobeHub UI's 12-point padding on the elevated background,
/// a hairline ring, a soft shadow and, if asked, an arrow at the trigger.
struct PopoverCard<Content: View>: View {
    let content: Content
    let arrow: Bool
    let model: PopupCardModel
    var padding = PopoverMetrics.padding
    var radius = PopoverMetrics.radius

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        content
            .padding(padding)
            .frame(minWidth: PopoverMetrics.minWidth, alignment: .leading)
            .foregroundStyle(.textPrimary)
            // The shadow is the ground's alone: cast by the whole card, it would fall under every
            // AppKit view on it as well.
            .background {
                shape.fill(Color.themed { $0.window.panel })
                    .shadow(color: Color.themed { $0.ink.black }.opacity(0.12), radius: 8, y: 4)
                    .shadow(color: Color.themed { $0.ink.black }.opacity(0.05), radius: 1, y: 1)
            }
            .overlay(shape.strokeBorder(Color.themed { $0.content.border }, lineWidth: 1))
            .overlay(alignment: PopupArrow.alignment(model.side)) {
                if arrow {
                    PopupArrow(
                        side: model.side,
                        offset: model.arrowOffset,
                        cardSize: model.cardSize,
                        fill: Color.themed { $0.window.panel },
                        stroke: Color.themed { $0.content.border }
                    )
                }
            }
    }
}
