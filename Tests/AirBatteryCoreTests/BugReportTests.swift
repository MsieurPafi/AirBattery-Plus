import XCTest
@testable import AirBatteryCore

final class BugReportTests: XCTestCase {
    func testNames() {
        let redactor = Redactor(names: [("Anna", "<user>"), ("Anna's iPhone", "Device 1"), ("Max", "Device 2"), ("iPhone", "Device 3")])
        XCTAssertEqual(redactor.redact("Read Anna's iPhone, ANNA, Max. Maximum on an iPhone"),
                       "Read Device 1, <user>, Device 2. Maximum on an iPhone")
        XCTAssertEqual(Redactor(names: [("Bob (2) $1", "Device 1")]).redact("Bob (2) $1 connected"), "Device 1 connected")
        XCTAssertEqual(Redactor(names: [("Écouteurs d’Éléonore", "Device 1")]).redact("écouteurs d’éléonore: 50%"), "Device 1: 50%")
    }

    func testAddresses() {
        let redactor = Redactor(names: [])
        for (text, expected) in [
            ("a1:b2:C3:d4:e5:f6", "<address>"), ("A1-B2-C3-D4-E5-F6", "<address>"),
            ("00008160-0004683222A00036", "<id>"), (String(repeating: "a1", count: 20), "<id>"),
            ("E621E1F8-C36C-495A-93FC-0C247A3E6E5F", "<id>"),
            ("192.168.1.24", "<ip>"), ("fe80::1c2b:3aff%en0", "<ip>"), ("2001:db8:1:2:3:4:5:6", "<ip>"),
            ("/Users/anna/Library", "/Users/<user>/Library"), ("anna.b@example.com", "<email>"),
            ("nc2-ABCDEFGHIJKLMNOPQRSTUVWXYZ", "<group code>"), ("MacBook-Air-de-Lea.local", "<host>"),
        ] {
            XCTAssertEqual(redactor.redact("x \(text) y"), "x \(expected) y")
        }
    }

    func testKeepsWhatHelps() {
        let text = "2026-12-27 17:37:48.090 Df [io.github.msieurpafi.AirBattery:idevice] Read over Wi-Fi: 85% 0x054C 0x0CE6 Mac14,5 1.15.0 (26B131)"
        XCTAssertEqual(Redactor(names: []).redact(text), text)
    }

    func testMarkdown() {
        let report = BugReport(sections: [.init(title: "App", lines: ["Version: 1"]), .init(title: "Empty", lines: [])],
                               logs: "Lea ``` 10.0.0.1")
        XCTAssertEqual(report.markdown(Redactor(names: [("Lea", "<user>")])),
                       "### App\n- Version: 1\n\n### Logs\n```text\n<user> ''' <ip>\n```\n")
    }
}
