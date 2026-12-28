import XCTest
@testable import AirBatteryCore

private struct Item: ListedDevice, Equatable {
    var hasBattery = true
    var deviceID: String
    var deviceName: String
    var batteryLevel: Int
    var parentName = ""
    var stableID: String? = nil
    var parentID: String? = nil
}

final class DeviceOrderTests: XCTestCase {
    private let mac = Item(deviceID: DeviceOrder.macID, deviceName: "MacBook Pro", batteryLevel: 77)
    private let iPhone = Item(deviceID: "00008150-000A", deviceName: "iPhone", batteryLevel: 90)
    private let oldIPhone = Item(deviceID: "00008030-000B", deviceName: "iPhone", batteryLevel: 85)
    private let watch = Item(deviceID: "watch", deviceName: "Apple Watch", batteryLevel: 93, parentName: "iPhone")
    private let mouse = Item(deviceID: "mouse", deviceName: "MX Anywhere 3", batteryLevel: 95)

    private func names(_ list: [Item]) -> [String] { list.map { "\($0.deviceName) \($0.batteryLevel)" } }

    func testChildFollowsItsParent() {
        XCTAssertEqual(DeviceOrder.nested([watch, mouse, iPhone], thisMac: "MacBook Pro"), [mouse, iPhone, watch])
    }

    func testTwoParentsWithTheSameNameDontDuplicateTheChild() {
        // 2026-10-31: an old iPhone being reset, called "iPhone" like the current one
        let nested = DeviceOrder.nested([iPhone, watch, oldIPhone], thisMac: "MacBook Pro")
        XCTAssertEqual(nested, [iPhone, watch, oldIPhone])
        let sorted = DeviceOrder.sorted([mac] + nested, order: "levelDesc", thisMac: "MacBook Pro")
        XCTAssertEqual(names(sorted), ["MacBook Pro 77", "iPhone 90", "Apple Watch 93", "iPhone 85"])
    }

    func testChildrenFollowTheirParentByIdentifier() {
        var first = iPhone, second = oldIPhone, watch = watch
        first.stableID = "a"; second.stableID = "b"
        watch.parentID = "b"
        let nested = DeviceOrder.nested([first, watch, second], thisMac: "MacBook Pro")
        XCTAssertEqual(nested, [first, second, watch])
        XCTAssertTrue(DeviceOrder.isNested(2, in: nested))
        XCTAssertEqual(DeviceOrder.sorted(nested, order: "levelAsc", thisMac: nil), [second, watch, first])
        // Its iPhone isn't listed: not under the other one
        let alone = DeviceOrder.nested([watch, first], thisMac: nil)
        XCTAssertEqual(alone, [first, watch])
        XCTAssertFalse(DeviceOrder.isNested(1, in: alone))
    }

    func testOrphanChildIsKept() {
        let pencil = Item(deviceID: "pencil", deviceName: "Apple Pencil", batteryLevel: 50, parentName: "iPad")
        XCTAssertEqual(DeviceOrder.nested([pencil, mouse], thisMac: nil), [mouse, pencil])
    }

    func testThisMacStaysFirst() {
        let list = [mac, iPhone, watch, mouse]
        XCTAssertEqual(names(DeviceOrder.sorted(list, order: "levelDesc", thisMac: "MacBook Pro")),
                       ["MacBook Pro 77", "MX Anywhere 3 95", "iPhone 90", "Apple Watch 93"])
        XCTAssertEqual(names(DeviceOrder.sorted(list, order: "levelAsc", thisMac: "MacBook Pro")),
                       ["MacBook Pro 77", "iPhone 90", "Apple Watch 93", "MX Anywhere 3 95"])
        XCTAssertEqual(DeviceOrder.sorted(list, order: "name", thisMac: "MacBook Pro", reversed: true).first, mac)
        XCTAssertEqual(DeviceOrder.sorted(list, order: "default", thisMac: "MacBook Pro"), list)
    }

    func testAnotherMacIsSortedLikeAnyDevice() {
        // Nearcast: the other Macs' batteries carry the same ID, under their own name
        let otherMac = Item(deviceID: DeviceOrder.macID, deviceName: "MacBook Air", batteryLevel: 10)
        let sorted = DeviceOrder.sorted([iPhone, otherMac, mouse], order: "levelDesc", thisMac: "MacBook Pro")
        XCTAssertEqual(sorted.last, otherMac)
    }

    func testGroupsWithoutBatteryGoLast() {
        let speaker = Item(hasBattery: false, deviceID: "speaker", deviceName: "A speaker", batteryLevel: 0)
        XCTAssertEqual(DeviceOrder.sorted([speaker, mouse], order: "levelAsc", thisMac: nil), [mouse, speaker])
    }

    func testMyOrder() {
        func item(_ id: String?, _ name: String, parent: Item? = nil) -> Item {
            return Item(deviceID: name, deviceName: name, batteryLevel: 50, parentName: parent?.deviceName ?? "", stableID: id, parentID: parent?.stableID)
        }
        let phone = item("p", "iPhone"), watch = item("w", "Watch", parent: phone)
        let podsCase = item("a:case", "AirPods (Case)"), pods = item("a:pods", "AirPods 🄻🅁", parent: podsCase)
        let mouse = item("m", "Mouse"), new = item("n", "New"), virtual = item(nil, "Virtual")
        let list = [mac, new, phone, watch, virtual, podsCase, pods, mouse]
        func sorted(_ list: [Item], _ ids: [String], reversed: Bool = false) -> [String] {
            return DeviceOrder.sorted(list, order: DeviceOrder.custom, ids: ids, thisMac: "MacBook Pro", reversed: reversed).map(\.deviceName)
        }
        XCTAssertEqual(sorted(list, ["m", "a", "p", "w"]), ["MacBook Pro", "Mouse", "AirPods (Case)", "AirPods 🄻🅁", "iPhone", "Watch", "New", "Virtual"])
        XCTAssertEqual(sorted(list, ["m", "a", "p", "w"], reversed: true).prefix(3), ["MacBook Pro", "Virtual", "New"])
        XCTAssertEqual(sorted(list, []), ["MacBook Pro", "New", "iPhone", "Watch", "Virtual", "AirPods (Case)", "AirPods 🄻🅁", "Mouse"])
        // The iPhone isn't listed: its Watch keeps the place
        XCTAssertEqual(sorted([mouse, watch], ["p", "w", "m"]), ["Watch", "Mouse"])
    }

    func testMove() {
        let groups = [["p", "w"], ["a"], ["m"]]
        XCTAssertEqual(DeviceOrder.moved("p", to: 1, in: groups), [["a"], ["p", "w"], ["m"]])
        XCTAssertEqual(DeviceOrder.moved("p", to: 9, in: groups), [["a"], ["m"], ["p", "w"]])
        XCTAssertEqual(DeviceOrder.moved("m", to: -1, in: groups), [["m"], ["p", "w"], ["a"]])
        XCTAssertEqual(DeviceOrder.moved("w", to: 0, in: groups), groups)
        XCTAssertEqual(DeviceOrder.saved(groups, previous: ["old", "m", "p"]), ["p", "w", "a", "m", "old"])
    }

    func testNestedRows() {
        let list = [
            Item(deviceID: DeviceOrder.macID, deviceName: "Mac", batteryLevel: 100),
            Item(deviceID: "m", deviceName: "Mouse", batteryLevel: 50, parentName: "Mac"),
            Item(deviceID: "c", deviceName: "Case", batteryLevel: 58),
            Item(deviceID: "l", deviceName: "Left", batteryLevel: 94, parentName: "Case"),
            Item(deviceID: "r", deviceName: "Right", batteryLevel: 71, parentName: "Case"),
            Item(deviceID: "p", deviceName: "iPhone", batteryLevel: 90),
            Item(deviceID: "w", deviceName: "Watch", batteryLevel: 74, parentName: "iPhone"),
            Item(deviceID: "o", deviceName: "Other earbuds", batteryLevel: 40, parentName: "Missing case"),
        ]
        XCTAssertEqual(list.indices.map { DeviceOrder.isNested($0, in: list) },
                       [false, false, false, true, true, false, true, false])
        XCTAssertFalse(DeviceOrder.isNested(list.count, in: list))
    }
}
