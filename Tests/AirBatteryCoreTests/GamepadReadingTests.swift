import XCTest
@testable import AirBatteryCore

final class GamepadReadingTests: XCTestCase {
    func testLevels() {
        XCTAssertEqual(GamepadReading(level: 0.75, state: 0)?.level, 75) // DualSense, macOS 27.2.1
        XCTAssertEqual(GamepadReading(level: 0.75, state: 0)?.isCharging, false)
        XCTAssertEqual(GamepadReading(level: 0.35, state: 1)?.isCharging, true)
        XCTAssertEqual(GamepadReading(level: 1, state: 2)?.level, 100)
        XCTAssertEqual(GamepadReading(level: 1.05, state: 2)?.level, 100)
        XCTAssertEqual(GamepadReading(level: 0, state: 0)?.level, 0)
        XCTAssertEqual(GamepadReading(level: 0.5, state: -1)?.level, 50)
    }

    func testNoBattery() {
        XCTAssertNil(GamepadReading(level: 0, state: -1))
        XCTAssertNil(GamepadReading(level: .nan, state: 0))
    }

    func testIdenticalControllers() {
        XCTAssertEqual(GamepadReading.uniqueNames(["DualSense", "Xbox", "DualSense"]), ["DualSense", "Xbox", "DualSense 2"])
    }
}
