import XCTest
@testable import Rutform

final class DragSnapZoneDetectionTests: XCTestCase {
    let manager = DragSnapManager.shared

    func testLeftEdge() {
        guard let screen = NSScreen.main else { return }
        let f = screen.frame
        XCTAssertEqual(manager.detectSnapZone(cursor: CGPoint(x: f.minX + 2, y: f.midY)), .leftHalf)
    }
    func testRightEdge() {
        guard let screen = NSScreen.main else { return }
        let f = screen.frame
        XCTAssertEqual(manager.detectSnapZone(cursor: CGPoint(x: f.maxX - 2, y: f.midY)), .rightHalf)
    }
    func testTopEdge() {
        guard let screen = NSScreen.main else { return }
        let f = screen.frame
        XCTAssertEqual(manager.detectSnapZone(cursor: CGPoint(x: f.midX, y: f.minY + 2)), .maximize)
    }
    func testTopLeftCorner() {
        guard let screen = NSScreen.main else { return }
        let f = screen.frame
        XCTAssertEqual(manager.detectSnapZone(cursor: CGPoint(x: f.minX + 2, y: f.minY + 2)), .topLeft)
    }
    func testTopRightCorner() {
        guard let screen = NSScreen.main else { return }
        let f = screen.frame
        XCTAssertEqual(manager.detectSnapZone(cursor: CGPoint(x: f.maxX - 2, y: f.minY + 2)), .topRight)
    }
    func testBottomLeftCorner() {
        guard let screen = NSScreen.main else { return }
        let f = screen.frame
        XCTAssertEqual(manager.detectSnapZone(cursor: CGPoint(x: f.minX + 2, y: f.maxY - 2)), .bottomLeft)
    }
    func testBottomRightCorner() {
        guard let screen = NSScreen.main else { return }
        let f = screen.frame
        XCTAssertEqual(manager.detectSnapZone(cursor: CGPoint(x: f.maxX - 2, y: f.maxY - 2)), .bottomRight)
    }
    func testCenterOfScreen() {
        guard let screen = NSScreen.main else { return }
        let f = screen.frame
        XCTAssertNil(manager.detectSnapZone(cursor: CGPoint(x: f.midX, y: f.midY)))
    }
    func testBottomEdgeNotMapped() {
        guard let screen = NSScreen.main else { return }
        let f = screen.frame
        XCTAssertNil(manager.detectSnapZone(cursor: CGPoint(x: f.midX, y: f.maxY - 2)))
    }

    // MARK: - Pure zone mapping (NS coordinates, y up)

    private let portrait = CGRect(x: 1920, y: -400, width: 1080, height: 1920)
    private let landscape = CGRect(x: 0, y: 0, width: 1920, height: 1080)

    private func zone(_ x: CGFloat, _ y: CGFloat, _ frame: CGRect) -> SnapAction? {
        DragSnapManager.snapZone(nsCursor: CGPoint(x: x, y: y), screenFrame: frame,
                                 edgeThreshold: 100, cornerRadius: 200)
    }

    func testShiftDragSelectsSixthsUsingVisibleRowsAndPhysicalEdges() {
        let visible = CGRect(x: 1960, y: -390, width: 1040, height: 1871)
        func shifted(_ x: CGFloat, _ y: CGFloat) -> SnapAction? {
            DragSnapManager.snapZone(nsCursor: CGPoint(x: x, y: y), screenFrame: portrait,
                                     edgeThreshold: 24, cornerRadius: 115, shiftHeld: true, visibleFrame: visible)
        }
        let left = portrait.minX + 1
        let right = portrait.maxX - 1
        XCTAssertEqual(shifted(left, portrait.maxY - 1), .topLeftSixth)
        XCTAssertEqual(shifted(right, visible.maxY - 622), .topRightSixth)
        XCTAssertEqual(shifted(left, visible.maxY - 623), .middleLeftSixth)
        XCTAssertEqual(shifted(right, visible.maxY - 1245), .middleRightSixth)
        XCTAssertEqual(shifted(left, visible.maxY - 1246), .bottomLeftSixth)
        XCTAssertEqual(shifted(right, portrait.minY + 1), .bottomRightSixth)
        XCTAssertNil(shifted(portrait.midX, portrait.midY))
        XCTAssertEqual(shifted(portrait.midX, portrait.maxY - 1), .topHalf)
        XCTAssertEqual(DragSnapManager.snapZone(nsCursor: CGPoint(x: 1, y: landscape.midY), screenFrame: landscape,
                                                edgeThreshold: 24, cornerRadius: 115, shiftHeld: true), .leftHalf)
    }

    func testPortraitTopEdgeSnapsTopHalf() {
        XCTAssertEqual(zone(portrait.midX, portrait.maxY - 2, portrait), .topHalf)
    }

    func testPortraitBottomEdgeSnapsBottomHalf() {
        XCTAssertEqual(zone(portrait.midX, portrait.minY + 2, portrait), .bottomHalf)
    }

    func testPortraitCornersAndSidesUnchanged() {
        XCTAssertEqual(zone(portrait.minX + 2, portrait.maxY - 2, portrait), .topLeft)
        XCTAssertEqual(zone(portrait.maxX - 2, portrait.minY + 2, portrait), .bottomRight)
        XCTAssertEqual(zone(portrait.minX + 150, portrait.minY + 2, portrait), .bottomLeft)
        XCTAssertEqual(zone(portrait.minX + 2, portrait.midY, portrait), .leftHalf)
        XCTAssertNil(zone(portrait.midX, portrait.midY, portrait))
    }

    func testLandscapeEdgesUnchanged() {
        XCTAssertEqual(zone(landscape.midX, landscape.maxY - 2, landscape), .maximize)
        XCTAssertNil(zone(landscape.midX, landscape.minY + 2, landscape))
    }
}
