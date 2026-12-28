import AppKit
import SwiftUI
import Testing
@testable import NoraUI

struct SkeletonTests {
    @Test func theLastOfSeveralLinesIsShorter() {
        func widths(_ rows: Int, _ given: SkeletonLength...) -> [SkeletonLength] {
            (0 ..< rows).map { SkeletonMetrics.width(of: $0, rows: rows, given: given) }
        }
        #expect(widths(1) == [.fraction(1)])
        #expect(widths(3) == [.fraction(1), .fraction(1), .fraction(0.66)])
        #expect(widths(4, .fraction(1), 80) == [.fraction(1), 80, 80, 80])
    }

    @Test func aLineHeightIsSharedBetweenTheBarAndWhatIsClear() {
        let line = SkeletonMetrics.line(fontSize: 20, lineHeight: 1.6)
        #expect(line.bar == 26 && line.margin == 3)
    }

    @MainActor private func size(_ view: some View, width: CGFloat = 300) -> CGSize {
        NSHostingController(rootView: view).sizeThatFits(in: CGSize(width: width, height: 1000))
    }

    @MainActor @Test func itTakesThePartOfTheRoomAskedFor() {
        #expect(size(Skeleton()) == CGSize(width: 300, height: 14))
        #expect(size(Skeleton(width: .fraction(0.6), height: 16)) == CGSize(width: 180, height: 16))
        #expect(size(Skeleton(width: 120, height: 16)) == CGSize(width: 120, height: 16))
        #expect(size(Skeleton(type: .text, lines: 4)).height == 72)
        #expect(size(Skeleton(type: .chart)).height == 192)
        #expect(size(SkeletonAvatar(size: 32)) == CGSize(width: 32, height: 32))
    }

    @MainActor @Test(arguments: [12, 14, 16, 20, 30] as [CGFloat])
    func aLineIsAsHighAsTheTextItStandsInFor(fontSize: CGFloat) {
        #expect(size(SkeletonText(fontSize: fontSize)).height == size(NoraUI.Text("Title", fontSize: fontSize)).height)
    }

    @MainActor @Test func coreAnimationMovesIt() {
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 200, height: 50), styleMask: .borderless, backing: .buffered, defer: true)
        window.isReleasedWhenClosed = false
        let view = SkeletonLayerView()
        view.frame = NSRect(x: 0, y: 0, width: 200, height: 20)
        view.radius = 30
        view.animation = .sweep
        window.contentView?.addSubview(view)
        view.layoutSubtreeIfNeeded()
        let sweep = view.light.animation(forKey: "skeleton") as? CABasicAnimation
        #expect(sweep?.toValue as? CGFloat == 200)
        #expect(view.block.animation(forKey: "skeleton") == nil)
        #expect(view.block.cornerRadius == 10)

        view.animation = .fade
        #expect(view.light.isHidden && view.light.animation(forKey: "skeleton") == nil)
        #expect(view.block.animation(forKey: "skeleton") != nil)

        view.animation = nil
        #expect(view.block.animation(forKey: "skeleton") == nil)
    }
}
