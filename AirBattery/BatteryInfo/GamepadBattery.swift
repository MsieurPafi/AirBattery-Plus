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
    static let idPrefix = "gamepad:"
    @AppStorage("readBTDevice") var readBTDevice = true

    /// GCController.shouldMonitorBackgroundEvents stays off (its default): the battery is still
    /// reported, and the app doesn't receive the buttons pressed in games.
    func startScan() {
        Log.bluetooth.notice("Start watching game controllers")
        NotificationCenter.default.addObserver(forName: .GCControllerDidConnect, object: nil, queue: .main) { [weak self] _ in
            // The battery may come a moment after the controller itself
            DispatchQueue.main.asyncAfter(deadline: .now() + 2) { self?.read() }
        }
        read()
    }

    func read() {
        guard readBTDevice else { return }
        let controllers = GCController.controllers()
        let names = GamepadReading.uniqueNames(controllers.map { $0.vendorName ?? $0.productCategory })
        let now = Date().timeIntervalSince1970
        // Controllers another source already reads (Bluetooth LE, for instance): leave them alone,
        // or the two sources would take turns on the same record.
        let others = AirBatteryModel.Devices.filter {
            $0.deviceType == "Gamepad" && !$0.deviceID.hasPrefix(Self.idPrefix) && now - $0.lastUpdate < 600
        }
        for (controller, name) in zip(controllers, names) {
            guard let battery = controller.battery,
                  let reading = GamepadReading(level: battery.batteryLevel, state: battery.batteryState.rawValue) else { continue }
            if others.contains(where: { DeviceIdentity.sameName($0.deviceName, name) }) || (controllers.count == 1 && !others.isEmpty) { continue }
            AirBatteryModel.updateDevice(Device(deviceID: Self.idPrefix + name, deviceType: "Gamepad", deviceName: name, deviceModel: controller.productCategory, batteryLevel: reading.level, isCharging: reading.isCharging ? 1 : 0, lastUpdate: now))
            Log.bluetooth.debug("Read a game controller: \(reading.level)%, charging: \(reading.isCharging)")
        }
    }
}
