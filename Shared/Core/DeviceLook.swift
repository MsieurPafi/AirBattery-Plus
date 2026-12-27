//
//  DeviceLook.swift
//  Shared by the app, the widget, the login helper and abt; tested with `swift test`.
//
//  The name and icon chosen for a device (Settings › Devices, D-039). For display only, on this
//  Mac: devices keep their real name everywhere else, so that the registry, the alerts, the lists
//  of devices and the other Macs still recognize them.
//

import Foundation

struct DeviceLook: Codable, Equatable {
    /// Nil: the device's own.
    private(set) var name: String?
    private(set) var icon: String?

    /// Images of the asset catalog that can be chosen, in the order of the grid.
    static let icons = ["iphone", "ipad", "applewatch", "macbook", "desktopcomputer", "visionpro",
                        "airpodspro.case.fill", "airpodspro", "airpodsmax", "headphones", "hifispeaker.fill", "gamecontroller.fill",
                        "computermouse.fill", "magicmouse.fill", "keyboard.fill", "trackpad.fill", "applepencil.gen2"]

    /// An empty name, or the real one, is no choice: the name then follows the device's.
    init(name: String? = nil, icon: String? = nil, realName: String = "") {
        let name = name?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        self.name = name.isEmpty || DeviceIdentity.sameName(name, realName) ? nil : name
        self.icon = icon
    }

    var isEmpty: Bool { return name == nil && icon == nil }

    /// AirPods have one name: their case and earbuds keep their suffixes.
    func displayName(of realName: String) -> String {
        guard let name = name else { return realName }
        return name + realName.dropFirst(DevicePart.wholeName(realName).count)
    }

    /// The icon is the whole device's, or the case's: earbuds keep theirs. Nil when there is no
    /// choice, or for an image that this version doesn't have.
    func icon(for stableID: String?) -> String? {
        guard let icon = icon, Self.icons.contains(icon) else { return nil }
        let part = stableID.map(DeviceRegistry.part(of:)) ?? .main
        return part == .main || part == .chargingCase ? icon : nil
    }
}

/// The looks, by permanent identifier of the whole device.
struct DeviceLooks: Codable, Equatable {
    private var looks: [String: DeviceLook] = [:]

    init() {}
    init(from decoder: Decoder) throws { looks = try decoder.singleValueContainer().decode([String: DeviceLook].self) }
    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(looks)
    }

    /// Of a device, or of one of its parts.
    subscript(stableID: String?) -> DeviceLook? {
        get { return EntryTarget(name: "", id: stableID).whole.id.flatMap { looks[$0] } }
        set {
            guard let id = EntryTarget(name: "", id: stableID).whole.id else { return }
            looks[id] = newValue?.isEmpty == true ? nil : newValue
        }
    }

    var names: [String] { return looks.values.compactMap { $0.name } }
}
