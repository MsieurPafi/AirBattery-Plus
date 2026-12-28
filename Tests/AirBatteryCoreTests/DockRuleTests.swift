import XCTest
@testable import AirBatteryCore

final class DockRuleTests: XCTestCase {
    func testMenuBarModeFollowsTheWindows() {
        XCTAssertEqual(DockRule.presence(showOn: "sbar", hasWindow: false), .hidden)
        XCTAssertEqual(DockRule.presence(showOn: "sbar", hasWindow: true), .window)
    }

    func testOtherModesDoNot() {
        for hasWindow in [false, true] {
            XCTAssertEqual(DockRule.presence(showOn: "dock", hasWindow: hasWindow), .batteries)
            XCTAssertEqual(DockRule.presence(showOn: "both", hasWindow: hasWindow), .batteries)
            XCTAssertEqual(DockRule.presence(showOn: "none", hasWindow: hasWindow), .hidden)
        }
    }

    func testSettingsAreMinimizedOnlyWithAnIconToBringThemBack() {
        for mode in ["sbar", "dock", "both"] { XCTAssertTrue(DockRule.canMinimizeSettings(showOn: mode), mode) }
        XCTAssertFalse(DockRule.canMinimizeSettings(showOn: "none"))
    }
}
