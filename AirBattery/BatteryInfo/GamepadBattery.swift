//
//  GamepadBattery.swift
//  AirBattery
//
//  Game controllers (DualSense, DualShock 4, Xbox, Switch Pro…), read with Apple's
//  GameController framework. macOS lists a DualSense as connected, but neither
//  system_profiler nor IOKit gives its battery.
//

import SwiftUI
import GameController

/// Main thread only, like GCController.
final class GamepadBattery {
    static let shared = GamepadBattery()
    @AppStorage("readBTDevice") var readBTDevice = true

    private let refreshQueue = DispatchQueue(label: "\(AppIdentifiers.app).gamepad")
    /// Last update this source wrote for each device ID: a record with another date comes from
    /// another source.
    private var written: [String: Double] = [:]
    /// Bluetooth identity last found for each controller name, kept while the controller is
    /// plugged in with USB: macOS then no longer lists it as a Bluetooth device.
    private var known: [String: GamepadIdentity] = [:]
    /// Last system_profiler run started by a connection, for each controller name.
    private var lastRefresh: [String: Date] = [:]

    /// GCController.shouldMonitorBackgroundEvents stays off (its default): the battery is still
    /// reported, and the app doesn't receive the buttons pressed in games.
    func startScan() {
        Log.bluetooth.notice("Start watching game controllers")
        NotificationCenter.default.addObserver(forName: .GCControllerDidConnect, object: nil, queue: .main) { [weak self] notification in
            // The battery may come a moment after the controller itself, and the Bluetooth report
            // must list the controller to give its address.
            guard let self = self, self.readBTDevice else { return }
            // A controller reconnecting in a loop must not run system_profiler each time: at most
            // once per controller and per minute, like deviceIsConnected.
            let controller = notification.object as? GCController
            let name = controller?.vendorName ?? controller?.productCategory ?? ""
            let refresh = self.lastRefresh[name].map { Date().timeIntervalSince($0) >= 60 } ?? true
            if refresh { self.lastRefresh[name] = Date() }
            self.refreshQueue.asyncAfter(deadline: .now() + 2) {
                if refresh { SPBluetoothDataModel.shared.refreshData(completion: { _ in }) }
                DispatchQueue.main.async { self.read() }
            }
        }
        NotificationCenter.default.addObserver(forName: .GCControllerDidDisconnect, object: nil, queue: .main) { [weak self] notification in
            guard let controller = notification.object as? GCController else { return }
            self?.disconnected(controller)
        }
        read()
    }

    /// Like the other Bluetooth devices, a disconnected controller keeps its last level until the
    /// "Remove Offline Device" delay; but it is no longer charging (a DualSense unplugged from USB
    /// turns off, and kept its bolt).
    private func disconnected(_ controller: GCController) {
        let name = controller.vendorName ?? controller.productCategory
        // Still there another way (Bluetooth and USB), or an identical controller
        if GCController.controllers().contains(where: { $0 !== controller && ($0.vendorName ?? $0.productCategory) == name }) {
            read()
            return
        }
        let id = known[name]?.id ?? GamepadIdentity.fallbackID(name)
        guard var device = AirBatteryModel.Devices.first(where: { $0.deviceID == id }),
              device.isCharging != 0, written[id] == device.lastUpdate else { return }
        device.isCharging = 0
        AirBatteryModel.updateDevice(device)
        Log.bluetooth.debug("Game controller disconnected: no longer charging")
    }

    func read() {
        guard readBTDevice else { return }
        let controllers = GCController.controllers()
        guard !controllers.isEmpty else { return }
        let names = controllers.map { $0.vendorName ?? $0.productCategory }
        let bluetooth = SPBluetoothDataModel.shared.connectedDevices.compactMap { device -> GamepadIdentity.BluetoothDevice? in
            guard let address = device.info["device_address"] as? String else { return nil }
            return (device.name, address, device.info["device_minorType"] as? String == "Gamepad")
        }
        let identities = GamepadIdentity.resolve(names, bluetooth: bluetooth, known: known)
        let now = Date().timeIntervalSince1970

        for (index, controller) in controllers.enumerated() {
            let identity = identities[index]
            if identity.isBluetooth {
                known[names[index]] = identity
                // Read before its address was known: one record only
                AirBatteryModel.removeDevice(id: GamepadIdentity.fallbackID(names[index]))
            }
            guard let battery = controller.battery,
                  let reading = GamepadReading(level: battery.batteryLevel, state: battery.batteryState.rawValue) else { continue }
            // Another source reads this controller (Bluetooth LE, for instance): leave its record
            // alone, or the two sources would take turns on it.
            let records = AirBatteryModel.Devices
            if let match = DeviceIdentity.matchIndex(id: identity.id, name: identity.name, in: records.map { ($0.deviceID, $0.deviceName) }) {
                let record = records[match]
                if written[record.deviceID] != record.lastUpdate && now - record.lastUpdate < 600
                    && !identity.isOtherController(than: record.deviceID) { continue }
            }
            AirBatteryModel.updateDevice(Device(deviceID: identity.id, deviceType: "Gamepad", deviceName: identity.name, deviceModel: controller.productCategory, batteryLevel: reading.level, isCharging: reading.charging, lastUpdate: now))
            written[identity.id] = now
            Log.bluetooth.debug("Read a game controller: \(reading.level)%, charging: \(reading.charging), Bluetooth address found: \(identity.isBluetooth)")
        }
    }
}
