import Icones
import SwiftUI
import XCTest

final class IconeTests: XCTestCase {
    /// Every icone has path data that draws something inside its frame.
    func testEveryIconeDrawsInsideItsFrame() {
        let frame = CGRect(x: 0, y: 0, width: 24, height: 24)
        for icone in Icone.allCases {
            XCTAssertFalse(icone.paths.isEmpty, "\(icone)")
            let bounds = icone.path(in: frame).boundingRect
            XCTAssertGreaterThan(max(bounds.width, bounds.height), 0, "\(icone)")
            XCTAssertTrue(frame.insetBy(dx: -1, dy: -1).contains(bounds), "\(icone) spills to \(bounds)")
        }
    }

    /// An icone scales to the frame it is drawn in.
    func testAnIconeScalesWithItsFrame() {
        let small = Icone.flag.path(in: CGRect(x: 0, y: 0, width: 12, height: 12)).boundingRect
        let large = Icone.flag.path(in: CGRect(x: 0, y: 0, width: 48, height: 48)).boundingRect
        XCTAssertEqual(large.width, small.width * 4, accuracy: 0.01)
    }
}
