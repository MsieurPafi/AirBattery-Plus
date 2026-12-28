//
//  DeviceRegistry.swift
//  Shared by the app, the widget, the login helper and abt; tested with `swift test`.
//
//  Permanent device identifiers (issue #56, D-034). One physical device is seen under several
//  identifiers (UDID over USB and Wi-Fi, Bluetooth address, CoreBluetooth UUID…), some of which
//  change, and its name can change too. The registry gives it one random identifier, created
//  once, and remembers the others as aliases. Only the app writes it.
//

import Foundation

/// A device as one source reports it.
struct DeviceSighting {
    var id: String
    var name: String
    var type: String
    var model: String? = nil
}

/// AirPods are listed as up to three devices, but are one record.
enum DevicePart: String, CaseIterable {
    case main = "", pods, left, right, chargingCase = "case"

    private static let nameSuffixes: [(DevicePart, String)] = [(.pods, " 🄻🅁"), (.left, " 🄻"), (.right, " 🅁")]
    private static let idSuffixes: [(DevicePart, String)] = [(.pods, "_All"), (.left, "_Left"), (.right, "_Right")]

    /// The part's name, from the whole device's.
    func name(of device: String) -> String {
        if self == .chargingCase { return device + DeviceIdentity.caseSuffixes[0] }
        return device + (Self.nameSuffixes.first { $0.0 == self }?.1 ?? "")
    }

    /// The whole device's name, from a part's.
    static func wholeName(_ name: String) -> String {
        let canonical = DeviceIdentity.canonicalName(name)
        for suffix in [DeviceIdentity.caseSuffixes[0]] + nameSuffixes.map({ $0.1 }) where canonical.hasSuffix(suffix) {
            return String(canonical.dropLast(suffix.count))
        }
        return name
    }

    /// The part, with the identifier and the name of the whole device.
    static func split(_ sighting: DeviceSighting) -> (part: DevicePart, id: String, name: String) {
        var id = sighting.id, name = DeviceIdentity.canonicalName(sighting.name)
        let part: DevicePart
        switch sighting.type {
        // Without the suffix: headphones without a case (AirPods Max, Beats), named "ap_case" too
        case "ap_case": part = name.hasSuffix(DeviceIdentity.caseSuffixes[0]) ? .chargingCase : .main
        case "ap_pod_all": part = .pods
        case "ap_pod_left": part = .left
        case "ap_pod_right": part = .right
        default: return (.main, id, sighting.name)
        }
        if let suffix = idSuffixes.first(where: { $0.0 == part })?.1, id.hasSuffix(suffix) { id.removeLast(suffix.count) }
        let suffix = part == .chargingCase ? DeviceIdentity.caseSuffixes[0] : nameSuffixes.first { $0.0 == part }?.1
        if let suffix = suffix, name.hasSuffix(suffix) { name.removeLast(suffix.count) }
        return (part, id, name)
    }
}

struct DeviceRecord: Codable, Equatable {
    /// Random, never changes and never reused.
    let id: String
    /// Normalized identifiers, oldest first.
    var aliases: [String]
    var name: String
    var formerNames: [String] = []
    var type: String
    var model: String?
    var lastSeen: Double

    /// Identifiers that belong to one device for good, or until it is unpaired. Without any, the
    /// record rests on its name and on identifiers that macOS may change.
    var isIdentified: Bool { return aliases.contains { AliasKind($0) != .other } }

    var hasUDID: Bool { return aliases.contains { AliasKind($0) == .udid || AliasKind($0) == .pencil } }
}

enum AliasKind {
    /// iPhone, iPad, Watch; an Apple Pencil is known by its iPad.
    case udid, pencil
    case address
    /// CoreBluetooth UUID (may change), controller known by its name, this Mac…
    case other

    init(_ alias: String) {
        if DeviceIdentity.isUDID(alias) { self = .udid }
        else if alias.hasPrefix("Pencil_") { self = .pencil }
        else if alias.range(of: "^[0-9A-F]{2}(:[0-9A-F]{2}){5}$", options: .regularExpression) != nil { self = .address }
        else { self = .other }
    }
}

struct DeviceRegistry: Codable, Equatable {
    static let currentVersion = 1
    static let maxOtherAliases = 8
    static let maxFormerNames = 10
    /// A device not seen for this long may have been replaced by one with the same name.
    static let replacedAfter = 30 * 86400.0

    var version = DeviceRegistry.currentVersion
    private(set) var records: [DeviceRecord] = []
    /// Latest sighting before this launch, 0 if there is none: ages are counted from it, not from
    /// now, or every device would look replaced after a month without the app.
    var lastActivity = 0.0

    private enum CodingKeys: String, CodingKey { case version, records }

    /// The record of a device, created if needed, with whether something other than `lastSeen`
    /// changed. `pairedAddresses`: Bluetooth devices paired with this Mac, nil if unknown;
    /// only called when two addresses are in conflict.
    ///
    /// 1. A known alias always wins, whatever the name.
    /// 2. Otherwise, the only record with the same name and a compatible type.
    /// 3. Never two UDIDs in one record, nor two addresses unless the old one was unpaired.
    /// 4. In doubt, a new record: two records for one device can be told apart, not the reverse.
    /// 5. A second iPhone with the same name takes the changing identifiers away from the first
    ///    one: they were matched by name, and may be the new one's. They go to the only one still
    ///    in use, once the other hasn't been seen for `replacedAfter`.
    @discardableResult
    mutating func resolve(_ sighting: DeviceSighting, pairedAddresses: () -> Set<String>? = { nil }, now: Double,
                          newID: () -> String = { UUID().uuidString.lowercased() }) -> (id: String, changed: Bool)? {
        let (part, rawID, name) = DevicePart.split(sighting)
        let alias = DeviceIdentity.normalizedID(rawID)
        guard !alias.isEmpty, !name.isEmpty else { return nil }

        var changed = mergeUnidentified(alias)
        let index: Int
        if let known = records.firstIndex(where: { $0.aliases.contains(alias) }) {
            index = known
        } else {
            changed = true
            if let match = match(alias: alias, name: name, type: sighting.type, paired: pairedAddresses) {
                index = match
                records[index].aliases.append(alias)
                trimAliases(at: index)
            } else {
                if AliasKind(alias) == .udid { dropChangingAliases(name: name, type: sighting.type) }
                records.append(DeviceRecord(id: newID(), aliases: [alias], name: name, type: sighting.type, model: sighting.model, lastSeen: now))
                index = records.count - 1
            }
        }

        var record = records[index]
        if record.name != name {
            // Two sources may each have their own name for a device: going back and forth between
            // known names is not worth a write.
            if !record.formerNames.contains(name) { changed = true }
            record.formerNames.removeAll { $0 == name }
            record.formerNames = (record.formerNames + [record.name]).suffix(Self.maxFormerNames)
            record.name = name
        }
        let before = record
        // Sources differ on the type ("Headphones", "ap_case"; Bluetooth guesses iPhone or iPad):
        // the first one stays, unless a better source comes.
        if DeviceFamily(record.type) == .unknown && DeviceFamily(sighting.type) != .unknown && part == .main
            || AliasKind(alias) == .udid || part == .chargingCase { record.type = sighting.type }
        if let model = sighting.model, !model.isEmpty { record.model = model }
        changed = changed || record != before
        record.lastSeen = max(record.lastSeen, now)
        records[index] = record
        return (Self.stableID(record: record.id, part: part), changed)
    }

    static func stableID(record: String, part: DevicePart) -> String {
        return part == .main ? record : record + ":" + part.rawValue
    }

    static func part(of stableID: String) -> DevicePart {
        guard let colon = stableID.firstIndex(of: ":") else { return .main }
        return DevicePart(rawValue: String(stableID[stableID.index(after: colon)...])) ?? .main
    }

    func record(id stableID: String) -> DeviceRecord? {
        let id = stableID.split(separator: ":", maxSplits: 1).first.map(String.init) ?? stableID
        return records.first { $0.id == id }
    }

    /// Names the device had before, latest first.
    func formerNames(_ stableID: String) -> [String] {
        guard let record = record(id: stableID) else { return [] }
        return record.formerNames.reversed().map(Self.part(of: stableID).name(of:))
    }

    /// The permanent identifier of a device already in the registry, from one of its aliases.
    func knownID(_ alias: String) -> String? {
        let alias = DeviceIdentity.normalizedID(alias)
        return records.first { $0.aliases.contains(alias) }?.id
    }

    /// Whether no other device in the registry could go by this one's name.
    func isOnlyOneNamed(_ stableID: String) -> Bool {
        guard let record = record(id: stableID) else { return false }
        return !records.contains {
            $0.id != record.id && DeviceIdentity.sameName($0.name, record.name)
                && DeviceFamily($0.type).isCompatible(with: DeviceFamily(record.type))
        }
    }

    /// The device that replaced this one: not seen for `replacedAfter`, and only one other with the
    /// same name is in use. Only for devices known by a UDID (or an iPad's, for a Pencil): two
    /// accessories with the same name may both be kept, and rule 3 handles a replaced one.
    func successor(of stableID: String) -> String? {
        guard let record = record(id: stableID), record.hasUDID, isReplaceable(record) else { return nil }
        let inUse = sameNamed(record.name, record.type).filter { records[$0].hasUDID && !isReplaceable(records[$0]) }
        return inUse.count == 1 ? Self.stableID(record: records[inUse[0]].id, part: Self.part(of: stableID)) : nil
    }

    private func isReplaceable(_ record: DeviceRecord) -> Bool { return record.lastSeen < lastActivity - Self.replacedAfter }

    private func sameNamed(_ name: String, _ type: String) -> [Int] {
        return records.indices.filter {
            DeviceIdentity.sameName(records[$0].name, name) && DeviceFamily(records[$0].type).isCompatible(with: DeviceFamily(type))
        }
    }

    /// The only iPhone (known by its UDID) in use among several with this name.
    private func onlyOneInUse(_ indices: [Int]) -> Int? {
        let phones = indices.filter { records[$0].aliases.contains { AliasKind($0) == .udid } }
        let inUse = phones.filter { !isReplaceable(records[$0]) }
        return phones.count > 1 && inUse.count == 1 ? inUse[0] : nil
    }

    private mutating func dropChangingAliases(name: String, type: String) {
        for index in sameNamed(name, type) where records[index].aliases.contains(where: { AliasKind($0) == .udid }) {
            records[index].aliases.removeAll { AliasKind($0) == .other }
        }
    }

    /// A record made in doubt between two iPhones joins the one still in use (rule 5).
    private mutating func mergeUnidentified(_ alias: String) -> Bool {
        guard AliasKind(alias) == .other,
              let index = records.firstIndex(where: { $0.aliases.contains(alias) }), !records[index].isIdentified,
              let target = onlyOneInUse(sameNamed(records[index].name, records[index].type)) else { return false }
        records[target].aliases += records[index].aliases
        trimAliases(at: target)
        records.remove(at: index)
        return true
    }

    private func match(alias: String, name: String, type: String, paired: () -> Set<String>?) -> Int? {
        let candidates = sameNamed(name, type).filter { !conflicts(records[$0], with: alias, paired: paired) }
        if candidates.count == 1 { return candidates[0] }
        // Several: a changing identifier goes to the latest record that has nothing better, or
        // each new CoreBluetooth UUID would add a record.
        guard AliasKind(alias) == .other else { return nil }
        if let index = onlyOneInUse(candidates) { return index }
        return candidates.filter { !records[$0].isIdentified }.max { records[$0].lastSeen < records[$1].lastSeen }
    }

    private func conflicts(_ record: DeviceRecord, with alias: String, paired: () -> Set<String>?) -> Bool {
        let kind = AliasKind(alias)
        let sameKind = record.aliases.filter { AliasKind($0) == kind }
        switch kind {
        case .udid, .pencil: return !sameKind.isEmpty
        case .address:
            if sameKind.isEmpty { return false }
            guard let paired = paired() else { return true }
            let addresses = Set(paired.map(DeviceIdentity.normalizedID))
            return sameKind.contains { addresses.contains($0) }
        case .other: return false
        }
    }

    private mutating func trimAliases(at index: Int) {
        let others = records[index].aliases.filter { AliasKind($0) == .other }
        guard others.count > Self.maxOtherAliases else { return }
        let dropped = Set(others.prefix(others.count - Self.maxOtherAliases))
        records[index].aliases.removeAll { dropped.contains($0) }
    }
}

/// Kinds of devices that sources may name differently ("Headphones", "ap_case").
enum DeviceFamily {
    case iOS, watch, vision, pencil, audio, keyboard, pointer, gamepad, mac, unknown

    init(_ type: String) {
        switch type {
        case "iPhone", "iPad", "iPod", "MobilePhone": self = .iOS // Bluetooth alone guesses which
        case "Watch": self = .watch
        case "RealityDevice": self = .vision
        case "ApplePencil", "Pencil": self = .pencil
        case "Headphones", "Headset", "Speaker", "ap_case", "ap_pod_all", "ap_pod_left", "ap_pod_right": self = .audio
        case "Keyboard": self = .keyboard
        case "Mouse", "MMouse", "Trackpad": self = .pointer
        case "Gamepad": self = .gamepad
        default: self = type.lowercased().contains("mac") ? .mac : .unknown
        }
    }

    func isCompatible(with other: DeviceFamily) -> Bool {
        return self == other || self == .unknown || other == .unknown
    }
}

/// Where an update goes in the list of devices.
enum DevicePlacement: Equatable {
    case replace(Int), append, ignore

    struct Row {
        var id: String
        var name: String
        var type: String
        var stableID: String?
        /// Seen recently enough to be shown.
        var isListed = true
    }

    /// The row with the same permanent identifier. `isIdentified`: whether its record has more
    /// than a name and a changing identifier. If not, and another device with the same name is
    /// listed (two iPhones called "iPhone", read over USB), Bluetooth can't tell which one it
    /// sees: the update is dropped, or it would show as a third device.
    static func place(_ row: Row, isIdentified: Bool, in rows: [Row]) -> DevicePlacement {
        guard let stableID = row.stableID else {
            // Not in the registry: by identifier, then by name (D-025)
            return DeviceIdentity.matchIndex(id: row.id, name: row.name, in: rows.map { ($0.id, $0.name) }).map { .replace($0) } ?? .append
        }
        if !isIdentified, rows.contains(where: { other in
            guard let otherID = other.stableID, otherID != stableID, other.isListed else { return false }
            return DeviceRegistry.part(of: otherID) == DeviceRegistry.part(of: stableID)
                && DeviceIdentity.sameName(other.name, row.name)
                && DeviceFamily(other.type).isCompatible(with: DeviceFamily(row.type))
        }) { return .ignore }
        return rows.firstIndex { $0.stableID == stableID }.map { .replace($0) } ?? .append
    }
}

/// The registry's file. Thread-safe: sources report devices from several threads.
final class DeviceRegistryStore {
    /// `lastSeen` alone is written at most this often.
    static let lastSeenInterval = 3600.0

    private let url: URL
    private let lock = NSLock()
    private var registry = DeviceRegistry()
    private var lastSave = 0.0
    private var needsSave = false
    private let onSaveError: (Error) -> Void
    /// The file comes from a newer version of the app: use it, but don't overwrite it.
    private(set) var isReadOnly = false

    init(url: URL, onSaveError: @escaping (Error) -> Void = { _ in }) {
        self.url = url
        self.onSaveError = onSaveError
        guard let data = try? Data(contentsOf: url) else {
            // Unreadable is not missing: don't replace it with an empty registry
            isReadOnly = FileManager.default.fileExists(atPath: url.path)
            return
        }
        if let saved = try? JSONDecoder().decode(DeviceRegistry.self, from: data) {
            registry = saved
            registry.lastActivity = saved.records.map(\.lastSeen).max() ?? 0
            isReadOnly = saved.version > DeviceRegistry.currentVersion
        } else if (try? JSONDecoder().decode(VersionOnly.self, from: data)).map({ $0.version > DeviceRegistry.currentVersion }) == true {
            isReadOnly = true
        } else {
            // Damaged: set aside, start again
            let backup = url.appendingPathExtension("damaged")
            try? FileManager.default.removeItem(at: backup)
            try? FileManager.default.moveItem(at: url, to: backup)
        }
    }

    private struct VersionOnly: Decodable { let version: Int }

    var records: [DeviceRecord] { lock.lock(); defer { lock.unlock() }; return registry.records }

    func formerNames(_ stableID: String) -> [String] { lock.lock(); defer { lock.unlock() }; return registry.formerNames(stableID) }

    func knownID(_ alias: String) -> String? { lock.lock(); defer { lock.unlock() }; return registry.knownID(alias) }

    func isKnown(_ stableID: String) -> Bool { lock.lock(); defer { lock.unlock() }; return registry.record(id: stableID) != nil }

    func isOnlyOneNamed(_ stableID: String) -> Bool { lock.lock(); defer { lock.unlock() }; return registry.isOnlyOneNamed(stableID) }

    func successor(of stableID: String) -> String? { lock.lock(); defer { lock.unlock() }; return registry.successor(of: stableID) }

    func isIdentified(_ stableID: String) -> Bool {
        lock.lock(); defer { lock.unlock() }
        return registry.record(id: stableID)?.isIdentified ?? false
    }

    /// The device's permanent identifier. Nil without an identifier or a name. A failed write is
    /// tried again at the next sighting. `pairedAddresses` is called with the lock held: it must
    /// not wait for another thread.
    func stableID(for sighting: DeviceSighting, pairedAddresses: () -> Set<String>? = { nil }, now: Double = Date().timeIntervalSince1970) -> String? {
        lock.lock(); defer { lock.unlock() }
        guard let result = registry.resolve(sighting, pairedAddresses: pairedAddresses, now: now) else { return nil }
        needsSave = needsSave || result.changed
        if !isReadOnly, needsSave || now - lastSave >= Self.lastSeenInterval { save(now: now) }
        return result.id
    }

    private func save(now: Double) {
        do {
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            try encoder.encode(registry).write(to: url, options: .atomic)
            lastSave = now
            needsSave = false
        } catch {
            onSaveError(error)
        }
    }
}
