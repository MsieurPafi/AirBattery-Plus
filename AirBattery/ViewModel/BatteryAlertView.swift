//
//  BatteryAlertView.swift
//  AirBattery
//
//  Created by apple on 2024/10/18.
//

import SwiftUI
import UserNotifications

struct btAlert: Codable, Equatable, DeviceEntry {
    var name: String
    let full: Int
    let fullOn: Bool
    let fullSound: Bool
    let low: Int
    let lowOn: Bool
    let lowSound: Bool
    /// Permanent identifier, nil until it is known. Alerts saved by older versions have none.
    var stableID: String? = nil

    static var saved: [btAlert] { return ud.get(objectType: [btAlert].self, forKey: "alertList") ?? [] }

    static func save(_ alerts: [btAlert]) { ud.set(object: alerts, forKey: "alertList") }

    /// A new alert, with the default thresholds.
    init(for device: Device) {
        self.init(name: device.deviceName, full: 80, fullOn: true, fullSound: true, low: 20, lowOn: true, lowSound: true,
                  stableID: device.isRemote == true ? nil : device.stableID)
    }

    init(name: String, full: Int, fullOn: Bool, fullSound: Bool, low: Int, lowOn: Bool, lowSound: Bool, stableID: String? = nil) {
        self.name = name
        self.full = full
        self.fullOn = fullOn
        self.fullSound = fullSound
        self.low = low
        self.lowOn = lowOn
        self.lowSound = lowSound
        self.stableID = stableID
    }

    /// Opens the window of a device's alert, new or saved. `onSave` gets all the alerts.
    static func edit(_ device: Device, onSave: @escaping ([btAlert]) -> Void) {
        let old = saved.entry(for: device.target)
        AlertWindowController().showAlert(with: old ?? btAlert(for: device), for: device, onConfirm: { onSave(replace(old, with: $0)) },
                                           onCancel: { onSave(saved) }) // also after "Delete"
    }

    /// Replaces `old`, or adds the alert.
    static func replace(_ old: btAlert?, with new: btAlert) -> [btAlert] {
        let alerts = saved.filter { $0 != old && !$0.isSameEntry(as: new) } + [new]
        save(alerts)
        return alerts
    }

    /// The alert may have got its identifier while its window was open.
    func isSameEntry(as other: btAlert) -> Bool {
        if let id = stableID, let otherID = other.stableID { return id == otherID }
        return DeviceIdentity.sameName(name, other.name)
    }
}

/// Alerts, pinned, hidden and blocked devices: see `Array.bound(to:isKnown:isOnlyOne:)`.
func bindDeviceSettings() {
    if let alerts = AirBatteryModel.bind(btAlert.saved) { btAlert.save(alerts) }
    for list in [AirBatteryModel.DeviceList.pinned, .hidden] {
        // Not hidden ones: someone else's hidden iPhone would hide yours, if they have the same name
        if let refs = AirBatteryModel.bind(list.refs, followsReplacements: list != .hidden) { list.save(refs) }
    }
    AirBatteryModel.bindRules()
}

struct AlertInputView: View {
    @State private var name: String
    private let alert: btAlert
    /// The name shown: the alert keeps the device's own.
    private let displayName: String
    @State private var full: Int
    @State private var low: Int
    @State private var fullOn: Bool
    @State private var lowOn: Bool
    @State private var fullSound: Bool
    @State private var lowSound: Bool
    @State private var alertList = btAlert.saved

    var iconName: String
    var onConfirm: (btAlert) -> Void
    var onCancel: () -> Void

    init(alert: btAlert, displayName: String, iconName: String, onConfirm: @escaping (btAlert) -> Void, onCancel: @escaping () -> Void) {
        self.alert = alert
        self.displayName = displayName
        _name = State(initialValue: alert.name)
        _full = State(initialValue: alert.full)
        _low = State(initialValue: alert.low)
        _fullOn = State(initialValue: alert.fullOn)
        _lowOn = State(initialValue: alert.lowOn)
        _fullSound = State(initialValue: alert.fullSound)
        _lowSound = State(initialValue: alert.lowSound)
        self.iconName = iconName
        self.onConfirm = onConfirm
        self.onCancel = onCancel
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: Style.cardSpacing) {
            HStack(spacing: Style.rowPadding) {
                Image(iconName)
                    .resizable()
                    .scaledToFit()
                    .frame(width: Style.deviceIconSize, height: Style.deviceIconSize)
                    .accessibilityHidden(true)
                PageHeader(title: "Alert for %@".local(displayName), subtitle: "macOS sends you a notification.".local)
            }
            Card {
                ToggleRow(title: "Low Battery".local, isOn: $lowOn)
                level("Below".local, low, isOn: lowOn, range: 2...100) { newValue in
                    if Int(newValue) >= full && full != 99 && fullOn { low = full } else { low = Int(newValue.rounded()) }
                }
                ToggleRow(title: "With a sound".local, isOn: $lowSound).disabled(!lowOn)
            }
            Card {
                ToggleRow(title: "Charging Done".local, isOn: $fullOn)
                level("Above".local, full, isOn: fullOn, range: 1...99) { newValue in
                    if Int(newValue) <= low && low != 2 && lowOn { full = low } else { full = Int(newValue.rounded()) }
                }
                ToggleRow(title: "With a sound".local, isOn: $fullSound).disabled(!fullOn)
            }
            ButtonBar(leading: {
                if alertList.contains(where: { $0.isSameEntry(as: alert) }) {
                    Button("Delete", role: .destructive) {
                        alertList = btAlert.saved.filter { !$0.isSameEntry(as: alert) }
                        btAlert.save(alertList)
                        onCancel()
                    }
                    .foregroundColor(.red)
                }
            }) {
                Button("Cancel") { onCancel() }
                    .keyboardShortcut(.cancelAction)
                Button("Save") {
                    onConfirm(btAlert(name: name, full: full, fullOn: fullOn, fullSound: fullSound, low: low, lowOn: lowOn, lowSound: lowSound, stableID: alert.stableID))
                }
                .keyboardShortcut(.defaultAction)
            }
        }
        .padding(Style.margin)
        .frame(width: Style.alertWidth)
        .fixedSize(horizontal: false, vertical: true)
    }

    /// `set` keeps the low level under the full one while both alerts are on.
    private func level(_ title: String, _ value: Int, isOn: Bool, range: ClosedRange<Double>, set: @escaping (Double) -> Void) -> some View {
        HStack(spacing: Style.rowSpacing) {
            Text(title)
                .font(.system(size: Style.textSize))
                .foregroundColor(isOn ? .primary : .secondary)
                .frame(width: Style.sliderLabelWidth, alignment: .leading)
            Slider(value: Binding(get: { Double(value) }, set: set), in: range)
                .controlSize(.small)
                .accessibilityLabel(title)
                .accessibilityValue(value.percent)
            Text(value.percent)
                .font(.system(size: Style.textSize, weight: .semibold).monospacedDigit())
                .foregroundColor(isOn ? Color(getPowerColor(level: value)) : .secondary)
                .frame(width: Style.numberFieldWidth, alignment: .trailing)
                .accessibilityHidden(true)
        }
        .disabled(!isOn)
        .cardRow()
    }
}

class AlertWindowController: NSObject, NSWindowDelegate {
    /// Keeps the controller, through the view's actions, as long as the window is open.
    var window: NSWindow?

    func showAlert(with alert: btAlert, for device: Device, onConfirm: @escaping (btAlert) -> Void, onCancel: @escaping () -> Void = {}) {
        let alertView = AlertInputView(alert: alert, displayName: device.displayName, iconName: getDeviceIcon(device), onConfirm: { newAlert in
            self.window?.close()
            onConfirm(newAlert)
            warnIfNotificationsAreOff()
        }, onCancel: {
            self.window?.close()
            onCancel()
        })

        let window = NSWindow(contentViewController: NSHostingController(rootView: alertView))
        window.title = "Battery Alert".local
        window.styleMask = [.titled, .closable]
        window.level = .floating
        window.isRestorable = false
        window.isReleasedWhenClosed = false
        window.delegate = self
        window.center()
        self.window = window

        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    func windowWillClose(_ notification: Notification) { window = nil }
}

func batteryAlert() {
    @AppStorage("nearCast") var nearCast = false
    
    let now = Date()
    lowPowerNoteDelay = lowPowerNoteDelay.filter { $0.value >= now.timeIntervalSince1970 }
    
    let alertList = btAlert.saved
    var allDevices = AirBatteryModel.getAll()
    allDevices.append(ib2ab(InternalBattery.status))
    let ncFiles = getFiles(withExtension: "json", in: ncFolder)
    for ncFile in ncFiles { allDevices += AirBatteryModel.ncGetAll(url: ncFile) }
    
    for device in allDevices {
        if let alert = alertList.entry(for: device.target) {
            if device.batteryLevel < alert.low && device.isCharging == 0 && alert.lowOn {
                if let delay = lowPowerNoteDelay[device.key], delay > now.timeIntervalSince1970 { continue }
                let title = "Low Battery".local
                let text = "\"%@\" remaining battery %d%%".local
                createNotification(title: title, message: String(format: text, device.displayName, device.batteryLevel), alertSound: alert.lowSound, delay: true, info: device.key)
                if nearCast {
                    // The other Macs know the device by its own name
                    netcastService.sendNotification(title: title, info: String(format: text, device.deviceName, device.batteryLevel))
                }
            }
            if device.batteryLevel > alert.full && device.isCharging != 0 && alert.fullOn {
                if let delay = lowPowerNoteDelay[device.key], delay > now.timeIntervalSince1970 { continue }
                let title = "Fully Charged".local
                let text = "\"%@\" battery has reached %d%%".local
                createNotification(title: title, message: String(format: text, device.displayName, device.batteryLevel), alertSound: alert.fullSound, delay: true, info: device.key)
                if nearCast {
                    // The other Macs know the device by its own name
                    netcastService.sendNotification(title: title, info: String(format: text, device.deviceName, device.batteryLevel))
                }
            }
        }
    }
}

/// An alert saved while notifications are turned off for the app would never show:
/// say so, and offer to open the notification settings.
func warnIfNotificationsAreOff() {
    UNUserNotificationCenter.current().getNotificationSettings { settings in
        guard settings.authorizationStatus == .denied else { return }
        DispatchQueue.main.async {
            let alert = createAlert(level: .informational, title: "Notifications Are Off",
                                    message: "Notifications are turned off for AirBattery Plus, so this alert won't be shown. You can turn them on in System Settings › Notifications.",
                                    button1: "Open Settings", button2: "OK")
            guard alert.runModal() == .alertFirstButtonReturn else { return }
            let pane = "x-apple.systempreferences:com.apple.Notifications-Settings.extension?id=\(AppIdentifiers.app)"
            let legacyPane = "x-apple.systempreferences:com.apple.preference.notifications"
            var target = legacyPane
            if #available(macOS 13.0, *) { target = pane }
            if let url = URL(string: target) { NSWorkspace.shared.open(url) }
        }
    }
}

