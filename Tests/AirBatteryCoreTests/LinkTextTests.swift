import XCTest
@testable import AirBatteryCore

final class LinkTextTests: XCTestCase {
    /// The app's real "Learn more" texts, so that a new language is checked too.
    func testLearnMoreInEveryLanguage() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        let data = try Data(contentsOf: root.appendingPathComponent("AirBattery/Localizable.xcstrings"))
        let catalog = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
        let entry = try XCTUnwrap((catalog["strings"] as? [String: Any])?["Learn more"] as? [String: Any])
        let localizations = try XCTUnwrap(entry["localizations"] as? [String: [String: [String: String]]])
        var texts = try localizations.mapValues { try XCTUnwrap($0["stringUnit"]?["value"]) }
        texts["en"] = texts["en"] ?? "Learn more"

        for (language, text) in texts {
            let expected = language.hasPrefix("zh") ? text.map(String.init).joined(separator: "\u{2060}") : text
            // Compare scalars: Swift's == would do, but this shows invisible characters on failure
            XCTAssertEqual(LinkText.unbroken(text).unicodeScalars.map(\.value), expected.unicodeScalars.map(\.value), language)
        }
        XCTAssertEqual(LinkText.unbroken(try XCTUnwrap(texts["fr"])), "En\u{A0}savoir\u{A0}plus")
        XCTAssertEqual(LinkText.unbroken(try XCTUnwrap(texts["zh-Hans"])), "进\u{2060}一\u{2060}步\u{2060}了\u{2060}解")
    }
}
