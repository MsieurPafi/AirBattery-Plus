//
//  WelcomeView.swift
//  AirBattery
//
//  First launch: what to look for, what macOS will ask, and how an iPhone gets in the list.
//  The sources start when the window closes, so macOS's permission requests come after the
//  explanation instead of all at once at launch.
//

import SwiftUI

enum FirstLaunch {
    /// True from the first launch until the welcome window is closed.
    private(set) static var pending = false
    private(set) static var isNewInstall = false
    private static var onDone: [() -> Void] = []

    /// Call before anything writes a setting: the app saves "deviceName" at every launch, so a
    /// Mac without it never ran the app.
    static func detect() {
        let saved = ud.persistentDomain(forName: AppIdentifiers.app) ?? [:]
        isNewInstall = saved["deviceName"] == nil
        if isNewInstall { ud.set(true, forKey: "welcomePending") }
        pending = ud.bool(forKey: "welcomePending")
        #if DEBUG
        if ud.bool(forKey: "demoWelcome") { pending = true }  // -demoWelcome YES
        #endif
    }

    /// Runs `work` now, or once the welcome window is closed.
    static func whenReady(_ work: @escaping () -> Void) {
        if pending { onDone.append(work) } else { work() }
    }

    static func finish() {
        guard pending else { return }
        pending = false
        ud.set(false, forKey: "welcomePending")
        onDone.forEach { $0() }
        onDone = []
    }
}

func openWelcome() {
    HelpWindow.show(.welcome, title: "AirBattery Plus", onClose: { FirstLaunch.finish() }) { WelcomeView() }
}

struct WelcomeView: View {
    @AppStorage("readIDevice") private var readIDevice = true
    @AppStorage("readBTDevice") private var readBTDevice = true
    @AppStorage("readPencil") private var readPencil = false
    @State private var launchAtLogin = LoginItem.isEnabled
    @State private var step = 0
    /// Read once: the texts must not change while the window closes.
    @State private var firstTime = FirstLaunch.pending

    var body: some View {
        switch step {
        case 0: devices
        case 1: permissions
        default: tips
        }
    }

    private var devices: some View {
        HelpPage(title: "Welcome to AirBattery Plus".help, subtitle: "Which batteries do you want to see? You can change this later in Settings.".help) {
            VStack(spacing: 16) {
                HelpCard(items: [
                    Choice(symbol: "iphone", title: "iPhone, iPad and Apple Watch".help, detail: "With a cable or over Wi-Fi.".help, isOn: $readIDevice),
                    Choice(symbol: "headphones", title: "AirPods and Bluetooth accessories".help, detail: "Mice, keyboards, headphones, game controllers.".help, isOn: $readBTDevice),
                    Choice(symbol: "pencil", title: "Apple Pencil (beta)".help, detail: "Read through your iPad, whose battery may drain faster.".help, isOn: $readPencil),
                ]) { $0 }
                HelpCard(items: [Choice(symbol: "power", title: "Launch at Login".local, detail: nil, isOn: $launchAtLogin)]) { $0 }
                    .onChange(of: launchAtLogin) { on in
                        guard on != LoginItem.isEnabled else { return }
                        LoginItem.set(on)
                        ud.set(LoginItem.isEnabled, forKey: "launchAtLogin")
                        if LoginItem.isEnabled != on { DispatchQueue.main.async { launchAtLogin = LoginItem.isEnabled } }
                    }
            }
        } buttons: { next }
    }

    private var permissions: some View {
        HelpPage(title: "What macOS will ask".help,
                 subtitle: (firstTime ? "These requests come when you finish. Allow the ones you need." : "Allow the ones you need in System Settings.").help) {
            HelpCard(items: [
                HelpRow(symbol: "dot.radiowaves.left.and.right", title: "Bluetooth".help, detail: "To read AirPods, Beats and accessories.".help),
                HelpRow(symbol: "network", title: "Local network".help, detail: "To read an iPhone, iPad or Watch over Wi-Fi, and your other Macs.".help),
                HelpRow(symbol: "bell", title: "Notifications".help, detail: "For the battery alerts you set.".help),
            ]) { $0 }
        } buttons: { back; next }
    }

    private var tips: some View {
        HelpPage(title: "Get your devices in the list".help, subtitle: "Most accessories show up on their own.".help) {
            HelpCard(items: [
                HelpRow(symbol: "iphone", title: "iPhone or iPad".help, detail: "Plug it in with a cable once, unlock it and tap Trust. For Wi-Fi, then check “Show this iPhone when on Wi-Fi” in Finder.".help),
                HelpRow(symbol: "applewatch", title: "Apple Watch".help, detail: "It shows up once its iPhone does, with nothing to set up.".help),
                HelpRow(symbol: "pencil", title: "Apple Pencil".help, detail: "Turn it on in Settings › Nearbility. The first reading can take 10 minutes or more.".help),
                HelpRow(symbol: "laptopcomputer", title: "Another Mac".help, detail: "Create a group in Settings › Nearcast, then join it from the other Mac.".help),
                HelpRow(symbol: "questionmark.circle", title: "Something missing?".help, detail: "Click the question mark in the AirBattery Plus menu: the app looks for the cause.".help),
            ]) { $0 }
        } buttons: {
            back
            Button("Done".help) { HelpWindow.close(.welcome) }.keyboardShortcut(.defaultAction)
        }
    }

    private var back: some View { Button("Back".help) { step -= 1 }.keyboardShortcut(.cancelAction) }
    private var next: some View { Button("Continue".help) { step += 1 }.keyboardShortcut(.defaultAction) }

    private struct Choice: View {
        let symbol: String
        let title: String
        let detail: String?
        @Binding var isOn: Bool

        var body: some View {
            HStack {
                HelpRow(symbol: symbol, title: title, detail: detail)
                Toggle(title, isOn: $isOn).labelsHidden().toggleStyle(.switch).controlSize(.small)
            }
        }
    }
}
