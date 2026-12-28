import SwiftUI
import Testing
@testable import NoraUI

@MainActor
@Suite("Progress")
struct ProgressTests {
    @Test("takes LobeHub UI's defaults and clamps the percent")
    func defaults() {
        let progress = Progress(percent: 140)
        #expect(progress.percent == 100)
        #expect(Progress(percent: -5).percent == 0)
        #expect(progress.type == .line)
        #expect(progress.variant == .line)
        #expect(progress.status == .normal)
        #expect(progress.size == .middle)
        #expect(progress.segments == 20)
        #expect(progress.showInfo)
        #expect(progress.showStatusIcon)
    }

    @Test("shows the percent without trailing zeros, or what format makes of it")
    func info() {
        #expect(Progress(percent: 62).infoText == "62%")
        #expect(Progress(percent: 62.5).infoText == "62.5%")
        #expect(Progress(percent: 30, format: { "\(Int($0 / 10)) of 10" }).infoText == "3 of 10")
    }

    @Test("sizes the tracks and rings as LobeHub UI does")
    func sizes() {
        #expect(ProgressSize.small.lineHeight == 2)
        #expect(ProgressSize.large.lineHeight == 6)
        #expect(ProgressSize.middle.blockHeight == 8)
        #expect(ProgressSize.large.diameter == 72)
        #expect(ProgressSize.middle.defaultStroke == 3)
        #expect(ProgressSize.points(80).defaultStroke == 6)
        #expect(ProgressSize.small.circleInfoFontSize == nil)
        #expect(ProgressSize.points(30).circleInfoFontSize == nil)
        #expect(ProgressSize.points(60).circleInfoFontSize == 15)
    }

    @Test("fills segments and places the ring")
    func geometry() {
        #expect(ProgressMath.filledSegments(20, percent: 62) == 12)
        #expect(ProgressMath.filledSegments(20, percent: 100) == 20)
        #expect(ProgressMath.ringRadius(diameter: 40, stroke: 3, strokeGiven: false) == 17)
        #expect(ProgressMath.ringRadius(diameter: 40, stroke: 4, strokeGiven: true) == 18)
    }
}
