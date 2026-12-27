//
//  SettingsView.swift
//  AirBattery
//
//  Created by apple on 2023/9/7.
//

import SwiftUI
import Combine
import ServiceManagement
import WidgetKit

struct SettingsView: View {
    @State private var selectedItem: String? = "General"
    @AppStorage("showDebug") var showDebug: Bool = false
    
    var body: some View {
        NavigationView {
            List(selection: $selectedItem) {
                NavigationLink(destination: GeneralView(), tag: "General", selection: $selectedItem) {
                    Label("General", image: "gear")
                }
                NavigationLink(destination: DisplayView(), tag: "Display", selection: $selectedItem) {
                    Label("Menu Bar & Dock", image: "dock")
                }
                NavigationLink(destination: NearbilityView(), tag: "Nearbility", selection: $selectedItem) {
                    Label("Nearbility", image: "nearbility")
                }
                NavigationLink(destination: NearcastView(), tag: "Nearcast", selection: $selectedItem) {
                    Label("Nearcast", image: "nearcast")
                }
                NavigationLink(destination: WidgetView(), tag: "Widget", selection: $selectedItem) {
                    Label("Widget", image: "widget")
                }
                NavigationLink(destination: DevicesView(), tag: "Devices", selection: $selectedItem) {
                    Label("Devices", image: "blacklist")
                }
                if showDebug {
                    NavigationLink(destination: DebugView(selectedItem: $selectedItem), tag: "Debug", selection: $selectedItem) {
                        Label("Debug", image: "debug")
                    }
                }
            }
            .listStyle(.sidebar)
            .padding(.top, 9)
            .frame(minWidth: Style.sidebarWidth)
        }
        .frame(width: Style.settingsSize.width, height: Style.settingsSize.height)
        .navigationTitle("AirBattery Plus Settings")
    }
}

struct GeneralView: View {
    @AppStorage("showOn") var showOn = "sbar"
    @AppStorage("launchAtLogin") var launchAtLogin = false
    @AppStorage("showDebug") var showDebug: Bool = false
    @State private var debugCount: Int = 0
    @State private var cltInstalled: Bool = false
    /// Checked each time the page appears: reading it in `body` kept the value from the first
    /// display of the window.
    @State private var updateBlocker: UpdateBlocker?

    var body: some View {
        Page(title: "General".local, subtitle: "How the app starts, shows up and updates.".local) {
            Card("Startup".local) {
                ToggleRow(title: "Launch at Login".local, isOn: $launchAtLogin)
                    .onChange(of: launchAtLogin) { newValue in
                        // Show what macOS actually did, e.g. if the user refused it
                        if !LoginItem.set(newValue) || LoginItem.isEnabled != newValue {
                            DispatchQueue.main.async { launchAtLogin = LoginItem.isEnabled }
                        }
                    }
                PickerRow(title: "Show AirBattery Plus".local, detail: "In the Dock, the app uses a little more energy.".local, selection: $showOn) {
                    Text("Dock").tag("dock")
                    Text("Menu Bar").tag("sbar")
                    Text("Both").tag("both")
                    Text("None").tag("none")
                }.onChange(of: showOn) { newValue in
                    switch newValue {
                    case "sbar":
                        statusBarItem.isVisible = true
                        for i in pinnedItems { i.isVisible = true }
                        NSApp.setActivationPolicy(.accessory)
                    case "both":
                        statusBarItem.isVisible = true
                        for i in pinnedItems { i.isVisible = true }
                        NSApp.setActivationPolicy(.regular)
                    case "dock":
                        statusBarItem.isVisible = false
                        for i in pinnedItems { i.isVisible = false }
                        NSApp.setActivationPolicy(.regular)
                    default:
                        statusBarItem.isVisible = false
                        for i in pinnedItems { i.isVisible = false }
                        NSApp.setActivationPolicy(.accessory)
                    }
                }
            }
            Card("Updates".local) {
                if updatesEnabled {
                    if let blocker = updateBlocker { UpdateBlockerNotice(blocker: blocker) }
                    UpdaterSettingsView(updater: updaterController.updater)
                }
                Row(title: "Version %@".local(appVersion)) {
                    if updatesEnabled { CheckForUpdatesView(updater: updaterController.updater) }
                }
                .contentShape(Rectangle())
                .onTapGesture {
                    debugCount += 1
                    if debugCount > 9 {
                        debugCount = 0
                        showDebug.toggle()
                    }
                }
            }
            .onAppear { updateBlocker = UpdateBlocker.current }
            .onReceive(NotificationCenter.default.publisher(for: NSWindow.didBecomeKeyNotification)) { _ in
                updateBlocker = UpdateBlocker.current
            }
            Card("Terminal".local) {
                Row(title: "Command Line Tool".local, detail: "The abtp command lists all your devices.".local) {
                    Button(cltInstalled ? "Uninstall" : "Install") {
                        if cltInstalled {
                            CommandLineTool.uninstall { updateCTL() }
                        } else {
                            CommandLineTool.install { updateCTL() }
                        }
                    }
                }.onAppear { cltInstalled = CommandLineTool.isInstalled() }
            }
            Card("Help".help) {
                Row(title: "Need help?".local, detail: "Find a missing device, or prepare a bug report.".local) { HelpMenu() }
            }
        }
    }

    private var appVersion: String { return Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "?" }

    func updateCTL() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            cltInstalled = CommandLineTool.isInstalled()
        }
    }
}

struct NearbilityView: View {
    @ObservedObject private var bleScanner = bleBattery
    @AppStorage("ideviceOverBLE") var ideviceOverBLE = false
    @AppStorage("readBTDevice") var readBTDevice = true
    @AppStorage("readBLEDevice") var readBLEDevice = false
    @AppStorage("readPencil") var readPencil = false
    @AppStorage("readIDevice") var readIDevice = true
    @AppStorage("readBTHID") var readBTHID = true
    @AppStorage("updateInterval") var updateInterval = 1
    @AppStorage("twsMerge") var twsMerge = 5
    @State private var showIOSBluetoothDevices = false
    
    var body: some View {
        Page(title: "Nearbility".local, subtitle: "The devices the app looks for around this Mac.".local) {
            Card("iPhone, iPad and Apple Watch".local) {
                ToggleRow(title: "Search on the network".local, detail: "With a cable or over Wi-Fi, once the device has trusted this Mac.".local, isOn: $readIDevice)
                ToggleRow(title: "Search over Bluetooth".local, detail: "Only the iPhones and iPads you authorize, without their Apple Watch.".local,
                          more: Guide.bluetoothPhone, isOn: $ideviceOverBLE)
                    .onChange(of: ideviceOverBLE) { newValue in
                        if newValue {
                            showIOSBluetoothDevices = bleScanner.authorizedIOSDevices.isEmpty
                            bleScanner.refreshIOSDevices()
                        } else {
                            bleScanner.cancelIOSConnections()
                        }
                    }
                if ideviceOverBLE {
                    Row(title: "Authorized Devices".local) {
                        Button("Manage…") {
                            showIOSBluetoothDevices = true
                            bleScanner.refreshIOSDevices()
                        }
                    }
                }
                ToggleRow(title: "Apple Pencil from your iPad".local, detail: "The first reading can take 10 minutes or more, and the iPad’s battery may drain faster.".local,
                          more: Guide.pencil, beta: true, isOn: $readPencil)
            }
            Card("Bluetooth Accessories".local) {
                ToggleRow(title: "Search for accessories".local, detail: "AirPods, mice, keyboards, headphones, game controllers.".local, isOn: $readBTDevice)
                ToggleRow(title: "Other brands".local, detail: "Reads more accessories. Their level comes when they reconnect, or when the Mac wakes up.".local,
                          more: Guide.accessories, isOn: $readBTHID)
                ToggleRow(title: "All devices in range".local, detail: "Decline any pairing request from a device that isn’t yours, then block it in Devices.".local,
                          more: Guide.accessories, beta: true, isOn: $readBLEDevice)
            }
            Card("Reading".local) {
                NumberRow(title: "Refresh every".local, detail: "How often batteries are read.".local, unit: "min", value: $updateInterval, range: 1...99)
                if updateDelay != updateInterval {
                    Row(symbol: StateSymbol.problem.name, color: StateSymbol.problem.color, title: "Relaunch AirBattery Plus to apply this change".local)
                }
                NumberRow(title: "Group earbuds".local, detail: "Left and right show as one device when their levels differ by less than this.".local, unit: "%", value: $twsMerge, range: 1...99)
            }
        }
        .sheet(isPresented: $showIOSBluetoothDevices) {
            IOSBluetoothDevicesView()
        }
    }
}

struct IOSBluetoothDevicesView: View {
    @ObservedObject private var scanner = bleBattery
    @Environment(\.presentationMode) private var presentationMode

    var body: some View {
        Page(title: "iOS Bluetooth Devices".local,
             subtitle: "AirBattery Plus will only connect to devices authorized here. Pair only an iPhone or iPad you own; it may show a one-time system pairing request.".local) {
            Card("Authorized Devices".local) {
                if scanner.authorizedIOSDevices.isEmpty {
                    Row(title: "No authorized devices".local).disabled(true)
                }
                ForEach(scanner.authorizedIOSDevices.keys.sorted(), id: \.self) { identifier in
                    Row(title: scanner.authorizedIOSDevices[identifier] ?? "iPhone / iPad", detail: shortIdentifier(identifier)) {
                        Button("Forget") {
                            if let uuid = UUID(uuidString: identifier) {
                                scanner.forgetIOSDevice(uuid)
                            }
                        }
                    }
                }
            }
            Card("Nearby Apple Devices (type unverified)".local) {
                Row(title: "Select only your iPhone or iPad".local, detail: "Macs and Apple Watches may be listed too. Open Personal Hotspot on your device and move it close to the Mac before connecting.".local)
                if scanner.nearbyIOSDevices.isEmpty {
                    Row(title: "Scanning nearby Apple devices…".local) { ProgressView().controlSize(.small) }.disabled(true)
                }
                ForEach(scanner.nearbyIOSDevices) { device in
                    Row(title: device.name, detail: "\(shortIdentifier(device.id.uuidString)) · \(device.rssi) dBm") {
                        if scanner.isIOSDeviceAuthorized(device.id) {
                            Label("Authorized", systemImage: StateSymbol.ok.name)
                                .labelStyle(.iconOnly)
                                .foregroundColor(StateSymbol.ok.color)
                                .help("Authorized")
                        } else {
                            Button(scanner.pendingIOSDeviceIDs.contains(device.id) ? "Connecting…".local : "Pair…".local) {
                                scanner.authorizeIOSDevice(device.id)
                            }
                            .disabled(scanner.pendingIOSDeviceIDs.contains(device.id))
                        }
                    }
                }
            }
        } buttons: {
            Button("Scan Again") { scanner.refreshIOSDevices() }
            Button("Done") { presentationMode.wrappedValue.dismiss() }
                .keyboardShortcut(.defaultAction)
        }
        .frame(width: Style.sheetSize.width, height: Style.sheetSize.height)
        .onAppear { scanner.refreshIOSDevices() }
        .alert(item: $scanner.iosConnectionFailure) { failure in
            Alert(title: Text("Bluetooth connection failed"), message: Text(failure.message), dismissButton: .default(Text("OK")))
        }
    }

    private func shortIdentifier(_ identifier: String) -> String {
        String(identifier.suffix(8))
    }
}

struct NearcastView: View {
    @AppStorage("nearCast") var nearCast = false
    @AppStorage("ncGroupID") var ncGroupID = ""
    @ObservedObject private var service = netcastService
    @State private var joining = false
    @State private var joinCode = ""
    @State private var showCode = false
    @State private var confirmLeave = false
    @State private var copied = false

    /// Create a group or join one, instead of a free text field (testers thought any code
    /// would do, and pasting failed on a first launch). Errors are shown inline: macOS 27
    /// suppresses alerts opened from onChange (COMPAT note 16).
    var body: some View {
        Page(title: "Nearcast".local, subtitle: "Share your devices\u{2019} batteries between your Macs on the same network.".local) {
            if let code = Nearcast.normalize(ncGroupID) {
                inGroup(code)
            } else if joining {
                joinForm
            } else {
                noGroup
            }
        }
    }

    private var noGroup: some View {
        Card {
            Row(title: "Create a Group".local, detail: "On your first Mac. You get a code for the others.".local) {
                Button("Create") {
                    ncGroupID = Nearcast.newGroupCode()
                    nearCast = true
                    netcastService.resume()
                }
            }
            Row(title: "Join a Group".local, detail: "With the code shown on your other Mac.".local) {
                Button("Join…") {
                    // A code copied on the other Mac is ready to use
                    joinCode = Nearcast.normalize(NSPasteboard.general.string(forType: .string) ?? "") ?? ""
                    joining = true
                }
            }
        }
    }

    @ViewBuilder private var joinForm: some View {
        let valid = Nearcast.normalize(joinCode)
        Card("Join a Group".local) {
            Row(title: "Paste the code shown on your other Mac.".local, below:
                HStack(spacing: Style.buttonSpacing) {
                    TextField("nc2-…", text: $joinCode)
                        .textFieldStyle(.roundedBorder)
                        .font(.system(size: Style.textSize, design: .monospaced))
                        .accessibilityLabel("Group Code")
                    // Reads the clipboard directly: works even when the Edit menu (⌘V) doesn't
                    Button("Paste") { joinCode = NSPasteboard.general.string(forType: .string) ?? "" }
                }
                .padding(.top, Style.detailSpacing)
            )
            if !joinCode.isEmpty {
                if valid != nil {
                    Row(symbol: StateSymbol.ok.name, color: StateSymbol.ok.color, title: "Valid code".local)
                } else {
                    Row(symbol: StateSymbol.error.name, color: StateSymbol.error.color, title: "This isn\u{2019}t a group code".local,
                        detail: "It starts with nc2- followed by 26 letters and digits.".local)
                }
            }
        }
        ButtonBar(leading: {}) {
            Button("Cancel") { joining = false; joinCode = "" }
                .keyboardShortcut(.cancelAction)
            Button("Join") {
                guard let code = valid else { return }
                ncGroupID = code
                nearCast = true
                joining = false
                joinCode = ""
                netcastService.resume()
            }
            .disabled(valid == nil)
            .keyboardShortcut(.defaultAction)
        }
    }

    @ViewBuilder private func inGroup(_ code: String) -> some View {
        Card {
            ToggleRow(title: "Enable Nearcast".local, isOn: $nearCast)
                .onChange(of: nearCast) { on in
                    if on { netcastService.resume() } else { netcastService.stop() }
                }
        }
        Card("Group Code".local) {
            HStack(spacing: Style.rowSpacing) {
                Text(showCode ? code : String(code.prefix(8)) + "••••••••")
                    .font(.system(size: Style.textSize, design: .monospaced))
                    .textSelection(.enabled)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Spacer(minLength: 0)
                IconButton(symbol: showCode ? "eye.slash" : "eye", label: (showCode ? "Hide" : "Show").local) { showCode.toggle() }
                IconButton(symbol: copied ? "checkmark" : "doc.on.doc", label: (copied ? "Copied" : "Copy").local) {
                    copyToClipboard(code)
                    copied = true
                    DispatchQueue.main.asyncAfter(deadline: .now() + 2) { copied = false }
                }
                ShareButton(text: code).frame(width: Style.symbolSize, height: Style.symbolSize)
            }
            .cardRow()
            Row(title: "For your Macs only".local, detail: "Enter this code on your other Macs with Join a Group. Don\u{2019}t share it with anyone else.".local)
        }
        Card("Connected Macs".local) {
            if !nearCast {
                Row(title: "Nearcast is off.".local).disabled(true)
            } else if service.connectedNames.isEmpty {
                Row(title: "No other Mac connected yet".local, detail: "They need to be on the same network, with Nearcast on.".local)
            } else {
                ForEach(service.connectedNames, id: \.self) { name in
                    Row(symbol: "laptopcomputer", title: name)
                }
            }
        }
        ButtonBar(leading: {
            if confirmLeave {
                Text("Nearcast stops on this Mac.").font(.system(size: Style.detailSize)).foregroundColor(.secondary)
            } else {
                Button("Leave Group", role: .destructive) { confirmLeave = true }.foregroundColor(.red)
            }
        }) {
            if confirmLeave {
                Button("Cancel") { confirmLeave = false }
                    .keyboardShortcut(.cancelAction)
                Button("Leave", role: .destructive) {
                    nearCast = false
                    netcastService.stop()
                    ncGroupID = ""
                    confirmLeave = false
                    showCode = false
                }
                .foregroundColor(.red)
            }
        }
    }
}

/// The system share menu (AirDrop, Messages…) for the group code.
struct ShareButton: NSViewRepresentable {
    let text: String

    func makeNSView(context: Context) -> NSButton {
        let button = NSButton(image: NSImage(systemSymbolName: "square.and.arrow.up", accessibilityDescription: "Share".local) ?? NSImage(),
                              target: context.coordinator, action: #selector(Coordinator.share(_:)))
        button.isBordered = false
        button.toolTip = "Share".local
        return button
    }

    func updateNSView(_ button: NSButton, context: Context) { context.coordinator.text = text }

    func makeCoordinator() -> Coordinator { Coordinator(text: text) }

    final class Coordinator: NSObject {
        var text: String
        init(text: String) { self.text = text }
        @objc func share(_ sender: NSButton) {
            NSSharingServicePicker(items: [text]).show(relativeTo: sender.bounds, of: sender, preferredEdge: .minY)
        }
    }
}

struct DisplayView: View {
    @AppStorage("appearance") var appearance = "auto"
    @AppStorage("showThisMac") var showThisMac = "icon"
    @AppStorage("carouselMode") var carouselMode = true
    @AppStorage("colorfulBattery") var colorfulBattery = false
    @AppStorage("iosBatteryStyle") var iosBatteryStyle = false
    @AppStorage("intBattOnStatusBar") var intBattOnStatusBar = true
    @AppStorage("batteryPercent") var batteryPercent = "outside"
    @AppStorage("hideLevel") var hideLevel = 90
    @AppStorage("disappearTime") var disappearTime = 20
    @State private var levelList = [95, 90, 80, 70, 60, 50, 40, 30, 20, 10]
    
    var body: some View {
        Page(title: "Menu Bar & Dock".local, subtitle: "What the icons show.".local) {
            Card("Menu Bar".local) {
                ToggleRow(title: "Dynamic Battery Icon".local, detail: "The icon shows this Mac’s battery.".local, isOn: $intBattOnStatusBar)
                Group {
                    ToggleRow(title: "Colorful Battery Icon".local, isOn: $colorfulBattery)
                    PickerRow(title: "Battery Icon Style".local, selection: $iosBatteryStyle) {
                        Text("macOS").tag(false)
                        Text("iOS").tag(true)
                    }
                    PickerRow(title: "Show Percentage".local, selection: $batteryPercent) {
                        Text("Hidden").tag("hide")
                        Text("Inside").tag("inside")
                        Text("Outside").tag("outside")
                    }
                    PickerRow(title: "Hide percentage when above".local, selection: $hideLevel) {
                        Text("Never").tag(100)
                        ForEach(levelList, id: \.self) { number in
                            Text(number.percent).tag(number)
                        }
                        if !levelList.contains(hideLevel) && hideLevel != 100 {
                            Text(hideLevel.percent).tag(hideLevel)
                        }
                    }.disabled(batteryPercent == "hide")
                }.disabled(!intBattOnStatusBar)
            }
            Card("Device List".local) {
                PickerRow(title: "Remove Offline Device".local, selection: $disappearTime) {
                    Text("Never").tag(Int(UInt32.max))
                    Text("after 20min").tag(20)
                    Text("after 40min").tag(40)
                    Text("after 60min").tag(60)
                }
            }
            Card("Dock".local) {
                PickerRow(title: "Appearance".local, selection: $appearance) {
                    Text("Automatic").tag("auto")
                    Text("Light").tag("false")
                    Text("Dark").tag("true")
                }
                PickerRow(title: "Built-in Battery Style".local, detail: "This Mac’s battery in the Dock icon.".local, selection: $showThisMac) {
                    Text("Hidden").tag("hidden")
                    Text("Device Icon").tag("icon")
                    Text("Percent").tag("percent")
                }
                ToggleRow(title: "Carousel Mode".local, detail: "The Dock icon cycles through all your devices.".local, isOn: $carouselMode)
            }
        }
    }
}

struct WidgetView: View {
    //@AppStorage("showMacOnWidget") var showMacOnWidget = true
    @AppStorage("revListOnWidget") var revListOnWidget = false
    @AppStorage("deviceOnWidget") var deviceOnWidget = ""
    @AppStorage("widgetInterval") var widgetInterval = 0
    @AppStorage("deviceName") var deviceName = "Mac"
    
    // Saved at launch: getMacDeviceType() runs system_profiler, each time this pane was built
    @State var ib = (ud.string(forKey: "machineType") ?? "mac").lowercased().contains("book")
    @State var devices = [String]()
    @State private var shownNames = [String: String]()

    var body: some View {
        Page(title: "Widget".local, subtitle: "How the widgets list your devices and refresh.".local) {
            Card {
                ToggleRow(title: "Reverse Device List".local, isOn: $revListOnWidget)
                PickerRow(title: "Refresh Interval".local, selection: $widgetInterval) {
                    Text("System Default").tag(-1)
                    Text("Same as Nearbility").tag(0)
                }
                if #unavailable(macOS 14) {
                    PickerRow(title: "Single Device Widget".local, selection: $deviceOnWidget) {
                        Text("Not Set").tag("")
                        if ib { Text(deviceName).tag(deviceName) }
                        // Saved by the device's own name
                        ForEach(devices, id: \.self) { device in
                            Text(shownNames[device] ?? device).tag(device)
                        }
                        if !devices.contains(deviceOnWidget) && deviceOnWidget != deviceName && deviceOnWidget != "" {
                            Text(deviceOnWidget).tag(deviceOnWidget)
                        }
                    }.onChange(of: deviceOnWidget) { _ in _ = AirBatteryModel.singleDeviceName() }
                }
                Row(title: "Reload All Widgets".local, detail: "If a widget looks stuck.".local) {
                    Button("Reload") {
                        AirBatteryModel.writeData(force: true)
                        WidgetCenter.shared.reloadAllTimelines()
                    }
                }
            }
        }
        .onAppear(perform: refresh)
        .onReceive(dockTimer) { _ in
            if #unavailable(macOS 14) { refresh() }
        }
    }

    private func refresh() {
        let list = AirBatteryModel.getAll(noFilter: true).filter { $0.hasBattery }
        devices = list.map { $0.deviceName }
        shownNames = Dictionary(list.map { ($0.deviceName, $0.displayName) }, uniquingKeysWith: { first, _ in first })
    }
}

/// Where the groups of rows are, by the identifier of their first device.
private struct RowFrames: PreferenceKey {
    static var defaultValue: [String: CGRect] { return [:] }
    static func reduce(value: inout [String: CGRect], nextValue: () -> [String: CGRect]) { value.merge(nextValue()) { $1 } }
}

/// Settings › Devices: one switch per device, and what new devices get (D-037); their names, icons
/// and order (D-039, D-040).
struct DevicesView: View {
    @State private var rules = AirBatteryModel.rules
    @State private var rows = AirBatteryModel.deviceChoices()
    @State private var newName = ""
    @State private var edited: EditedDevice?
    @AppStorage("sortDevices") private var order = "default"
    /// The device being dragged. A gesture state: also reset when macOS cancels the drag.
    @GestureState private var dragged: String?
    /// Whether the order on screen has to be saved: not after a drag that moved nothing.
    @State private var hasMoved = false
    @State private var frames = [String: CGRect]()
    @State private var scroller = Scroller()
    private let refreshTimer = Timer.publish(every: 5, on: .main, in: .common).autoconnect()

    var body: some View {
        Page(title: "Devices".local, subtitle: "What the app shows, under which name and in what order.".local) {
            Card {
                PickerRow(title: "New Devices".local,
                          detail: (rules.blocksNew ? "A new device stays blocked until you turn it on here." : "Every device found is shown. Turn off the ones you don't want.").local,
                          selection: Binding(get: { rules.blocksNew }, set: { blocksNew in
                              change { $0.setBlocksNew(blocksNew, known: rows.map { $0.target }) }
                          })) {
                    Text("Show Them").tag(false)
                    Text("Block Them").tag(true)
                }
                PickerRow(title: "Order".local, detail: "Also in the menu, the Dock and the widgets.".local, selection: Binding(get: { order }, set: setOrder)) {
                    Text("Default").tag("default")
                    Text("By Name").tag("name")
                    Text("Battery: Lowest First").tag("levelAsc")
                    Text("Battery: Highest First").tag("levelDesc")
                    Text("My Order").tag(DeviceOrder.custom)
                }
            }
            VStack(alignment: .leading, spacing: Style.buttonSpacing) {
                Card {
                    if rows.isEmpty { Row(title: "No devices yet".local).disabled(true) }
                    ForEach(DeviceChoice.groups(rows), id: \.[0].id) { group in
                        VStack(spacing: 0) { ForEach(group) { row in deviceRow(row) } }
                            .background(Color.accentColor.opacity(dragged == group[0].id ? Style.selectionOpacity : 0))
                            .background(GeometryReader { geometry in
                                Color.clear.preference(key: RowFrames.self, value: [group[0].id: geometry.frame(in: .named(Self.list))])
                            })
                    }
                }
                .coordinateSpace(name: Self.list)
                .onPreferenceChange(RowFrames.self) { frames = $0 }
                .background(ScrollerView(scroller: scroller))
                if rows.contains(where: { $0.isMovable }) {
                    Text("Drag a device to move it. Linked devices follow, like an Apple Watch its iPhone.".local)
                        .font(.system(size: Style.detailSize))
                        .foregroundColor(.secondary)
                }
            }
            names
        }
        .onAppear(perform: refresh)
        .onReceive(refreshTimer) { _ in if dragged == nil { refresh() } }
        .onChange(of: dragged) { id in if id == nil { saveOrder() } }
        .sheet(item: $edited, onDismiss: refresh) { device in DeviceLookView(device: device) { edited = nil } }
    }

    // MARK: Order

    private static let list = "devices"

    private func setOrder(_ newOrder: String) {
        // The first time, "My Order" starts from the one shown
        if newOrder == DeviceOrder.custom, AirBatteryModel.customOrder.isEmpty { AirBatteryModel.customOrder = DeviceOrder.saved(movableIDs, previous: []) }
        order = newOrder
        refresh()
        AirBatteryModel.writeData(force: true)
        WidgetCenter.shared.reloadAllTimelines()
    }

    private var movableIDs: [[String]] {
        return DeviceChoice.groups(rows).filter { $0[0].isMovable }.map { $0.map(\.id) }
    }

    /// Only on screen: saved at the end of the drag.
    private func move(_ id: String, to index: Int) {
        let order = DeviceOrder.moved(id, to: index, in: movableIDs).flatMap { $0 }
        hasMoved = true
        withAnimation(.easeOut(duration: 0.15)) { rows = DeviceOrder.sorted(rows, ids: order) { $0.target.id } }
    }

    private func saveOrder() {
        guard hasMoved else { return }
        hasMoved = false
        AirBatteryModel.customOrder = DeviceOrder.saved(movableIDs, previous: AirBatteryModel.customOrder)
        setOrder(DeviceOrder.custom)
    }

    /// Takes the place of the device under the pointer, once past its middle.
    private func drag(_ id: String, to y: CGFloat) {
        let ids = movableIDs.compactMap { $0.first }
        guard let from = ids.firstIndex(of: id) else { return }
        let index = ids.firstIndex { y < (frames[$0]?.maxY ?? 0) } ?? ids.count - 1
        guard index != from, let frame = frames[ids[index]], index > from ? y > frame.midY : y < frame.midY else { return }
        move(id, to: index)
    }

    private func step(_ row: DeviceChoice, by offset: Int) {
        let ids = movableIDs.compactMap { $0.first }
        guard let from = ids.firstIndex(of: row.id), ids.indices.contains(from + offset) else { return }
        move(row.id, to: from + offset)
        saveOrder()
    }

    @ViewBuilder private func handle(_ row: DeviceChoice) -> some View {
        if row.isMovable {
            let ids = movableIDs.compactMap { $0.first }
            DragHandle(label: "Move %@ with the up and down arrows".local(row.displayName),
                       position: "%d of %d".local((ids.firstIndex(of: row.id) ?? 0) + 1, ids.count)) { step(row, by: $0) }
                .gesture(DragGesture(minimumDistance: 2, coordinateSpace: .named(Self.list))
                    .updating($dragged) { _, id, _ in id = row.id }
                    .onChanged { value in
                        scroller.follow()
                        drag(row.id, to: value.location.y)
                    })
        } else {
            Color.clear.frame(width: Style.handleWidth, height: Style.line)
        }
    }

    private func edit(_ row: DeviceChoice) {
        let parent = row.isChild ? rows.prefix { $0.id != row.id }.last { !$0.isChild } : nil
        edited = EditedDevice(id: row.id, name: row.name, type: row.type, model: row.model, parent: parent?.displayName)
    }

    private func deviceRow(_ row: DeviceChoice) -> some View {
        let icon = getDeviceIcon(Device(deviceID: row.id, deviceType: row.type, deviceName: row.name, deviceModel: row.model, batteryLevel: 0, isCharging: 0, lastUpdate: 0, savedLook: row.look))
        return Row(icon: icon, title: row.displayName, detail: detail(row), isChild: row.isChild, isDimmed: row.isBlocked, handle: AnyView(handle(row))) {
            HStack(spacing: Style.rowSpacing) {
                // Another Mac's devices, and those only seen while blocked, have no identifier here
                if row.source == .known {
                    IconButton(symbol: "pencil", label: "Name and Icon".local) { edit(row) }
                        .accessibilityLabel("Name and icon of %@".local(row.displayName))
                }
                SwitchControl(title: row.displayName, isOn: Binding(get: { !row.isBlocked }, set: { shown in
                    change { $0.set(row.target, blocked: !shown, known: rows.map { $0.target }) }
                }))
            }
        }
    }

    private var names: some View {
        Card((rules.blocksNew ? "Also Allow by Name" : "Also Block by Name").local) {
            ForEach(Array(DeviceChoice.otherNames(rules, rows: rows).enumerated()), id: \.offset) { _, rule in
                Row(title: rule.name) {
                    Button("Remove") { change { $0.remove(rule) } }
                }
            }
            HStack(spacing: Style.buttonSpacing) {
                TextField("Exact Device Name".local, text: $newName, onCommit: addName)
                    .textFieldStyle(.roundedBorder)
                Button("Add", action: addName).disabled(trimmedName.isEmpty)
            }
            .cardRow()
        }
    }

    private var trimmedName: String { return newName.trimmingCharacters(in: .whitespacesAndNewlines) }

    private func addName() {
        if trimmedName.isEmpty { return }
        let target = EntryTarget(name: trimmedName)
        change { $0.set(target, blocked: !$0.blocksNew) }
        newName = ""
    }

    private func detail(_ row: DeviceChoice) -> String {
        if row.isBlocked { return row.isNew ? "New, blocked".local : "Blocked".local }
        let age = Date().timeIntervalSince1970 - row.lastSeen
        let formatter = RelativeDateTimeFormatter()
        formatter.locale = Locale(identifier: Bundle.main.preferredLocalizations.first ?? "en")
        let seen = age < 60 ? "Seen just now".local : String(format: "Seen %@".local, formatter.localizedString(fromTimeInterval: -age))
        if row.displayName != row.name { return row.name + ", " + seen.prefix(1).lowercased() + seen.dropFirst() }
        return row.source == .nearcast ? "Nearcast · " + seen : seen
    }

    /// From the saved rules, not this page's: they may have changed elsewhere since.
    private func change(_ edit: (inout DeviceRules) -> Void) {
        var rules = AirBatteryModel.rules
        edit(&rules)
        let blocked = rows.filter(\.isBlocked).map(\.id)
        AirBatteryModel.save(rules)
        refresh()
        // A blocked device isn't read: its level would only come at the next interval
        if rows.contains(where: { !$0.isBlocked && blocked.contains($0.id) }) { DeviceReading.refresh() }
        refreshPinnedBar()
        AirBatteryModel.writeData(force: true)
        WidgetCenter.shared.reloadAllTimelines()
    }

    private func refresh() {
        rules = AirBatteryModel.rules
        rows = AirBatteryModel.deviceChoices()
    }
}

struct DebugView: View {
    @AppStorage("test_debug") var test_debug = false
    @AppStorage("test_hasib") var test_hasib = false
    @AppStorage("test_acpower") var test_ac = false
    @AppStorage("test_full") var test_full = false
    @AppStorage("test_iblevel") var test_iblevel = 100
    @AppStorage("showDebug") var showDebug: Bool = false
    
    @State private var deviceID: String = ""
    @State private var deviceType: String = ""
    @State private var deviceName: String = ""
    @State private var deviceModel: String = ""
    @State private var parentName: String = ""
    @State private var batteryLevel: Int = 0
    @State private var lowPower: Bool = false
    @State private var isCharging: Bool = false
    @State private var fullCharged: Bool = false
    @State private var isPresented: Bool = false
    
    @Binding var selectedItem: String?
    
    var body: some View {
        Page(title: "Debug".local, subtitle: "Test values, for development only.".local) {
            Card {
                ToggleRow(title: "Debug Mode".local, isOn: $test_debug)
                Row(title: "Data Folder".local) {
                    Button("Open") { NSWorkspace.shared.open(ncFolder.deletingLastPathComponent()) }
                }
            }
            Card("Built-in Battery".local) {
                ToggleRow(title: "Built-in Battery".local, isOn: $test_hasib)
                ToggleRow(title: "AC Powered".local, isOn: $test_ac)
                ToggleRow(title: "Paused".local, isOn: $test_full)
                NumberRow(title: "Level".local, unit: "%", value: $test_iblevel, range: 1...100)
            }
            Card("Remote Battery".local) {
                Row(title: "Create Item".local) { Button("Add…") { isPresented = true } }
            }
            ButtonBar(leading: {}) {
                Button("Hide Debug Menu") {
                    test_debug = false
                    showDebug = false
                    selectedItem = "General"
                }
            }
        }
        .sheet(isPresented: $isPresented) { newItem }
    }

    private var newItem: some View {
        Page(title: "Remote Battery".local, subtitle: "Create Item".local) {
            Card {
                field("Device ID", $deviceID)
                field("Device Name", $deviceName)
                field("Device Type", $deviceType)
                field("Device Model", $deviceModel)
                Row(title: "Parent Name".local) {
                    TextField("", text: $parentName).textFieldStyle(.roundedBorder).multilineTextAlignment(.trailing)
                        .accessibilityLabel("Parent Name")
                    IconButton(symbol: "laptopcomputer", label: getMacDeviceName()) { parentName = getMacDeviceName() }
                }
                NumberRow(title: "Level".local, unit: "%", value: $batteryLevel, range: 0...100)
                ToggleRow(title: "Charging".local, isOn: $isCharging)
                ToggleRow(title: "Paused".local, isOn: $fullCharged)
                ToggleRow(title: "Low Power".local, isOn: $lowPower)
            }
        } buttons: {
            Button("Cancel") { isPresented = false }
                .keyboardShortcut(.cancelAction)
            Button("Add") {
                let device = Device(deviceID: deviceID, deviceType: deviceType, deviceName: deviceName, batteryLevel: batteryLevel, isCharging: isCharging ? 1 : (fullCharged ? 5 : 0), lowPower: lowPower, parentName: parentName,lastUpdate: Date().timeIntervalSince1970)
                AirBatteryModel.updateDevice(device)
                isPresented = false
            }.keyboardShortcut(.defaultAction)
        }
        .frame(width: Style.sheetSize.width, height: Style.sheetSize.height)
        .onAppear {
            deviceID = randomString(length: 10)
            deviceType = "virtual"
            deviceName = "Virtual Device"
            deviceModel = ""
            parentName = ""
            batteryLevel = 100
            lowPower = false
            isCharging = false
            fullCharged = false
        }
    }

    private func field(_ title: String, _ text: Binding<String>) -> some View {
        Row(title: title.local) {
            TextField("", text: text).textFieldStyle(.roundedBorder).multilineTextAlignment(.trailing)
                .accessibilityLabel(title.local)
        }
    }
}
