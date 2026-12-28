//
//  BugReportView.swift
//  AirBattery
//
//  Prepares a bug report the user reads, then copies or saves. The app never sends it.
//

import SwiftUI
import SystemConfiguration

func openBugReport(about diagnosis: Diagnosis? = nil) {
    HelpWindow.close(.bugReport) // a new report, not the one still open
    HelpWindow.show(.bugReport, title: "Bug Report".help, size: Style.reportSize) { BugReportView(diagnosis: diagnosis) }
}

struct BugReportView: View {
    let diagnosis: Diagnosis?
    @State private var report: String?
    @State private var copied = false

    var body: some View {
        Page(title: "Your report is ready".help(when: report != nil, else: "Preparing the report…"),
                 subtitle: "Names, addresses and identifiers are hidden. Nothing is sent: read it, then paste it in a GitHub issue.".help) {
            if let report = report {
                Card {
                    Text(report)
                        .font(.system(size: Style.detailSize, design: .monospaced))
                        .textSelection(.enabled)
                        .cardRow()
                }
            } else {
                ProgressView().controlSize(.small).frame(maxWidth: .infinity).padding(.top, 40)
            }
        } buttons: {
            Button("Save…".help) { save() }.disabled(report == nil)
            Button((copied ? "Copied" : "Copy").help) {
                copyToClipboard(report ?? "")
                copied = true
            }.disabled(report == nil)
            Button("Copy and Open GitHub".help) {
                copyToClipboard(report ?? "")
                copied = true
                // The report isn't put in the address: the user pastes it
                if let url = URL(string: "https://github.com/MsieurPafi/AirBattery-Plus/issues/new") { NSWorkspace.shared.open(url) }
            }
            .keyboardShortcut(.defaultAction)
            .disabled(report == nil)
        }
        .onAppear {
            guard report == nil else { return }
            DispatchQueue.global(qos: .userInitiated).async {
                let text = BugReportBuilder.make(about: diagnosis)
                DispatchQueue.main.async { report = text }
            }
        }
    }

    private func save() {
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "AirBattery Plus report.md"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            try (report ?? "").write(to: url, atomically: true, encoding: .utf8)
        } catch {
            NSAlert(error: error).runModal()
        }
    }
}

private extension String {
    func help(when condition: Bool, else other: String) -> String { return condition ? help : other.help }
}

enum BugReportBuilder {
    /// Takes a few seconds: not on the main thread.
    static func make(about diagnosis: Diagnosis?) -> String {
        let snapshot = HelpSnapshot.gather()
        let names = knownNames(snapshot)
        let redactor = Redactor(names: names)
        let sections = [app(), settings(), checks(snapshot, about: diagnosis), devices(snapshot, names), bluetooth(snapshot, names), crashes()]
        return BugReport(sections: sections, logs: logs()).markdown(redactor)
    }

    // MARK: Names to mask

    private static func knownNames(_ snapshot: HelpSnapshot) -> [(name: String, label: String)] {
        var nearcast: [Device] = []
        for url in getFiles(withExtension: "json", in: ncFolder) { nearcast += AirBatteryModel.readData(url: url) }
        var names = snapshot.devices.flatMap { [$0.deviceName, $0.parentName] }
        names += snapshot.system.map(\.name) + snapshot.gamepads.map(\.name) + snapshot.macs
        names += nearcast.flatMap { [$0.deviceName, $0.parentName] }
        names += onMainThread { Array(bleBattery.authorizedIOSDevices.values) + bleBattery.nearbyIOSDevices.map(\.name) }
        names += DeviceVisibility.hiddenNames + AirBatteryModel.rules.rules.map(\.name) + AirBatteryModel.DeviceList.pinned.refs.map(\.name)
        // Every device seen lately, with its former names, and the blocked ones nearby
        names += AirBatteryModel.registeredNames
        names += AirBatteryModel.blockedSightings.all.map(\.device.name)
        names += AirBatteryModel.looks.names
        names += (ud.get(objectType: [btAlert].self, forKey: "alertList") ?? []).map(\.name)

        var labels: [(name: String, label: String)] = [(getMacDeviceName(), "<this Mac>")]
        if let host = SCDynamicStoreCopyLocalHostName(nil) as String? { labels.append((host, "<this Mac>")) }
        var numbers: [String: Int] = [:]
        for name in names where !name.isEmpty && name != labels[0].name {
            let key = DeviceIdentity.canonicalName(name)
            let number = numbers[key] ?? numbers.count + 1
            numbers[key] = number
            labels.append((name, "Device \(number)"))
        }
        // The user's name alone: "AirPods of Anna" from a device the app doesn't know any more
        let user = [NSFullUserName(), NSUserName()] + NSFullUserName().components(separatedBy: .whitespaces).filter { $0.count > 2 }
        return labels + user.map { ($0, "<user>") }
    }

    private static func label(_ name: String, _ names: [(name: String, label: String)]) -> String {
        return names.first { $0.name == name }?.label ?? "Device"
    }

    // MARK: Sections

    private static func app() -> BugReport.Section {
        let info = Bundle.main.infoDictionary ?? [:]
        let macOS = ProcessInfo.processInfo.operatingSystemVersion
        let blocker = UpdateBlocker.current.map { $0 == .quarantined ? "quarantined" : "translocated" } ?? "none"
        return .init(title: "App", lines: [
            "AirBattery Plus \(info["CFBundleShortVersionString"] as? String ?? "?") (\(info["CFBundleVersion"] as? String ?? "?"))",
            "macOS \(macOS.majorVersion).\(macOS.minorVersion).\(macOS.patchVersion) (\(systemBuild()))",
            "Mac: \(macID)",
            "Language: \(Bundle.main.preferredLocalizations.first ?? "?")",
            "In Applications: \(yes(Bundle.main.bundlePath.hasPrefix("/Applications/"))), update blocker: \(blocker)",
        ])
    }

    /// The build number ("26B131"); operatingSystemVersionString gives it in the user's language.
    private static func systemBuild() -> String {
        var size = 0
        guard sysctlbyname("kern.osversion", nil, &size, nil, 0) == 0, size > 0 else { return "?" }
        var value = [CChar](repeating: 0, count: size)
        return sysctlbyname("kern.osversion", &value, &size, nil, 0) == 0 ? String(cString: value) : "?"
    }

    private static func settings() -> BugReport.Section {
        func on(_ key: String, _ byDefault: Bool = false) -> String { return yes(ud.object(forKey: key) as? Bool ?? byDefault) }
        return .init(title: "Settings", lines: [
            "iOS over network: \(on("readIDevice", true)), iOS over Bluetooth: \(on("ideviceOverBLE")), Apple Pencil: \(on("readPencil"))",
            "BT and BLE: \(on("readBTDevice", true)), more BT: \(on("readBTHID", true)), more BLE: \(on("readBLEDevice"))",
            "Nearcast: \(on("nearCast")), in a group: \(yes(Nearcast.normalize(ud.string(forKey: "ncGroupID") ?? "") != nil))",
            "Refresh interval: \(updateInterval) min, remove offline after: \(ud.object(forKey: "disappearTime") as? Int ?? 20) min",
            "Hidden devices: \(DeviceVisibility.hiddenNames.count), blocked: \(DeviceVisibility.blockedNames.count), new devices blocked: \(yes(AirBatteryModel.rules.blocksNew))",
            "Shown in: \(ud.string(forKey: "showOn") ?? "sbar"), sort: \(ud.string(forKey: "sortDevices") ?? "default")",
        ])
    }

    /// The same checks as the help window, in a compact form.
    private static func checks(_ snapshot: HelpSnapshot, about diagnosis: Diagnosis?) -> BugReport.Section {
        var lines = ["Bluetooth: \(snapshot.bluetooth), iPhone or iPad attached: \(snapshot.phone), Macs over Nearcast: \(snapshot.macs.count)"]
        if let diagnosis = diagnosis { lines.insert("Missing device: \(diagnosis.kind.rawValue)", at: 0) }
        for kind in MissingDeviceKind.allCases {
            let items = Diagnosis(kind, snapshot.facts(for: kind)).items.filter { $0.status != .ok && $0.check != .localNetwork }
            if !items.isEmpty { lines.append("\(kind.rawValue): " + items.map { "\($0.check) (\($0.status))" }.joined(separator: ", ")) }
        }
        return .init(title: "Checks", lines: lines)
    }

    private static func devices(_ snapshot: HelpSnapshot, _ names: [(name: String, label: String)]) -> BugReport.Section {
        let now = Date().timeIntervalSince1970
        return .init(title: "Devices in the app", lines: snapshot.devices.map { device in
            let shown = snapshot.visible.contains { $0.deviceID == device.deviceID }
            let parent = device.parentName.isEmpty ? "" : ", linked to \(label(device.parentName, names))"
            return "\(label(device.deviceName, names)): \(device.deviceType) \(device.deviceModel ?? ""), \(device.batteryLevel)%, "
                + "state \(device.isCharging), read \(Int((now - device.lastUpdate) / 60)) min ago, shown: \(yes(shown))\(parent)"
        })
    }

    private static func bluetooth(_ snapshot: HelpSnapshot, _ names: [(name: String, label: String)]) -> BugReport.Section {
        return .init(title: "Bluetooth devices connected to the Mac", lines: snapshot.system.filter(\.connected).map { device in
            "\(label(device.name, names)): \(device.type.isEmpty ? "no type" : device.type), vendor \(device.vendorID.isEmpty ? "?" : device.vendorID), product \(device.productID.isEmpty ? "?" : device.productID)"
        })
    }

    /// Names and dates of the crash reports only.
    private static func crashes() -> BugReport.Section {
        let folder = fd.urls(for: .libraryDirectory, in: .userDomainMask)[0].appendingPathComponent("Logs/DiagnosticReports")
        let files = (try? fd.contentsOfDirectory(atPath: folder.path)) ?? []
        let ours = files.filter { file in
            file.hasSuffix(".ips") && ["AirBattery Plus-", "comptest-", "ideviceinfo-", "wificonnection-"].contains { file.hasPrefix($0) }
        }
        return .init(title: "Crash reports", lines: ours.isEmpty ? ["None"] : ours.sorted().suffix(10).map { $0 })
    }

    /// Our own messages only; macOS already keeps their names and addresses private.
    private static func logs() -> String {
        let predicate = "subsystem == \"\(AppIdentifiers.app)\""
        guard let output = process(path: "/usr/bin/log", arguments: ["show", "--last", "1h", "--style", "compact", "--predicate", predicate], timeout: 30) else {
            return "Unavailable: only an administrator account can read them."
        }
        return output.components(separatedBy: .newlines).suffix(120).joined(separator: "\n")
    }

    private static func yes(_ value: Bool) -> String { return value ? "yes" : "no" }
}
