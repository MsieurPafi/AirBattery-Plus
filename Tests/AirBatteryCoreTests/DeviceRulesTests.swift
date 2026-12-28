import XCTest
@testable import AirBatteryCore

final class DeviceRulesTests: XCTestCase {
    private func target(_ name: String, _ id: String? = nil, remote: Bool = false) -> EntryTarget {
        return EntryTarget(name: name, id: id, isRemote: remote)
    }

    func testOlderSettings() {
        let blocklist = DeviceRules(saved: [], names: ["JBL"], blocksNew: false)
        XCTAssertTrue(blocklist.isBlocked(target("JBL", "a")))
        XCTAssertFalse(blocklist.isBlocked(target("Mouse", "b")))
        let allowlist = DeviceRules(saved: [], names: ["Mouse"], blocksNew: true)
        XCTAssertFalse(allowlist.isBlocked(target("Mouse", "b")))
        XCTAssertTrue(allowlist.isBlocked(target("JBL")))
    }

    func testListEditedByAnOlderVersion() {
        var rules = DeviceRules()
        rules.set(target("JBL", "a"), blocked: true)
        rules.set(target("Mouse", "b"), blocked: false)
        XCTAssertEqual(rules.legacyNames, ["JBL"])
        XCTAssertEqual(DeviceRules(saved: rules.rules, names: ["JBL"], blocksNew: false), rules)
        // Removed there, and another one added
        let edited = DeviceRules(saved: rules.rules, names: ["Mouse"], blocksNew: false)
        XCTAssertFalse(edited.isBlocked(target("JBL", "a")))
        XCTAssertTrue(edited.isBlocked(target("Mouse", "b")))
        // Its allowlist mode turned on: the list now means the opposite
        let flipped = DeviceRules(saved: rules.rules, names: ["JBL"], blocksNew: true)
        XCTAssertFalse(flipped.isBlocked(target("JBL", "a")))
        XCTAssertTrue(flipped.isBlocked(target("Mouse", "b")))
    }

    func testSameNameAndRename() {
        var rules = DeviceRules()
        rules.set(target("iPhone", "a"), blocked: true)
        XCTAssertTrue(rules.isBlocked(target("iPhone 2", "a")))
        XCTAssertFalse(rules.isBlocked(target("iPhone", "b")))
        // Not identified yet, or read by another Mac: by name
        XCTAssertTrue(rules.isBlocked(target("iPhone")))
        XCTAssertTrue(rules.isBlocked(target("iPhone", "z", remote: true)))
        let bound = DeviceRules(saved: [], names: ["Old"], blocksNew: false).bound(to: [target("Old", "a")], isKnown: { _ in true }, isOnlyOne: { _ in true })
        XCTAssertEqual(bound.rules, [DeviceRule(name: "Old", stableID: "a", isBlocked: true)])
        XCTAssertEqual(bound.bound(to: [target("New", "a")], isKnown: { _ in true }, isOnlyOne: { _ in true }).legacyNames, ["New"])
    }

    func testOneOfTwoDevicesWithTheSameName() {
        let a = target("iPhone", "a"), b = target("iPhone", "b")
        for blocksNew in [false, true] { // an older list holds both: blocked, then allowed
            var rules = DeviceRules(saved: [], names: ["iPhone"], blocksNew: blocksNew)
            rules.set(b, blocked: blocksNew, known: [a, b, target("Mouse", "m")])
            XCTAssertEqual(rules.isBlocked(a), !blocksNew)
            XCTAssertEqual(rules.isBlocked(b), blocksNew)
            XCTAssertEqual(rules.rules.count, 2)
            // Unchanged once saved with the list of names
            XCTAssertEqual(DeviceRules(saved: rules.rules, names: rules.legacyNames, blocksNew: blocksNew), rules)
        }
    }

    func testRenamedWhileBlocked() {
        let record = DeviceRecord(id: "m", aliases: ["UUID"], name: "Mouse", type: "Mouse", lastSeen: 50)
        var rules = DeviceRules(rules: [DeviceRule(name: "Mouse", stableID: "m", isBlocked: true)])
        func rows(_ name: String, seen: Double) -> [DeviceChoice] {
            let sighting = BlockedSightings.Sighting(device: DeviceSighting(id: "UUID", name: name, type: "general_bt"), lastSeen: seen)
            return DeviceChoice.list(records: [record], nearby: [sighting], remote: [], parents: [:], rules: rules, now: 100)
        }
        let renamed = rows("MX", seen: 90)
        XCTAssertEqual(renamed.map(\.name), ["MX"])
        XCTAssertEqual(renamed.map(\.isBlocked), [true])
        XCTAssertEqual(rows("Older", seen: 40).map(\.name), ["Mouse"])
        rules.set(renamed[0].target, blocked: false)
        XCTAssertFalse(rules.isBlocked(target("MX", "m")))
    }

    func testAirPodsAreOneDevice() {
        var rules = DeviceRules()
        rules.set(target("AirPods 🄻🅁", "a:pods"), blocked: true)
        XCTAssertEqual(rules.rules, [DeviceRule(name: "AirPods", stableID: "a", isBlocked: true)])
        for (name, id) in [("AirPods (boîtier)", "a:case"), ("AirPods 🄻", "a:left"), ("AirPods", "a")] { XCTAssertTrue(rules.isBlocked(target(name, id))) }
        // An older list with only the case keeps its meaning, until the whole gets a choice
        var part = DeviceRules(saved: [], names: ["AirPods (Case)"], blocksNew: false)
        XCTAssertTrue(part.isBlocked(target("AirPods (boîtier)", "a:case")))
        XCTAssertFalse(part.isBlocked(target("AirPods 🄻🅁", "a:pods")))
        part.set(target("AirPods", "a"), blocked: false)
        XCTAssertFalse(part.isBlocked(target("AirPods (boîtier)", "a:case")))
    }

    func testNewDevices() {
        var rules = DeviceRules()
        rules.set(target("JBL", "a"), blocked: true)
        rules.setBlocksNew(true, known: [target("JBL", "a"), target("Mouse", "b")])
        XCTAssertFalse(rules.isBlocked(target("Mouse", "b")))
        XCTAssertTrue(rules.isBlocked(target("JBL", "a")))
        XCTAssertTrue(rules.isBlocked(target("New", "c")))
        rules.setBlocksNew(false, known: [target("New", "c")])
        XCTAssertFalse(rules.isBlocked(target("New", "c")))
        XCTAssertTrue(rules.isBlocked(target("JBL", "a")))
        XCTAssertEqual(rules.legacyNames, ["JBL"])
    }

    func testRows() {
        func record(_ id: String, _ name: String, _ lastSeen: Double = 100) -> DeviceRecord {
            return DeviceRecord(id: id, aliases: [id], name: name, type: "iPhone", lastSeen: lastSeen)
        }
        func seen(_ name: String, _ type: String) -> BlockedSightings.Sighting {
            return .init(device: DeviceSighting(id: name, name: name, type: type), lastSeen: 90)
        }
        let old = 100 - DeviceChoice.maxAge - 1
        var rules = DeviceRules(saved: [], names: ["Zed"], blocksNew: true)
        rules.set(target("Kept", "k"), blocked: true)
        rules.set(target("Air", nil, remote: true), blocked: false)
        let rows = DeviceChoice.list(records: [record("w", "A Watch"), record("p", "iPhone"), record("o", "Gone", old), record("k", "Kept", old)],
                                     nearby: [seen("JBL", "Speaker"), seen("iPhone", "iPhone")], remote: [seen("AirPods (Case)", "ap_case"), seen("AirPods 🄻🅁", "ap_pod_all"), seen("Air", "Mac")],
                                     parents: ["w": "p"], rules: rules, now: 100)
        XCTAssertEqual(rows.map(\.name), ["Air", "AirPods", "iPhone", "A Watch", "JBL", "Kept"])
        XCTAssertEqual(rows.map(\.isChild), [false, false, false, true, false, false])
        XCTAssertEqual(rows.map(\.isBlocked), [false, true, true, true, true, true])
        XCTAssertEqual(rows.map(\.isNew), [false, true, true, true, true, false])
        XCTAssertEqual(DeviceChoice.otherNames(rules, rows: rows).map(\.name), ["Zed"])

        var looks = DeviceLooks()
        looks["p"] = DeviceLook(name: "Zoe's phone")
        let renamed = DeviceChoice.list(records: [record("p", "iPhone"), record("q", "Mouse")], nearby: [], remote: [], parents: [:], rules: rules, looks: looks, now: 100)
        XCTAssertEqual(renamed.map(\.displayName), ["Mouse", "Zoe's phone"])
        XCTAssertEqual(renamed.last?.target.name, "iPhone")

        let ordered = DeviceChoice.list(records: [record("w", "A Watch"), record("p", "iPhone"), record("m", "Mouse"), record("k", "Keyboard")], nearby: [],
                                        remote: [seen("Air", "Mac")], parents: ["w": "p"], rules: rules, order: ["m", "w", "p"], now: 100)
        XCTAssertEqual(DeviceChoice.groups(ordered).map { $0.map(\.id) }, [["m"], ["p", "w"], ["nearcast:Air"], ["k"]])
        XCTAssertEqual(ordered.filter(\.isMovable).map(\.id), ["m", "p", "k"])
    }

    func testSightings() {
        let sightings = BlockedSightings()
        for index in 0..<50 { sightings.note(DeviceSighting(id: "\(index)", name: "D\(index)", type: "Mouse"), now: Double(index)) }
        sightings.note(DeviceSighting(id: "x", name: "D49", type: "Mouse"), now: 60)
        XCTAssertEqual(sightings.all.count, BlockedSightings.limit)
        XCTAssertEqual(sightings.all.last?.device.id, "x")
        XCTAssertTrue(sightings.isRecent("D49", now: 100))
        XCTAssertFalse(sightings.isRecent("D49", now: 200))
    }

    // MARK: By name, for the help window

    func testBlockedTargetsFindTheOtherDeviceOfTheSameName() {
        // Only the shown iPhone is listed; the blocked one is known by its rule
        var rules = DeviceRules(rules: [DeviceRule(name: "iPhone", stableID: "B", isBlocked: true)])
        let listed = [EntryTarget(name: "iPhone", id: "A")]
        XCTAssertEqual(rules.blockedTargets(named: "iPhone", among: listed).map(\.id), ["B"])
        for target in rules.blockedTargets(named: "iPhone", among: listed) { rules.set(target, blocked: false) }
        XCTAssertTrue(rules.blockedTargets(named: "iPhone", among: listed).isEmpty)
    }

    func testShowingANameBlockedByNameOnly() {
        // Two iPhones, one listed, blocked by a rule that only has their name
        var rules = DeviceRules(rules: [DeviceRule(name: "iPhone", isBlocked: true)])
        let known = [EntryTarget(name: "iPhone", id: "A"), EntryTarget(name: "iPhone", id: "B")]
        for target in rules.blockedTargets(named: "iPhone", among: [known[0]]) { rules.set(target, blocked: false, known: known) }
        XCTAssertFalse(known.contains { rules.isBlocked($0) })
    }

    func testBlockedTargetsFollowARenamedDevice() {
        // Listed under its new name, blocked under the former one
        let rules = DeviceRules(rules: [DeviceRule(name: "Old", stableID: "A", isBlocked: true)])
        XCTAssertEqual(rules.blockedTargets(named: "New", among: [EntryTarget(name: "New", id: "A")]).map(\.id), ["A"])
    }

    func testBlockedTargetsWhenNewDevicesAreBlocked() {
        let rules = DeviceRules(rules: [DeviceRule(name: "Mouse", stableID: "A", isBlocked: false)], blocksNew: true)
        XCTAssertTrue(rules.blockedTargets(named: "Mouse", among: []).isEmpty)
        XCTAssertEqual(rules.blockedTargets(named: "Headset", among: []).map(\.name), ["Headset"])
    }

    func testBlockedTargetsOfANameWithoutRule() {
        XCTAssertTrue(DeviceRules().blockedTargets(named: "Mouse", among: []).isEmpty)
    }

    func testBlockedName() {
        let rules = DeviceRules(rules: [DeviceRule(name: "Mouse", stableID: "m", isBlocked: true), DeviceRule(name: "AirPods", isBlocked: true),
                                        DeviceRule(name: "Keyboard", isBlocked: false)], blocksNew: true)
        XCTAssertTrue(rules.hasBlockedName("Mouse"))
        XCTAssertTrue(rules.hasBlockedName("AirPods (Case)"))
        XCTAssertFalse(rules.hasBlockedName("Keyboard"))
        XCTAssertFalse(rules.hasBlockedName("Nobody knows")) // only blocked as a new device
        XCTAssertFalse(rules.hasBlockedName(""))
    }
}
