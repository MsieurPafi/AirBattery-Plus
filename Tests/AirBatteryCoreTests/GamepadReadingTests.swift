import XCTest
@testable import AirBatteryCore

final class GamepadReadingTests: XCTestCase {
    func testLevels() {
        XCTAssertEqual(GamepadReading(level: 0.75, state: 0)?.level, 75) // DualSense, macOS 27.2.1
        XCTAssertEqual(GamepadReading(level: 0.75, state: 0)?.charging, 0)
        XCTAssertEqual(GamepadReading(level: 0.35, state: 1)?.charging, 1)
        XCTAssertEqual(GamepadReading(level: 1, state: 2)?.level, 100)
        XCTAssertEqual(GamepadReading(level: 1, state: 2)?.charging, 5) // plug icon
        XCTAssertEqual(GamepadReading(level: 1.05, state: 2)?.level, 100)
        XCTAssertEqual(GamepadReading(level: 0, state: 0)?.level, 0)
        XCTAssertEqual(GamepadReading(level: 0.5, state: -1)?.level, 50)
    }

    func testNoBattery() {
        XCTAssertNil(GamepadReading(level: 0, state: -1))
        XCTAssertNil(GamepadReading(level: .nan, state: 0))
    }

    private let address = "AA:BB:CC:DD:EE:01"

    func testBluetoothIdentity() {
        let headset = (name: "Headset", address: "AA:BB:CC:DD:EE:09", isGamepad: false)
        XCTAssertEqual(GamepadIdentity.resolve(["DualSense"], bluetooth: [headset, ("DualSense", address, true)]),
                       [GamepadIdentity(id: address, name: "DualSense")])
        // Renamed in macOS: same address and name as the other sources
        XCTAssertEqual(GamepadIdentity.resolve(["DualSense"], bluetooth: [headset, ("My controller", address, true)]),
                       [GamepadIdentity(id: address, name: "My controller")])
        // Not in the Bluetooth report
        XCTAssertEqual(GamepadIdentity.resolve(["DualSense"], bluetooth: [headset]),
                       [GamepadIdentity(id: "gamepad:DualSense", name: "DualSense")])
    }

    func testPluggedInKeepsItsRecord() {
        let known = ["DualSense": GamepadIdentity(id: address, name: "My controller")]
        XCTAssertEqual(GamepadIdentity.resolve(["DualSense"], bluetooth: [], known: known), [known["DualSense"]!])
    }

    func testIdenticalControllers() {
        let names = GamepadIdentity.resolve(["DualSense", "Xbox", "DualSense"], bluetooth: [("DualSense", address, true)])
        XCTAssertEqual(names.map { $0.name }, ["DualSense", "Xbox", "DualSense 2"])
        XCTAssertFalse(names.contains { $0.isBluetooth })
    }

    func testOtherController() {
        let identity = GamepadIdentity(id: address, name: "DualSense")
        XCTAssertTrue(identity.isOtherController(than: "AA:BB:CC:DD:EE:02"))
        XCTAssertFalse(identity.isOtherController(than: "aa-bb-cc-dd-ee-01"))
        XCTAssertFalse(identity.isOtherController(than: "gamepad:DualSense"))
    }
}
