//
//  DeviceEntry.swift
//  Shared by the app, the widget, the login helper and abt; tested with `swift test`.
//
//  Settings that name a device: alerts, pinned and hidden devices (issue #56, D-034). They were
//  lists of names, lost when a device was renamed. An entry now also holds the device's
//  permanent identifier, added as soon as there is no doubt which device it means.
//

import Foundation

/// What an entry is compared with.
struct EntryTarget {
    var name: String
    /// Permanent identifier (DeviceRegistry). Nil for this Mac, or without a registry.
    var id: String?
    /// Another Mac's device (Nearcast): its identifier comes from that Mac's registry, so the
    /// same device has another one here. The name still counts.
    var isRemote = false
}

protocol DeviceEntry {
    var name: String { get set }
    var stableID: String? { get set }
}

extension DeviceEntry {
    func matches(_ target: EntryTarget) -> Bool {
        if let stableID = stableID, let id = target.id {
            if stableID == id { return true }
            if !target.isRemote { return false }
        }
        return DeviceIdentity.sameName(name, target.name)
    }
}

struct DeviceRef: DeviceEntry, Codable, Equatable {
    var name: String
    var stableID: String? = nil

    /// The names stay in the setting used by older versions, which only know them; the
    /// identifiers are saved beside. A name without identifier was added by an older version.
    static func merge(names: [String], saved: [DeviceRef]) -> [DeviceRef] {
        var saved = saved
        return names.map { name in
            guard let index = saved.firstIndex(where: { $0.name == name }) else { return DeviceRef(name: name) }
            return saved.remove(at: index)
        }
    }
}

extension Array where Element: DeviceEntry {
    func contains(_ target: EntryTarget) -> Bool { return contains { $0.matches(target) } }

    /// The entry of a device: with its identifier rather than only its name.
    func entry(for target: EntryTarget) -> Element? {
        return first { $0.stableID != nil && $0.stableID == target.id } ?? first { $0.matches(target) }
    }

    /// Ties the entries that only have a name to their device, and follows renamed devices.
    /// - `devices`: this Mac's listed devices.
    /// - `isKnown`: whether an identifier is in the registry; it isn't after the registry was
    ///   lost, and the name is then all that's left.
    /// - `isOnlyOne`: whether no other known device has the same name.
    /// - `successor`: the device that replaced this one, if any. It takes over its entry, which
    ///   nothing in the app could remove any more, unless it already has its own.
    func bound(to devices: [EntryTarget], isKnown: (String) -> Bool, isOnlyOne: (String) -> Bool,
               successor: (String) -> String? = { _ in nil }) -> [Element] {
        var result: [Element] = []
        for var entry in self {
            if let id = entry.stableID, let newID = successor(id) {
                if (self + result).contains(where: { $0.stableID == newID }) { continue }
                entry.stableID = newID
            }
            result.append(entry)
        }
        for index in result.indices {
            if let id = result[index].stableID, !isKnown(id) { result[index].stableID = nil }
            if let id = result[index].stableID {
                if let device = devices.first(where: { $0.id == id }), !DeviceIdentity.sameName(device.name, result[index].name) {
                    result[index].name = device.name
                }
                continue
            }
            let matches = devices.filter { $0.id != nil && result[index].matches($0) }
            guard matches.count == 1, let id = matches[0].id, isOnlyOne(id),
                  !result.contains(where: { $0.stableID == id }) else { continue }
            result[index].stableID = id
        }
        return result
    }
}

/// A device looked up by a name typed by the user: the widget's setting, AppleScript.
protocol NamedDevice {
    var deviceName: String { get }
    /// The name chosen in the settings (DeviceLook), else its own.
    var displayName: String { get }
    /// Names it had before, nil if unknown.
    var formerNames: [String]? { get }
}

extension NamedDevice {
    var displayName: String { return deviceName }
}

extension Array where Element: NamedDevice {
    /// By the name shown, else its own, else a name it had before, if only one device had it.
    func device(named name: String) -> Element? {
        if name.isEmpty { return nil }
        if let device = first(where: { DeviceIdentity.sameName($0.displayName, name) }) { return device }
        if let device = first(where: { DeviceIdentity.sameName($0.deviceName, name) }) { return device }
        let renamed = filter { $0.formerNames?.containsDeviceName(name) ?? false }
        return renamed.count == 1 ? renamed[0] : nil
    }
}

/// Another Mac's devices (Nearcast) that this one already lists.
enum NearcastDuplicates {
    typealias Row = (id: String, name: String)

    /// The same identifier or the same name, except two different UDIDs: two iPhones called
    /// "iPhone". Every Mac's own battery has the same identifier.
    static func isListed(_ remote: Row, in local: [Row]) -> Bool {
        let id = remote.id == DeviceOrder.macID ? "" : remote.id
        return DeviceIdentity.matchIndex(id: id, name: remote.name, in: local) != nil
    }
}
