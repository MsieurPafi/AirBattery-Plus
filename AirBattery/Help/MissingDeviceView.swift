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
            HelpPage(title: "Why isn’t my device showing?".help, subtitle: "Choose the device you’re looking for.".help) {
                HelpCard(items: MissingDeviceKind.allCases) { kind in
                    Button(action: { check(kind) }) {
                        HStack {
                            Text(kind.title).font(.system(size: HelpStyle.textSize))
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundColor(.secondary)
                                .accessibilityHidden(true)
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            } buttons: { EmptyView() }
        }
    }

    @ViewBuilder private func result(_ kind: MissingDeviceKind) -> some View {
        let done = checking ? nil : diagnosis
        HelpPage(title: done?.title ?? kind.title, subtitle: done?.subtitle ?? "Checking…".help) {
            if let done = done {
                HelpCard(items: done.items) { item in
                    HelpRow(symbol: item.status.symbol, color: item.status.color, symbolLabel: item.status.label,
                            title: item.title(kind, done.facts), detail: item.detail(kind, done.facts)) {
                        if let action = item.action { button(action, item, kind) }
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

    @ViewBuilder private func button(_ action: DiagnosticItem.Action, _ item: DiagnosticItem, _ kind: MissingDeviceKind) -> some View {
        let label = Button(action.title) {
            if action.perform() { check(kind) }
        }
        .controlSize(.small)
        .padding(.top, 3)
        // Blue for a point to fix, plain for a suggestion
        if item.status == .problem { label.buttonStyle(.borderedProminent) } else { label.buttonStyle(.bordered) }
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
            bleBattery.scan()
            GamepadBattery.shared.read()
            DispatchQueue.global(qos: .utility).async { MagicBattery.shared.scanDevices() }
        case .enableMoreBT:
            ud.set(true, forKey: "readBTHID")
            DispatchQueue.global(qos: .utility).async { LogReader.shared.run(.bootstrap) }
        case .enableMoreBLE:
            ud.set(true, forKey: "readBLEDevice")
            bleBattery.scan()
        case .enableNearcast:
            ud.set(true, forKey: "nearCast")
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
