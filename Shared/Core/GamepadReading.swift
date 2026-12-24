//
//  GamepadReading.swift
//  Shared by the app, the widget, the login helper and abt; tested with `swift test`.
//

import Foundation

/// Battery of a game controller, from GCDeviceBattery's values.
struct GamepadReading: Equatable {
    let level: Int
    let isCharging: Bool

    /// `state` is GCDeviceBattery.State's raw value: -1 unknown, 0 discharging, 1 charging,
    /// 2 full (plugged in). Nil when the controller doesn't report its battery: the level then
    /// keeps its default, 0, with an unknown state.
    init?(level: Float, state: Int) {
        guard level.isFinite, !(state == -1 && level <= 0) else { return nil }
        self.level = min(100, max(0, Int((level * 100).rounded())))
        self.isCharging = state == 1 || state == 2
    }

    /// Two identical controllers have the same name, and the app would merge them into one
    /// device: the second one becomes "Name 2".
    static func uniqueNames(_ names: [String]) -> [String] {
        var seen: [String: Int] = [:]
        return names.map { name in
            seen[name, default: 0] += 1
            return seen[name] == 1 ? name : "\(name) \(seen[name]!)"
        }
    }
}
