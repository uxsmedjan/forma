import XCTest
@testable import Rutform

final class SnapZoneTests: XCTestCase {
    func testSixthsSplitExistingPortraitRowsWithoutGaps() throws {
        let frame = CGRect(x: -1081, y: -230, width: 1081, height: 1901)
        let rows: [(SnapAction, SnapAction, SnapAction)] = [
            (.leftThird, .topLeftSixth, .topRightSixth),
            (.centerThird, .middleLeftSixth, .middleRightSixth),
            (.rightThird, .bottomLeftSixth, .bottomRightSixth)
        ]
        for (third, left, right) in rows {
            let row = try XCTUnwrap(SnapZone.frame(for: third, in: frame))
            let a = try XCTUnwrap(SnapZone.frame(for: left, in: frame))
            let b = try XCTUnwrap(SnapZone.frame(for: right, in: frame))
            XCTAssertEqual(a, CGRect(x: row.minX, y: row.minY, width: 540, height: row.height))
            XCTAssertEqual(b, CGRect(x: a.maxX, y: row.minY, width: 541, height: row.height))
            XCTAssertEqual(a.union(b), row)
            XCTAssertEqual(left.neighbor?.opposite, right)
            XCTAssertEqual(right.neighbor?.opposite, left)
        }
    }

    func testLeftHalf() {
        guard let screen = NSScreen.main else { return }
        let f = screen.visibleFrame
        let result = SnapZone.frame(for: .leftHalf, on: screen)!
        XCTAssertEqual(result.origin.x, f.minX)
        XCTAssertEqual(result.origin.y, f.minY)
        XCTAssertEqual(result.width, floor(f.width / 2))
        XCTAssertEqual(result.height, f.height)
    }
    func testRightHalf() {
        guard let screen = NSScreen.main else { return }
        let f = screen.visibleFrame
        let result = SnapZone.frame(for: .rightHalf, on: screen)!
        let halfW = floor(f.width / 2)
        XCTAssertEqual(result.origin.x, f.minX + halfW)
        XCTAssertEqual(result.width, f.width - halfW)
    }
    func testTopHalf() {
        guard let screen = NSScreen.main else { return }
        let f = screen.visibleFrame
        let result = SnapZone.frame(for: .topHalf, on: screen)!
        let halfH = floor(f.height / 2)
        XCTAssertEqual(result.origin.y, f.minY + halfH)
        XCTAssertEqual(result.height, f.height - halfH)
    }
    func testBottomHalf() {
        guard let screen = NSScreen.main else { return }
        let f = screen.visibleFrame
        let result = SnapZone.frame(for: .bottomHalf, on: screen)!
        XCTAssertEqual(result.origin.y, f.minY)
        XCTAssertEqual(result.height, floor(f.height / 2))
    }
    func testMaximize() {
        guard let screen = NSScreen.main else { return }
        let result = SnapZone.frame(for: .maximize, on: screen)!
        XCTAssertEqual(result, screen.visibleFrame)
    }
    func testQuartersCoverScreen() {
        guard let screen = NSScreen.main else { return }
        let f = screen.visibleFrame
        let tl = SnapZone.frame(for: .topLeft, on: screen)!
        let tr = SnapZone.frame(for: .topRight, on: screen)!
        let bl = SnapZone.frame(for: .bottomLeft, on: screen)!
        let br = SnapZone.frame(for: .bottomRight, on: screen)!
        XCTAssertEqual(tl.width + tr.width, f.width, accuracy: 1)
        XCTAssertEqual(bl.width + br.width, f.width, accuracy: 1)
        XCTAssertEqual(tl.height + bl.height, f.height, accuracy: 1)
    }
    func testThirdsCoverScreen() {
        guard let screen = NSScreen.main else { return }
        let f = screen.visibleFrame
        let l = SnapZone.frame(for: .leftThird, on: screen)!
        let c = SnapZone.frame(for: .centerThird, on: screen)!
        let r = SnapZone.frame(for: .rightThird, on: screen)!
        XCTAssertEqual(l.width + c.width + r.width, f.width, accuracy: 1)
    }
    func testRestoreReturnsNil() {
        guard let screen = NSScreen.main else { return }
        XCTAssertNil(SnapZone.frame(for: .restore, on: screen))
    }
    func testCenterReturnsNil() {
        guard let screen = NSScreen.main else { return }
        XCTAssertNil(SnapZone.frame(for: .center, on: screen))
    }
    func testDisplayActionsReturnNil() {
        guard let screen = NSScreen.main else { return }
        XCTAssertNil(SnapZone.frame(for: .nextDisplay, on: screen))
        XCTAssertNil(SnapZone.frame(for: .previousDisplay, on: screen))
    }

    // MARK: - Portrait screens

    /// 1080×1920 rotated display, offset like a secondary monitor, minus a 25pt menu bar.
    private let portrait = CGRect(x: 1920, y: -400, width: 1080, height: 1895)
    private let landscape = CGRect(x: 0, y: 0, width: 1920, height: 1055)

    func testPortraitDetection() {
        XCTAssertTrue(SnapZone.isPortrait(portrait))
        XCTAssertFalse(SnapZone.isPortrait(landscape))
    }

    func testPortraitThirdsAreFullWidthRowsTopToBottom() {
        let top = SnapZone.frame(for: .leftThird, in: portrait)!
        let mid = SnapZone.frame(for: .centerThird, in: portrait)!
        let bottom = SnapZone.frame(for: .rightThird, in: portrait)!
        for r in [top, mid, bottom] {
            XCTAssertEqual(r.minX, portrait.minX)
            XCTAssertEqual(r.width, portrait.width)
        }
        XCTAssertEqual(top.maxY, portrait.maxY)
        XCTAssertEqual(mid.maxY, top.minY)
        XCTAssertEqual(bottom.maxY, mid.minY)
        XCTAssertEqual(bottom.minY, portrait.minY)
        XCTAssertEqual(top.height, floor(portrait.height / 3))
    }

    func testPortraitTwoThirdsAnchorTopMiddleBottom() {
        let top2 = SnapZone.frame(for: .leftTwoThirds, in: portrait)!
        let mid2 = SnapZone.frame(for: .centerTwoThirds, in: portrait)!
        let bottom2 = SnapZone.frame(for: .rightTwoThirds, in: portrait)!
        let top = SnapZone.frame(for: .leftThird, in: portrait)!
        let bottom = SnapZone.frame(for: .rightThird, in: portrait)!
        XCTAssertEqual(top2.maxY, portrait.maxY)
        XCTAssertEqual(top2.minY, bottom.maxY)
        XCTAssertEqual(bottom2.minY, portrait.minY)
        XCTAssertEqual(bottom2.maxY, top.minY)
        XCTAssertEqual(mid2.midY, portrait.midY, accuracy: 1)
        for r in [top2, mid2, bottom2] {
            XCTAssertEqual(r.width, portrait.width)
        }
    }

    func testPortraitKeepsHalvesAndQuarters() {
        let left = SnapZone.frame(for: .leftHalf, in: portrait)!
        XCTAssertEqual(left.width, floor(portrait.width / 2))
        XCTAssertEqual(left.height, portrait.height)
        let topHalf = SnapZone.frame(for: .topHalf, in: portrait)!
        XCTAssertEqual(topHalf.width, portrait.width)
        XCTAssertEqual(topHalf.maxY, portrait.maxY)
    }

    func testLandscapeThirdsStayColumns() {
        let l = SnapZone.frame(for: .leftThird, in: landscape)!
        XCTAssertEqual(l.width, floor(landscape.width / 3))
        XCTAssertEqual(l.height, landscape.height)
        let r2 = SnapZone.frame(for: .rightTwoThirds, in: landscape)!
        XCTAssertEqual(r2.maxX, landscape.maxX)
        XCTAssertEqual(r2.height, landscape.height)
    }
}
