import XCTest
@testable import AirBatteryCore

final class KeptLevelsTests: XCTestCase {
    private struct Row: DatedDevice, Equatable {
        var hasBattery = true
        var deviceID: String
        var deviceName: String
        var batteryLevel = 50
        var parentName = ""
        var stableID: String?
        var parentID: String?
        var lastUpdate = 0.0
        var realUpdate = 0.0
    }

    private func row(_ id: String?, _ name: String = "x", deviceID: String = "", last: Double = 0, real: Double = 0) -> Row {
        return Row(deviceID: deviceID.isEmpty ? id ?? name : deviceID, deviceName: name, stableID: id, lastUpdate: last, realUpdate: real)
    }

    private func names(_ kept: [Row], read: [Row] = [], now: Double = 0, disappearTime: Int = 20) -> [String?] {
        return KeptLevels.remaining(kept, read: read, now: now, disappearTime: disappearTime).map { $0.stableID ?? $0.deviceName }
    }

    func testTwentyMinutesFromTheReading() {
        let kept = [row("a", last: 1000)]
        XCTAssertEqual(names(kept, now: 1000 + 1199), ["a"])
        XCTAssertEqual(names(kept, now: 1000 + 1200), [])
        // The reading counts, not the last report
        XCTAssertEqual(names([row("a", last: 5000, real: 1000)], now: 5001), [])
        // Offline devices kept longer in the menu, or never removed
        XCTAssertEqual(names(kept, now: 1000 + 1200, disappearTime: 60), [])
        XCTAssertEqual(names(kept, now: 1000 + 1200, disappearTime: Int(UInt32.max)), [])
    }

    func testTimeIsNotRenewed() {
        let kept = [row("a", last: 1000, real: 900)]
        XCTAssertEqual(KeptLevels.remaining(kept, read: [], now: 1500, disappearTime: 20), kept)
    }

    func testReadAgain() {
        XCTAssertEqual(names([row("a", "iPhone"), row("b", "iPhone")], read: [row("a", "Renamed")]), ["b"])
        // Data from a version without permanent identifiers
        XCTAssertEqual(names([row(nil, "Mouse", deviceID: "1"), row(nil, "Other", deviceID: "2")], read: [row("a", "Mouse", deviceID: "3")]), ["Other"])
        XCTAssertEqual(names([row(nil, "MacBook", deviceID: DeviceOrder.macID)]), [])
    }

    func testAirPodsParts() {
        let paired = [row("a:case"), row("a:pods")], split = [row("a:case"), row("a:left"), row("a:right")]
        XCTAssertEqual(names(paired, read: [row("a:case")]), ["a:pods"])
        XCTAssertEqual(names(paired, read: [row("a:left")]), ["a:case"])
        XCTAssertEqual(names(split, read: [row("a:pods")]), ["a:case"])
        XCTAssertEqual(names(split, read: [row("a:left")]), ["a:case", "a:right"])
        XCTAssertEqual(names(split, read: [row("a")]), [])
    }

    func testThisMacStaysAboveItsPeripherals() {
        let mac = row(nil, "MacBook", deviceID: DeviceOrder.macID)
        var mouse = row("m", "Magic Mouse"), watch = row("w", "Watch")
        mouse.parentName = "MacBook"
        watch.parentName = "iPhone"
        func ids(_ mac: Row?, _ read: [Row], _ kept: [Row]) -> [String] {
            return KeptLevels.list(mac: mac, read: read, kept: kept, thisMac: "MacBook").map { $0.deviceID }
        }
        XCTAssertEqual(ids(mac, [mouse, row("h")], [watch, row("p", "iPhone")]), [DeviceOrder.macID, "m", "h", "p", "w"])
        XCTAssertEqual(ids(mac, [row("h")], [mouse]), [DeviceOrder.macID, "m", "h"])
        XCTAssertEqual(ids(mac, [mouse], []), [DeviceOrder.macID, "m"])
        XCTAssertEqual(ids(nil, [row("h")], [mouse]), ["m", "h"]) // a Mac without a battery
    }
}
