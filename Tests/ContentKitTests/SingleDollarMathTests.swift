import ContentKit
import Testing

struct SingleDollarMathTests {
    private func math(_ source: String, singleDollarMath: Bool) -> [String] {
        RichContent.parse(source: source, idPrefix: "m", singleDollarMath: singleDollarMath).compactMap { block in
            guard case let .rich(content) = block, content.kind == .math else { return nil }
            return content.source
        }
    }

    @Test func `a lone dollar is math only while single-dollar math is on`() {
        let source = #"So $x = y$, and also \(a + b\) and $$c^2$$."#
        #expect(math(source, singleDollarMath: true) == ["x = y", "a + b", "c^2"])
        #expect(math(source, singleDollarMath: false) == ["a + b", "c^2"])
    }

    @Test func `prices stay text with single-dollar math off`() {
        let blocks = RichContent.parse(source: "It costs $5 or $10 a month.", idPrefix: "m", singleDollarMath: false)
        #expect(!blocks.contains { if case .rich = $0 { true } else { false } })
    }

    @Test("Room inside single dollars is a formula's only when it is written in TeX")
    func paddedDollars() {
        #expect(RichContent.parse(source: "See $ \\frac{a}{b} $.", idPrefix: "m").count == 3)
        #expect(RichContent.parse(source: "From $ 5 to 6 $ each", idPrefix: "m").count == 1)
    }

    @Test("A table's formulas stay in it when asked, and those after it do not")
    func tableMath() {
        let source = "| $a^2$ |\n| --- |\n| $b^2$ |\n\nThen $c^2$."
        #expect(RichContent.parse(source: source, idPrefix: "m").count == 7)
        let kept = RichContent.parse(source: source, idPrefix: "m", tableMath: true)
        #expect(kept.count == 3)
        guard case let .markdown(table) = kept.first else { Issue.record("The table is not text"); return }
        #expect(table.contains("| $b^2$ |"))
    }
}
