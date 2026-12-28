//
//  WidgetChoice.swift
//  Shared by the app, the widget, the login helper and abt; tested with `swift test`.
//
//  The devices chosen in a widget (D-041), saved by permanent identifier.
//

import Foundation

enum WidgetChoice {
    /// What a widget saves for a device. This Mac and the other Macs have no identifier in the
    /// registry; every Mac's own battery has the same `deviceID`.
    static func id(stableID: String?, deviceID: String, name: String, isRemote: Bool) -> String {
        return stableID ?? (isRemote ? "nearcast:" + name : deviceID)
    }

    /// A device the app knows, seen or not.
    struct Known {
        var id: String
        var isBlocked = false
        var isHiddenInMenu = false
    }

    /// The known devices to offer after the listed ones: not the blocked ones, nor those hidden
    /// in the menu, whose level the widgets don't get.
    static func offered(_ known: [Known], listed: [String]) -> [Int] {
        let ids = Set(listed.compactMap { EntryTarget(name: "", id: $0).whole.id })
        return known.indices.filter { !known[$0].isBlocked && !known[$0].isHiddenInMenu && !ids.contains(known[$0].id) }
    }

    /// Whether a widget leaves out a chosen device. For this Mac's devices, the app writes it
    /// (`isHidden`). Another Mac's file doesn't know this Mac's rules, which go by name.
    static func isBlocked(name: String, isRemote: Bool, isHidden: Bool, rules: DeviceRules) -> Bool {
        return isRemote ? rules.isBlocked(EntryTarget(name: name, isRemote: true)) : isHidden
    }

    /// The chosen device in the list. AirPods come and go as a case, a pair or two earbuds: when
    /// the chosen part isn't listed, the one that stands for it.
    static func index(of id: String, in list: [(id: String, level: Int)]) -> Int? {
        if let index = list.firstIndex(where: { $0.id == id }) { return index }
        guard let whole = EntryTarget(name: "", id: id).whole.id else { return nil }
        let others: [[DevicePart]]
        switch DeviceRegistry.part(of: id) {
        case .main: others = [[.chargingCase], [.pods], [.left, .right]]
        case .chargingCase: others = [[.main]]
        case .pods: others = [[.left, .right]] // the lowest, like the pair
        case .left, .right: others = [[.pods]]
        }
        for parts in others {
            let ids = parts.map { DeviceRegistry.stableID(record: whole, part: $0) }
            if let index = list.indices.filter({ ids.contains(list[$0].id) }).min(by: { list[$0].level < list[$1].level }) { return index }
        }
        return nil
    }
}
