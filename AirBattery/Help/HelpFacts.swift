//
//  HelpFacts.swift
//  AirBattery
//
//  What the app knows about its settings, permissions and devices, for the "Why isn't my device
//  showing?" checks and the bug report. The checks themselves are in Shared/Core/MissingDevice.swift.
//

import SwiftUI
import CoreBluetooth
import GameController

struct HelpSnapshot {
    /// A device of macOS's Bluetooth report.
    struct Bluetooth {
        let name: String
        let address: String
        let type: String
        let vendorID: String
        let productID: String
        let connected: Bool
    }

    var bluetooth: DiagnosticFacts.Bluetooth = .unknown
    var phone: DiagnosticFacts.Phone = .none
    var devices: [Device] = []
    var visible: [Device] = []
    var system: [Bluetooth] = []
    var gamepads: [DiagnosticFacts.Connected] = []
    var macs: [String] = []
    var isWaiting = false

    /// Takes a few seconds (system_profiler, ideviceinfo): not on the main thread.
    static func gather() -> HelpSnapshot {
        var snapshot = HelpSnapshot()
        SPBluetoothDataModel.shared.refreshData(completion: { _ in })
        snapshot.system = systemDevices()
        snapshot.phone = phoneState()
        onMainThread {
            snapshot.bluetooth = bluetoothState()
            snapshot.gamepads = GCController.controllers().map { controller in
                let reading = controller.battery.flatMap { GamepadReading(level: $0.batteryLevel, state: $0.batteryState.rawValue) }
                return .init(name: controller.vendorName ?? controller.productCategory, type: "Gamepad", hasLevel: reading != nil)
            }
            snapshot.macs = netcastService.connectedNames
            snapshot.isWaiting = DeviceReading.isWaiting
        }
        snapshot.devices = AirBatteryModel.Devices
        snapshot.visible = AirBatteryModel.getAll()
        return snapshot
    }

    private static func bluetoothState() -> DiagnosticFacts.Bluetooth {
        switch CBManager.authorization {
        case .denied, .restricted: return .denied
        case .notDetermined: return .notAsked
        default: break
        }
        switch bleBattery.centralManager.state {
        case .poweredOn: return .on
        case .poweredOff: return .off
        case .unauthorized: return .denied
        default: return .unknown
        }
    }

    private static func systemDevices() -> [Bluetooth] {
        guard let json = try? JSONSerialization.jsonObject(with: Data(SPBluetoothDataModel.shared.data.utf8)) as? [String: Any],
              let report = (json["SPBluetoothDataType"] as? [Any])?.first as? [String: Any] else { return [] }
        return ["device_connected", "device_not_connected"].flatMap { key -> [Bluetooth] in
            (report[key] as? [[String: Any]] ?? []).compactMap { entry in
                guard let name = entry.keys.first, let info = entry[name] as? [String: Any] else { return nil }
                return Bluetooth(name: name, address: info["device_address"] as? String ?? "",
                                 type: info["device_minorType"] as? String ?? "",
                                 vendorID: info["device_vendorID"] as? String ?? "",
                                 productID: info["device_productID"] as? String ?? "",
                                 connected: key == "device_connected")
            }
        }
    }

    /// Asks each plugged-in iPhone for its name, which needs the pairing ("Trust"), then for its
    /// class, which doesn't: one answer without the other means it hasn't trusted this Mac.
    private static func phoneState() -> DiagnosticFacts.Phone {
        let bin = "\(Bundle.main.resourcePath!)/libimobiledevice/bin"
        let attached: [(udid: String, network: Bool)]
        if let devices = IDeviceBattery.shared.listener.attachedDevices() {
            attached = devices.map { ($0.udid, $0.network) }
        } else {
            func list(_ option: String) -> [String] {
                return process(path: "\(bin)/idevice_id", arguments: [option])?.components(separatedBy: .newlines).filter { !$0.isEmpty } ?? []
            }
            attached = list("-l").map { ($0, false) } + list("-n").map { ($0, true) }
        }
        var unreachable = false, trusted = false
        for id in Set(attached.filter { !$0.network }.map(\.udid)) {
            if process(path: "\(bin)/ideviceinfo", arguments: ["-u", id, "-k", "DeviceName"], timeout: 8) != nil {
                trusted = true
            } else if process(path: "\(bin)/ideviceinfo", arguments: ["-s", "-u", id, "-k", "DeviceClass"], timeout: 8) != nil {
                return .locked
            } else {
                unreachable = true
            }
        }
        if trusted { return .usb }
        if unreachable { return .unreachable }
        // usbmuxd only reports a device over Wi-Fi once it has trusted this Mac
        return attached.isEmpty ? .none : .network
    }

    // MARK: Facts for one kind of device

    static func kind(ofType type: String) -> MissingDeviceKind? {
        switch type {
        case "iPhone", "iPad", "iPod", "MobilePhone", "RealityDevice": return .iPhone
        case "Watch": return .watch
        case "Gamepad": return .gamepad
        case "ApplePencil", "Pencil", "virtual", "blank": return nil
        default: return type.hasPrefix("ap_") ? .airPods : .accessory
        }
    }

    private func kind(of device: Bluetooth) -> MissingDeviceKind? {
        if let known = devices.first(where: { DeviceIdentity.sameName($0.deviceName, device.name) }) {
            return HelpSnapshot.kind(ofType: known.deviceType)
        }
        let apple = device.vendorID.lowercased() == "0x004c"
        if apple && ["Headphones", "Headset"].contains(device.type) { return .airPods }
        // An iPhone or a Mac connected over Bluetooth comes without a type
        if device.type.isEmpty { return device.connected && !apple ? .accessory : nil }
        return HelpSnapshot.kind(ofType: device.type)
    }

    func facts(for kind: MissingDeviceKind) -> DiagnosticFacts {
        var facts = DiagnosticFacts()
        facts.bluetooth = bluetooth
        facts.searchNetwork = ud.object(forKey: "readIDevice") as? Bool ?? true
        facts.searchBluetooth = ud.object(forKey: "readBTDevice") as? Bool ?? true
        facts.searchMoreBT = ud.object(forKey: "readBTHID") as? Bool ?? true
        facts.searchMoreBLE = ud.bool(forKey: "readBLEDevice")
        facts.allowlist = AirBatteryModel.rules.blocksNew
        facts.nearcastOn = ud.bool(forKey: "nearCast")
        facts.nearcastGroup = Nearcast.normalize(ud.string(forKey: "ncGroupID") ?? "") != nil
        facts.macs = macs
        facts.isWaiting = isWaiting
        facts.phone = phone

        let now = Date().timeIntervalSince1970
        let maxAge = Double(ud.object(forKey: "disappearTime") as? Int ?? 20) * 60
        let recent = devices.filter { now - $0.lastUpdate < maxAge }
        // Read with the iPhone protocol: over Bluetooth, its identifier isn't a UDID
        facts.phoneRead = recent.contains {
            HelpSnapshot.kind(ofType: $0.deviceType) == .iPhone && DeviceIdentity.isUDID($0.deviceID)
                && (kind == .iPhone || $0.deviceType == "iPhone")
        }

        let known = devices.filter { HelpSnapshot.kind(ofType: $0.deviceType) == kind }
        let ofKind = system.filter { self.kind(of: $0) == kind }
        facts.visible = unique(visible.filter { HelpSnapshot.kind(ofType: $0.deviceType) == kind }.map(\.deviceName))

        let names = unique(known.map(\.deviceName) + ofKind.filter { $0.connected || !facts.allowlist }.map(\.name))
        let hiddenNames = DeviceVisibility.hiddenNames
        facts.hidden = names.filter { name in
            hiddenNames.containsDeviceName(name) || known.contains { $0.isHidden && $0.deviceName == name }
        }
        // A blocked device isn't read: Settings › Devices still knows what it is
        let choices = AirBatteryModel.deviceChoices().filter { $0.source != .nearcast }
        let blockedByChoice = choices.filter { $0.isBlocked && !$0.isNew && HelpSnapshot.kind(ofType: $0.type) == kind }
        let rules = AirBatteryModel.rules, targets = DeviceVisibility.targets
        facts.blocked = unique(names.filter { !rules.blockedTargets(named: $0, among: targets).isEmpty } + blockedByChoice.map(\.name))
        // Hidden devices are only left out of this Mac's own list, not of the Nearcast ones
        let listed = (kind == .mac ? [] : hiddenNames) + (facts.allowlist ? [] : DeviceVisibility.blockedNames)
        let recognized = devices.map(\.deviceName) + system.filter { self.kind(of: $0) != nil }.map(\.name)
            + choices.filter { HelpSnapshot.kind(ofType: $0.type) != nil }.map(\.name)
        facts.unmatched = unique(listed.filter { !recognized.containsDeviceName($0) })

        switch kind {
        case .accessory:
            facts.connected = ofKind.filter(\.connected).map { device in
                let hasLevel = recent.contains {
                    DeviceIdentity.sameName($0.deviceName, device.name)
                        || (!device.address.isEmpty && DeviceIdentity.normalizedID($0.deviceID) == DeviceIdentity.normalizedID(device.address))
                }
                return .init(name: device.name, type: device.type, hasLevel: hasLevel)
            }
        case .gamepad:
            let read = recent.filter { $0.deviceType == "Gamepad" }.map(\.deviceName)
            facts.connected = gamepads
            // Connected over Bluetooth, but unknown to the game controller framework
            for device in ofKind where device.connected && !gamepads.contains(where: { $0.name == device.name }) {
                // The framework has its own names: with a controller there already, it is that one
                if gamepads.isEmpty { facts.connected.append(.init(name: device.name, type: "Gamepad", hasLevel: read.containsDeviceName(device.name))) }
            }
        default: break
        }
        return facts
    }

    private func unique(_ names: [String]) -> [String] {
        var seen = Set<String>()
        return names.filter { seen.insert(DeviceIdentity.canonicalName($0)).inserted }
    }
}

/// Reads the Bluetooth devices again after a fix. Until the answers have had time to come, the
/// checks don't conclude that a device doesn't report its battery. Main thread only.
enum DeviceReading {
    private static var lastFix: Date?
    private static var pending: DispatchWorkItem?
    private static var isRunning = false
    private static var queued = false

    static var isWaiting: Bool { return lastFix.map { Date().timeIntervalSince($0) < 60 } ?? false }

    /// A source was just turned on: its answers are still to come.
    static func expect() { lastFix = Date() }

    /// One read at a time: 2 h of logs take a while. The calls made during a read (switches in
    /// Settings › Devices) lead to a single other one after it.
    static func refresh() {
        // The sources wait for the welcome window
        if FirstLaunch.pending { return }
        expect()
        pending?.cancel()
        let work = DispatchWorkItem { read() }
        pending = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5, execute: work)
    }

    private static func read() {
        if isRunning { queued = true; return }
        isRunning = true
        bleBattery.scan()
        GamepadBattery.shared.read()
        DispatchQueue.global(qos: .utility).async {
            MagicBattery.shared.scanDevices()
            // The last levels in the logs may be older than what LogReader has already read
            if ud.object(forKey: "readBTHID") as? Bool ?? true { BTDBattery.getOtherDevice(last: "2h", timeout: 25) }
            DispatchQueue.main.async {
                isRunning = false
                guard queued else { return }
                queued = false
                // The minute of waiting starts with the read that counts
                expect()
                read()
            }
        }
    }
}

/// The hidden and the blocked devices, kept by permanent identifier and shown here by name.
enum DeviceVisibility {
    static var hiddenNames: [String] { return AirBatteryModel.DeviceList.hidden.refs.map(\.name) }
    static var blockedNames: [String] { return AirBatteryModel.rules.rules.filter(\.isBlocked).map(\.name) }

    /// The listed devices, and those with a choice in Settings › Devices, by their current name.
    static var targets: [EntryTarget] {
        return AirBatteryModel.Devices.map(\.target) + AirBatteryModel.deviceChoices().filter { !$0.isNew }.map(\.target)
    }

    /// Shows these devices again: neither hidden nor blocked.
    static func show(_ names: [String]) {
        let hidden = AirBatteryModel.DeviceList.hidden
        hidden.save(hidden.refs.filter { !names.containsDeviceName($0.name) })
        let rules = AirBatteryModel.rules, targets = self.targets
        let blocked = names.flatMap { rules.blockedTargets(named: $0, among: targets) }
        for target in blocked { AirBatteryModel.setBlocked(target, false) }
        if !blocked.isEmpty { DeviceReading.refresh() }
        for var device in AirBatteryModel.Devices where device.isHidden && names.containsDeviceName(device.deviceName) {
            device.isHidden = false
            AirBatteryModel.updateDevice(device)
        }
        refreshPinnedBar()
        AirBatteryModel.writeData(force: true)
    }
}
