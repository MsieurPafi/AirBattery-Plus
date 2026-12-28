//
//  DeviceRules.swift
//  Shared by the app, the widget, the login helper and abt; tested with `swift test`.
//
//  Which devices are shown or blocked (Settings › Devices, D-037): one choice per device, and
//  what happens to a device without one. Replaces the blocklist and its "allowlist mode", whose
//  single list of names changed meaning with the mode.
//

import Foundation

struct DeviceRule: DeviceEntry, Codable, Equatable {
    var name: String
    var stableID: String? = nil
    var isBlocked: Bool
}

struct DeviceRules: Equatable {
    private(set) var rules: [DeviceRule] = []
    /// A device without a rule is blocked (formerly the allowlist mode).
    private(set) var blocksNew = false

    init(rules: [DeviceRule] = [], blocksNew: Bool = false) {
        self.rules = rules
        self.blocksNew = blocksNew
    }

    /// `names` is the list of older versions, kept up to date for them: the blocked devices, or
    /// the allowed ones in allowlist mode. It wins over `saved`: an older version, which doesn't
    /// know the rules, may have changed it since.
    init(saved: [DeviceRule], names: [String], blocksNew: Bool) {
        self.blocksNew = blocksNew
        rules = saved.filter { $0.isBlocked == blocksNew || names.contains($0.name) }
        for name in names where !rules.contains(where: { $0.isBlocked != blocksNew && $0.name == name }) {
            rules.removeAll { $0.isBlocked == blocksNew && DeviceIdentity.sameName($0.name, name) }
            rules.append(DeviceRule(name: name, isBlocked: !blocksNew))
        }
    }

    /// What older versions read (`blockedDevices`).
    var legacyNames: [String] { return exceptions.map { $0.name } }

    /// The rules that differ from what new devices get.
    var exceptions: [DeviceRule] { return rules.filter { $0.isBlocked != blocksNew } }

    /// The device's own rule. AirPods follow the rule of the whole, unless an older version's
    /// list names one of their parts.
    func rule(for target: EntryTarget) -> DeviceRule? {
        return rules.entry(for: target) ?? rules.entry(for: target.whole)
    }

    func isBlocked(_ target: EntryTarget) -> Bool { return rule(for: target)?.isBlocked ?? blocksNew }

    /// Whether a rule blocks this name. Not for a name that would only be blocked as a new
    /// device: nothing says that a device has it.
    func hasBlockedName(_ name: String) -> Bool {
        return !name.isEmpty && rule(for: EntryTarget(name: name))?.isBlocked == true
    }

    /// The blocked devices a name can mean: two devices may share it, and a device blocked by
    /// choice isn't in `devices`, the listed ones. A name nobody knows is judged as a new device.
    func blockedTargets(named name: String, among devices: [EntryTarget]) -> [EntryTarget] {
        let known = devices.filter { DeviceIdentity.sameName($0.name, name) }
            + rules.filter { DeviceIdentity.sameName($0.name, name) }.map { EntryTarget(name: $0.name, id: $0.stableID) }
        return (known.isEmpty ? [EntryTarget(name: name)] : known).filter(isBlocked)
    }

    /// The user's choice for a whole device. Replaces the rules of its parts. A rule that only has
    /// a name may also hold for other devices: those in `known` keep it, as their own.
    mutating func set(_ target: EntryTarget, blocked: Bool, known: [EntryTarget] = []) {
        let whole = target.whole
        if let id = whole.id {
            for other in known.map({ $0.whole }) where other.id != nil && other.id != id {
                guard let rule = rule(for: other), rule.stableID == nil, rule.matches(whole) else { continue }
                rules.append(DeviceRule(name: other.name, stableID: other.id, isBlocked: rule.isBlocked))
            }
        }
        rules.removeAll { rule in
            if rule.matches(whole) { return true }
            let part = EntryTarget(name: rule.name, id: rule.stableID).whole
            return DeviceRule(name: part.name, stableID: part.id, isBlocked: rule.isBlocked).matches(whole)
        }
        rules.append(DeviceRule(name: whole.name, stableID: whole.isRemote ? nil : whole.id, isBlocked: blocked))
    }

    mutating func remove(_ rule: DeviceRule) { rules.removeAll { $0 == rule } }

    /// `known`: the devices listed in the settings. Those shown until now stay shown when new
    /// ones become blocked. The other way, only the devices blocked by choice stay blocked.
    mutating func setBlocksNew(_ blocksNew: Bool, known: [EntryTarget]) {
        guard blocksNew != self.blocksNew else { return }
        if blocksNew { for target in known where rule(for: target) == nil { set(target, blocked: false) } }
        self.blocksNew = blocksNew
    }

    /// See `Array.bound(to:isKnown:isOnlyOne:)`.
    func bound(to devices: [EntryTarget], isKnown: (String) -> Bool, isOnlyOne: (String) -> Bool) -> DeviceRules {
        return DeviceRules(rules: rules.bound(to: devices, isKnown: isKnown, isOnlyOne: isOnlyOne), blocksNew: blocksNew)
    }
}

extension EntryTarget {
    /// The device a part belongs to: the AirPods of a case or of earbuds.
    var whole: EntryTarget {
        return EntryTarget(name: DevicePart.wholeName(name), id: id.map { String($0.prefix { $0 != ":" }) }, isRemote: isRemote)
    }
}

/// Blocked devices that Bluetooth sees but the app doesn't read, so that the settings can offer
/// them. Only in memory: neighbors' devices have no place in the registry's file.
final class BlockedSightings {
    static let limit = 40

    struct Sighting: Equatable {
        var device: DeviceSighting
        var lastSeen: Double

        static func == (a: Sighting, b: Sighting) -> Bool { return a.device.id == b.device.id && a.lastSeen == b.lastSeen }
    }

    private let lock = NSLock()
    private var sightings: [Sighting] = []

    var all: [Sighting] { lock.lock(); defer { lock.unlock() }; return sightings }

    /// Noted less than a minute ago: advertisements come several times a second.
    func isRecent(_ name: String, now: Double) -> Bool {
        lock.lock(); defer { lock.unlock() }
        return sightings.contains { now - $0.lastSeen < 60 && DeviceIdentity.sameName($0.device.name, name) }
    }

    func note(_ device: DeviceSighting, now: Double) {
        lock.lock(); defer { lock.unlock() }
        sightings.removeAll { DeviceIdentity.sameName($0.device.name, device.name) }
        sightings.append(Sighting(device: device, lastSeen: now))
        if sightings.count > Self.limit { sightings.removeFirst(sightings.count - Self.limit) }
    }
}

/// A row of Settings › Devices.
struct DeviceChoice: Identifiable, Equatable {
    enum Source: Equatable { case known, nearby, nearcast }

    var id: String
    var name: String
    var type: String
    var model: String?
    var source: Source
    var lastSeen: Double
    var isBlocked: Bool
    /// Blocked because it is new, not by choice.
    var isNew: Bool
    /// Chosen name and icon, only for the devices of this Mac.
    var look: DeviceLook? = nil
    var isChild = false

    var displayName: String { return look?.displayName(of: name) ?? name }

    var target: EntryTarget { return EntryTarget(name: name, id: source == .known ? id : nil, isRemote: source == .nearcast) }

    /// Devices not seen for longer are left out, unless they have a rule.
    static let maxAge = 60 * 86400.0

    /// - `records`: the registry's. - `nearby`: see `BlockedSightings`.
    /// - `remote`: the other Macs' devices, with when they were last seen.
    /// - `parents`: permanent identifiers of the devices currently linked to another.
    /// - `order`: permanent identifiers, first to last. The other devices follow, by name.
    static func list(records: [DeviceRecord], nearby: [BlockedSightings.Sighting], remote: [BlockedSightings.Sighting],
                     parents: [String: String], rules: DeviceRules, looks: DeviceLooks = DeviceLooks(), order: [String] = [], now: Double) -> [DeviceChoice] {
        func choice(id: String, name: String, type: String, model: String?, source: Source, lastSeen: Double) -> DeviceChoice {
            let target = EntryTarget(name: name, id: source == .known ? id : nil, isRemote: source == .nearcast)
            let rule = rules.rule(for: target)
            return DeviceChoice(id: id, name: name, type: type, model: model, source: source, lastSeen: lastSeen,
                                isBlocked: rule?.isBlocked ?? rules.blocksNew, isNew: rule == nil && rules.blocksNew, look: looks[target.id])
        }
        var rows = records.compactMap { record -> DeviceChoice? in
            guard now - record.lastSeen < maxAge || rules.rule(for: EntryTarget(name: record.name, id: record.id)) != nil else { return nil }
            return choice(id: record.id, name: record.name, type: record.type, model: record.model, source: .known, lastSeen: record.lastSeen)
        }
        for (sightings, source) in [(nearby, Source.nearby), (remote, .nearcast)] {
            for sighting in sightings {
                let name = DevicePart.wholeName(sighting.device.name)
                // Known, and renamed since it was blocked: the registry only follows devices that are read
                let alias = DeviceIdentity.normalizedID(DevicePart.split(sighting.device).id)
                if source == .nearby, let record = records.first(where: { $0.aliases.contains(alias) }),
                   let index = rows.firstIndex(where: { $0.id == record.id }) {
                    if sighting.lastSeen > rows[index].lastSeen {
                        rows[index] = choice(id: record.id, name: name, type: record.type, model: record.model, source: .known, lastSeen: sighting.lastSeen)
                    }
                    continue
                }
                if rows.contains(where: { DeviceIdentity.sameName($0.name, name) }) { continue }
                rows.append(choice(id: "\(source):\(name)", name: name, type: sighting.device.type, model: sighting.device.model, source: source, lastSeen: sighting.lastSeen))
            }
        }
        rows.sort {
            let order = $0.displayName.localizedStandardCompare($1.displayName)
            return order == .orderedSame ? $0.id < $1.id : order == .orderedAscending
        }
        rows = DeviceOrder.sorted(rows, ids: order) { $0.target.id }
        func parent(_ row: DeviceChoice) -> String? {
            return parents[row.id].flatMap { id in id != row.id && parents[id] == nil && rows.contains { $0.id == id } ? id : nil }
        }
        return rows.filter { parent($0) == nil }.flatMap { row in
            [row] + rows.filter { parent($0) == row.id }.map { var child = $0; child.isChild = true; return child }
        }
    }

    /// The rows that move together: a device and those linked to it.
    static func groups(_ rows: [DeviceChoice]) -> [[DeviceChoice]] {
        return rows.reduce(into: []) { groups, row in
            if row.isChild && !groups.isEmpty { groups[groups.count - 1].append(row) } else { groups.append([row]) }
        }
    }

    /// Only the devices of this Mac have a place in the order.
    var isMovable: Bool { return source == .known && !isChild }

    /// The names blocked (or allowed) that aren't in the list above: typed by the user, or
    /// devices not seen lately.
    static func otherNames(_ rules: DeviceRules, rows: [DeviceChoice]) -> [DeviceRule] {
        return rules.exceptions.filter { rule in !rows.contains { rules.rule(for: $0.target) == rule } }
    }
}
