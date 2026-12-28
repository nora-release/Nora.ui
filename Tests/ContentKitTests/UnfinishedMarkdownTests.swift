import ContentKit
import Testing

@Suite("Markdown still being written")
struct UnfinishedMarkdownTests {
    @Test("closes the marks that have begun", arguments: [
        ("这是 **重要", "这是 **重要**"),
        ("Some *words ", "Some *words* "),
        ("A **bold and *both", "A **bold and *both***"),
        ("***all", "***all***"),
        ("~~gone", "~~gone~~"),
        ("Run `make bui", "Run `make bui`"),
        ("**Run `make", "**Run `make`**"),
        ("``a ` b", "``a ` b``"),
        ("- item **one", "- item **one**"),
        ("> quote *said", "> quote *said*"),
        ("## The **title", "## The **title**"),
        ("**over\ntwo lines", "**over\ntwo lines**"),
        ("| a | b |\n|---|---|\n| **1", "| a | b |\n|---|---|\n| **1**"),
    ])
    func closes(source: String, expected: String) {
        #expect(UnfinishedMarkdown.closed(source) == expected)
    }

    @Test("leaves out what is only half there", arguments: [
        ("这是 **", "这是 "),
        ("这是 **重要*", "这是 **重要**"),
        ("A *", "A "),
        ("Run `", "Run "),
        ("See [the do", "See "),
        ("See [the docs]", "See "),
        ("See [the docs](https://exa", "See "),
        ("**See [the", "**See** "),
        ("Look ![a cat](https://", "Look "),
        ("Items:\n-", "Items:\n"),
        ("Items:\n- ", "Items:\n"),
        ("Items:\n- **", "Items:\n"),
        ("Items:\n1. ", "Items:\n"),
        ("Items:\n- [ ", "Items:\n"),
        ("Text\n\n##", "Text\n\n"),
        ("Text\n\n```sw", "Text\n\n"),
        ("```swift\nlet a = 1\n``", "```swift\nlet a = 1\n"),
        ("Text\n\n| a | b", "Text\n\n"),
        ("Text\n\n| a | b |\n", "Text\n\n"),
        ("Text\n\n| a | b |\n|---|", "Text\n\n"),
    ])
    func leavesOut(source: String, expected: String) {
        #expect(UnfinishedMarkdown.closed(source) == expected)
    }

    @Test("leaves the rest as it is", arguments: [
        "", "Plain text.", "Wow!", "这是 **重要** 的", "Run `make` now", "See [docs](https://a.b/c_(d)) now", "2 * 3 = 6", "2*3 and 4", "2**8 is 256",
        "snake_case_name", "x_{ij} here", "About ~5 of them", "arr[0] is first", #"\*not bold"#, "**done**\n\nNext",
        "```\n**not bold\n", "```\nlet a = `b", "```swift\n", "```\na\n```", "```\na\n```\n",
        "| a | b |\n|---|---|", "| a | b |\n|---|---|\n| 1 | 2 |\n", "- [ ] task", "- [x] done", "# Title\n", "---\n",
    ])
    func keeps(source: String) {
        #expect(UnfinishedMarkdown.closed(source) == source)
    }

    @Test("a bracket open for long is text")
    func strayBracket() {
        let source = "An open [ " + String(repeating: "word ", count: 30)
        #expect(UnfinishedMarkdown.closed(source) == source)
    }
}
