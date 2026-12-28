//
//  AppIntent.swift
//  AirBattery
//
//  Created by apple on 2024/6/6.
//

import WidgetKit
import AppIntents

/// The single device widget.
@available(macOS 14.0, *)
struct ConfigurationAppIntent: WidgetConfigurationIntent {
    nonisolated(unsafe) static var title: LocalizedStringResource = "Configuration"
    nonisolated(unsafe) static var description = IntentDescription("AirBattery Plus battery usage widget")

    @Parameter(title: "Device")
    var device: DeviceEntity?

    /// Before 1.16, the device's name was typed here. Widgets configured then keep it, so this
    /// parameter must keep its name and its type; it is no longer shown (`parameterSummary`).
    @Parameter(title: LocalizedStringResource("Enter Device Name"), default: "")
    var deviceName: String

    static var parameterSummary: some ParameterSummary { Summary { \.$device } }

    /// The device chosen in the list, nil if it is blocked; else the one with the name typed before
    /// 1.16, without a level if it is blocked. Nil if unknown.
    var shownDevice: Device? {
        let devices = WidgetDevices()
        return device.map { devices.shown($0.id) } ?? devices.named(deviceName)
    }

    /// Without effect once a device is chosen in the list.
    var typedName: String { return device == nil ? deviceName : "" }

    init(deviceName: String) {
        self.deviceName = deviceName
    }

    init() {
        self.deviceName = ""
    }
}

/// The widget with several devices.
@available(macOS 14.0, *)
struct DevicesIntent: WidgetConfigurationIntent {
    nonisolated(unsafe) static var title: LocalizedStringResource = "Configuration"
    nonisolated(unsafe) static var description = IntentDescription("Shows the devices you choose, in the order you choose")

    @Parameter(title: "Devices", size: [.systemMedium: IntentCollectionSize(min: 0, max: 4), .systemLarge: IntentCollectionSize(min: 0, max: 8)])
    var devices: [DeviceEntity]?
}

/// A device in the list of a widget's settings.
@available(macOS 14.0, *)
struct DeviceEntity: AppEntity {
    nonisolated(unsafe) static var typeDisplayRepresentation: TypeDisplayRepresentation = "Device"
    static let defaultQuery = DeviceQuery()

    /// See WidgetChoice.
    let id: String
    let name: String
    let icon: String?
    /// The other Mac that reads it.
    let mac: String?

    var displayRepresentation: DisplayRepresentation {
        return DisplayRepresentation(title: "\(name)", subtitle: mac.map { "\($0)" }, image: icon.map { DisplayRepresentation.Image(named: $0) })
    }
}

@available(macOS 14.0, *)
struct DeviceQuery: EntityQuery {
    /// Always answers for every identifier: macOS forgets a choice that is no longer found.
    func entities(for identifiers: [String]) async throws -> [DeviceEntity] {
        let devices = WidgetDevices()
        return identifiers.map { id in
            devices.device(id).map { devices.entity($0, id: id) } ?? DeviceEntity(id: id, name: "Unknown Device".local, icon: nil, mac: nil)
        }
    }

    func suggestedEntities() async throws -> [DeviceEntity] {
        let devices = WidgetDevices()
        return devices.all.map { devices.entity($0, id: $0.choiceID) }
    }
}

extension Device {
    var choiceID: String { return WidgetChoice.id(stableID: stableID, deviceID: deviceID, name: deviceName, isRemote: isRemote == true) }
}

/// What the app and the other Macs wrote for the widgets.
struct WidgetDevices {
    /// Listed now, in the order of the menu: this Mac's devices, then the other Macs'.
    let listed: [Device]
    /// Also the ones this Mac knows but doesn't see at the moment, without a level.
    let all: [Device]
    private let known: [Device]
    private let rules = AirBatteryModel.nearcastFilter().deviceRules
    /// The other Macs' files, even when they no longer send anything, with the Mac's name.
    private let remote: [(mac: String, devices: [Device])]

    init() {
        remote = (getFiles(withExtension: "json", in: ncFolder) + AirBatteryModel.keptNearcastFiles()).map { url in
            let devices = AirBatteryModel.readData(url: url).map { device in
                var device = device
                device.isRemote = true
                return device
            }
            return (devices.first { $0.deviceID == DeviceOrder.macID }?.deviceName ?? "", devices)
        }
        listed = AirBatteryModel.readData() + AirBatteryModel.nearcastForWidgets()
        let known = AirBatteryModel.knownDevices()
        self.known = known
        let offered = WidgetChoice.offered(known.map { WidgetChoice.Known(id: $0.stableID ?? "", isBlocked: $0.isHidden, isHiddenInMenu: $0.isHiddenInMenu == true) },
                                           listed: listed.compactMap { $0.stableID })
        let rules = self.rules
        all = listed.filter { $0.hasBattery && !Self.isBlocked($0, rules) } + offered.map { known[$0] }
    }

    private static func isBlocked(_ device: Device, _ rules: DeviceRules) -> Bool {
        return WidgetChoice.isBlocked(name: device.deviceName, isRemote: device.isRemote == true, isHidden: device.isHidden, rules: rules)
    }

    private func unlessBlocked(_ device: Device?) -> Device? {
        return device.flatMap { Self.isBlocked($0, rules) ? nil : $0 }
    }

    /// The chosen device to show: not a blocked one.
    func shown(_ id: String) -> Device? { return unlessBlocked(device(id)) }

    /// The chosen device, even blocked, without a level when it isn't listed. Nil if nothing is
    /// known of it.
    func device(_ id: String) -> Device? {
        if let index = WidgetChoice.index(of: id, in: listed.map { ($0.choiceID, $0.batteryLevel) }) { return listed[index] }
        if var device = known.first(where: { $0.stableID == EntryTarget(name: "", id: id).whole.id }) {
            let part = DeviceRegistry.part(of: id)
            device.stableID = id
            device.deviceName = part == .chargingCase ? device.deviceName + " (Case)".local : part.name(of: device.deviceName)
            switch part {
            case .main, .chargingCase: break
            case .pods: device.deviceType = "ap_pod_all"
            case .left: device.deviceType = "ap_pod_left"
            case .right: device.deviceType = "ap_pod_right"
            }
            return device
        }
        return remote.flatMap { $0.devices }.first { $0.choiceID == id }.map(withoutLevel)
    }

    /// For a widget set by name: the device, without a level when it isn't listed, or is blocked.
    /// Nil only if the name is unknown: the widget then says it is searching for it.
    func named(_ name: String) -> Device? {
        if let device = listed.device(named: name) { return Self.isBlocked(device, rules) ? withoutLevel(device) : device }
        let whole = DevicePart.wholeName(name)
        if let device = known.device(named: whole), let id = device.stableID {
            let part = DevicePart.allCases.first { DeviceIdentity.sameName($0.name(of: whole), name) } ?? .main
            return self.device(DeviceRegistry.stableID(record: id, part: part)).map { Self.isBlocked($0, rules) ? withoutLevel($0) : $0 }
        }
        if let device = remote.flatMap({ $0.devices }).device(named: name) { return withoutLevel(device) }
        // Blocked by name, and never read since the registry exists (1.16)
        guard rules.hasBlockedName(name) else { return nil }
        return Device(hasBattery: false, deviceID: "", deviceType: "general_bt", deviceName: name, batteryLevel: 0, isCharging: 0, lastUpdate: 0)
    }

    private func withoutLevel(_ device: Device) -> Device {
        var device = device
        device.hasBattery = false
        device.batteryLevel = 0
        device.isCharging = 0
        device.acPowered = false
        return device
    }

    @available(macOS 14.0, *)
    func entity(_ device: Device, id: String) -> DeviceEntity {
        let mac = device.isRemote == true ? remote.first { $0.devices.contains { $0.choiceID == device.choiceID } }?.mac : nil
        return DeviceEntity(id: id, name: device.displayName, icon: getDeviceIcon(device), mac: mac == device.deviceName ? nil : mac)
    }
}
