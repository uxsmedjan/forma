import XCTest
@testable import Rutform

final class SnapActionTests: XCTestCase {
    func testAllActionsHaveDisplayNames() {
        for action in SnapAction.allCases {
            XCTAssertFalse(action.displayName.isEmpty)
        }
    }
    func testOnlySixthsStartWithoutShortcuts() throws {
        for action in SnapAction.allCases {
            if action.category == "Sixths" {
                XCTAssertNil(action.defaultHotkey)
            } else {
                XCTAssertGreaterThan(try XCTUnwrap(action.defaultHotkey).modifiers, 0)
            }
        }
    }
    func testActionCount() {
        XCTAssertEqual(SnapAction.allCases.count, 25)
    }
    func testCategoriesAreValid() {
        let valid = ["Halves", "Quarters", "Thirds", "Two Thirds", "Sixths", "Other", "Display"]
        for action in SnapAction.allCases {
            XCTAssertTrue(valid.contains(action.category))
        }
    }
}
