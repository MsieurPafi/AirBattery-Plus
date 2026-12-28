//
//  DockRule.swift
//  Shared by the app, the widget, the login helper and abt; tested with `swift test`.
//
//  Whether the app is in the Dock and the app switcher (⌘-Tab), from the setting "showOn" and its
//  open windows (D-044). DockPresence applies it.
//

import Foundation

enum DockRule {
    enum Presence: Equatable {
        case hidden
        /// Chosen in the settings: the icon shows the batteries.
        case batteries
        /// Only while a window is open: the app's own icon.
        case window
    }

    /// macOS leaves the windows of a background app out of the Dock and of ⌘-Tab, so in menu bar
    /// mode the app becomes a regular one while it has a window. With "none", it stays out.
    static func presence(showOn: String, hasWindow: Bool) -> Presence {
        switch showOn {
        case "dock", "both": return .batteries
        case "sbar": return hasWindow ? .window : .hidden
        default: return .hidden
        }
    }

    /// Whether the settings can go to the Dock: only if an icon can bring them back.
    static func canMinimizeSettings(showOn: String) -> Bool {
        return presence(showOn: showOn, hasWindow: true) != .hidden
    }
}
