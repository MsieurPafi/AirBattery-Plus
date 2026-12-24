//
//  GamepadReading.swift
//  Shared by the app, the widget, the login helper and abt; tested with `swift test`.
//

import Foundation

/// Battery of a game controller, from GCDeviceBattery's values.
struct GamepadReading: Equatable {
    let level: Int
    /// Device.isCharging: 0 on battery, 1 charging, 5 plugged in and full (plug icon).
    let charging: Int

    /// `state` is GCDeviceBattery.State's raw value: -1 unknown, 0 discharging, 1 charging,
    /// 2 full (plugged in). Nil when the controller doesn't report its battery: the level then
    /// keeps its default, 0, with an unknown state.
    init?(level: Float, state: Int) {
        guard level.isFinite, !(state == -1 && level <= 0) else { return nil }
        self.level = min(100, max(0, Int((level * 100).rounded())))
        self.charging = state == 1 ? 1 : (state == 2 ? 5 : 0)
    }
}

/// Which device record a controller belongs to. GameController gives no address, so it is looked
/// up in the connected Bluetooth devices: the other sources use it as ID, and all of them then
/// update the same record, even if they name the controller differently.
struct GamepadIdentity: Equatable {
    typealias BluetoothDevice = (name: String, address: String, isGamepad: Bool)

    let id: String
    let name: String

    static func fallbackID(_ name: String) -> String { return "gamepad:" + name }
    var isBluetooth: Bool { return !id.hasPrefix("gamepad:") }

    /// Two different Bluetooth addresses: another controller, even with the same name.
    func isOtherController(than recordID: String) -> Bool {
        let a = DeviceIdentity.normalizedID(id), b = DeviceIdentity.normalizedID(recordID)
        return Self.isAddress(a) && Self.isAddress(b) && a != b
    }

    private static func isAddress(_ id: String) -> Bool {
        return id.range(of: "^[0-9A-F]{2}(:[0-9A-F]{2}){5}$", options: .regularExpression) != nil
    }

    /// One identity per controller, in the same order. A controller gets a Bluetooth identity
    /// only when there is no doubt: the only one with that name, or the only controller of all
    /// (renamed in macOS). Identical controllers can't be told apart: "Name", "Name 2".
    static func resolve(_ names: [String], bluetooth: [BluetoothDevice], known: [String: GamepadIdentity] = [:]) -> [GamepadIdentity] {
        let gamepads = bluetooth.filter { $0.isGamepad }
        var seen: [String: Int] = [:]
        return names.map { name in
            seen[name, default: 0] += 1
            if names.filter({ $0 == name }).count > 1 {
                let unique = seen[name] == 1 ? name : "\(name) \(seen[name]!)"
                return GamepadIdentity(id: fallbackID(unique), name: unique)
            }
            let sameName = bluetooth.filter { $0.name == name }
            if sameName.count == 1 { return GamepadIdentity(id: sameName[0].address, name: name) }
            if names.count == 1, gamepads.count == 1 { return GamepadIdentity(id: gamepads[0].address, name: gamepads[0].name) }
            return known[name] ?? GamepadIdentity(id: fallbackID(name), name: name)
        }
    }
}
