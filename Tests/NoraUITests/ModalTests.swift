import CoreGraphics
import Testing
@testable import NoraUI

@MainActor
struct ModalTests {
    private let window = CGSize(width: 800, height: 600)

    @Test func widthDefaultsTo520AndKeeps16FromTheSides() {
        #expect(ModalMetrics.panelWidth(nil, in: window) == 520)
        #expect(ModalMetrics.panelWidth(1024, in: window) == 768)
        #expect(ModalMetrics.panelWidth(.capped(1024, fraction: 0.9), in: CGSize(width: 2000, height: 600)) == 1024)
    }

    @Test func heightNeverPassesTheWindowLess64() {
        #expect(ModalMetrics.panelHeight(nil, in: window) == nil)
        #expect(ModalMetrics.panelHeight(.fraction(0.7), in: window) == 420)
        #expect(ModalMetrics.panelHeight(900, in: window) == 536)
    }

    @Test func dragStaysInsideTheWindow() {
        let panel = CGSize(width: 400, height: 200)
        let clamped = ModalMetrics.clamp(CGSize(width: 500, height: -500), panel: panel, in: window)
        #expect(clamped.width == 200)
        #expect(clamped.height == -200)
    }

    @Test func aClickOutsideThatMayNotCloseShakes() {
        let model = ModalModel()
        var closed = 0
        model.onDismiss = { closed += 1 }
        model.maskClosable = false
        model.outsidePress()
        #expect(closed == 0)
        #expect(model.denials == 1)
        model.context.setCanDismissByClickOutside(true)
        model.outsidePress()
        #expect(closed == 1)
    }

    @Test func centerClosesThenRemovesOnceFadedOut() {
        let center = ModalCenter()
        var changes: [Bool] = []
        let instance = center.create(title: "Task", onOpenChange: { changes.append($0) }) { EmptyViewForTests() }
        #expect(center.entries.count == 1)
        instance.update(title: "Done")
        #expect(center.entries.first?.title == "Done")
        instance.close()
        #expect(center.entries.first?.open == false)
        center.closed(center.entries[0].id)
        #expect(center.entries.isEmpty)
        #expect(changes == [true, false])
    }

    @Test func destroyRemovesAtOnce() {
        let center = ModalCenter()
        let instance = center.confirm(title: "Delete?")
        instance.destroy()
        #expect(center.entries.isEmpty)
    }
}

import SwiftUI

private struct EmptyViewForTests: View {
    var body: some View { EmptyView() }
}
