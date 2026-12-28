import XCTest
@testable import AirBatteryCore

final class WhatsNewTests: XCTestCase {
    private func show(_ previous: String?, _ current: String, new: Bool = false) -> String? {
        return WhatsNew.versionToShow(highlights: ["2.0", "3.0"], previous: previous, current: current, newInstall: new)
    }

    func testShownOnceAfterABigVersion() {
        XCTAssertEqual(show("1.16.0", "2.0.0"), "2.0")
        XCTAssertEqual(show(nil, "2.0.0"), "2.0")
        XCTAssertEqual(show("1.16.0", "2.1.3"), "2.0")
        XCTAssertEqual(show("1.16.0", "3.0"), "3.0")
        XCTAssertNil(show("2.0.0", "2.0.0"))
        XCTAssertNil(show("2.0.0", "2.0.1"))
        XCTAssertNil(show("1.15.0", "1.16.0"))
        XCTAssertNil(show(nil, "1.16.0"))
        XCTAssertNil(show(nil, "2.0.0", new: true))
    }

    func testCompare() {
        XCTAssertEqual(WhatsNew.compare("2.0", "2.0.0"), .orderedSame)
        XCTAssertEqual(WhatsNew.compare("1.9", "1.10"), .orderedAscending)
        XCTAssertEqual(WhatsNew.compare("2.0.0-beta1", "2.0"), .orderedSame)
    }
}
