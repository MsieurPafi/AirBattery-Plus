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
    @State private var full: Int
    @State private var low: Int
    @State private var fullOn: Bool
    @State private var lowOn: Bool
    @State private var fullSound: Bool
    @State private var lowSound: Bool
    @State private var overCloseButton = false
    @State private var alertList = btAlert.saved

    var iconName: String
    var onConfirm: (btAlert) -> Void
    var onCancel: () -> Void

    init(alert: btAlert, iconName: String, onConfirm: @escaping (btAlert) -> Void, onCancel: @escaping () -> Void) {
        self.alert = alert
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
        ZStack(alignment: Alignment(horizontal: .leading, vertical: .top)) {
            /*Color.clear
                .background(BlurView(material: .menu))
                .cornerRadius(14)*/
            VStack {
                Image(iconName)
                    .resizable()
                    .scaledToFit()
                    .frame(height: 40)
                    .padding()
                Text("Battery alert for")
                    .font(.system(size: 18, weight: .semibold, design: .rounded))
                Text(name)
                    .font(.system(size: 18, weight: .semibold, design: .rounded))
                VStack {
                    HStack(spacing: 4) {
                        Toggle("Notify me when battery charged above:", isOn: $fullOn)
                            .toggleStyle(.checkbox)
                            .foregroundColor(fullOn ? .primary : .secondary)
                        Spacer()
                        Text("\(Int(full))%")
                            .fontWeight(.semibold)
                            .foregroundColor(fullOn ? getPowerColor(full) : .secondary)
                        Button(action: {
                            fullSound.toggle()
                        }, label: {
                            Image(systemName: fullSound ? "speaker.wave.2.fill" :"speaker.slash.fill")
                                .foregroundColor(fullSound ? .primary : .secondary)
                        })
                        .frame(width: 20)
                        .buttonStyle(.plain)
                        .disabled(!fullOn)
                    }
                    Slider(value: Binding(get: { Double(full) },
                                          set: { newValue in
                        if Int(newValue) <= low && low != 2 && lowOn {
                            full = low
                            return
                        }
                        let base: Int = Int(newValue.rounded())
                        let modulo: Int = base % 1
                        full = base - modulo
                    }), in: 1...99).disabled(!fullOn)
                    Spacer().frame(height: 14)
                    HStack(spacing: 4) {
                        Toggle("Notify me when battery goes below:", isOn: $lowOn)
                            .toggleStyle(.checkbox)
                            .foregroundColor(lowOn ? .primary : .secondary)
                        Spacer()
                        Text("\(Int(low))%")
                            .fontWeight(.semibold)
                            .foregroundColor(lowOn ? getPowerColor(low) : .secondary)
                        Button(action: {
                            lowSound.toggle()
                        }, label: {
                            Image(systemName: lowSound ? "speaker.wave.2.fill" :"speaker.slash.fill")
                                .foregroundColor(lowSound ? .primary : .secondary)
                        })
                        .frame(width: 20)
                        .buttonStyle(.plain)
                        .disabled(!lowOn)
                    }
                    Slider(value: Binding(get: { Double(low) },
                                          set: { newValue in
                        if Int(newValue) >= full && full != 99 && fullOn {
                            low = full
                            return
                        }
                        let base: Int = Int(newValue.rounded())
                        let modulo: Int = base % 1
                        low = base - modulo
                    }), in: 2...100).disabled(!lowOn)
                }
                .padding([.leading, .trailing], 5)
                .padding([.top, .bottom], 10)
                HStack(spacing: 16) {
                    let canDelete = alertList.contains { $0.isSameEntry(as: alert) }
                    if canDelete {
                        Button(action: {
                            alertList = btAlert.saved.filter { !$0.isSameEntry(as: alert) }
                            btAlert.save(alertList)
                            onCancel()
                        }, label: {
                            Text("Delete")
                                .foregroundColor(.red)
                                .frame(width: 135, height: 30)
                        })
                    }
                    Button(action: {
                        let alert = btAlert(name: name, full: full, fullOn: fullOn, fullSound: fullSound, low: low, lowOn: lowOn, lowSound: lowSound, stableID: self.alert.stableID)
                        onConfirm(alert)
                    }, label: {
                        Text("Save").frame(width: canDelete ? 135 : 302, height: 30)
                    }).keyboardShortcut(.defaultAction)
                }.padding([.top, .bottom], 4)
            }.padding()
            Button(action: {
                onCancel()
            }, label: {
                Image(systemName: "xmark.circle.fill")
                    .font(.largeTitle)
                    .foregroundColor(overCloseButton ? .blue : .secondary.opacity(0.5))
            })
            .padding(6)
            .buttonStyle(.plain)
            .onHover { newValue in overCloseButton = newValue }
        }
        .frame(width: 360)
        .background(BlurView(material: .menu).ignoresSafeArea())
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
    
    func getPowerColor(_ level: Int) -> Color {
        var color = Color.green
        if level <= 10 {
            color = Color.red
        } else if level <= 20 {
            color = Color.myYellow
        }
        return color
    }
}

class AlertWindowController {
    var window: NNSWindow?

    func showAlert(with alert: btAlert, iconName: String, onConfirm: @escaping (btAlert) -> Void, onCancel: @escaping () -> Void) {
        // 创建 AlertInputView，传入可选的 btAlert 对象
        let alertView = AlertInputView(alert: alert, iconName: iconName, onConfirm: { newAlert in
            // 确认操作后，关闭窗口并返回数据
            self.window?.close()
            onConfirm(newAlert)
            warnIfNotificationsAreOff()
        }, onCancel: {
            // 取消操作，关闭窗口
            self.window?.close()
            onCancel()
        })

        // 创建窗口
        let window = NNSWindow(contentViewController: NSHostingController(rootView: alertView))
        window.setContentSize(NSSize(width: 360, height: 334))
        window.title = "Create Battery Alert"
        window.styleMask = [.fullSizeContentView]
        window.isOpaque = false
        window.level = .floating
        window.isRestorable = false
        window.backgroundColor = .clear
        window.isReleasedWhenClosed = false
        window.isMovableByWindowBackground = true
        window.center()

        // 显示窗口
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)

        // 保存窗口引用，避免窗口被销毁
        self.window = window
    }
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
                let body = String(format: "\"%@\" remaining battery %d%%".local, device.deviceName, device.batteryLevel)
                createNotification(title: title, message: body, alertSound: alert.lowSound, delay: true, info: device.key)
                if nearCast {
                    netcastService.sendNotification(title: title, info: body)
                }
            }
            if device.batteryLevel > alert.full && device.isCharging != 0 && alert.fullOn {
                if let delay = lowPowerNoteDelay[device.key], delay > now.timeIntervalSince1970 { continue }
                let title = "Fully Charged".local
                let body = String(format: "\"%@\" battery has reached %d%%".local, device.deviceName, device.batteryLevel)
                createNotification(title: title, message: body, alertSound: alert.fullSound, delay: true, info: device.key)
                if nearCast {
                    netcastService.sendNotification(title: title, info: body)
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

