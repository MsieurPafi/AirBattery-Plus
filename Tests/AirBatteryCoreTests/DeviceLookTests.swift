import XCTest
@testable import AirBatteryCore

private struct Item: NamedDevice {
    var deviceName: String
    var displayName: String
    var formerNames: [String]? = nil
}

final class DeviceLookTests: XCTestCase {
    func testNoChoice() {
        XCTAssertTrue(DeviceLook(name: "  ").isEmpty)
        XCTAssertTrue(DeviceLook(name: " Keychron K2 ", realName: "Keychron K2").isEmpty)
        XCTAssertEqual(DeviceLook(name: " Desk keyboard\n", realName: "Keychron K2").name, "Desk keyboard")
        XCTAssertEqual(DeviceLook(icon: "keyboard.fill").displayName(of: "Keychron K2"), "Keychron K2")
    }

    func testAirPodsHaveOneName() {
        let look = DeviceLook(name: "Run", icon: "headphones")
        XCTAssertEqual(look.displayName(of: "AirPods Pro"), "Run")
        XCTAssertEqual(look.displayName(of: "AirPods Pro (Case)"), "Run (Case)")
        XCTAssertEqual(look.displayName(of: "AirPods Pro (boîtier)"), "Run (boîtier)")
        XCTAssertEqual(look.displayName(of: "AirPods Pro 🄻🅁"), "Run 🄻🅁")
        XCTAssertEqual(look.displayName(of: "AirPods Pro 🄻"), "Run 🄻")
        XCTAssertEqual(look.icon(for: "a"), "headphones")
        XCTAssertEqual(look.icon(for: "a:case"), "headphones")
        XCTAssertNil(look.icon(for: "a:pods"))
        XCTAssertNil(look.icon(for: "a:left"))
    }

    func testUnknownIcon() {
        XCTAssertNil(DeviceLook(icon: "from.a.newer.version").icon(for: "a"))
        XCTAssertEqual(Set(DeviceLook.icons).count, DeviceLook.icons.count)
    }

    func testLooksAreSavedByIdentifier() throws {
        var looks = DeviceLooks()
        looks["a:case"] = DeviceLook(name: "Run")
        looks["b"] = DeviceLook(icon: "iphone")
        looks[nil] = DeviceLook(name: "Nobody")
        XCTAssertEqual(looks["a"]?.name, "Run")
        XCTAssertEqual(looks["a:pods"]?.name, "Run")
        XCTAssertNil(looks["c"])
        XCTAssertNil(looks[nil])
        XCTAssertEqual(looks.names, ["Run"])
        XCTAssertEqual(try JSONDecoder().decode(DeviceLooks.self, from: JSONEncoder().encode(looks)), looks)
        looks["a"] = DeviceLook()
        looks["b"] = nil
        XCTAssertEqual(looks, DeviceLooks())
    }

    func testLookUpByName() {
        let list = [Item(deviceName: "Keychron K2", displayName: "Desk", formerNames: ["Old"]), Item(deviceName: "Desk", displayName: "Desk 2")]
        XCTAssertEqual(list.device(named: "Desk")?.deviceName, "Keychron K2") // as shown first
        XCTAssertEqual(list.device(named: "Keychron K2")?.deviceName, "Keychron K2")
        XCTAssertEqual(list.device(named: "Old")?.deviceName, "Keychron K2")
        XCTAssertNil(list.device(named: ""))
    }
}
