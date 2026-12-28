//
//  HelpWindow.swift
//  AirBattery
//
//  The windows of the help, welcome and What's New screens. Their look: Supports/Interface.swift.
//

import SwiftUI

extension String {
    /// Text of the help screens (Help.xcstrings).
    var help: String { return NSLocalizedString(self, tableName: "Help", comment: "") }

    func help(_ arguments: CVarArg...) -> String {
        return String(format: help, locale: .current, arguments: arguments)
    }
}

/// One window per screen, reused while it is open.
final class HelpWindow: NSObject, NSWindowDelegate {
    enum Screen: Hashable { case missingDevice, bugReport, welcome, whatsNew }
    private static var open: [Screen: HelpWindow] = [:]

    private let screen: Screen
    private let window: NSWindow
    private let onClose: () -> Void

    static func show<Content: View>(_ screen: Screen, title: String, size: NSSize = Style.helpSize,
                                    onClose: @escaping () -> Void = {}, @ViewBuilder content: () -> Content) {
        dockWindow.orderOut(nil)
        menuPopover.performClose(nil)
        NSApp.activate(ignoringOtherApps: true)
        if let existing = open[screen] { return existing.window.makeKeyAndOrderFront(nil) }
        let helper = HelpWindow(screen, title: title, size: size, content: AnyView(content()), onClose: onClose)
        open[screen] = helper
        helper.window.center()
        helper.window.makeKeyAndOrderFront(nil)
    }

    static func close(_ screen: Screen) { open[screen]?.window.close() }

    private init(_ screen: Screen, title: String, size: NSSize, content: AnyView, onClose: @escaping () -> Void) {
        self.screen = screen
        self.onClose = onClose
        window = NSWindow(contentRect: NSRect(origin: .zero, size: size), styleMask: [.titled, .closable],
                          backing: .buffered, defer: false)
        super.init()
        window.title = title
        window.isReleasedWhenClosed = false
        window.contentView = NSHostingView(rootView: content.frame(width: size.width, height: size.height))
        window.delegate = self
    }

    func windowWillClose(_ notification: Notification) {
        HelpWindow.open[screen] = nil
        onClose()
    }
}

/// All the help screens, for the General settings.
struct HelpMenu: View {
    var body: some View {
        Menu("Help".help) {
            Button("Why isn’t my device showing?".help) { openMissingDeviceHelp() }
            Button("Prepare a Bug Report…".help) { openBugReport() }
            Button("Getting Started".help) { openWelcome() }
        }
        .fixedSize()
    }
}
