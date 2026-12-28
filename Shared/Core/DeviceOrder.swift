//
//  DeviceOrder.swift
//  Shared by the app, the widget, the login helper and abt; tested with `swift test`.
//
//  Order of the device list in the menu, the Dock and the widget: each device right after
//  its parent (an iPhone's Watch, an iPad's Pencil, AirPods after their case), then the sort
//  setting. Used by AirBatteryModel.getAll() and AirBatteryModel.sortForDisplay().
//

import Foundation

/// What the order needs to know about a device (Device conforms in AirBatteryModel.swift).
protocol ListedDevice {
    var hasBattery: Bool { get }
    var deviceID: String { get }
    var deviceName: String { get }
    /// The name shown, used to sort by name.
    var displayName: String { get }
    var batteryLevel: Int { get }
    var parentName: String { get }
    /// Permanent identifiers (DeviceRegistry), nil in data from older versions.
    var stableID: String? { get }
    var parentID: String? { get }
}

extension ListedDevice {
    var displayName: String { return deviceName }
    var stableID: String? { return nil }
    var parentID: String? { return nil }

    /// By identifier when the child has its parent's, else by name.
    func isParent(of child: Self) -> Bool {
        guard child.parentName != "" else { return false }
        guard let parentID = child.parentID else { return child.parentName == deviceName }
        return stableID == parentID || deviceID == parentID
    }

    func hasSameParent(as other: Self) -> Bool {
        return parentName == other.parentName && parentID == other.parentID
    }
}

enum DeviceOrder {
    /// ID of the Mac's own battery in the lists (`ib2ab`), also for the other Macs over Nearcast.
    static let macID = "@MacInternalBattery"

    /// Each device without a parent, followed by its children; devices whose parent is this Mac
    /// come first. A device appears once, even when two parents share a name (an iPhone being
    /// reset is called "iPhone" again) and the child only has its parent's name.
    static func nested<D: ListedDevice>(_ list: [D], thisMac: String?) -> [D] {
        var order: [Int] = []
        var placed = Set<Int>()
        func place(_ index: Int) {
            if placed.insert(index).inserted { order.append(index) }
        }
        for index in list.indices where list[index].parentName == thisMac { place(index) }
        for index in list.indices where list[index].parentName == "" {
            place(index)
            for child in list.indices where list[index].isParent(of: list[child]) { place(child) }
        }
        // Children whose parent isn't listed
        for index in list.indices { place(index) }
        return order.map { list[$0] }
    }

    /// Whether the device at `index` is shown indented under its parent: its parent, or another
    /// child of it, must be the row just above. A child whose parent isn't listed (earbuds
    /// without their case) is a normal row, and so is a peripheral that has a Mac as parent.
    static func isNested<D: ListedDevice>(_ index: Int, in list: [D]) -> Bool {
        guard list.indices.contains(index), list[index].parentName != "" else { return false }
        var above = index - 1
        while above >= 0, !list[above].isParent(of: list[index]), list[above].hasSameParent(as: list[index]) { above -= 1 }
        return above >= 0 && list[above].isParent(of: list[index]) && list[above].deviceID != macID
    }

    /// "My Order", in the setting "sortDevices".
    static let custom = "custom"

    /// The list sorted by `order` ("default", "name", "levelAsc", "levelDesc" or "custom", which
    /// follows `ids`: see `rank`; the devices it doesn't have go last, as discovered). Groups are
    /// sorted as a whole: a device with its children. A group's level is its lowest one; groups
    /// without a battery go last. This Mac stays first, whatever the order: "default" keeps the
    /// discovery order, where the callers put it first.
    static func sorted<D: ListedDevice>(_ list: [D], order: String, ids: [String] = [], thisMac: String?, reversed: Bool = false) -> [D] {
        if order == "default" { return list }
        // Peripherals reported by this Mac carry its name as parent: sort them on their own.
        func isChild(_ d: D) -> Bool {
            return d.parentName != "" && d.parentName != thisMac && list.contains { $0.isParent(of: d) }
        }
        var groups: [[D]] = []
        var grouped = Set<Int>()
        for index in list.indices where !isChild(list[index]) && grouped.insert(index).inserted {
            var group = [list[index]]
            for child in list.indices where isChild(list[child]) && list[index].isParent(of: list[child]) {
                if grouped.insert(child).inserted { group.append(list[child]) }
            }
            groups.append(group)
        }
        func lowestLevel(_ group: [D]) -> Int? {
            return group.filter { $0.hasBattery }.map { $0.batteryLevel }.min()
        }
        func byName(_ a: [D], _ b: [D]) -> Bool {
            return a[0].displayName.localizedStandardCompare(b[0].displayName) == .orderedAscending
        }
        if order == custom {
            groups = sorted(groups, ids: ids) { $0[0].stableID }
        } else { groups.sort { a, b in
            if order == "name" { return byName(a, b) }
            guard let levelA = lowestLevel(a) else { return false }
            guard let levelB = lowestLevel(b) else { return true }
            if levelA != levelB { return order == "levelAsc" ? levelA < levelB : levelA > levelB }
            return byName(a, b)
        } }
        if reversed { groups.reverse() }
        if let mac = groups.firstIndex(where: { $0[0].deviceID == macID && $0[0].deviceName == thisMac }) {
            groups.insert(groups.remove(at: mac), at: 0)
        }
        return groups.flatMap { $0 }
    }

    /// `list` in the order of `ids`, permanent identifiers of whole devices. The others follow, in
    /// the order they had.
    static func sorted<T>(_ list: [T], ids: [String], id: (T) -> String?) -> [T] {
        let ranks = Dictionary(ids.enumerated().map { ($1, $0) }, uniquingKeysWith: min)
        func rank(_ item: T) -> Int { return EntryTarget(name: "", id: id(item)).whole.id.flatMap { ranks[$0] } ?? Int.max }
        return list.enumerated().sorted { (rank($0.element), $0.offset) < (rank($1.element), $1.offset) }.map { $0.element }
    }

    /// The groups once the one that starts with `id` is moved to `index`, or to the nearest end.
    static func moved(_ id: String, to index: Int, in groups: [[String]]) -> [[String]] {
        guard let from = groups.firstIndex(where: { $0.first == id }) else { return groups }
        var groups = groups
        let group = groups.remove(at: from)
        groups.insert(group, at: min(max(index, 0), groups.count))
        return groups
    }

    /// The order to save: linked devices right after theirs, so that they keep the place when it
    /// isn't listed; then the devices of the previous order that aren't in `groups`.
    static func saved(_ groups: [[String]], previous: [String]) -> [String] {
        let ids = groups.flatMap { $0 }
        return ids + previous.filter { !ids.contains($0) }
    }
}
