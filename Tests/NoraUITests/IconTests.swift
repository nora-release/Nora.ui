import Testing
@testable import NoraUI

struct IconSizeTests {
    @Test func predefinedSizesKeepNorasStroke() {
        #expect(IconSize.small.side == 14)
        #expect(IconSize.middle.side == 20)
        #expect(IconSize.large.side == 24)
        #expect(IconSize.large.lineWidth == 1.5)
        #expect(IconSize.small.lineWidth == 14.0 / 16)
    }

    @Test func aLiteralIsASideInPoints() {
        let size: IconSize = 32
        #expect(size == .points(32))
        #expect(size.lineWidth == 2)
    }

    @Test func customStrokeScalesUnlessAbsolute() {
        #expect(IconSize.custom(size: 48, strokeWidth: 2).lineWidth == 4)
        #expect(IconSize.custom(size: 48, strokeWidth: 2, absoluteStrokeWidth: true).lineWidth == 2)
        #expect(IconSize.custom(size: 48, strokeWidth: 2, absoluteStrokeWidth: true).gridStrokeWidth == 1)
        #expect(IconSize.small.gridStrokeWidth == 1.5)
    }
}
