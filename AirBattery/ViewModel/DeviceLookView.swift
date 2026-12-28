//
//  DeviceLookView.swift
//  AirBattery
//
//  A device's name and icon (D-039): the sheet of Settings › Devices, also opened in its own window
//  from the menu, and the menu behind a right-click on a device.
//

import SwiftUI
import WidgetKit

/// A device whose name and icon can be changed: all of it, not the case or an earbud.
struct EditedDevice: Identifiable {
    let id: String
    let name: String
    /// To show the icon of its model.
    let type: String
    let model: String?
    let about: String

    /// Nil for this Mac and for the other Macs' devices, which keep their names.
    init?(_ device: Device) {
        guard device.isRemote != true, let id = device.target.whole.id else { return nil }
        let parent = AirBatteryModel.getAll(noFilter: true).first { $0.stableID != nil && $0.isParent(of: device) }
        self.init(id: id, name: device.target.whole.name, type: device.deviceType, model: device.deviceModel, parent: parent?.displayName)
    }

    init(id: String, name: String, type: String, model: String?, parent: String?) {
        self.id = id
        self.name = name
        self.type = type.hasPrefix("ap_") ? "ap_case" : type
        self.model = model
        about = Self.about(id: id, type: self.type, parent: self.type == "ap_case" ? nil : parent)
    }

    private static func about(id: String, type: String, parent: String?) -> String {
        if let parent = parent { return "Linked to %@.".local(parent) }
        switch type {
        case "ap_case": return "Case and earbuds.".local
        case "iPhone", "iPad", "iPod", "MobilePhone":
            let name = type == "MobilePhone" ? "iPhone" : type
            return (AirBatteryModel.isReadDirectly(id) ? "%@, read over USB or the network." : "%@, read over Bluetooth.").local(name)
        case "Watch": return "Apple Watch."
        case "RealityDevice": return "Apple Vision Pro."
        case "ApplePencil", "Pencil": return "Apple Pencil."
        case "Keyboard": return "Bluetooth keyboard.".local
        case "Mouse", "MMouse": return "Bluetooth mouse.".local
        case "Trackpad": return "Bluetooth trackpad.".local
        case "Gamepad": return "Controller.".local
        case "Headphones", "Headset": return "Bluetooth headphones.".local
        case "Speaker": return "Bluetooth speaker.".local
        default: return "Bluetooth device.".local
        }
    }

    func icon(_ chosen: String?) -> String {
        return chosen ?? getDeviceIcon(Device(deviceID: "", deviceType: type, deviceName: name, deviceModel: model, batteryLevel: 0, isCharging: 0, lastUpdate: 0))
    }

    static func label(ofIcon icon: String) -> String {
        switch icon {
        case "iphone": return "iPhone"
        case "ipad": return "iPad"
        case "applewatch": return "Apple Watch"
        case "macbook": return "MacBook"
        case "desktopcomputer": return "Desktop Mac".local
        case "visionpro": return "Vision Pro"
        case "airpodspro.case.fill": return "AirPods Case".local
        case "airpodspro": return "AirPods"
        case "airpodsmax": return "AirPods Max"
        case "headphones": return "Headphones".local
        case "hifispeaker.fill": return "Speaker".local
        case "gamecontroller.fill": return "Controller".local
        case "computermouse.fill": return "Mouse".local
        case "magicmouse.fill": return "Magic Mouse"
        case "keyboard.fill": return "Keyboard".local
        case "trackpad.fill": return "Trackpad"
        case "applepencil.gen2": return "Apple Pencil"
        default: return icon
        }
    }
}

struct DeviceLookView: View {
    let device: EditedDevice
    let onClose: () -> Void
    @State private var name: String
    @State private var icon: String?

    init(device: EditedDevice, onClose: @escaping () -> Void) {
        self.device = device
        self.onClose = onClose
        let look = AirBatteryModel.looks[device.id]
        _name = State(initialValue: look?.name ?? "")
        _icon = State(initialValue: look?.icon(for: device.id))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Style.cardSpacing) {
            HStack(spacing: Style.rowPadding) {
                Image(device.icon(icon))
                    .resizable()
                    .scaledToFit()
                    .frame(width: Style.deviceIconSize, height: Style.deviceIconSize)
                    .accessibilityHidden(true)
                PageHeader(title: "Name and Icon".local, subtitle: device.about)
            }
            Card {
                Row(title: "Name".local, below:
                    VStack(alignment: .leading, spacing: Style.detailSpacing) {
                        TextField(device.name, text: $name)
                            .textFieldStyle(.roundedBorder)
                            .accessibilityLabel("Name".local)
                        Text("Only in AirBattery Plus, on this Mac. Leave empty to follow the device’s name.".local)
                            .font(.system(size: Style.detailSize))
                            .foregroundColor(.secondary)
                    }
                )
            }
            Card("Icon".local) {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: Style.titleSpacing), count: Style.iconColumns), spacing: Style.titleSpacing) {
                    IconChoice(image: device.icon(nil), label: "Automatic: the icon of the model".local, caption: "Auto".local, isOn: icon == nil) { icon = nil }
                    ForEach(DeviceLook.icons, id: \.self) { choice in
                        IconChoice(image: choice, label: EditedDevice.label(ofIcon: choice), isOn: icon == choice) { icon = choice }
                    }
                }
                .cardRow()
            }
            ButtonBar(leading: {
                Button("Restore".local) { name = ""; icon = nil }
                    .disabled(DeviceLook(name: name, icon: icon, realName: device.name).isEmpty)
            }) {
                Button("Cancel", action: onClose)
                    .keyboardShortcut(.cancelAction)
                Button("Save", action: save)
                    .keyboardShortcut(.defaultAction)
            }
        }
        .padding(Style.margin)
        .frame(width: Style.alertWidth)
        .fixedSize(horizontal: false, vertical: true)
    }

    private func save() {
        AirBatteryModel.setLook(DeviceLook(name: name, icon: icon, realName: device.name), for: device.id)
        refreshPinnedBar()
        AirBatteryModel.writeData(force: true)
        WidgetCenter.shared.reloadAllTimelines()
        onClose()
    }
}

/// The same content in a window, from the menu.
final class DeviceLookWindow: NSObject, NSWindowDelegate {
    private static var current: DeviceLookWindow?
    private var window: NSWindow?

    static func open(_ device: EditedDevice) {
        current?.window?.close()
        let controller = DeviceLookWindow()
        let view = DeviceLookView(device: device) { [weak controller] in controller?.window?.close() }
        let window = NSWindow(contentViewController: NSHostingController(rootView: view))
        window.title = device.name
        window.styleMask = [.titled, .closable]
        window.level = .floating
        window.isRestorable = false
        window.isReleasedWhenClosed = false
        window.delegate = controller
        window.center()
        controller.window = window
        current = controller
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    func windowWillClose(_ notification: Notification) {
        window = nil
        if Self.current === self { Self.current = nil }
    }
}

/// The actions on a device of the menu: right-click, or the "…" button shown on hover.
struct DeviceMenu: View {
    let device: Device
    let isPinned: Bool
    let setAlerts: ([btAlert]) -> Void
    let setPinned: ([DeviceRef]) -> Void
    let copyName: (Device) -> Void
    /// Hidden: kept at the bottom of the menu. Blocked: ignored everywhere.
    enum Removal { case hide, block }
    /// Nil for the other Macs' devices.
    var remove: ((Device, Removal) -> Void)?

    private var isThisMac: Bool { return device.deviceID == DeviceOrder.macID && device.isRemote != true }

    var body: some View {
        if let edited = EditedDevice(device) {
            Button("Name and Icon…".local) { DeviceLookWindow.open(edited) }
            Divider()
        }
        if device.hasBattery {
            Button("Alert…".local) { btAlert.edit(device, onSave: setAlerts) }
            if !isThisMac { Button((isPinned ? "Unpin" : "Pin").local) { setPinned(togglePin(device)) } }
        }
        Button("Copy Name".local) { copyName(device) }
        if let remove = remove, !isThisMac {
            Divider()
            item("Hide", detail: "Kept at the bottom of this menu") { remove(device, .hide) }
            item("Block", detail: "Ignored everywhere. Show it again in Settings › Devices") { remove(device, .block) }
        }
    }

    /// macOS shows the second text as a subtitle, or leaves it out on older versions.
    private func item(_ title: String, detail: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title.local)
            Text(detail.local)
        }
    }
}

/// The end of a device's row in the menu. On hover, its last reading (for this Mac, the time left)
/// and the "…" button appear before the level, which doesn't move: the button always has its place.
struct DeviceRowEnd: View {
    let device: Device
    let isHovered: Bool
    let isCopied: Bool
    let menu: DeviceMenu
    @State private var isOverButton = false

    var body: some View {
        HStack(spacing: 5) {
            if isHovered || isCopied {
                Text(isCopied ? "Copied".local : reading)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(.secondary)
                    .fixedSize()
            }
            Menu { menu } label: {
                Image(systemName: "ellipsis.circle")
                    .font(.system(size: 14))
                    .foregroundColor(isOverButton ? .accentColor : .secondary)
            }
            .plainMenu()
            .menuIndicator(.hidden)
            .frame(width: 20, height: 20)
            .focusable(false)
            .onHover { isOverButton = $0 }
            .opacity(isHovered ? 1 : 0)
            .accessibilityLabel("Actions for %@".local(device.displayName))
        }
        if device.hasBattery {
            Text("\(device.batteryLevel)%")
                .foregroundColor((device.batteryLevel <= 10) ? Color.darkMyRed : .primary)
                .font(.system(size: 11))
            BatteryView(item: device)
                .scaleEffect(0.85)
        }
    }

    private var reading: String {
        if device.deviceID == DeviceOrder.macID && device.isRemote != true {
            return (device.isCharging != 0 ? "Until Full:" : "Until Empty:").local + " " + InternalBattery.status.timeLeft
        }
        let time = device.isRemote != true && device.realUpdate != 0 ? device.realUpdate : device.lastUpdate
        return String(format: "%d mins ago".local, Int((Date().timeIntervalSince1970 - time) / 60))
    }
}

private extension View {
    /// Without a background, and with the label's own color, which macOS 12 leaves out.
    @ViewBuilder func plainMenu() -> some View {
        if #available(macOS 13.0, *) { menuStyle(.button).buttonStyle(.plain) } else { menuStyle(.borderlessButton) }
    }
}

/// Pins the device in the menu bar, or removes it. Returns the pinned devices.
func togglePin(_ device: Device) -> [DeviceRef] {
    let list = AirBatteryModel.DeviceList.pinned
    if list.refs.contains(device.target) { list.remove(device) } else { list.add(device) }
    refreshPinnedBar()
    return list.refs
}
