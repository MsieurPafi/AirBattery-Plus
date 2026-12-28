//
//  BTDBattery.swift
//  AirBattery
//
//  Created by apple on 2024/6/23.
//

import SwiftUI
import Foundation
import IOBluetooth

class BTDBattery {
    var scanTimer: Timer?
    /// Addresses of the devices read in the logs. Not names: two devices may have the same one.
    /// Behind a lock: the scans and DeviceReading run on several threads.
    private static var allDevices = Set<String>()
    private static let allDevicesLock = NSLock()

    private static func isRead(_ address: String) -> Bool {
        allDevicesLock.lock(); defer { allDevicesLock.unlock() }
        return allDevices.contains(address)
    }

    private static func noteRead(_ address: String) {
        allDevicesLock.lock(); defer { allDevicesLock.unlock() }
        allDevices.insert(address)
    }

    @AppStorage("readBTHID") var readBTHID = true
    
    func startScan() {
        let interval = TimeInterval(59 * updateInterval)
        scanTimer = Timer.scheduledTimer(withTimeInterval: interval, repeats: true) { [weak self] _ in self?.scanDevices() }
        Log.bluetooth.notice("Start scanning Bluetooth HID devices")
        scanDevices(longScan: true)
    }
    
    @objc func scanDevices(longScan: Bool = false) {
        Thread.detachNewThread {
            if self.readBTHID {
                if longScan { BTDBattery.getOtherDevice(last: "2h", timeout: 25) }
                for (name, address) in BTDBattery.getConnected() where BTDBattery.isRead(address) {
                    if var device = AirBatteryModel.getKnown(id: address, name: name) {
                        // Renamed since the last log line
                        if device.deviceID == address, !name.isEmpty { device.deviceName = name }
                        device.lastUpdate = Date().timeIntervalSince1970
                        AirBatteryModel.updateDevice(device)
                    }
                }
            }
        }
    }
    
    static func getConnected() -> [(name: String, address: String)] {
        // Called from background threads: IOBluetooth objects stay on the main thread
        return onMainThread {
            guard let devices = IOBluetoothDevice.pairedDevices() as? [IOBluetoothDevice] else { return [] }
            return devices.compactMap { device in
                guard device.isConnected(), let address = device.addressString, !address.isEmpty else { return nil }
                return (device.name ?? "", DeviceIdentity.normalizedID(address))
            }
        }
    }
    
    static func getOtherDevice(last: String = "10m", timeout: Int = 0) {
        let parent = ud.string(forKey: "deviceName") ?? "Mac"
        guard let result = process(path: "/bin/bash", arguments: ["\(Bundle.main.resourcePath!)/logReader.sh", "mac", last], timeout: timeout) else { return }
        let connected = getConnected().map { $0.address }
        var list = [[String : Any]]()
        let devices = result.components(separatedBy: "\n")
        for device in devices {
            if let json = try? JSONSerialization.jsonObject(with: Data(device.utf8), options: []) as? [String: Any] {
                if let index = list.firstIndex(where: { dict in
                    // Lines come from logReader.sh: a missing field must not crash the scan.
                    return (dict["name"] as? String) == (json["name"] as? String)
                        && (dict["mac"] as? String) == (json["mac"] as? String)
                        && (dict["type"] as? String) == (json["type"] as? String)
                }) {
                    list[index] = json
                } else {
                    list.append(json)
                }
            }
        }
        for d in list {
            guard let mac = d["mac"] as? String,
                  let type = d["type"] as? String,
                  let time = d["time"] as? String,
                  let level = d["level"] as? Int,
                  let statusText = d["status"] as? String else {
                Log.bluetooth.error("Skipping malformed Bluetooth log entry: \(d)")
                continue
            }
            var name = (d["name"] as? String) ?? ""
            let status = statusText == "+" ? 1 : 0
            if name == "" { name = "\(type) (\(mac))" }
            if connected.contains(mac) {
                noteRead(mac)
                AirBatteryModel.updateDevice(Device(deviceID: mac, deviceType: type, deviceName: name, batteryLevel: min(100, max(0, level)), isCharging: status, parentName: parent, lastUpdate: Date().timeIntervalSince1970, realUpdate: isoFormatter.date(from: time)?.timeIntervalSince1970 ?? 0.0))
            }/* else {
                if let index = allDevices.firstIndex(of: mac) { allDevices.remove(at: index) }
                AirBatteryModel.updateDevice(Device(deviceID: mac, deviceType: type, deviceName: name, batteryLevel: min(100, max(0, level)), isCharging: status, parentName: parent, lastUpdate: Date(timeIntervalSince1970: 0).timeIntervalSince1970))
            }*/
        }
        
    }
}
