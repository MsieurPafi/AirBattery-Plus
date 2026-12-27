//
//  MissingDeviceView.swift
//  AirBattery
//
//  "Why isn't my device showing?": pick a kind of device, the app checks the usual causes and
//  offers a fix for each; when nothing explains it, a bug report.
//

import SwiftUI

func openMissingDeviceHelp() {
    HelpWindow.show(.missingDevice, title: "Help".help) { MissingDeviceView() }
}

struct MissingDeviceView: View {
    @State private var diagnosis: Diagnosis?
    @State private var kind: MissingDeviceKind?
    /// Checks still running: a result that arrives after Back must not come up.
    @State private var run = 0
    @State private var checking = false

    var body: some View {
        if let kind = kind {
            result(kind)
        } else {
            Page(title: "Why isn’t my device showing?".help, subtitle: "Choose the device you’re looking for.".help) {
                Card {
                    ForEach(MissingDeviceKind.allCases, id: \.self) { kind in
                        Button(action: { check(kind) }) {
                            Row(title: kind.title) {
                                Image(systemName: "chevron.right")
                                    .font(.system(size: Style.detailSize, weight: .semibold))
                                    .foregroundColor(.secondary)
                                    .accessibilityHidden(true)
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    @ViewBuilder private func result(_ kind: MissingDeviceKind) -> some View {
        let done = checking ? nil : diagnosis
        Page(title: done?.title ?? kind.title, subtitle: done?.subtitle ?? "Checking…".help) {
            if let done = done {
                // One blue button at most: the first thing to fix, unless the report is the way out
                let main = done.needsReport ? nil : done.items.firstIndex { $0.status == .problem && $0.action != nil }
                Card {
                    ForEach(done.items.indices, id: \.self) { index in
                        let item = done.items[index]
                        Row(symbol: item.status.symbol.name, color: item.status.symbol.color, symbolLabel: item.status.label,
                            title: item.title(kind, done.facts), detail: item.detail(kind, done.facts), below: {
                            if let action = item.action { button(action, isMain: index == main, kind) }
                        })
                    }
                }
            } else {
                ProgressView().controlSize(.small).frame(maxWidth: .infinity).padding(.top, 40)
            }
        } buttons: {
            Button("Back".help) { run += 1; checking = false; self.kind = nil; diagnosis = nil }
                .keyboardShortcut(.cancelAction)
            if done?.needsReport == true {
                Button("Prepare a Report…".help) { openBugReport(about: done) }
                    .keyboardShortcut(.defaultAction)
            } else {
                Button("Check Again".help) { check(kind) }.disabled(checking)
            }
        }
    }

    @ViewBuilder private func button(_ action: DiagnosticItem.Action, isMain: Bool, _ kind: MissingDeviceKind) -> some View {
        let label = Button(action.title) {
            if action.perform() { check(kind) }
        }
        .controlSize(.small)
        .padding(.top, Style.detailSpacing)
        if isMain { label.buttonStyle(.borderedProminent) } else { label.buttonStyle(.bordered) }
    }

    private func check(_ kind: MissingDeviceKind) {
        self.kind = kind
        checking = true
        run += 1
        let current = run
        DispatchQueue.global(qos: .userInitiated).async {
            let result = Diagnosis(kind, HelpSnapshot.gather().facts(for: kind))
            DispatchQueue.main.async {
                guard current == run else { return }
                diagnosis = result
                checking = false
            }
        }
    }
}

extension DiagnosticItem.Action {
    /// Returns whether the checks should run again right away: not after opening another window.
    func perform() -> Bool {
        switch self {
        case .enableNetworkSearch:
            ud.set(true, forKey: "readIDevice")
            IDeviceBattery.shared.scanDevices()
        case .enableBluetoothSearch:
            ud.set(true, forKey: "readBTDevice")
            DeviceReading.refresh()
        case .enableMoreBT:
            ud.set(true, forKey: "readBTHID")
            DeviceReading.refresh()
        case .enableMoreBLE:
            ud.set(true, forKey: "readBLEDevice")
            DeviceReading.expect()
            bleBattery.scan()
        case .enableNearcast:
            ud.set(true, forKey: "nearCast")
            DeviceReading.expect()
            netcastService.resume()
        case .show(let names):
            DeviceVisibility.show(names)
        case .openBluetoothSettings:
            return open("x-apple.systempreferences:com.apple.BluetoothSettings")
        case .openBluetoothPrivacy:
            return open("x-apple.systempreferences:com.apple.preference.security?Privacy_Bluetooth")
        case .openLocalNetworkPrivacy:
            return open("x-apple.systempreferences:com.apple.preference.security?Privacy_LocalNetwork")
        case .openSettings:
            openSettingPanel()
            return false
        }
        return true
    }

    private func open(_ address: String) -> Bool {
        if let url = URL(string: address) { NSWorkspace.shared.open(url) }
        return false
    }
}
