//
//  KeptLevels.swift
//  Shared by the app, the widget, the login helper and abt; tested with `swift test`.
//
//  The app starts with an empty list, and reads some devices only a minute or two later (an idle
//  iPhone). Until then, the widgets keep the levels of the last run (D-042). Only the widgets:
//  the menu, the alerts and the other Macs never see these.
//

import Foundation

protocol DatedDevice: ListedDevice {
    /// Last time the device was reported.
    var lastUpdate: Double { get }
    /// When its level was really read, if the source says so; else 0.
    var realUpdate: Double { get }
}

extension DatedDevice {
    var readTime: Double { return realUpdate != 0 ? realUpdate : lastUpdate }
}

enum KeptLevels {
    /// Even if offline devices stay longer in the menu ("Remove Offline Device").
    static let maxMinutes = 20

    static func isRecent<D: DatedDevice>(_ device: D, now: Double, disappearTime: Int) -> Bool {
        return now - device.readTime < Double(min(disappearTime, maxMinutes)) * 60
    }

    /// The devices of the last run that weren't read again since, and whose level is recent
    /// enough. This Mac's own battery is always known.
    static func remaining<D: DatedDevice>(_ kept: [D], read: [D], now: Double, disappearTime: Int) -> [D] {
        return kept.filter { device in
            device.deviceID != DeviceOrder.macID && isRecent(device, now: now, disappearTime: disappearTime)
                && !read.contains { replaces($0, device) }
        }
    }

    /// The widgets' list: this Mac first, then the devices read and the kept ones, each with its
    /// parent. The Mac is added last, or its Magic peripherals would go above it (`nested`).
    static func list<D: DatedDevice>(mac: D?, read: [D], kept: [D], thisMac: String?) -> [D] {
        return (mac.map { [$0] } ?? []) + (kept.isEmpty ? read : DeviceOrder.nested(read + kept, thisMac: thisMac))
    }

    /// Whether the row of a device just read takes the place of a kept one: the same device, or
    /// for AirPods the same part, which is a pair or two earbuds.
    private static func replaces<D: DatedDevice>(_ new: D, _ old: D) -> Bool {
        guard let newID = new.stableID, let oldID = old.stableID else {
            return new.deviceID == old.deviceID || DeviceIdentity.sameName(new.deviceName, old.deviceName)
        }
        guard EntryTarget(name: "", id: newID).whole.id == EntryTarget(name: "", id: oldID).whole.id else { return false }
        switch (DeviceRegistry.part(of: newID), DeviceRegistry.part(of: oldID)) {
        case (.main, _), (_, .main), (.pods, .left), (.pods, .right), (.left, .pods), (.right, .pods): return true
        case (let a, let b): return a == b
        }
    }
}
