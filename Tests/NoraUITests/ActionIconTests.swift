import AppKit
import SwiftUI
import Testing
@testable import NoraUI

struct ActionIconSizeTests {
    @Test func presetsMatchLobeHubUI() {
        let presets: [ActionIconSize] = [.small, .middle, .large]
        #expect(presets.map(\.blockSize) == [24, 36, 44])
        #expect(presets.map(\.borderRadius) == [4, 6, 8])
        #expect(presets.map(\.glyph) == [14, 20, 24])
        #expect(presets.map(\.outdent) == [5, 8, 10])
    }

    @Test func aNumberIsTheIconAndTheSquareIs1Point8TimesIt() {
        let size: ActionIconSize = 20
        #expect(size.blockSize == 36)
        #expect(size.borderRadius == 6)
        #expect(size.outdent == 8)
    }

    @Test func aCustomSizeFillsWhatItLeavesOut() {
        let size = ActionIconSize.custom(blockSize: 40)
        #expect(size.borderRadius == 6)
        #expect(size.glyph == 24)
        #expect(size.outdent == 8)
    }

    @Test func variantsAreDrawnAsButtons() {
        #expect(ActionIconVariant.allCases.map(\.buttonVariant) == [.ghost, .secondary, .outline])
    }

    @MainActor @Test func aPictureTakesTheIconsRoom() {
        let picture = ActionIcon(image: NSImage(size: CGSize(width: 300, height: 100)), size: .small)
        let icon = ActionIcon(icon: .copy01, size: .small)
        let room = CGSize(width: 500, height: 500)
        #expect(NSHostingController(rootView: picture).sizeThatFits(in: room)
            == NSHostingController(rootView: icon).sizeThatFits(in: room))
    }
}

@MainActor
struct DropdownMenuItemTests {
    @Test func thenRunsTheItemsOwnActionFirst() {
        final class Log: @unchecked Sendable { var lines: [String] = [] }
        let log = Log()
        let item = DropdownMenuItem(key: "copy", label: "Copy") { log.lines.append("own") }
        item.then { log.lines.append("event") }.action()
        #expect(log.lines == ["own", "event"])
    }

    @Test func aDividerKeepsNoAction() {
        let divider = DropdownMenuItem.divider("line")
        #expect(divider.then {}.isDivider)
        #expect(divider.key == "line")
    }
}
