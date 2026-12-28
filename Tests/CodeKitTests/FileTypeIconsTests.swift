import AppKit
import Testing
import CodeKit

@MainActor
@Suite("File type icons")
struct FileTypeIconsTests {
    @Test("a file's icon follows its whole name, then a known suffix, then its extension")
    func choosesByName() {
        let expected: [String: CatppuccinIconName] = [
            "/repo/.env.local": .iconEnv, ".env.production": .iconEnv,
            "/repo/main.ts": CatppuccinIconName(rawValue: "typescript") ?? .iconFile,
            "unknown.zzz": .iconFile,
        ]
        for (path, icon) in expected {
            #expect(FileTypeIcons.fileIconName(for: path) == icon, "\(path)")
        }
        #expect(FileTypeIcons.folderIconName(for: "/repo/src", isExpanded: true) != FileTypeIcons.folderIconName(for: "/repo/src", isExpanded: false))
    }

    @Test("every icon's artwork loads with the system's SVG support")
    func drawsEveryIcon() {
        let missing = CatppuccinIconName.allCases.filter { NSImage(data: Data(CatppuccinIconSVG.xml(for: $0).utf8)) == nil }
        #expect(missing.isEmpty, "\(missing.prefix(20).map(\.rawValue))")
    }

    /// CoreSVG drops a whole path when an arc command repeats with its flags written together.
    @Test("no icon repeats an arc with its flags written together")
    func writesRepeatedArcsApart() throws {
        let arcs = try NSRegularExpression(pattern: "[Aa]([^A-DF-Za-df-z\"]*)")
        let numbers = try NSRegularExpression(pattern: "[+-]?(?:\\d+\\.?\\d*|\\.\\d+)")
        let paths = try NSRegularExpression(pattern: "\\sd=\"([^\"]*)\"")
        var packed: Set<String> = []
        for name in CatppuccinIconName.allCases {
            let xml = CatppuccinIconSVG.xml(for: name)
            for path in captures(paths, in: xml) {
                for arc in captures(arcs, in: path) {
                    let count = numbers.numberOfMatches(in: arc, range: NSRange(arc.startIndex..., in: arc))
                    if count > 7, count % 7 != 0 { packed.insert(name.rawValue) }
                }
            }
        }
        #expect(packed.isEmpty, "\(packed.sorted().prefix(20))")
    }

    private func captures(_ expression: NSRegularExpression, in text: String) -> [String] {
        expression.matches(in: text, range: NSRange(text.startIndex..., in: text)).compactMap { match in
            Range(match.range(at: 1), in: text).map { String(text[$0]) }
        }
    }

    @Test("the language list knows Shiki's languages by id and alias")
    func knowsLanguages() {
        #expect(CodeLanguage.languages.count == 235)
        #expect(CodeLanguage.matching("js")?.id == "javascript")
        #expect(CodeLanguage.matching(" TS ")?.name == "TypeScript")
        #expect(CodeLanguage.matching("nora-unknown") == nil)
    }
}
