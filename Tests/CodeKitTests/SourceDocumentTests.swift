import Testing
@testable import CodeKit

struct SourceDocumentTests {
    @Test("Source line indexes respect Unicode, empty final lines, tabs, and filename aliases")
    func indexesSource() {
        let document = SourceDocument("你好👩🏽‍💻\n\tfoo\n")
        #expect(document.lineStarts == [0, "你好👩🏽‍💻\n".utf16.count, "你好👩🏽‍💻\n\tfoo\n".utf16.count])
        #expect(document.lineIndex(atUTF16Offset: 3) == 0)
        #expect(document.lineIndex(atUTF16Offset: document.lineStarts[1]) == 1)
        #expect(document.lineIndex(atUTF16Offset: Int.max) == 2)
        #expect(SourceDocument.language(fileName: ".env.local") == "dotenv")
        #expect(SourceDocument.language(fileName: "Dockerfile") == "dockerfile")
        #expect(SourceDocument.language(fileName: "main.ts") == "typescript")
        #expect(SourceDocument.language(fileName: "Makefile") == "makefile")
    }
}
