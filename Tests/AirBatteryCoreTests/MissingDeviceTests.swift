import XCTest
@testable import AirBatteryCore

final class MissingDeviceTests: XCTestCase {
    private func item(_ check: DiagnosticItem.Check, _ kind: MissingDeviceKind, _ facts: DiagnosticFacts) -> DiagnosticItem? {
        return Diagnosis(kind, facts).items.first { $0.check == check }
    }

    func testMockupIPhone() {
        // Search off, plugged in, not trusted: two points to fix
        let diagnosis = Diagnosis(.iPhone, DiagnosticFacts(searchNetwork: false, phone: .locked))
        XCTAssertEqual(diagnosis.items.map(\.check), [.search, .phone, .visibility, .localNetwork])
        XCTAssertEqual(diagnosis.items.map(\.status), [.problem, .problem, .ok, .unknown])
        XCTAssertEqual(diagnosis.items[0].action, .enableNetworkSearch)
        XCTAssertEqual(diagnosis.problems, 2)
        XCTAssertFalse(diagnosis.needsReport)
    }

    func testMockupSilentMouse() {
        let mouse = DiagnosticFacts.Connected(name: "M", type: "Mouse", hasLevel: false)
        let diagnosis = Diagnosis(.accessory, DiagnosticFacts(searchMoreBLE: true, connected: [mouse]))
        XCTAssertEqual(diagnosis.items.map(\.check), [.search, .bluetooth, .connected, .visibility, .level])
        XCTAssertTrue(diagnosis.needsReport)
        XCTAssertEqual(diagnosis.silentType, "Mouse")
    }

    func testOtherSearchesComeBeforeTheReport() {
        let mouse = DiagnosticFacts.Connected(name: "M", type: "Mouse", hasLevel: false)
        let off = Diagnosis(.accessory, DiagnosticFacts(searchMoreBT: false, connected: [mouse]))
        XCTAssertFalse(off.needsReport)
        XCTAssertNil(off.items.first { $0.check == .level })
        XCTAssertEqual(off.items.last?.action, .enableMoreBT)
        // The beta search is only offered: it doesn't hold back the report
        let beta = Diagnosis(.accessory, DiagnosticFacts(connected: [mouse]))
        XCTAssertEqual(beta.items.first { $0.check == .moreBLE }?.status, .unknown)
        XCTAssertTrue(beta.needsReport)
    }

    func testSearchOffExplainsTheMissingLevel() {
        let mouse = DiagnosticFacts.Connected(name: "M", type: "Mouse", hasLevel: false)
        for kind in [MissingDeviceKind.accessory, .gamepad] {
            let diagnosis = Diagnosis(kind, DiagnosticFacts(searchBluetooth: false, connected: [mouse]))
            XCTAssertFalse(diagnosis.needsReport)
            XCTAssertEqual(diagnosis.items.first?.action, .enableBluetoothSearch)
        }
    }

    func testNoConclusionRightAfterAFix() {
        let mouse = DiagnosticFacts.Connected(name: "M", type: "Mouse", hasLevel: false)
        for kind in [MissingDeviceKind.accessory, .gamepad] {
            let waiting = Diagnosis(kind, DiagnosticFacts(connected: [mouse], isWaiting: true))
            XCTAssertEqual(waiting.items.first { $0.check == .levelPending }?.status, .unknown)
            XCTAssertFalse(waiting.needsReport)
            XCTAssertTrue(waiting.isWaiting)
            // Later, without an answer, the report is offered
            XCTAssertTrue(Diagnosis(kind, DiagnosticFacts(connected: [mouse])).needsReport)
        }
        // The level came meanwhile
        let read = DiagnosticFacts.Connected(name: "M", type: "Mouse", hasLevel: true)
        XCTAssertFalse(Diagnosis(.accessory, DiagnosticFacts(connected: [read], isWaiting: true)).isWaiting)
        let mac = Diagnosis(.mac, DiagnosticFacts(nearcastOn: true, nearcastGroup: true, isWaiting: true))
        XCTAssertEqual(mac.items.first { $0.check == .nearcastMacs }?.status, .unknown)
        XCTAssertTrue(mac.isWaiting)
    }

    func testABlockedDeviceSaysNothingAboutItsLevel() {
        let devices = ["A", "B"].map { DiagnosticFacts.Connected(name: $0, type: "Mouse", hasLevel: false) }
        let blocked = Diagnosis(.accessory, DiagnosticFacts(searchMoreBT: false, connected: [devices[0]], blocked: ["A"]))
        XCTAssertEqual(blocked.items.map(\.check), [.search, .bluetooth, .connected, .visibility])
        // Another one is still reported
        let both = Diagnosis(.accessory, DiagnosticFacts(connected: devices, blocked: ["A"]))
        XCTAssertEqual(both.items.first { $0.check == .level }?.names, ["B"])
    }

    func testBluetooth() {
        XCTAssertEqual(item(.bluetooth, .airPods, DiagnosticFacts(bluetooth: .off))?.action, .openBluetoothSettings)
        XCTAssertEqual(item(.bluetooth, .airPods, DiagnosticFacts(bluetooth: .denied))?.action, .openBluetoothPrivacy)
        XCTAssertEqual(item(.bluetooth, .airPods, DiagnosticFacts(bluetooth: .unknown))?.status, .unknown)
        // USB controller
        let pad = DiagnosticFacts.Connected(name: "P", type: "Gamepad", hasLevel: true)
        XCTAssertNil(item(.bluetooth, .gamepad, DiagnosticFacts(bluetooth: .off, connected: [pad])))
    }

    func testVisibility() {
        let hidden = item(.visibility, .iPhone, DiagnosticFacts(hidden: ["A"], blocked: ["A", "B"]))
        XCTAssertEqual(hidden?.status, .problem)
        XCTAssertEqual(hidden?.action, .show(["A", "B"]))
        // A hidden name of unknown kind: not claimed as a problem, nor as fine
        XCTAssertEqual(item(.visibility, .iPhone, DiagnosticFacts(unmatched: ["C"]))?.status, .unknown)
        XCTAssertEqual(item(.allowlist, .iPhone, DiagnosticFacts(allowlist: true))?.status, .unknown)
    }

    func testWatchNeedsItsIPhone() {
        XCTAssertEqual(item(.phone, .watch, DiagnosticFacts())?.status, .problem)
        XCTAssertEqual(item(.phoneRead, .watch, DiagnosticFacts())?.status, .unknown)
        let read = DiagnosticFacts(phoneRead: true)
        XCTAssertEqual(item(.phone, .watch, read)?.status, .ok)
        XCTAssertEqual(item(.phoneRead, .watch, read)?.status, .problem)
        XCTAssertNil(item(.phoneRead, .watch, DiagnosticFacts(phoneRead: true, visible: ["W"])))
    }

    func testMac() {
        XCTAssertEqual(Diagnosis(.mac, DiagnosticFacts()).items.first?.check, .nearcastGroup)
        XCTAssertEqual(item(.nearcast, .mac, DiagnosticFacts(nearcastGroup: true))?.action, .enableNearcast)
        XCTAssertEqual(item(.nearcastMacs, .mac, DiagnosticFacts(nearcastOn: true, nearcastGroup: true))?.status, .problem)
        XCTAssertEqual(Diagnosis(.mac, DiagnosticFacts(nearcastOn: true, nearcastGroup: true, macs: ["M"])).problems, 0)
    }
}
