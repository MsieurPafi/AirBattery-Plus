//
//  BatteryParsing.swift
//  Shared by the app, the widget, the login helper and abt; tested with `swift test`.
//

import Foundation

enum BatteryParsing {
    /// Level and charging state from `ideviceinfo -q com.apple.mobile.battery` or `comptest`
    /// output ("BatteryCurrentCapacity: 85", "BatteryIsCharging: true"). Nil if either is
    /// missing or malformed: the tools' output must never crash the app.
    /// `state` is the app's isCharging value: 1 charging, 5 plugged in but not (yet) charging,
    /// 0 neither. An iPhone reports "ExternalConnected: true" as soon as it's plugged in, but
    /// "BatteryIsCharging" only 15 s to over a minute later (measured on an iPhone 17).
    static func ideviceBattery(_ lines: [String]) -> (level: Int, charging: Bool, state: Int)? {
        func value(_ key: String) -> String? {
            return lines.first(where: { $0.contains(key) })?
                .components(separatedBy: ": ").last?
                .trimmingCharacters(in: .whitespaces)
        }
        guard let levelText = value("BatteryCurrentCapacity"), let level = Int(levelText),
              let chargingText = value("BatteryIsCharging"), let charging = Bool(chargingText) else { return nil }
        let pluggedIn = value("ExternalConnected").flatMap { Bool($0) } ?? false
        return (min(100, max(0, level)), charging, charging ? 1 : (pluggedIn ? 5 : 0))
    }

    /// Level from a percentage written by `system_profiler`: "62%", "62 %", or "62\u{a0}%" with
    /// a non-breaking space (seen on macOS 27.2.1). Reads the first run of digits, whatever
    /// surrounds it. Nil if there is none, or if it's not between 0 and 100.
    static func percentage(_ text: String) -> Int? {
        let digits = text.drop(while: { $0.wholeNumberValue == nil })
            .prefix(while: { $0.wholeNumberValue != nil })
            .prefix(4)
            .compactMap(\.wholeNumberValue)
        guard !digits.isEmpty else { return nil }
        let level = digits.reduce(0) { $0 * 10 + $1 }
        return level <= 100 ? level : nil
    }
}
