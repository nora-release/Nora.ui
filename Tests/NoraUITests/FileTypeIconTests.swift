import Testing
@testable import NoraUI

@MainActor
@Suite("FileTypeIcon")
struct FileTypeIconTests {
    @Test("takes LobeHub UI's defaults: a 48-point file, closed")
    func defaults() {
        let icon = FileTypeIcon(filename: "xxx.pdf")
        #expect(icon.type == .file)
        #expect(icon.open == false)
        #expect(icon.size == 48)
    }
}
