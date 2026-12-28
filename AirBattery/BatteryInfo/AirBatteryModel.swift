//
//  AirBatteryModel.swift
//  AirBattery
//
//  Created by apple on 2024/2/9.
//

import Foundation

struct btdDevice: Codable, Equatable {
    let time: Date
    let vid: String
    let pid: String
    let type: String
    let mac: String
    let name: String
    let level: Int
}

struct Device: Hashable, Codable, DatedDevice, NamedDevice {
    var hasBattery: Bool = true
    var deviceID: String
    var deviceType: String
    var deviceName: String
    var deviceModel: String?
    var batteryLevel: Int
    var isCharging: Int
    var isCharged: Bool = false
    var isPaused: Bool = false
    var acPowered: Bool = false
    var isHidden: Bool = false
    var lowPower: Bool = false
    var parentName: String = ""
    var lastUpdate: Double
    var realUpdate: Double = 0.0
    // Optional: absent from data written by older versions, here or on another Mac (Nearcast)
    /// Permanent identifier (DeviceRegistry), set by AirBatteryModel.updateDevice.
    var stableID: String? = nil
    /// The parent's identifier: sources give its `deviceID`, updateDevice makes it permanent.
    var parentID: String? = nil
    /// Read from another Mac's data: set by ncGetAll, never sent.
    var isRemote: Bool? = nil
    /// Only in the widgets' data and for AppleScript (`withFormerNames`), not sent to other Macs.
    var formerNames: [String]? = nil
    /// Chosen name and icon, only in the data for the widgets and abtp (`withLooks`), not sent to
    /// other Macs. In the app, `look` reads the settings.
    var savedLook: DeviceLook? = nil
    /// Hidden in the menu: only in `knownDevices`, where `isHidden` means blocked.
    var isHiddenInMenu: Bool? = nil

    var look: DeviceLook? { return isRemote == true ? nil : savedLook ?? AirBatteryModel.looks[stableID] }
    /// The name to show. `deviceName` stays the device's own, to recognize it.
    var displayName: String { return look?.displayName(of: deviceName) ?? deviceName }
    var chosenIcon: String? { return look?.icon(for: stableID) }

    /// To look it up in the settings (alerts, pinned and hidden devices).
    var target: EntryTarget { return EntryTarget(name: deviceName, id: stableID, isRemote: isRemote ?? false) }
    /// Identifies the device while the app runs, even next to another one with the same name.
    var key: String { return stableID ?? deviceName }
    
    public func hash(into hasher: inout Hasher) {
        hasher.combine(hasBattery)
        hasher.combine(deviceID)
        hasher.combine(deviceType)
        hasher.combine(deviceName)
        hasher.combine(deviceModel)
        hasher.combine(batteryLevel)
        hasher.combine(isCharging)
        hasher.combine(isCharged)
        hasher.combine(isPaused)
        hasher.combine(acPowered)
        hasher.combine(isHidden)
        hasher.combine(lowPower)
        hasher.combine(lastUpdate)
        hasher.combine(realUpdate)
        hasher.combine(parentName)
    }
}

class AirBatteryModel {
    // Devices is updated from several threads (Bluetooth callbacks, background scans),
    // so every access goes through a real lock. Unsynchronized access corrupted memory.
    private static let devicesLock = NSLock()
    private static var _devices: [Device] = []
    static var Devices: [Device] {
        get { devicesLock.lock(); defer { devicesLock.unlock() }; return _devices }
        set { devicesLock.lock(); defer { devicesLock.unlock() }; _devices = newValue }
    }
    static let machineType = ud.string(forKey: "machineType") ?? "Mac"
    static let key = AppIdentifiers.widget

    /// Only the app writes it; demo and debug devices stay out.
    private static let registry: DeviceRegistryStore? = {
        guard Bundle.main.bundleIdentifier == AppIdentifiers.app else { return nil }
        #if DEBUG
        if DemoDevices.enabled { return nil }
        #endif
        return DeviceRegistryStore(url: exportFolder().appendingPathComponent("devices.json")) {
            Log.data.error("Could not save the device registry: \(String(describing: $0), privacy: .public)")
        }
    }()

    /// Bluetooth devices this Mac knows. Set by the app at launch, before the first scan: the
    /// widget also compiles this file, without the Bluetooth sources.
    static var pairedAddresses: () -> Set<String>? = { nil }

    /// A device that wasn't listed is again, or for the first time. Set by the app before
    /// the first scan; called with a lock held, from any thread.
    static var deviceReturned: () -> Void = {}

    private static func stableID(id: String, name: String, type: String, model: String? = nil) -> String? {
        if type == "virtual" { return nil }
        return registry?.stableID(for: DeviceSighting(id: id, name: name, type: type, model: model),
                                  pairedAddresses: pairedAddresses)
    }

    /// The listed device a source is reading: by its permanent identifier, so that two devices
    /// with the same name aren't confused. The source's identifier is remembered.
    static func getListed(id: String, name: String, type: String) -> Device? {
        guard let stableID = stableID(id: id, name: name, type: type) else { return getByName(name) }
        return getAll(noFilter: true).first { $0.stableID == stableID }
    }

    /// Same, from an identifier already seen: nothing is added to the registry. `name` is only used
    /// without a registry.
    static func getKnown(id: String, name: String) -> Device? {
        guard let registry = registry else { return getByName(name) }
        guard let stableID = registry.knownID(id) else { return nil }
        return getAll(noFilter: true).first { $0.stableID == stableID }
    }

    static func updateDevice(_ update: Device) {
        // Before taking devicesLock: the registry has its own lock, and may write its file
        var device = update
        device.stableID = stableID(id: device.deviceID, name: device.deviceName, type: device.deviceType, model: device.deviceModel)
        let isIdentified = device.stableID.map { registry?.isIdentified($0) ?? false } ?? false
        if let stableID = device.stableID, device.deviceType.hasPrefix("ap_pod") {
            device.parentID = stableID.split(separator: ":").first.map { DeviceRegistry.stableID(record: String($0), part: .chargingCase) }
        } else if let parentID = device.parentID {
            device.parentID = registry?.knownID(parentID) ?? parentID
        }
        let oldest = Date().timeIntervalSince1970 - Double(ud.object(forKey: "disappearTime") as? Int ?? 20) * 60
        //let blockedItems = (ud.object(forKey: "blockedDevices") as? [String]) ?? [String]()
        //if blockedItems.contains(device.deviceName) { return }
        devicesLock.lock(); defer { devicesLock.unlock() }
        //self.Devices.removeAll(where: {blockedItems.contains($0.deviceName)})
        func row(_ d: Device) -> DevicePlacement.Row {
            return DevicePlacement.Row(id: d.deviceID, name: d.deviceName, type: d.deviceType, stableID: d.stableID, isListed: d.lastUpdate > oldest)
        }
        switch DevicePlacement.place(row(device), isIdentified: isIdentified, in: _devices.map(row)) {
        case .replace(let index):
            // Read without an identifier (an old Magic device): matched by name, it stays the same device
            if device.stableID == nil, device.deviceID.isEmpty {
                device.stableID = _devices[index].stableID
                device.deviceID = _devices[index].deviceID
            }
            let wasListed = _devices[index].lastUpdate > oldest
            _devices[index] = device
            if !wasListed { deviceReturned() }
        case .append:
            _devices.append(device)
            deviceReturned()
        case .ignore: break
        }
    }

    static func removeDevice(id: String) {
        devicesLock.lock(); defer { devicesLock.unlock() }
        _devices.removeAll { $0.deviceID == id }
    }

    static func hideDevice(_ name: String) {
        devicesLock.lock(); defer { devicesLock.unlock() }
        for index in _devices.indices {
            if DeviceIdentity.sameName(_devices[index].deviceName, name) {
                _devices[index].isHidden = true
            }
        }
    }

    /// Pinned and hidden devices. The settings of older versions keep the names (going back to
    /// one loses nothing); the permanent identifiers are saved beside.
    enum DeviceList: String {
        case pinned = "pinnedList", hidden = "blackList"

        private var refsKey: String { return rawValue + "IDs" }

        var refs: [DeviceRef] {
            let saved = ud.data(forKey: refsKey).flatMap { try? JSONDecoder().decode([DeviceRef].self, from: $0) } ?? []
            return DeviceRef.merge(names: ud.stringArray(forKey: rawValue) ?? [], saved: saved)
        }

        func save(_ refs: [DeviceRef]) {
            ud.set(refs.map { $0.name }, forKey: rawValue)
            ud.set(try? JSONEncoder().encode(refs), forKey: refsKey)
        }

        func add(_ device: Device) {
            let refs = self.refs
            if refs.contains(device.target) { return }
            // Another Mac's identifier means nothing here
            save(refs + [DeviceRef(name: device.deviceName, stableID: device.isRemote == true ? nil : device.stableID)])
        }

        func remove(_ device: Device) { save(refs.filter { !$0.matches(device.target) }) }
    }

    /// See `Array.bound(to:isKnown:isOnlyOne:successor:)`. Nil when nothing changes.
    static func bind<T: DeviceEntry & Equatable>(_ entries: [T], followsReplacements: Bool = true) -> [T]? {
        guard let registry = registry, !entries.isEmpty else { return nil }
        let bound = entries.bound(to: getAll(noFilter: true).map { $0.target }, isKnown: registry.isKnown,
                                  isOnlyOne: registry.isOnlyOneNamed, successor: { followsReplacements ? registry.successor(of: $0) : nil })
        return bound == entries ? nil : bound
    }

    // MARK: Chosen names and icons (DeviceLook)

    private static let looksLock = NSLock()
    /// Read for every row shown: decoded again only when the setting changes.
    private static var looksCache: (data: Data?, looks: DeviceLooks) = (nil, DeviceLooks())

    static var looks: DeviceLooks {
        let data = ud.data(forKey: "deviceLooks")
        looksLock.lock(); defer { looksLock.unlock() }
        if looksCache.data != data {
            looksCache = (data, data.flatMap { try? JSONDecoder().decode(DeviceLooks.self, from: $0) } ?? DeviceLooks())
        }
        return looksCache.looks
    }

    static func setLook(_ look: DeviceLook, for stableID: String) {
        var looks = self.looks
        looks[stableID] = look
        ud.set(try? JSONEncoder().encode(looks), forKey: "deviceLooks")
    }

    /// For the widgets and abtp, which can't read the app's settings.
    static func withLooks(_ devices: [Device]) -> [Device] {
        return devices.map { device in
            var device = device
            device.savedLook = device.look
            return device
        }
    }

    /// Read from the iPhone or iPad itself (USB or network), not only seen over Bluetooth.
    static func isReadDirectly(_ stableID: String) -> Bool {
        let id = EntryTarget(name: "", id: stableID).whole.id
        return registry?.records.first { $0.id == id }?.aliases.contains(where: DeviceIdentity.isUDID) ?? false
    }

    // MARK: Shown and blocked devices (DeviceRules)

    /// Blocked devices that Bluetooth sees and the app doesn't read.
    static let blockedSightings = BlockedSightings()

    private static let rulesLock = NSLock()
    /// Checked for every Bluetooth advertisement: decoded again only when the settings change.
    private static var rulesCache: (data: Data?, names: [String], blocksNew: Bool, rules: DeviceRules)?

    /// "blockedDevices" and "whitelistMode" are the settings of older versions, kept up to date.
    static var rules: DeviceRules {
        let data = ud.data(forKey: "deviceRules")
        let names = ud.stringArray(forKey: "blockedDevices") ?? [], blocksNew = ud.bool(forKey: "whitelistMode")
        rulesLock.lock(); defer { rulesLock.unlock() }
        if let cache = rulesCache, cache.data == data, cache.names == names, cache.blocksNew == blocksNew { return cache.rules }
        let saved = data.flatMap { try? JSONDecoder().decode([DeviceRule].self, from: $0) } ?? []
        let rules = DeviceRules(saved: saved, names: names, blocksNew: blocksNew)
        rulesCache = (data, names, blocksNew, rules)
        return rules
    }

    static func save(_ rules: DeviceRules) {
        ud.set(try? JSONEncoder().encode(rules.rules), forKey: "deviceRules")
        ud.set(rules.legacyNames, forKey: "blockedDevices")
        ud.set(rules.blocksNew, forKey: "whitelistMode")
    }

    /// Every device in the registry, listed or not.
    private static var knownTargets: [EntryTarget] { return registry?.records.map { EntryTarget(name: $0.name, id: $0.id) } ?? [] }

    static func setBlocked(_ target: EntryTarget, _ blocked: Bool) {
        var rules = self.rules
        rules.set(target, blocked: blocked, known: knownTargets)
        save(rules)
    }

    /// Before a source reads a device. A blocked one is remembered for Settings › Devices, with
    /// `type` (nil: not remembered), slow to find: only called for blocked devices.
    static func checkIfBlocked(name: String, id: String, type: @autoclosure () -> String?) -> Bool {
        #if DEBUG
        if DemoDevices.enabled { return !DemoDevices.names.contains(name) }
        #endif
        guard rules.isBlocked(EntryTarget(name: name, id: registry?.knownID(id))) else { return false }
        let now = Date().timeIntervalSince1970
        if !blockedSightings.isRecent(name, now: now), let type = type() { blockedSightings.note(DeviceSighting(id: id, name: name, type: type), now: now) }
        return true
    }

    /// Rules follow renamed devices too. From the registry: blocked devices aren't listed.
    /// Not replaced ones: a blocked iPhone must not block the one you use, if they have the same name.
    static func bindRules() {
        guard let registry = registry else { return }
        let rules = self.rules
        let bound = rules.bound(to: knownTargets, isKnown: registry.isKnown, isOnlyOne: registry.isOnlyOneNamed)
        if bound != rules { save(bound) }
    }

    /// The rows of Settings › Devices.
    static func deviceChoices() -> [DeviceChoice] {
        var parents: [String: String] = [:]
        for device in Devices {
            if let id = device.target.whole.id, let parentID = device.parentID.flatMap({ EntryTarget(name: "", id: $0).whole.id }), id != parentID { parents[id] = parentID }
        }
        let remote = getFiles(withExtension: "json", in: ncFolder).flatMap { readData(url: $0) }.filter { $0.hasBattery }
            .map { BlockedSightings.Sighting(device: DeviceSighting(id: $0.deviceID, name: $0.deviceName, type: $0.deviceType, model: $0.deviceModel), lastSeen: $0.lastUpdate) }
        return DeviceChoice.list(records: registry?.records ?? [], nearby: blockedSightings.all, remote: ud.bool(forKey: "nearCast") ? remote : [],
                                 parents: parents, rules: rules, looks: looks, order: choicesOrder(), now: Date().timeIntervalSince1970)
    }

    /// Every known device's name and former names, for the bug report to mask.
    static var registeredNames: [String] {
        guard let registry = registry else { return [] }
        return registry.records.flatMap { [$0.name] + registry.formerNames($0.id) }
    }

    /// To find a device by a name typed before it was renamed.
    static func withFormerNames(_ devices: [Device]) -> [Device] {
        guard let registry = registry else { return devices }
        return devices.map { device in
            guard let names = device.stableID.map(registry.formerNames), !names.isEmpty else { return device }
            var device = device
            device.formerNames = names
            return device
        }
    }

    static func getBlackList() -> [Device] {
        let hidden = DeviceList.hidden.refs
        return getAll(noFilter: true).filter { hidden.contains($0.target) }
    }
    
    static func getAll(reverse: Bool = false, noFilter: Bool = false) -> [Device] {
        let thisMac = ud.string(forKey: "deviceName")
        let disappearTime = (ud.object(forKey: "disappearTime") as? Int ?? 20)
        let hidden = noFilter ? [] : DeviceList.hidden.refs
        let now = Double(Date().timeIntervalSince1970)
        var list = (reverse ? Array(Devices.reversed()) : Devices).filter { (now - $0.lastUpdate < Double(disappearTime * 60)) }
        if !noFilter { list = list.filter { !hidden.contains($0.target) && !$0.isHidden } }
        #if DEBUG
        if DemoDevices.enabled { return DeviceOrder.nested(list, thisMac: thisMac).filter { DemoDevices.names.contains($0.deviceName) } }
        #endif
        let rules = self.rules
        return DeviceOrder.nested(list, thisMac: thisMac).filter { !rules.isBlocked($0.target) }
    }
    
    /// Order of the device list in the menu, the Dock and the widget (setting "sortDevices"):
    /// see DeviceOrder.sorted. This Mac stays first.
    static func sortForDisplay(_ list: [Device], reversed: Bool = false) -> [Device] {
        var thisMac = ud.string(forKey: "deviceName") ?? "Mac" // ib2ab's default
        #if DEBUG
        if DemoDevices.enabled { thisMac = DemoDevices.macName }
        #endif
        return DeviceOrder.sorted(list, order: ud.string(forKey: "sortDevices") ?? "default", ids: customOrder, thisMac: thisMac, reversed: reversed)
    }

    /// "My Order": permanent identifiers of whole devices, first to last.
    static var customOrder: [String] {
        get { return ud.stringArray(forKey: "deviceOrder") ?? [] }
        set { ud.set(newValue, forKey: "deviceOrder") }
    }

    /// The order of Settings › Devices, which also lists the devices the menu doesn't show: these
    /// go last, by name.
    private static func choicesOrder() -> [String] {
        let order = ud.string(forKey: "sortDevices") ?? "default"
        if order == "name" { return [] }
        let shown = sortForDisplay(getAll(noFilter: true)).compactMap { $0.target.whole.id }
        return order == DeviceOrder.custom ? customOrder + shown : shown
    }

    static func getByName(_ name: String) -> Device? {
        for d in getAll(noFilter: true) { if DeviceIdentity.sameName(d.deviceName, name) { return d } }
        return nil
    }
    
    static func getByID(_ id: String) -> Device? {
        for d in getAll(noFilter: true) { if d.deviceID == id { return d } }
        return nil
    }
    
    static func singleDeviceName() -> String {
        var url: URL
        let bundleIdentifier = Bundle.main.bundleIdentifier
        if bundleIdentifier == key {
            url = fd.urls(for: .documentDirectory, in: .userDomainMask).first!.appendingPathComponent("singleDeviceName")
            let devicename = try? String(contentsOf: url, encoding: .utf8)
            return devicename ?? ""
        } else {
            url = fd.urls(for: .libraryDirectory, in: .userDomainMask).first!.appendingPathComponent("Containers/\(key)/Data/Documents/singleDeviceName")
            try? ud.string(forKey: "deviceOnWidget")?.write(to: url, atomically: true, encoding: .utf8)
        }
        return ""
    }
    
    static func getJsonURL() -> URL {
        var url: URL
        let bundleIdentifier = Bundle.main.bundleIdentifier
        if bundleIdentifier == key {
            url = fd.urls(for: .documentDirectory, in: .userDomainMask).first!.appendingPathComponent("data.json")
        } else {
            url = fd.urls(for: .libraryDirectory, in: .userDomainMask).first!.appendingPathComponent("Containers/\(key)/Data/Documents/data.json")
        }
        return url
    }
    
    private static let writeLock = NSLock()
    private static var lastSignature = ""
    private static var lastWrite = 0.0
    private static var widgetReloadNeeded = true

    /// Levels of the last run, for the widgets, until each device is read again (KeptLevels).
    /// Read when first used: before the first write replaces the file. Under `writeLock`.
    private static var keptLevels: [Device] = {
        guard Bundle.main.bundleIdentifier == AppIdentifiers.app, fd.fileExists(atPath: getJsonURL().path) else { return [] }
        #if DEBUG
        if DemoDevices.enabled { return [] }
        #endif
        return readData().map { device in
            var device = device
            device.savedLook = nil // may have changed since: `withLooks` sets it again
            device.formerNames = nil
            return device
        }
    }()

    /// The kept levels still to show, forgetting the others.
    private static func remainingLevels() -> [Device] {
        writeLock.lock(); defer { writeLock.unlock() }
        if keptLevels.isEmpty { return [] }
        keptLevels = KeptLevels.remaining(keptLevels, read: Devices, now: Date().timeIntervalSince1970,
                                          disappearTime: ud.object(forKey: "disappearTime") as? Int ?? 20)
        let hidden = DeviceList.hidden.refs, rules = self.rules
        return keptLevels.filter { !hidden.contains($0.target) && !rules.isBlocked($0.target) }
    }

    /// Writes the widgets' data. Periodic calls only write when something the widgets show has
    /// changed, or every 5 minutes so the "⚠︎" offline marker stays right: the file was
    /// replaced every 24 s and the widgets reloaded every minute even when nothing changed.
    /// `force` (user action, `abtp`, AppleScript, launch) always writes, and exports for `abtp`.
    static func writeData(force: Bool = false) {
        //let showMac = ud.object(forKey: "showMacOnWidget") as? Bool ?? true
        let revList = ud.object(forKey: "revListOnWidget") as? Bool ?? false
        
        let sorted = (ud.string(forKey: "sortDevices") ?? "default") != "default"
        let listed = getAll(reverse: revList && !sorted)
        let ibStatus = InternalBattery.status
        let mac = ibStatus.hasBattery ? ib2ab(ibStatus) : nil
        let read = (mac.map { [$0] } ?? []) + listed
        let all = KeptLevels.list(mac: mac, read: listed, kept: remainingLevels(), thisMac: ud.string(forKey: "deviceName"))
        let devices = withLooks(sortForDisplay(all, reversed: revList))

        let signature = devices.map { "\($0.deviceID)|\($0.deviceName)|\($0.displayName)|\($0.chosenIcon ?? "")|\($0.deviceType)|\($0.deviceModel ?? "")|\($0.batteryLevel)|\($0.isCharging)|\($0.isCharged)|\($0.isPaused)|\($0.acPowered)|\($0.lowPower)|\($0.parentName)" }.joined(separator: "\n")
        let now = Date().timeIntervalSince1970
        writeLock.lock()
        let due = force || signature != lastSignature || now - lastWrite >= 300
        if due {
            lastSignature = signature
            lastWrite = now
            widgetReloadNeeded = true
        }
        writeLock.unlock()
        guard due else { return }

        do {
            let jsonData = try JSONEncoder().encode(withFormerNames(devices))
            try jsonData.write(to: getJsonURL(), options: .atomic)
            if Bundle.main.bundleIdentifier == AppIdentifiers.app {
                try JSONEncoder().encode(nearcastFilter()).write(to: nearcastFilterURL(), options: .atomic)
                try JSONEncoder().encode(withFormerNames(withLooks(unlistedDevices()))).write(to: knownDevicesURL(), options: .atomic)
            }
        } catch {
            Log.data.error("Write JSON error: \(String(describing: error), privacy: .public)")
        }
        if force && Bundle.main.bundleIdentifier == AppIdentifiers.app { exportForTools(withLooks(sortForDisplay(read, reversed: revList))) }
    }

    /// Whether the widgets' data changed since the last call (then they need a reload).
    static func takeWidgetReloadNeeded() -> Bool {
        writeLock.lock(); defer { writeLock.unlock() }
        let needed = widgetReloadNeeded
        widgetReloadNeeded = false
        return needed
    }

    /// Another Mac's data changed: `writeData` only follows this Mac's devices.
    static func setWidgetReloadNeeded() {
        writeLock.lock(); defer { writeLock.unlock() }
        widgetReloadNeeded = true
    }

    /// Folder read by abt and other local tools. Since macOS 14, a process launched
    /// from a terminal may not read another app's sandbox container, so the widget's
    /// Documents folder is off limits for abt. Application Support is not protected.
    static func exportFolder() -> URL {
        return fd.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!.appendingPathComponent(AppIdentifiers.app)
    }

    /// Writes data.json (local devices) and nearcast.json (Nearcast devices, already
    /// filtered like in the app) to `exportFolder()`.
    static func exportForTools(_ devices: [Device]) {
        let folder = exportFolder()
        do {
            try fd.createDirectory(at: folder, withIntermediateDirectories: true)
            try JSONEncoder().encode(devices).write(to: folder.appendingPathComponent("data.json"), options: .atomic)
            var nearcastDevices: [Device] = []
            for url in getFiles(withExtension: "json", in: ncFolder) { nearcastDevices += ncGetAll(url: url) }
            try JSONEncoder().encode(nearcastDevices).write(to: folder.appendingPathComponent("nearcast.json"), options: .atomic)
        } catch {
            Log.data.error("Export JSON error: \(String(describing: error), privacy: .public)")
        }
    }
    
    static func readData(url: URL = getJsonURL()) -> [Device]{
        do {
            let jsonData = try Data(contentsOf: url)
            let list = try JSONDecoder().decode([Device].self, from: jsonData)
            return list
        } catch {
            Log.data.error("Read JSON error: \(String(describing: error), privacy: .public)")
        }
        return []
    }
    
    /// Settings that filter Nearcast devices, also needed by the widget: sandboxed, it can't read
    /// the app's settings, and kept a fixed 20 min and no blocklist. The app writes them next to
    /// the widgets' data.
    struct NearcastFilter: Codable {
        var disappearTime = 20
        var blocked: [String] = []
        var whitelistMode = false
        /// Absent from files written before 1.16.
        var rules: [DeviceRule]? = nil

        var deviceRules: DeviceRules { return DeviceRules(saved: rules ?? [], names: blocked, blocksNew: whitelistMode) }
    }

    private static func knownDevicesURL() -> URL {
        return getJsonURL().deletingLastPathComponent().appendingPathComponent("knownDevices.json")
    }

    /// The devices of Settings › Devices, without a level: a widget can be set to one that isn't
    /// seen at the moment, and keeps its choice while it is away, hidden, or blocked (`isHidden`).
    private static func unlistedDevices() -> [Device] {
        let hidden = DeviceList.hidden.refs
        // AirPods are hidden by their case's row
        func isHiddenInMenu(_ choice: DeviceChoice) -> Bool {
            let chargingCase = EntryTarget(name: DevicePart.chargingCase.name(of: choice.name), id: DeviceRegistry.stableID(record: choice.id, part: .chargingCase))
            return hidden.contains(choice.target) || hidden.contains(chargingCase)
        }
        return deviceChoices().filter { $0.source == .known }.map {
            Device(hasBattery: false, deviceID: $0.id, deviceType: $0.type.hasPrefix("ap_") ? "ap_case" : $0.type, deviceName: $0.name, deviceModel: $0.model,
                   batteryLevel: 0, isCharging: 0, isHidden: $0.isBlocked, lastUpdate: $0.lastSeen, stableID: $0.id, isHiddenInMenu: isHiddenInMenu($0) ? true : nil)
        }
    }

    /// For the widgets. Empty until the app has written it.
    static func knownDevices() -> [Device] {
        return (try? Data(contentsOf: knownDevicesURL())).flatMap { try? JSONDecoder().decode([Device].self, from: $0) } ?? []
    }

    static func nearcastFilterURL() -> URL {
        return getJsonURL().deletingLastPathComponent().appendingPathComponent("nearcastFilter.json")
    }

    static func nearcastFilter() -> NearcastFilter {
        if Bundle.main.bundleIdentifier == key {
            guard let data = try? Data(contentsOf: nearcastFilterURL()) else { return NearcastFilter() }
            return (try? JSONDecoder().decode(NearcastFilter.self, from: data)) ?? NearcastFilter()
        }
        return NearcastFilter(disappearTime: ud.object(forKey: "disappearTime") as? Int ?? 20,
                              blocked: ud.object(forKey: "blockedDevices") as? [String] ?? [],
                              whitelistMode: ud.bool(forKey: "whitelistMode"), rules: rules.rules)
    }

    /// What the other Macs sent before the app was opened again, until they answer: only for the
    /// widgets, the menu starts empty.
    static func keptNearcastFolder() -> URL {
        return getJsonURL().deletingLastPathComponent().appendingPathComponent("NearcastKept")
    }

    static func keptNearcastFiles() -> [URL] {
        let folder = keptNearcastFolder()
        return fd.fileExists(atPath: folder.path) ? getFiles(withExtension: "json", in: folder) : []
    }

    /// At launch. A Mac that didn't answer during the last run keeps its previous file, for the
    /// names in the widgets.
    static func keepNearcastFiles(_ isOn: Bool) {
        let folder = keptNearcastFolder()
        do {
            if !isOn, fd.fileExists(atPath: folder.path) { try fd.removeItem(at: folder) }
            if isOn { try fd.createDirectory(at: folder, withIntermediateDirectories: true) }
            for url in getFiles(withExtension: "json", in: ncFolder) {
                if isOn { try Data(contentsOf: url).write(to: folder.appendingPathComponent(url.lastPathComponent), options: .atomic) }
                try fd.removeItem(at: url)
            }
        } catch {
            Log.nearcast.error("Could not keep the Nearcast files: \(String(describing: error), privacy: .public)")
        }
    }

    /// The other Macs' devices, for the widgets.
    static func nearcastForWidgets() -> [Device] {
        return getFiles(withExtension: "json", in: ncFolder).flatMap { ncGetAll(url: $0, fromWidget: true) }
            + keptNearcastFiles().flatMap { ncGetAll(url: $0, fromWidget: true, isKept: true) }
    }

    static func ncGetAll(url: URL, fromWidget: Bool = false, isKept: Bool = false) -> [Device] {
        let filter = nearcastFilter()
        let rules = filter.deviceRules
        let devices = readData(url: url)
        let now = Double(Date().timeIntervalSince1970)
        let localDevices = (fromWidget ? readData() : getAll()).map { (id: $0.deviceID, name: $0.deviceName) }
        // The blocklist applies to the other Macs' devices too (AUDIT-2026-10-25, priority 4);
        // the Mac itself stays as the section's header while one of its devices is shown.
        var list = devices.filter { isKept ? KeptLevels.isRecent($0, now: now, disappearTime: filter.disappearTime) : now - $0.lastUpdate < Double(filter.disappearTime) * 60 }
            .filter { !NearcastDuplicates.isListed(($0.deviceID, $0.deviceName), in: localDevices) && !rules.isBlocked(EntryTarget(name: $0.deviceName, isRemote: true)) }
        if let first = devices.first { if !list.contains(first) && list.count != 0 { list.insert(first, at: 0) }}
        if let first = list.first { if list.count == 1 && !first.hasBattery { return [] }}
        for index in list.indices { list[index].isRemote = true }
        return list
    }
    
}

#if DEBUG
/// Neutral devices for documentation screenshots, in Debug builds only (D-023).
/// Launch with `-demoDevices YES`: real devices are hidden, the Mac shows as "MacBook Pro",
/// and these devices are refreshed every minute so they never look offline. Their names must
/// differ from the real devices': the app indexes devices by name, so a real "iPhone" would
/// overwrite a demo "iPhone".
enum DemoDevices {
    static var enabled: Bool { UserDefaults.standard.bool(forKey: "demoDevices") }
    static let macName = "MacBook Pro"

    private static func devices() -> [Device] {
        let now = Date().timeIntervalSince1970
        let airPods = "AirPods Pro"
        return [
            Device(deviceID: "demo-iphone", deviceType: "iPhone", deviceName: "iPhone 16 Pro", deviceModel: "iPhone17,1", batteryLevel: 82, isCharging: 0, lastUpdate: now),
            Device(deviceID: "demo-watch", deviceType: "Watch", deviceName: "Apple Watch", deviceModel: "Watch7,1", batteryLevel: 64, isCharging: 0, parentName: "iPhone 16 Pro", lastUpdate: now),
            Device(deviceID: "demo-ipad", deviceType: "iPad", deviceName: "iPad Pro", deviceModel: "iPad16,3", batteryLevel: 57, isCharging: 1, lastUpdate: now),
            Device(deviceID: "demo-pencil", deviceType: "ApplePencil", deviceName: "Apple Pencil", deviceModel: "333", batteryLevel: 91, isCharging: 0, parentName: "iPad Pro", lastUpdate: now),
            Device(deviceID: "demo-airpods", deviceType: "ap_case", deviceName: airPods + " (Case)".local, deviceModel: "Airpods Pro 2", batteryLevel: 73, isCharging: 0, lastUpdate: now),
            Device(deviceID: "demo-airpods_All", deviceType: "ap_pod_all", deviceName: airPods + " 🄻🅁", deviceModel: "Airpods Pro 2", batteryLevel: 48, isCharging: 0, parentName: airPods + " (Case)".local, lastUpdate: now),
            Device(deviceID: "demo-keyboard", deviceType: "Keyboard", deviceName: "Magic Keyboard", batteryLevel: 36, isCharging: 0, lastUpdate: now),
            Device(deviceID: "demo-mouse", deviceType: "MMouse", deviceName: "Magic Mouse", batteryLevel: 18, isCharging: 0, lastUpdate: now),
        ]
    }

    static var names: [String] { devices().map { $0.deviceName } + [macName] }

    private static var timer: Timer?

    static func start() {
        guard enabled else { return }
        let refresh = { devices().forEach { AirBatteryModel.updateDevice($0) } }
        refresh()
        timer = Timer.scheduledTimer(withTimeInterval: 60, repeats: true) { _ in refresh() }
        Log.app.notice("Demo devices enabled")
    }
}
#endif

