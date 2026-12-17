import XCTest
@testable import Rutform

final class HotkeyConflictTests: XCTestCase {
    private let suiteName = "RutformTests.HotkeyConflict"
    private var defaults: UserDefaults!
    private var preferences: UserPreferences!

    override func setUp() {
        super.setUp()
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = UserPreferences(defaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        super.tearDown()
    }

    func testLeftHalfDefaultConflictsWithItselfWhenNotExcluded() throws {
        let hotkey = try XCTUnwrap(SnapAction.leftHalf.defaultHotkey)
        let conflict = HotkeyConflict.conflictDescription(
            modifiers: hotkey.modifiers,
            keyCode: hotkey.keyCode,
            preferences: preferences
        )
        XCTAssertEqual(conflict, SnapAction.leftHalf.displayName)
    }

    func testExcludingSnapActionSkipsSelfConflict() throws {
        let hotkey = try XCTUnwrap(SnapAction.leftHalf.defaultHotkey)
        let conflict = HotkeyConflict.conflictDescription(
            modifiers: hotkey.modifiers,
            keyCode: hotkey.keyCode,
            preferences: preferences,
            excludingSnapAction: .leftHalf
        )
        XCTAssertNil(conflict)
    }

    func testCustomSizeHotkeyConflictsWithSnapAction() throws {
        let snapHotkey = try XCTUnwrap(SnapAction.rightHalf.defaultHotkey)
        preferences.setCustomSizeHotkey(modifiers: snapHotkey.modifiers, keyCode: snapHotkey.keyCode)
        let conflict = HotkeyConflict.conflictDescription(
            modifiers: snapHotkey.modifiers,
            keyCode: snapHotkey.keyCode,
            preferences: preferences,
            excludingCustomSize: true
        )
        XCTAssertEqual(conflict, SnapAction.rightHalf.displayName)
    }

    func testSixthShortcutCanBeAssignedAndCleared() {
        let action = SnapAction.middleRightSixth
        XCTAssertNil(preferences.hotkey(for: action))
        preferences.setCustomHotkey(for: action, modifiers: 768, keyCode: 0)
        XCTAssertEqual(HotkeyConflict.conflictDescription(modifiers: 768, keyCode: 0, preferences: preferences),
                       action.displayName)
        preferences.resetHotkey(for: action)
        XCTAssertNil(preferences.hotkey(for: action))
        XCTAssertNil(HotkeyConflict.conflictDescription(modifiers: 768, keyCode: 0, preferences: preferences))
    }

    func testConflictUsesInjectedPreferencesNotShared() {
        preferences.setCustomHotkey(for: .leftHalf, modifiers: 111, keyCode: 222)
        let conflict = HotkeyConflict.conflictDescription(
            modifiers: 111,
            keyCode: 222,
            preferences: preferences
        )
        XCTAssertEqual(conflict, SnapAction.leftHalf.displayName)
        XCTAssertNil(UserPreferences.shared.customHotkey(for: .leftHalf))
    }
}
