import XCTest
@testable import AirBatteryCore

final class DeviceRegistryTests: XCTestCase {
    private let udid = "00008160-0004683222A00036", udid2 = "00008150-000A1B2C3D4E5F60"
    private let uuid = "C0FFEE00-0000-0000-0000-000000000001", uuid2 = "C0FFEE00-0000-0000-0000-000000000002"
    private let mac = "aa-bb-cc-dd-ee-01", mac2 = "AA:BB:CC:DD:EE:02"

    private var registry = DeviceRegistry()
    private var clock = 0.0

    override func setUp() { registry = DeviceRegistry(); clock = 0 }

    @discardableResult
    private func see(_ id: String, _ name: String, _ type: String, model: String? = nil, paired: Set<String>? = nil) -> String? {
        clock += 1
        return registry.resolve(DeviceSighting(id: id, name: name, type: type, model: model), pairedAddresses: { paired }, now: clock)?.id
    }

    func testKeepsItsIDWhenRenamed() {
        let id = see(udid, "iPhone", "iPhone")
        XCTAssertEqual(see(udid, "iPhone de Côme", "iPhone"), id)
        XCTAssertEqual(registry.records.map(\.name), ["iPhone de Côme"])
        XCTAssertEqual(registry.records[0].formerNames, ["iPhone"])
    }

    func testOneDeviceSeenBySeveralSources() {
        let id = see(uuid, "iPhone", "iPhone")
        XCTAssertEqual(see(udid, "iPhone", "iPhone", model: "iPhone18,3"), id)
        XCTAssertEqual(see(mac, "iPhone", "MobilePhone"), id)
        // Every alias still leads to it once renamed
        XCTAssertEqual(see(udid, "Téléphone", "iPhone"), id)
        XCTAssertEqual(see(uuid, "iPhone", "iPhone"), id)
        XCTAssertEqual(see("AA:BB:CC:DD:EE:01", "iPhone", "MobilePhone"), id)
        XCTAssertEqual(registry.records.count, 1)
        XCTAssertEqual(registry.records[0].model, "iPhone18,3")
    }

    func testTwoUDIDsAreTwoDevices() {
        let a = see(udid, "iPhone", "iPhone"), b = see(udid2, "iPhone", "iPhone")
        XCTAssertNotEqual(a, b)
        // Bluetooth can't tell which one: a third record, and only one however often it changes
        let c = see(uuid, "iPhone", "iPhone")
        XCTAssertFalse([a, b].contains(c))
        XCTAssertEqual(see(uuid2, "iPhone", "iPhone"), c)
        XCTAssertEqual(registry.records.count, 3)
    }

    func testReplacedIPhoneSeenFirstOverBluetooth() throws {
        let old = try XCTUnwrap(see(udid, "iPhone", "iPhone"))
        XCTAssertEqual(see(uuid2, "iPhone", "iPhone"), old) // nothing tells them apart yet
        let new = try XCTUnwrap(see(udid2, "iPhone", "iPhone"))
        let doubt = try XCTUnwrap(see(uuid2, "iPhone", "iPhone"))
        XCTAssertFalse([old, new].contains(doubt))
        XCTAssertEqual(registry.record(id: doubt)?.isIdentified, false) // not shown beside the new one (DevicePlacement)
        XCTAssertNil(registry.successor(of: old))
        // A month without the old one
        clock += DeviceRegistry.replacedAfter + 10
        XCTAssertEqual(see(uuid2, "iPhone", "iPhone"), doubt) // the app may just have been closed
        see(udid2, "iPhone", "iPhone")
        registry.lastActivity = clock
        XCTAssertEqual(registry.successor(of: old), new)
        XCTAssertNil(registry.successor(of: new))
        XCTAssertEqual(see(uuid2, "iPhone", "iPhone"), new)
        XCTAssertEqual(see(uuid, "iPhone", "iPhone"), new)
        XCTAssertEqual(registry.records.map(\.id), [old, new])
    }

    func testNoSuccessorInDoubt() throws {
        let old = try XCTUnwrap(see(udid, "iPhone", "iPhone"))
        clock = DeviceRegistry.replacedAfter + 10
        see(udid2, "iPhone", "iPhone"); see(udid2.replacingOccurrences(of: "A", with: "B"), "iPhone", "iPhone")
        registry.lastActivity = clock
        XCTAssertNil(registry.successor(of: old))
        XCTAssertNil(registry.successor(of: "unknown"))
    }

    func testAccessoriesHaveNoSuccessor() throws {
        let old = try XCTUnwrap(see(mac, "DualSense", "Gamepad"))
        clock = 31 * 86400
        XCTAssertNotEqual(see(mac2, "DualSense", "Gamepad", paired: [mac, mac2]), old)
        registry.lastActivity = clock
        XCTAssertNil(registry.successor(of: old))
    }

    func testTwoAddressesAreTwoDevicesUnlessTheOldOneWasUnpaired() {
        let a = see(mac, "Mouse", "Mouse")
        XCTAssertNotEqual(see(mac2, "Mouse", "Mouse"), a) // paired devices unknown
        setUp()
        let b = see(mac, "Mouse", "Mouse")
        XCTAssertNotEqual(see(mac2, "Mouse", "Mouse", paired: [mac, mac2]), b)
        setUp()
        let c = see(mac, "Mouse", "Mouse")
        XCTAssertEqual(see(mac2, "Mouse", "Mouse", paired: [mac2]), c)
    }

    func testTypesThatDontMatchAreTwoDevices() {
        XCTAssertNotEqual(see(uuid, "Côme", "iPhone"), see(mac, "Côme", "Headphones"))
        XCTAssertEqual(see(mac2, "MX Anywhere 3", "general_bt"), see(uuid2, "MX Anywhere 3", "Mouse"))
        XCTAssertEqual(registry.records.last?.type, "Mouse")
    }

    func testAirPodsAreOneRecordWithParts() throws {
        let whole = try XCTUnwrap(see(mac, "AirPods Pro", "Headphones"))
        XCTAssertEqual(see(uuid, "AirPods Pro (boîtier)", "ap_case"), whole + ":case")
        XCTAssertEqual(see(uuid + "_All", "AirPods Pro 🄻🅁", "ap_pod_all"), whole + ":pods")
        XCTAssertEqual(see(uuid + "_Left", "AirPods Pro 🄻", "ap_pod_left"), whole + ":left")
        XCTAssertEqual(see(uuid + "_Right", "AirPods Pro 🅁", "ap_pod_right"), whole + ":right")
        XCTAssertEqual(registry.records.count, 1)
        XCTAssertEqual(registry.records[0].name, "AirPods Pro")
        XCTAssertEqual(registry.record(id: whole + ":left")?.id, whole)
    }

    func testHeadphonesWithoutACaseAreOneDevice() {
        // AirPods Max: "ap_case" over Bluetooth LE, "Headphones" in the logs
        XCTAssertEqual(see(uuid, "AirPods Max", "ap_case"), see(mac, "AirPods Max", "Headphones"))
    }

    func testKnownID() {
        let id = see(mac, "Souris", "Mouse")
        XCTAssertEqual(registry.knownID("AA:BB:CC:DD:EE:01"), id)
        XCTAssertNil(registry.knownID(mac2))
    }

    func testFormerNames() throws {
        see(uuid, "AirPods Pro (boîtier)", "ap_case"); see(uuid, "Mes AirPods (Case)", "ap_case")
        let pods = try XCTUnwrap(see(uuid + "_All", "Écouteurs 🄻🅁", "ap_pod_all"))
        XCTAssertEqual(registry.formerNames(pods), ["Mes AirPods 🄻🅁", "AirPods Pro 🄻🅁"])
        XCTAssertEqual(registry.formerNames("unknown"), [])
    }

    func testOnlyOneNamed() throws {
        let a = try XCTUnwrap(see(udid, "iPhone", "iPhone"))
        see(mac, "iPhone", "Headphones")
        XCTAssertTrue(registry.isOnlyOneNamed(a))
        see(udid2, "iPhone", "iPhone")
        XCTAssertFalse(registry.isOnlyOneNamed(a))
        XCTAssertFalse(registry.isOnlyOneNamed("unknown"))
    }

    func testPairedDevicesAreOnlyReadOnAConflict() {
        var reads = 0
        for id in [mac, mac, uuid, mac2, mac2] {
            registry.resolve(DeviceSighting(id: id, name: "Souris", type: "Mouse"), pairedAddresses: { reads += 1; return nil }, now: 1)
        }
        XCTAssertEqual(reads, 1)
    }

    func testAirPodsPartFirst() throws {
        let left = try XCTUnwrap(see(uuid + "_Left", "AirPods 🄻", "ap_pod_left"))
        XCTAssertTrue(left.hasSuffix(":left"))
        XCTAssertEqual(see(uuid, "AirPods (Case)", "ap_case"), String(left.dropLast(5)) + ":case")
    }

    func testPencilsOfTwoIPads() {
        XCTAssertNotEqual(see("Pencil_" + udid, "Apple Pencil", "ApplePencil"), see("Pencil_" + udid2, "Apple Pencil", "ApplePencil"))
    }

    func testControllerKnownByNameThenByAddress() {
        XCTAssertEqual(see("gamepad:DualSense", "DualSense", "Gamepad"), see(mac, "DualSense", "Gamepad"))
    }

    func testBluetoothGuessDoesNotReplaceTheType() {
        see(udid, "Tablette", "iPad"); see(uuid, "Tablette", "iPhone")
        XCTAssertEqual(registry.records.map(\.type), ["iPad"])
    }

    func testChangingUUIDsAreLimited() {
        let id = see(mac, "Casque", "Headphones")
        for i in 10..<40 { XCTAssertEqual(see("C0FFEE00-0000-0000-0000-0000000000\(i)", "Casque", "Headphones"), id) }
        XCTAssertEqual(registry.records[0].aliases.count, 1 + DeviceRegistry.maxOtherAliases)
        XCTAssertEqual(registry.records[0].aliases.first, "AA:BB:CC:DD:EE:01")
    }

    func testChangedOnlyWhenWorthAWrite() {
        func changed(_ id: String, _ name: String) -> Bool? {
            registry.resolve(DeviceSighting(id: id, name: name, type: "Gamepad"), now: 1)?.changed
        }
        XCTAssertEqual(changed(mac, "A"), true)
        XCTAssertEqual(changed(mac, "A"), false)
        XCTAssertEqual(changed(mac, "B"), true)
        XCTAssertEqual(changed(mac, "A"), false)
        XCTAssertEqual(changed(mac, "B"), false)
    }

    func testNothingToIdentify() {
        XCTAssertNil(see("", "Souris", "Mouse"))
        XCTAssertNil(see(mac, "", "Mouse"))
        XCTAssertTrue(registry.records.isEmpty)
    }
}

final class DeviceRegistryStoreTests: XCTestCase {
    private var folder = URL(fileURLWithPath: "/")
    private var url: URL { folder.appendingPathComponent("sub/devices.json") }
    private let mouse = DeviceSighting(id: "AA:BB:CC:DD:EE:01", name: "Souris", type: "Mouse")

    override func setUp() { folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString) }
    override func tearDown() { try? FileManager.default.removeItem(at: folder) }

    private func write(_ text: String) throws {
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data(text.utf8).write(to: url)
    }

    func testIDSurvivesARelaunch() {
        let id = DeviceRegistryStore(url: url).stableID(for: mouse)
        XCTAssertNotNil(id)
        XCTAssertEqual(DeviceRegistryStore(url: url).stableID(for: mouse), id)
    }

    func testAgesAreCountedFromTheLastLaunch() throws {
        let old = DeviceSighting(id: "00008160-0004683222A00036", name: "iPhone", type: "iPhone")
        let new = DeviceSighting(id: "00008150-000A1B2C3D4E5F60", name: "iPhone", type: "iPhone")
        let month = DeviceRegistry.replacedAfter + 1
        var store = DeviceRegistryStore(url: url)
        let oldID = try XCTUnwrap(store.stableID(for: old, now: 1))
        store = DeviceRegistryStore(url: url)
        let newID = store.stableID(for: new, now: month + 1)
        XCTAssertNil(store.successor(of: oldID)) // the app wasn't used for a month
        store = DeviceRegistryStore(url: url)
        XCTAssertEqual(store.successor(of: oldID), newID)
        XCTAssertFalse(try String(contentsOf: url, encoding: .utf8).contains("lastActivity"))
    }

    func testLastSeenAloneIsRarelyWritten() throws {
        let store = DeviceRegistryStore(url: url)
        _ = store.stableID(for: mouse, now: 10_000)
        let first = try Data(contentsOf: url)
        _ = store.stableID(for: mouse, now: 10_060)
        XCTAssertEqual(try Data(contentsOf: url), first)
        _ = store.stableID(for: mouse, now: 13_600)
        XCTAssertNotEqual(try Data(contentsOf: url), first)
    }

    func testDamagedFileIsSetAside() throws {
        try write("{oops")
        XCTAssertNotNil(DeviceRegistryStore(url: url).stableID(for: mouse))
        XCTAssertEqual(try String(contentsOf: url.appendingPathExtension("damaged"), encoding: .utf8), "{oops")
        XCTAssertEqual(DeviceRegistryStore(url: url).records.count, 1)
    }

    func testNewerFileIsNeverOverwritten() throws {
        for newer in [#"{"version":99,"records":[]}"#, #"{"version":99,"devices":{}}"#] {
            try write(newer)
            let store = DeviceRegistryStore(url: url)
            XCTAssertTrue(store.isReadOnly)
            XCTAssertNotNil(store.stableID(for: mouse))
            XCTAssertEqual(try String(contentsOf: url, encoding: .utf8), newer)
        }
    }

    func testFailedWriteKeepsTheIDAndIsRetried() throws {
        try Data().write(to: folder) // a file where the folder should be
        var errors = 0
        let store = DeviceRegistryStore(url: url) { _ in errors += 1 }
        let id = store.stableID(for: mouse, now: 10_000)
        XCTAssertNotNil(id)
        XCTAssertEqual(errors, 1)
        try FileManager.default.removeItem(at: folder)
        XCTAssertEqual(store.stableID(for: mouse, now: 10_001), id)
        XCTAssertEqual(DeviceRegistryStore(url: url).records.first?.id, id)
    }

    func testConcurrentSightingsGiveOneRecord() {
        let store = DeviceRegistryStore(url: url)
        DispatchQueue.concurrentPerform(iterations: 200) { _ in _ = store.stableID(for: self.mouse) }
        XCTAssertEqual(store.records.count, 1)
    }
}

final class DevicePlacementTests: XCTestCase {
    private typealias Row = DevicePlacement.Row
    private let iPhones = [Row(id: "U1", name: "iPhone", type: "iPhone", stableID: "a"),
                           Row(id: "U2", name: "iPhone", type: "iPhone", stableID: "b")]

    func testByPermanentID() {
        XCTAssertEqual(DevicePlacement.place(Row(id: "X", name: "Renamed", type: "iPhone", stableID: "b"), isIdentified: true, in: iPhones), .replace(1))
        XCTAssertEqual(DevicePlacement.place(Row(id: "X", name: "iPhone", type: "iPhone", stableID: "c"), isIdentified: true, in: iPhones), .append)
    }

    func testBluetoothCantTellWhichIPhone() {
        let unknown = Row(id: "UUID", name: "iPhone", type: "iPhone", stableID: "c")
        XCTAssertEqual(DevicePlacement.place(unknown, isIdentified: false, in: iPhones), .ignore)
        XCTAssertEqual(DevicePlacement.place(unknown, isIdentified: false, in: iPhones + [unknown]), .ignore)
        // Shown when neither is listed any more
        let offline = iPhones.map { Row(id: $0.id, name: $0.name, type: $0.type, stableID: $0.stableID, isListed: false) }
        XCTAssertEqual(DevicePlacement.place(unknown, isIdentified: false, in: offline), .append)
    }

    func testOtherKindsAndPartsAreNotInTheWay() {
        let headphones = [Row(id: "M", name: "Côme", type: "Headphones", stableID: "a")]
        XCTAssertEqual(DevicePlacement.place(Row(id: "UUID", name: "Côme", type: "iPhone", stableID: "c"), isIdentified: false, in: headphones), .append)
        let whole = [Row(id: "M", name: "AirPods", type: "Headphones", stableID: "a")]
        XCTAssertEqual(DevicePlacement.place(Row(id: "UUID", name: "AirPods", type: "ap_case", stableID: "c:case"), isIdentified: false, in: whole), .append)
    }

    func testWithoutPermanentID() {
        XCTAssertEqual(DevicePlacement.place(Row(id: "X", name: "iPhone", type: "iPhone"), isIdentified: false, in: iPhones), .replace(0))
        XCTAssertEqual(DevicePlacement.place(Row(id: "X", name: "New", type: "iPhone"), isIdentified: false, in: iPhones), .append)
    }
}
