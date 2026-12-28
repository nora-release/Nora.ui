import Foundation
import Testing
@testable import NoraUI

@MainActor
struct CitationTests {
    @Test func onlyHttpAndHttpsAddressesGetALink() {
        #expect(Citation.safeURL("https://example.com/a") != nil)
        #expect(Citation.safeURL("http://example.com") != nil)
        #expect(Citation.safeURL("javascript:alert(1)") == nil)
        #expect(Citation.safeURL("file:///etc/hosts") == nil)
        #expect(Citation.safeURL("not a url") == nil)
        #expect(Citation.safeURL(nil) == nil)
    }

    @Test func theSourceIsTheHostWithoutWww() throws {
        let url = try #require(Citation.safeURL("https://www.iea.org/reports/renewables-2026"))
        #expect(Citation.host(url) == "iea.org")
    }

    @Test func theMarkerShowsTheLabelOrTheNumber() {
        #expect(Citation(index: 3).marker == "3")
        #expect(Citation(index: 3, label: "iea.org").marker == "iea.org")
    }
}
