//
//  MissingDevice.swift
//  Shared by the app, the widget, the login helper and abt; tested with `swift test`.
//
//  "Why isn't my device showing?": from what the app knows (settings, permissions, connected
//  devices), the list of checks to show for a kind of device. Pure logic, no text: the app
//  gathers the facts (DiagnosticFacts.gather) and words the results (HelpText).
//

import Foundation

enum MissingDeviceKind: String, CaseIterable {
    case iPhone, watch, airPods, accessory, gamepad, mac
}

/// What the app knows when the checks run.
struct DiagnosticFacts: Equatable {
    enum Bluetooth: Equatable { case on, off, denied, notAsked, unknown }
    /// `none`: no iPhone or iPad attached. `locked`: plugged in, but it hasn't trusted this Mac
    /// (or is waiting to be unlocked). `unreachable`: plugged in, no answer at all.
    enum Phone: Equatable { case none, network, usb, locked, unreachable }
    /// A device connected to the Mac, and whether a battery level was received for it.
    struct Connected: Equatable {
        var name: String
        /// system_profiler's minor type ("Mouse", "Keyboard", "Headphones"…), empty if unknown.
        var type: String
        var hasLevel: Bool
    }

    var bluetooth: Bluetooth = .on
    // Settings
    var searchNetwork = true
    var searchBluetooth = true
    var searchMoreBT = true
    var searchMoreBLE = false
    /// New devices are blocked until turned on in Settings › Devices.
    var allowlist = false

    var phone: Phone = .none
    /// An iPhone was read over USB or Wi-Fi (Bluetooth doesn't give access to the Watch).
    var phoneRead = false
    /// Devices of this kind connected to the Mac.
    var connected: [Connected] = []
    /// Devices of this kind now in the list.
    var visible: [String] = []
    /// Devices of this kind known to the app but hidden from the menu, or blocked.
    var hidden: [String] = []
    var blocked: [String] = []
    /// Hidden or blocked names that match no known device: they may be the one looked for.
    var unmatched: [String] = []

    var nearcastOn = false
    var nearcastGroup = false
    /// Macs connected through Nearcast.
    var macs: [String] = []

    /// Something was just turned on or unblocked: a missing answer proves nothing yet.
    var isWaiting = false

    /// Connected devices without a battery level. A blocked one isn't read: nothing to say.
    var silent: [Connected] {
        return connected.filter { device in !device.hasLevel && !blocked.contains { DeviceIdentity.sameName($0, device.name) } }
    }
}

struct DiagnosticItem: Equatable {
    enum Status: Equatable { case ok, problem, unknown }

    enum Check: Equatable {
        case search, bluetooth, phone, phoneRead, localNetwork, visibility, allowlist, inList
        case connected, level, levelPending, moreBT, moreBLE
        case nearcast, nearcastGroup, nearcastMacs
        case openCase
    }

    enum Action: Equatable {
        case enableNetworkSearch, enableBluetoothSearch, enableMoreBT, enableMoreBLE, enableNearcast
        case openBluetoothSettings, openBluetoothPrivacy, openLocalNetworkPrivacy
        case openSettings
        case show([String])
    }

    var check: Check
    var status: Status
    /// Devices concerned, if any.
    var names: [String] = []
    var action: Action?
}

struct Diagnosis: Equatable {
    let kind: MissingDeviceKind
    let facts: DiagnosticFacts
    let items: [DiagnosticItem]

    /// Points the user can fix.
    var problems: Int { return items.filter { $0.status == .problem && $0.check != .level }.count }

    /// Connected devices without a battery level, when nothing else explains it: only a bug
    /// report can help.
    var needsReport: Bool {
        return problems == 0 && items.contains { $0.check == .level && $0.status == .problem }
    }

    /// The only connected device without a level, to name its type in the title.
    var silentType: String? {
        return facts.silent.count == 1 ? facts.silent[0].type : nil
    }

    /// Nothing to fix, but an answer may still come: too early to conclude.
    var isWaiting: Bool {
        return facts.isWaiting && problems == 0 && items.contains { $0.check == .levelPending || ($0.check == .nearcastMacs && $0.status == .unknown) }
    }

    init(_ kind: MissingDeviceKind, _ facts: DiagnosticFacts) {
        self.kind = kind
        self.facts = facts
        switch kind {
        case .iPhone: items = Diagnosis.iPhone(facts)
        case .watch: items = Diagnosis.watch(facts)
        case .airPods: items = Diagnosis.airPods(facts)
        case .accessory: items = Diagnosis.accessory(facts)
        case .gamepad: items = Diagnosis.gamepad(facts)
        case .mac: items = Diagnosis.mac(facts)
        }
    }

    // MARK: Kinds

    private static func iPhone(_ f: DiagnosticFacts) -> [DiagnosticItem] {
        return inList(f) + phoneChecks(f) + visibility(f) + [localNetwork(f)]
    }

    private static func watch(_ f: DiagnosticFacts) -> [DiagnosticItem] {
        // The Watch is read through its iPhone: check the iPhone first
        var items = inList(f) + phoneChecks(f)
        if f.searchNetwork && f.visible.isEmpty && f.hidden.isEmpty && f.blocked.isEmpty {
            items.append(DiagnosticItem(check: .phoneRead, status: f.phoneRead ? .problem : .unknown))
        }
        return items + visibility(f) + [localNetwork(f)]
    }

    private static func airPods(_ f: DiagnosticFacts) -> [DiagnosticItem] {
        var items = inList(f) + [bluetoothSearch(f), bluetooth(f)] + visibility(f)
        if f.visible.isEmpty { items.append(DiagnosticItem(check: .openCase, status: .unknown)) }
        return items
    }

    private static func accessory(_ f: DiagnosticFacts) -> [DiagnosticItem] {
        var items = [bluetoothSearch(f), bluetooth(f), connected(f)]
        items += visibility(f)
        // Without the main search, a missing level says nothing about the device
        guard f.searchBluetooth, !f.silent.isEmpty else { return items }
        if !f.searchMoreBT {
            items.append(DiagnosticItem(check: .moreBT, status: .problem, action: .enableMoreBT))
        } else {
            if !f.searchMoreBLE {
                items.append(DiagnosticItem(check: .moreBLE, status: .unknown, action: .enableMoreBLE))
            }
            items.append(level(f))
        }
        return items
    }

    private static func gamepad(_ f: DiagnosticFacts) -> [DiagnosticItem] {
        var items = [bluetoothSearch(f)]
        // A controller plugged in with USB doesn't need Bluetooth
        if f.connected.isEmpty { items.append(bluetooth(f)) }
        items.append(connected(f))
        items += visibility(f)
        if f.searchBluetooth && !f.silent.isEmpty { items.append(level(f)) }
        return items
    }

    private static func mac(_ f: DiagnosticFacts) -> [DiagnosticItem] {
        // Without a group there is nothing to turn on: the group is created or joined in Settings
        guard f.nearcastGroup else {
            return [DiagnosticItem(check: .nearcastGroup, status: .problem, action: .openSettings), localNetwork(f)]
        }
        var items = [DiagnosticItem(check: .nearcast, status: f.nearcastOn ? .ok : .problem,
                                    action: f.nearcastOn ? nil : .enableNearcast)]
        if f.nearcastOn {
            items.append(DiagnosticItem(check: .nearcastMacs, status: !f.macs.isEmpty ? .ok : f.isWaiting ? .unknown : .problem, names: f.macs))
        }
        return items + visibility(f) + [localNetwork(f)]
    }

    // MARK: Shared checks

    private static func inList(_ f: DiagnosticFacts) -> [DiagnosticItem] {
        return f.visible.isEmpty ? [] : [DiagnosticItem(check: .inList, status: .ok, names: f.visible)]
    }

    private static func phoneChecks(_ f: DiagnosticFacts) -> [DiagnosticItem] {
        let ok = f.phone == .network || f.phone == .usb || (f.phone == .none && f.phoneRead)
        return [
            DiagnosticItem(check: .search, status: f.searchNetwork ? .ok : .problem,
                           action: f.searchNetwork ? nil : .enableNetworkSearch),
            DiagnosticItem(check: .phone, status: ok ? .ok : .problem),
        ]
    }

    private static func localNetwork(_ f: DiagnosticFacts) -> DiagnosticItem {
        // macOS has no API to ask whether local network access was granted
        return DiagnosticItem(check: .localNetwork, status: .unknown, action: .openLocalNetworkPrivacy)
    }

    private static func bluetoothSearch(_ f: DiagnosticFacts) -> DiagnosticItem {
        return DiagnosticItem(check: .search, status: f.searchBluetooth ? .ok : .problem,
                              action: f.searchBluetooth ? nil : .enableBluetoothSearch)
    }

    private static func bluetooth(_ f: DiagnosticFacts) -> DiagnosticItem {
        switch f.bluetooth {
        case .on: return DiagnosticItem(check: .bluetooth, status: .ok)
        case .off: return DiagnosticItem(check: .bluetooth, status: .problem, action: .openBluetoothSettings)
        case .denied, .notAsked: return DiagnosticItem(check: .bluetooth, status: .problem, action: .openBluetoothPrivacy)
        case .unknown: return DiagnosticItem(check: .bluetooth, status: .unknown)
        }
    }

    private static func connected(_ f: DiagnosticFacts) -> DiagnosticItem {
        return DiagnosticItem(check: .connected, status: f.connected.isEmpty ? .problem : .ok,
                              names: f.connected.map(\.name))
    }

    private static func level(_ f: DiagnosticFacts) -> DiagnosticItem {
        return DiagnosticItem(check: f.isWaiting ? .levelPending : .level, status: f.isWaiting ? .unknown : .problem,
                              names: f.silent.map(\.name))
    }

    /// Hidden or blocked devices of this kind; or names the app can't tell the kind of, which it
    /// says instead of claiming that nothing is hidden.
    private static func visibility(_ f: DiagnosticFacts) -> [DiagnosticItem] {
        let names = f.hidden + f.blocked.filter { !f.hidden.contains($0) }
        if !names.isEmpty {
            return [DiagnosticItem(check: .visibility, status: .problem, names: names, action: .show(names))]
        }
        if f.allowlist {
            return [DiagnosticItem(check: .allowlist, status: .unknown, action: .openSettings)]
        }
        if !f.unmatched.isEmpty {
            return [DiagnosticItem(check: .visibility, status: .unknown, names: f.unmatched, action: .show(f.unmatched))]
        }
        return [DiagnosticItem(check: .visibility, status: .ok)]
    }
}
