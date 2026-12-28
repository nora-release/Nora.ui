import CoreGraphics
import Testing
@testable import NoraUI

struct GridTests {
    @Test func rowsCapsTheColumnsAcross() {
        #expect(GridMath.columns(width: 1000, gap: 16, maxItemWidth: 100, rows: 3) == 3)
        #expect(GridMath.columns(width: 1000, gap: 16, maxItemWidth: 100, rows: 5) == 5)
    }

    @Test func columnsAreAtLeastMaxItemWidth() {
        #expect(GridMath.columns(width: 600, gap: 16, maxItemWidth: 240, rows: 3) == 2)
        #expect(GridMath.columns(width: 300, gap: 16, maxItemWidth: 240, rows: 3) == 1)
    }

    @Test func theLeastColumnNeverOutgrowsTheGrid() {
        #expect(GridMath.columns(width: 100, gap: 16, maxItemWidth: 240, rows: 3) == 1)
        #expect(GridMath.columnWidth(width: 100, gap: 16, columns: 1) == 100)
    }

    @Test func columnsShareWhatIsLeftEvenly() {
        #expect(GridMath.columnWidth(width: 632, gap: 16, columns: 3) == 200)
    }
}
