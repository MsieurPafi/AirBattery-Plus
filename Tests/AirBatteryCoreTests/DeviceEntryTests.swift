import XCTest
@testable import AirBatteryCore

final class DeviceEntryTests: XCTestCase {
    private let mouse = EntryTarget(name: "Souris", id: "m")

    private func bind(_ refs: [DeviceRef], _ devices: [EntryTarget], known: Set<String> = ["m", "a", "b"], only: Bool = true) -> [DeviceRef] {
        refs.bound(to: devices, isKnown: known.contains, isOnlyOne: { _ in only })
    }

    func testANameIsTiedToItsDeviceThenFollowsIt() {
        let refs = bind([DeviceRef(name: "Souris")], [mouse])
        XCTAssertEqual(refs, [DeviceRef(name: "Souris", stableID: "m")])
        let renamed = EntryTarget(name: "MX", id: "m")
        XCTAssertTrue(refs.contains(renamed))
        XCTAssertEqual(bind(refs, [renamed]), [DeviceRef(name: "MX", stableID: "m")])
        // Another device that takes the old name isn't concerned
        XCTAssertFalse(refs.contains(EntryTarget(name: "Souris", id: "other")))
    }

    func testInDoubtTheNameStays() {
        let iPhones = [EntryTarget(name: "iPhone", id: "a"), EntryTarget(name: "iPhone", id: "b")]
        let ref = DeviceRef(name: "iPhone")
        XCTAssertEqual(bind([ref], iPhones), [ref])
        XCTAssertTrue([ref].contains(iPhones[0]) && [ref].contains(iPhones[1]))
        XCTAssertEqual(bind([ref], [iPhones[0]], only: false), [ref]) // the other one isn't listed now
        XCTAssertEqual(bind([ref], []), [ref])
    }

    func testRemoteDevicesMatchByNameToo() {
        let refs = [DeviceRef(name: "Souris", stableID: "m")]
        XCTAssertTrue(refs.contains(EntryTarget(name: "Souris", id: "elsewhere", isRemote: true)))
        XCTAssertFalse(refs.contains(EntryTarget(name: "Clavier", id: "elsewhere", isRemote: true)))
        XCTAssertTrue(refs.contains(EntryTarget(name: "Souris", id: nil)))
    }

    func testLostRegistryFallsBackToTheName() {
        XCTAssertEqual(bind([DeviceRef(name: "Souris", stableID: "gone")], [mouse]), [DeviceRef(name: "Souris", stableID: "m")])
        XCTAssertEqual(bind([DeviceRef(name: "Souris", stableID: "gone")], []), [DeviceRef(name: "Souris")])
    }

    func testAReplacedDeviceGivesItsEntryToTheNewOne() {
        let old = DeviceRef(name: "iPhone", stableID: "a"), new = DeviceRef(name: "iPhone", stableID: "b")
        func bound(_ refs: [DeviceRef]) -> [DeviceRef] {
            refs.bound(to: [], isKnown: { _ in true }, isOnlyOne: { _ in false }, successor: { $0 == "a" ? "b" : nil })
        }
        XCTAssertEqual(bound([old, DeviceRef(name: "Souris", stableID: "m")]), [new, DeviceRef(name: "Souris", stableID: "m")])
        XCTAssertEqual(bound([old, new]), [new])
        XCTAssertEqual(bound([old, old]), [new])
        // Hidden devices: no successor given, nothing moves
        XCTAssertEqual([old].bound(to: [EntryTarget(name: "iPhone", id: "b")], isKnown: { _ in true }, isOnlyOne: { _ in false }), [old])
    }

    func testCaseNameInAnotherLanguageIsNotARename() {
        let refs = [DeviceRef(name: "AirPods (Case)", stableID: "a")]
        XCTAssertEqual(bind(refs, [EntryTarget(name: "AirPods (boîtier)", id: "a")]), refs)
    }

    func testEntryPrefersTheIdentifier() {
        let refs = [DeviceRef(name: "iPhone"), DeviceRef(name: "iPhone", stableID: "b")]
        XCTAssertEqual(refs.entry(for: EntryTarget(name: "iPhone", id: "b")), refs[1])
        XCTAssertEqual(refs.entry(for: EntryTarget(name: "iPhone", id: "a")), refs[0])
    }

    private struct Named: NamedDevice, Equatable { var deviceName: String; var formerNames: [String]? }

    func testDeviceNamedByTheUser() {
        let list = [Named(deviceName: "MX", formerNames: ["Souris"]), Named(deviceName: "Clavier", formerNames: nil)]
        XCTAssertEqual(list.device(named: "Clavier"), list[1])
        XCTAssertEqual(list.device(named: "Souris"), list[0])
        XCTAssertNil(list.device(named: ""))
        XCTAssertNil(list.device(named: "Casque"))
        // A device that has the name now comes first; two that had it can't be told apart
        let current = Named(deviceName: "Souris", formerNames: nil)
        XCTAssertEqual((list + [current]).device(named: "Souris"), current)
        XCTAssertNil((list + [Named(deviceName: "Autre", formerNames: ["Souris"])]).device(named: "Souris"))
    }

    func testNearcastDuplicates() {
        let udid = "00008160-0004683222A00036", udid2 = "00008150-000A1B2C3D4E5F60"
        let local = [(id: DeviceOrder.macID, name: "MacBook Pro"), (id: udid, name: "iPhone")]
        XCTAssertTrue(NearcastDuplicates.isListed((udid, "Ancien nom"), in: local))
        XCTAssertTrue(NearcastDuplicates.isListed(("uuid", "iPhone"), in: local))
        XCTAssertFalse(NearcastDuplicates.isListed((udid2, "iPhone"), in: local))
        XCTAssertFalse(NearcastDuplicates.isListed((DeviceOrder.macID, "MacBook Air"), in: local))
    }

    func testListEditedByAnOlderVersion() {
        let saved = [DeviceRef(name: "Souris", stableID: "m"), DeviceRef(name: "iPhone", stableID: "a"), DeviceRef(name: "iPhone", stableID: "b")]
        XCTAssertEqual(DeviceRef.merge(names: ["iPhone", "Clavier", "iPhone"], saved: saved), [saved[1], DeviceRef(name: "Clavier"), saved[2]])
        XCTAssertEqual(DeviceRef.merge(names: ["Souris"], saved: []), [DeviceRef(name: "Souris")])
        XCTAssertEqual(DeviceRef.merge(names: [], saved: saved), [])
    }
}
