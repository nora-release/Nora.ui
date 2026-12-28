import Testing
@testable import NoraUI

struct PaginationTests {
    @Test func thereIsAlwaysAtLeastOnePage() {
        #expect(PaginationMath.pageCount(total: 0, pageSize: 10) == 1)
        #expect(PaginationMath.pageCount(total: 230, pageSize: 10) == 23)
        #expect(PaginationMath.pageCount(total: 231, pageSize: 10) == 24)
    }

    @Test func theWindowKeepsTheEndsAndFoldsTheRest() {
        #expect(PaginationMath.entries(current: 6, pageCount: 23) == [.page(1), .ellipsisPrev, .page(4), .page(5), .page(6), .page(7), .page(8), .ellipsisNext, .page(23)])
        #expect(PaginationMath.entries(current: 1, pageCount: 3) == [.page(1), .page(2), .page(3)])
        #expect(PaginationMath.entries(current: 1, pageCount: 1) == [.page(1)])
        #expect(PaginationMath.entries(current: 6, pageCount: 23, buffer: 1) == [.page(1), .ellipsisPrev, .page(5), .page(6), .page(7), .ellipsisNext, .page(23)])
    }

    @Test func theRangeIsTheItemsOnThePage() {
        #expect(PaginationMath.range(current: 3, pageSize: 10, total: 230) == (21, 30))
        #expect(PaginationMath.range(current: 23, pageSize: 10, total: 230) == (221, 230))
        #expect(PaginationMath.range(current: 1, pageSize: 10, total: 0) == (0, 0))
    }

    @Test func aTypedPageIsAWholeNumberHeldToThePages() {
        #expect(PaginationMath.typedPage(" 7 ", pageCount: 23) == 7)
        #expect(PaginationMath.typedPage("99", pageCount: 23) == 23)
        #expect(PaginationMath.typedPage("0", pageCount: 23) == 1)
        #expect(PaginationMath.typedPage("abc", pageCount: 23) == nil)
        #expect(PaginationMath.typedPage("2.5", pageCount: 23) == nil)
    }

    @Test func enumsCarryLobesSpellings() {
        #expect(PaginationItemType.allCases.map(\.rawValue) == ["page", "prev", "next", "jump-prev", "jump-next"])
    }
}
