//
//  WhatsNewView.swift
//  AirBattery
//
//  Highlights of a big version, shown once after the update. When to show them:
//  Shared/Core/WhatsNew.swift. Small versions have no entry here, so they open nothing.
//

import SwiftUI

struct Highlight {
    let symbol: String
    let title: String
    let detail: String
}

enum Highlights {
    /// By version. Each part of the 2.0 adds its own line here.
    static let all: [String: [Highlight]] = [
        "2.0": [
            Highlight(symbol: "questionmark.circle", title: "A device is missing?", detail: "The app looks for the cause and offers to fix it."),
            Highlight(symbol: "ladybug", title: "Easier bug reports", detail: "The app prepares the report, with names and addresses hidden."),
        ],
    ]

    /// Main thread, once per launch: shows the window if this is the first launch of a big
    /// version, and remembers the version.
    static func showIfNeeded() {
        let current = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "0"
        var version = WhatsNew.versionToShow(highlights: Array(all.keys), previous: ud.string(forKey: "lastVersion"),
                                             current: current, newInstall: FirstLaunch.isNewInstall)
        ud.set(current, forKey: "lastVersion")
        #if DEBUG
        if ud.bool(forKey: "demoWhatsNew") { version = "2.0" }  // -demoWhatsNew YES
        #endif
        if let version = version { open(version) }
    }

    static func open(_ version: String) {
        HelpWindow.show(.whatsNew, title: "AirBattery Plus") { WhatsNewView(version: version) }
    }
}

struct WhatsNewView: View {
    let version: String

    var body: some View {
        Page(title: "What’s new in AirBattery Plus %@".help(version), subtitle: "The main changes of this version.".help) {
            Card {
                ForEach(Highlights.all[version] ?? [], id: \.title) { Row(symbol: $0.symbol, title: $0.title.help, detail: $0.detail.help) }
            }
        } buttons: {
            Button("All Changes".help) {
                if let url = URL(string: "https://github.com/MsieurPafi/AirBattery-Plus/blob/main/CHANGELOG.md") { NSWorkspace.shared.open(url) }
            }
            Button("Continue".help) { HelpWindow.close(.whatsNew) }.keyboardShortcut(.defaultAction)
        }
    }
}
