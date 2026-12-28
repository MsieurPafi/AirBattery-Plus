import XCTest
@testable import AirBatteryCore

final class WidgetChoiceTests: XCTestCase {
    func testIdentifiers() {
        XCTAssertEqual(WidgetChoice.id(stableID: "a", deviceID: "x", name: "iPhone", isRemote: true), "a")
        XCTAssertEqual(WidgetChoice.id(stableID: nil, deviceID: DeviceOrder.macID, name: "MacBook", isRemote: false), DeviceOrder.macID)
        XCTAssertEqual(WidgetChoice.id(stableID: nil, deviceID: DeviceOrder.macID, name: "MacBook", isRemote: true), "nearcast:MacBook")
    }

    func testAirPodsParts() {
        func index(_ id: String, _ list: [(String, Int)]) -> Int? { return WidgetChoice.index(of: id, in: list.map { (id: $0.0, level: $0.1) }) }
        let paired = [("p", 10), ("a:case", 80), ("a:pods", 60)], split = [("a:case", 80), ("a:left", 60), ("a:right", 40)]
        XCTAssertEqual(index("a:pods", paired), 2)
        XCTAssertEqual(index("a:pods", split), 2)
        XCTAssertEqual(index("a:left", split), 1)
        XCTAssertEqual(index("a:left", paired), 2)
        XCTAssertEqual(index("a", paired), 1)
        XCTAssertEqual(index("a:case", [("a", 50)]), 0)
        XCTAssertNil(index("a:left", [("a:case", 80)]))
        XCTAssertNil(index("b", paired))
        XCTAssertNil(index("nearcast:MacBook", paired))
    }

    func testOfferedDevices() {
        let known = [WidgetChoice.Known(id: "a"), .init(id: "b", isBlocked: true), .init(id: "c", isHiddenInMenu: true), .init(id: "d"), .init(id: "e")]
        XCTAssertEqual(WidgetChoice.offered(known, listed: []), [0, 3, 4])
        XCTAssertEqual(WidgetChoice.offered(known, listed: ["d", "e:case", "e:pods"]), [0])
    }
}
