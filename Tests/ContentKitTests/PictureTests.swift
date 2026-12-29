import ContentKit
import CoreGraphics
import Foundation
import Testing

@Suite("A picture in a text")
struct PictureTests {
    private func blocks(_ source: String, isStreaming: Bool = false) -> [ContentBlock] {
        RichContent.parse(source: source, idPrefix: "p", isStreaming: isStreaming)
    }

    private func picture(_ source: String) -> MediaAttachment? {
        let blocks = blocks(source)
        guard blocks.count == 1, case let .attachment(picture)? = blocks.first else { return nil }
        return picture
    }

    @Test("is as large as its tag asks")
    func size() {
        #expect(picture(#"<img src="a.png" width="140" height="28">"#)?.size == MediaSize(width: .points(140), height: 28))
        #expect(picture(#"<img src="a.png" width=50% />"#)?.size == MediaSize(width: .fraction(0.5)))
        #expect(picture(#"<IMG height="20px" src="a.png">"#)?.size == MediaSize(height: 20))
        #expect(picture(#"<img src="a.png" width="auto" height="0">"#).map { $0.size == nil } == true)
        #expect(picture("![a](a.png)").map { $0.size == nil && $0.link == nil } == true)
    }

    @Test("keeps its proportions and stays in its place")
    func fitting() {
        #expect(MediaSize(width: .points(140), height: 28).fitted(aspectRatio: nil, in: 500) == CGSize(width: 140, height: 28))
        #expect(MediaSize(width: .points(200)).fitted(aspectRatio: 2, in: 500) == CGSize(width: 200, height: 100))
        #expect(MediaSize(width: .points(200)).fitted(aspectRatio: 2, in: 100) == CGSize(width: 100, height: 50))
        #expect(MediaSize(height: 20).fitted(aspectRatio: 5, in: 500) == CGSize(width: 100, height: 20))
        #expect(MediaSize(width: .fraction(0.5)).fitted(aspectRatio: 1, in: 300) == CGSize(width: 150, height: 150))
        #expect(MediaSize(width: .points(100), height: 100).fitted(aspectRatio: 4, in: 500) == CGSize(width: 100, height: 25))
        #expect(MediaSize().fitted(aspectRatio: 1, in: 100) == nil)
    }

    @Test("leads where the link around it does", arguments: [
        "[![A](a.png)](https://e.com/?a=1&b=2)",
        #"[![A](a.png "caption")](<https://e.com/?a=1&b=2> "title")"#,
        #"[<img alt="A" src="a.png">](https://e.com/?a=1&b=2)"#,
        #"<a href="https://e.com/?a=1&amp;b=2"><img alt="A" src="a.png"></a>"#,
        "<A target=_blank href='https://e.com/?a=1&b=2'>\n  <img alt=\"A\" src=\"a.png\" width=\"9\">\n</A>",
        #"<a href="https://e.com/?a=1&b=2">![A](a.png)</a>"#,
    ])
    func link(source: String) {
        let picture = picture(source)
        #expect(picture?.link == "https://e.com/?a=1&b=2" && picture?.source == "a.png" && picture?.name == "A")
    }

    @Test("takes no link that holds more than it")
    func mixed() {
        for source in ["[![A](a.png) more](https://e.com)", #"<a href="https://e.com"><img src="a.png"> more</a>"#, "[![A](a.png)] (b)"] {
            let pictures = blocks(source).compactMap { if case let .attachment(picture) = $0 { picture } else { nil } }
            #expect(pictures.count == 1 && pictures[0].link == nil, "\(source)")
        }
        #expect(blocks("`[![A](a.png)](b)`").count == 1)
    }

    @Test("is held back with its link until both are there")
    func streaming() {
        let source = "x [![A](a.png)](https://e.com)"
        for end in source.indices.dropFirst(5) {
            #expect(blocks(String(source[..<end]), isStreaming: true) == [.markdown("x ")], "\(source[..<end])")
        }
        #expect(blocks(source, isStreaming: true).count == 2)
    }
}
