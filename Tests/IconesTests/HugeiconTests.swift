import Hugeicons
import Icones
import SwiftUI
import XCTest

final class HugeiconTests: XCTestCase {
    /// Every icon of the collection has shapes that draw inside its 24-unit grid.
    func testEveryHugeiconDrawsInsideItsGrid() {
        let frame = CGRect(x: 0, y: 0, width: 24, height: 24)
        for icon in Hugeicon.allCases {
            let layers = icon.layers
            XCTAssertFalse(layers.isEmpty, "\(icon)")
            var bounds = CGRect.null
            for layer in layers { bounds = bounds.union(layer.path(in: frame).boundingRect) }
            XCTAssertGreaterThan(max(bounds.width, bounds.height), 0, "\(icon)")
            XCTAssertTrue(frame.insetBy(dx: -1, dy: -1).contains(bounds), "\(icon) spills to \(bounds)")
        }
    }

    /// An icon is found by its name in the collection, and only then.
    func testAnIconIsFoundByItsName() {
        XCTAssertGreaterThan(Hugeicon.allCases.count, 6000)
        XCTAssertEqual(Set(Hugeicon.allCases).count, Hugeicon.allCases.count)
        XCTAssertEqual(Hugeicon(rawValue: "home-01"), .home01)
        XCTAssertEqual(Hugeicon.allCases.first.map(\.rawValue).flatMap(Hugeicon.init(rawValue:)), Hugeicon.allCases.first)
        XCTAssertEqual(Hugeicon.allCases.last.map(\.rawValue).flatMap(Hugeicon.init(rawValue:)), Hugeicon.allCases.last)
        for name in ["", "home", "home-01\"", "{", "}", "no-such-icon"] { XCTAssertNil(Hugeicon(rawValue: name), name) }
    }

    /// Every symbol name Nora draws has an icon of the collection.
    func testEverySymbolNameHasAHugeicon() {
        for name in Icone.symbolNames.keys { XCTAssertNotNil(Hugeicon(symbolName: name), name) }
        XCTAssertNil(Hugeicon(symbolName: "no.such.symbol"))
    }

    /// Shapes keep how the collection draws them: a filled dot, a dashed line, a transformed circle.
    func testLayersKeepTheCollectionsStyle() {
        XCTAssertEqual(Hugeicon.home01.layers.map(\.strokeWidth), [1.5])
        XCTAssertTrue(Hugeicon.access.layers.contains { $0.filled && $0.strokeWidth == 0 })
        XCTAssertEqual(Hugeicon.messageCircleDashed.layers.first { !$0.dash.isEmpty }?.dash, [3, 3])
        let circle = Hugeicon.moveLeft.layers[0].path(in: CGRect(x: 0, y: 0, width: 24, height: 24)).boundingRect
        XCTAssertEqual(circle.midX, 19, accuracy: 0.01)
        XCTAssertEqual(circle.midY, 12, accuracy: 0.01)
    }

    /// A shape kept from an earlier drawing fits and centres in another place as one read for it does.
    func testAShapeDrawsTheSameAtEverySize() {
        let layer = Hugeicon.home01.layers[0]
        for rect in [CGRect(x: 0, y: 0, width: 24, height: 24), CGRect(x: 3, y: 5, width: 14, height: 14), CGRect(x: -2, y: 1, width: 80, height: 40)] {
            let kept = layer.path(in: rect).boundingRect
            let read = Path(svgPathData: layer.data, in: rect).boundingRect
            XCTAssertEqual(kept.minX, read.minX, accuracy: 0.001)
            XCTAssertEqual(kept.minY, read.minY, accuracy: 0.001)
            XCTAssertEqual(kept.width, read.width, accuracy: 0.001)
            XCTAssertEqual(kept.height, read.height, accuracy: 0.001)
        }
    }
}
