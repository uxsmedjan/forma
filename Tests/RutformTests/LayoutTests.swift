import XCTest
@testable import Rutform

final class LayoutTests: XCTestCase {
    func testPortraitToLeftAndAbovePrimary() {
        let displays = [CGRect(x: 0, y: 0, width: 1440, height: 900),
                        CGRect(x: -1080, y: 260, width: 1080, height: 1920)]
        let original = CGRect(x: -800, y: 1420, width: 740, height: 560)
        let ax = Layout.flip(original, primaryTop: 900)
        XCTAssertLessThan(ax.minY, 0)
        let frame = Layout.flip(ax, primaryTop: 900)
        XCTAssertEqual(frame, original)
        XCTAssertEqual(Layout.screenIndex(frame, displays: displays), 1)
    }

    func testClampAfterDisconnect() {
        let main = CGRect(x: 0, y: 20, width: 1200, height: 860)
        XCTAssertEqual(Layout.constrained(CGRect(x: 1500, y: 0, width: 640, height: 1100), to: main),
                       CGRect(x: 560, y: 20, width: 640, height: 860))
    }

    func testPortraitNamesAndOppositeEdges() {
        let command = Command.snap(.leftThird)
        XCTAssertNotEqual(command.title(portrait: true), command.title(portrait: false))
        XCTAssertEqual(SnapAction.rightTwoThirds.neighbor?.opposite, .leftTwoThirds)
    }
}
