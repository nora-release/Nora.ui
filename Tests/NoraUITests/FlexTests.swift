import AppKit
import SwiftUI
import Testing
@testable import NoraUI

@MainActor
struct FlexTests {
    private func size(_ view: some View, in room: CGSize = CGSize(width: 1000, height: 1000)) -> CGSize {
        NSHostingController(rootView: view).sizeThatFits(in: room)
    }

    private func box(_ width: CGFloat = 50) -> some View {
        Color.clear.frame(width: width, height: 10)
    }

    @Test func aFlexboxTakesTheWholeWidthAsABlockDoes() {
        let measured = size(Flexbox(horizontal: true, gap: 8) { box(); box(); box() })
        #expect(measured == CGSize(width: 1000, height: 10))
    }

    @Test func aColumnIsAsTallAsItsViewsAndTheGapsBetween() {
        let measured = size(Flexbox(gap: 8) { box(); box(); box() })
        #expect(measured.height == 46)
    }

    @Test func wrappingStartsAnotherLineWhenTheViewsDoNotFit() {
        let measured = size(Flexbox(horizontal: true, gap: 8, wrap: .wrap, width: 120) { box(); box(); box() })
        #expect(measured == CGSize(width: 120, height: 28))
    }

    @Test func aLayoutThatHugsIsAsWideAsItsWidestLine() {
        let third: CGFloat = 100.0 / 3
        let layout = FlexLayout(direction: .horizontal, wrap: .wrap, gap: 0.1, hugs: true)
        let measured = size(layout { box(third); box(third); box(third); box(third) }, in: CGSize(width: 101, height: 1000))
        #expect(abs(measured.width - 100.2) < 0.001)
        #expect(measured.height == 20.1)
        #expect(size(layout { box(); box() }).width == 100.1)
    }

    @Test func aViewThatDoesNotStretchStillFitsTheRoomAcross() {
        let measured = size(Flexbox(align: .start) {
            Flexbox(horizontal: true, gap: 8, wrap: .wrap) { box(); box(); box() }
        }, in: CGSize(width: 120, height: 1000))
        #expect(measured.height == 28)
    }

    @Test func aGivenHeightAndPaddingHold() {
        let measured = size(Flexbox(height: 200, padding: 16) { box() })
        #expect(measured.height == 200)
    }

    @Test func aWidthOfInfinityTakesAllThatIsOffered() {
        let layout = FlexLayout(width: .infinity, height: .infinity)
        let own = layout.ownSize(ProposedViewSize(width: 300, height: 200))
        #expect(own.width == 300 && own.height == 200)
        #expect(FlexLayout().ownSize(.unspecified).width == nil)
    }

    @Test func enumsCarryLobesSpellings() {
        #expect(FlexDirection.horizontalReverse.rawValue == "horizontal-reverse")
        #expect(FlexJustify.spaceBetween.rawValue == "space-between")
        #expect(FlexWrap.noWrap.rawValue == "nowrap")
    }
}

struct TextStyleTests {
    private func style(
        element: TextElement = .div, weight: TextWeight? = nil, strong: Bool = false,
        ellipsis: TextEllipsis = false, lineClamp: Int? = nil, noWrap: Bool = false
    ) -> TextStyle {
        TextStyle(
            element: element, type: nil, color: nil, fontSize: nil, weight: weight, strong: strong,
            italic: false, underline: false, delete: false, mark: false, code: false, disabled: false,
            align: nil, ellipsis: ellipsis, lineClamp: lineClamp, lineHeight: nil, noWrap: noWrap,
            textTransform: nil, shiny: false, shinyDuration: 1.5, shinyRestColor: nil
        )
    }

    @Test func headingsScaleTheBodySizeAndAreBold() {
        #expect(style(element: .h1).size == 35)
        #expect(style(element: .h3).size == 21)
        #expect(style(element: .h5).size == 14)
        #expect(style(element: .h2).fontWeight == .bold)
        #expect(style().fontWeight == nil)
        #expect(style(weight: .value(.medium), strong: true).fontWeight == .medium)
    }

    @Test func ellipsisComesBeforeLineClampAndNoWrap() {
        #expect(style(ellipsis: true, lineClamp: 3).lineLimit == 1)
        #expect(style(ellipsis: TextEllipsis(rows: 2)).lineLimit == 2)
        #expect(style(lineClamp: 3).lineLimit == 3)
        #expect(style(noWrap: true).lineLimit == 1)
        #expect(style().lineLimit == nil)
    }

    @Test func ellipsisTakesABoolOrItsOptions() {
        let off: TextEllipsis = false
        let tooltip = TextEllipsis(rows: 2, tooltip: "Whole", tooltipWhenOverflow: true)
        #expect(!off.isOn)
        #expect(tooltip.isOn && tooltip.tooltip.title == "Whole" && tooltip.tooltip.shows)
    }

    @Test func transformsCaseTheWords() {
        #expect(TextStyle.transform("hello world", .capitalize) == "Hello World")
        #expect(TextStyle.transform("Hi", .uppercase) == "HI")
    }
}
