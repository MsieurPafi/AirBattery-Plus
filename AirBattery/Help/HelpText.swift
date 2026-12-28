//
//  HelpText.swift
//  AirBattery
//
//  Words for the results of Shared/Core/MissingDevice.swift. Translations: Help.xcstrings.
//

import SwiftUI

extension MissingDeviceKind {
    var title: String {
        switch self {
        case .iPhone: return "iPhone or iPad".help
        case .watch: return "Apple Watch".help
        case .airPods: return "AirPods or Beats".help
        case .accessory: return "Mouse, keyboard or headphones".help
        case .gamepad: return "Game controller".help
        case .mac: return "Another Mac".help
        }
    }
}

extension DiagnosticItem.Status {
    var symbol: String {
        switch self {
        case .ok: return "checkmark.circle.fill"
        case .problem: return "exclamationmark.circle.fill"
        case .unknown: return "minus.circle.fill"
        }
    }

    var color: Color {
        switch self {
        case .ok: return .green
        case .problem: return .orange
        case .unknown: return .secondary
        }
    }

    /// Read by VoiceOver.
    var label: String {
        switch self {
        case .ok: return "OK".help
        case .problem: return "To fix".help
        case .unknown: return "Not checked".help
        }
    }
}

extension DiagnosticItem.Action {
    var title: String {
        switch self {
        case .enableNetworkSearch, .enableBluetoothSearch, .enableMoreBT, .enableMoreBLE, .enableNearcast: return "Turn On".help
        case .openBluetoothSettings, .openBluetoothPrivacy, .openLocalNetworkPrivacy: return "Open System Settings".help
        case .openSettings: return "Open Settings".help
        case .show: return "Show".help
        }
    }
}

extension Diagnosis {
    var title: String {
        guard needsReport else { return kind.title }
        if kind == .gamepad { return "This controller doesn’t report its battery".help }
        switch silentType {
        case "Mouse": return "This mouse doesn’t report its battery".help
        case "Keyboard": return "This keyboard doesn’t report its battery".help
        case "Headphones", "Headset": return "These headphones don’t report their battery".help
        case nil: return "Some devices don’t report their battery".help
        default: return "This device doesn’t report its battery".help
        }
    }

    var subtitle: String {
        if needsReport { return "macOS sees it connected, but no source knows its level.".help }
        if isWaiting { return "Waiting for a first answer.".help }
        switch problems {
        case 0: return facts.visible.isEmpty ? "Nothing to fix was found.".help : "Nothing to fix.".help
        case 1: return "One thing to fix.".help
        default:
            let formatter = NumberFormatter()
            formatter.numberStyle = .spellOut
            // The app's language, which may not be the region's
            formatter.locale = Locale(identifier: Bundle.main.preferredLocalizations.first ?? "en")
            let number = formatter.string(from: NSNumber(value: problems)) ?? "\(problems)"
            return "%@ things to fix.".help(number.prefix(1).uppercased() + number.dropFirst())
        }
    }
}

extension DiagnosticItem {
    private var list: String { return names.joined(separator: ", ") }

    func title(_ kind: MissingDeviceKind, _ facts: DiagnosticFacts) -> String {
        let ok = status == .ok
        switch check {
        case .search:
            if kind == .iPhone || kind == .watch { return (ok ? "iPhone search is on" : "iPhone search is off").help }
            return (ok ? "Bluetooth device search is on" : "Bluetooth device search is off").help
        case .bluetooth:
            switch facts.bluetooth {
            case .on: return "Bluetooth is allowed and on".help
            case .off: return "Bluetooth is off".help
            case .denied, .notAsked: return "AirBattery Plus isn’t allowed to use Bluetooth".help
            case .unknown: return "Bluetooth".help
            }
        case .phone:
            switch facts.phone {
            case .usb: return "An iPhone or iPad is plugged in".help
            case .network: return "An iPhone or iPad answers over Wi-Fi".help
            case .locked: return "It hasn’t allowed this Mac yet".help
            case .unreachable: return "The plugged-in device doesn’t answer".help
            case .none: return (ok ? "An iPhone or iPad was read recently" : "No iPhone or iPad found").help
            }
        case .phoneRead: return (status == .problem ? "Its iPhone answers, but not the Watch" : "The Watch is read through its iPhone").help
        case .localNetwork: return "Local network access".help
        case .visibility:
            if ok { return "Neither hidden nor blocked".help }
            return (status == .problem ? "Hidden or blocked: %@" : "Also hidden or blocked: %@").help(list)
        case .allowlist: return "New devices are blocked".help
        case .inList: return "In the list: %@".help(list)
        case .connected: return ok ? "Connected to this Mac: %@".help(list) : "Not connected to this Mac".help
        case .level: return "No battery level received".help
        case .levelPending: return "Battery level not received yet".help
        case .moreBT: return "The wider Bluetooth search is off".help
        case .moreBLE: return "One more search to try (beta)".help
        case .nearcast: return (ok ? "Nearcast is on" : "Nearcast is off").help
        case .nearcastGroup: return "This Mac isn’t in a Nearcast group".help
        case .nearcastMacs: return ok ? "Connected Macs: %@".help(list) : "No other Mac connected".help
        case .openCase: return "Open the case next to the Mac".help
        }
    }

    func detail(_ kind: MissingDeviceKind, _ facts: DiagnosticFacts) -> String? {
        switch check {
        case .phone:
            switch facts.phone {
            case .locked: return "Unlock it and tap Trust.".help
            case .unreachable: return "Unlock it, then unplug it and plug it back in.".help
            case .none where status == .problem:
                return "Wake it up and check again: idle, it only answers now and then. If it’s new to this Mac, plug it in with a cable once, unlock it and tap Trust.".help
            default: return nil
            }
        case .phoneRead:
            return status == .problem
                ? "Keep the Watch unlocked and near its iPhone, then check again in a few minutes.".help
                : "It shows up once its iPhone does, with nothing to set up.".help
        case .localNetwork:
            return "macOS doesn’t let the app check this here. AirBattery Plus must be turned on in the list.".help
        case .visibility where status == .unknown:
            return "The app doesn’t know what kind of device this is.".help
        case .allowlist: return "Turn on the ones you want in Settings › Devices.".help
        case .connected where status == .problem:
            return (kind == .gamepad ? "Connect the controller with Bluetooth or a cable." : "Connect it in the Bluetooth settings, then check again.").help
        case .level:
            return (facts.connected.count > 1 ? "%@. The model may not be supported yet." : "The model may not be supported yet.").help(list)
        case .levelPending: return "Check again in a minute. If nothing comes, disconnect the device, then reconnect it.".help
        case .nearcastMacs where status == .unknown: return "Check again in a minute.".help
        case .moreBT: return "It reads more brands. The level comes after you disconnect and reconnect the device.".help
        case .moreBLE: return "It tries every Bluetooth device nearby. Decline any pairing request from a device that isn’t yours.".help
        case .nearcast where status == .problem: return "It shares batteries between your Macs.".help
        case .nearcastGroup: return "Create a group in Settings › Nearcast, then join it from the other Mac.".help
        case .nearcastMacs where status == .problem:
            return "Open AirBattery Plus on the other Mac, with the same group code and on the same network.".help
        case .openCase: return "AirPods and Beats send their level when the case opens or when you wear them.".help
        default: return nil
        }
    }
}
