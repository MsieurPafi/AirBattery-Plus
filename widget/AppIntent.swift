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
    /// The other Macs' files, even when they no longer send anything, with the Mac's name.
    private let remote: [(mac: String, devices: [Device])]

    init() {
        remote = getFiles(withExtension: "json", in: ncFolder).map { url in
            let devices = AirBatteryModel.readData(url: url).map { device in
                var device = device
                device.isRemote = true
                return device
            }
            return (devices.first { $0.deviceID == DeviceOrder.macID }?.deviceName ?? "", devices)
        }
        listed = AirBatteryModel.readData() + getFiles(withExtension: "json", in: ncFolder).flatMap { AirBatteryModel.ncGetAll(url: $0, fromWidget: true) }
        known = AirBatteryModel.knownDevices()
        let ids = Set(listed.compactMap { $0.target.whole.id })
        all = listed.filter { $0.hasBattery } + known.filter { !$0.isHidden && !ids.contains($0.stableID ?? "") }
    }

    /// The chosen device to show: not a blocked one.
    func shown(_ id: String) -> Device? { return device(id).flatMap { $0.isHidden ? nil : $0 } }

    /// The chosen device, without a level when it isn't listed. Nil if nothing is known of it.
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
        var device = remote.flatMap { $0.devices }.first { $0.choiceID == id }
        device?.hasBattery = false
        device?.batteryLevel = 0
        device?.isCharging = 0
        return device
    }

    @available(macOS 14.0, *)
    func entity(_ device: Device, id: String) -> DeviceEntity {
        let mac = device.isRemote == true ? remote.first { $0.devices.contains { $0.choiceID == device.choiceID } }?.mac : nil
        return DeviceEntity(id: id, name: device.displayName, icon: getDeviceIcon(device), mac: mac == device.deviceName ? nil : mac)
    }
}
