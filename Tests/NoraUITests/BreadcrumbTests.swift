import Foundation
import Testing
@testable import NoraUI

struct BreadcrumbTests {
    @Test func aStepWithAnAddressOrAnActionIsALink() {
        #expect(BreadcrumbItem(title: "Home", href: URL(string: "https://example.com")).isLink)
        #expect(BreadcrumbItem(title: "Evals") {}.isLink)
        #expect(!BreadcrumbItem(title: "Case #1042").isLink)
    }

    @Test func aStepIsKnownByItsKeyOrElseItsTitle() {
        #expect(BreadcrumbItem(key: "case", title: "Case #1042").id == "case")
        #expect(BreadcrumbItem(title: "Docs").id == "Docs")
    }
}
