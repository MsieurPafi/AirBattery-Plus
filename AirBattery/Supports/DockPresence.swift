//
//  DockPresence.swift
//  AirBattery
//
//  The app's icon in the Dock and in ⌘-Tab (D-044): the only place that sets the activation
//  policy and what the icon shows. The rule itself: Shared/Core/DockRule.swift.
//

import AppKit
import SwiftUI

final class DockPresence {
    static let shared = DockPresence()
    private var observers: [NSObjectProtocol] = []
    private var leaving: DispatchWorkItem?
    private lazy var batteries = NSHostingView(rootView: MultiBatteryView())
    /// From the time they show until they close: hidden with ⌘H, in the Dock or on their way back,
    /// they aren't "visible" but still count.
    private let openWindows = NSHashTable<NSWindow>.weakObjects()

    /// macOS makes it without a minimize button.
    weak var settingsWindow: NSWindow? { didSet { updateMinimizeButton() } }

    func start() {
        func observe(_ name: Notification.Name, _ change: @escaping (NSWindow) -> Void) {
            observers.append(NotificationCenter.default.addObserver(forName: name, object: nil, queue: .main) { [weak self] notification in
                guard let window = notification.object as? NSWindow, Self.isAppWindow(window) else { return }
                change(window)
                DispatchQueue.main.async { self?.update() }
            })
        }
        let opened: (NSWindow) -> Void = { [weak self] in if $0.isVisible { self?.openWindows.add($0) } }
        observe(NSWindow.didBecomeKeyNotification, opened)
        observe(NSWindow.didChangeOcclusionStateNotification, opened)
        observe(NSWindow.willCloseNotification) { [weak self] in self?.openWindows.remove($0) }
        update()
    }

    /// Settings, help, welcome, alerts… Not the menu, the Dock window, popovers and panels.
    private static func isAppWindow(_ window: NSWindow) -> Bool {
        return window.styleMask.contains(.titled) && !(window is NSPanel)
    }

    /// Front to back, then the ones in the Dock.
    private var windows: [NSWindow] {
        let all = openWindows.allObjects
        return all.filter { !$0.isMiniaturized }.sorted { $0.orderedIndex < $1.orderedIndex } + all.filter { $0.isMiniaturized }
    }

    func update() {
        updateMinimizeButton()
        let presence = DockRule.presence(showOn: ud.string(forKey: "showOn") ?? "sbar", hasWindow: !windows.isEmpty)
        leaving?.cancel()
        leaving = nil
        guard presence == .hidden else { return apply(presence) }
        guard NSApp.activationPolicy() == .regular else { return }
        // A window may open right after another closes: no need to leave the Dock and come back
        let work = DispatchWorkItem { [weak self] in self?.apply(.hidden) }
        leaving = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3, execute: work)
    }

    /// The yellow button and ⌘M. In a mode without an icon, minimized settings come back first.
    private func updateMinimizeButton() {
        guard let window = settingsWindow else { return }
        let isAllowed = DockRule.canMinimizeSettings(showOn: ud.string(forKey: "showOn") ?? "sbar")
        if !isAllowed && window.isMiniaturized { window.deminiaturize(nil) }
        guard window.styleMask.contains(.miniaturizable) != isAllowed else { return }
        if isAllowed { window.styleMask.insert(.miniaturizable) } else { window.styleMask.remove(.miniaturizable) }
    }

    private func apply(_ presence: DockRule.Presence) {
        let icon = presence == .batteries ? batteries : nil
        if NSApp.dockTile.contentView !== icon {
            NSApp.dockTile.contentView = icon
            NSApp.dockTile.display()
        }
        let policy: NSApplication.ActivationPolicy = presence == .hidden ? .accessory : .regular
        if NSApp.activationPolicy() == policy { return }
        let wasActive = NSApp.isActive
        NSApp.setActivationPolicy(policy)
        guard wasActive else { return }
        guard let front = windows.first(where: { !$0.isMiniaturized }) else {
            // Gives the keyboard back to the app used before, unless the menu is open
            if !menuPopover.isShown && !dockWindow.isVisible { DispatchQueue.main.async { NSApp.deactivate() } }
            return
        }
        // Changing the policy takes the keyboard away from the window. macOS does it a moment
        // later when the app leaves the Dock: activating it right away has no effect.
        DispatchQueue.main.asyncAfter(deadline: .now() + (policy == .accessory ? 0.2 : 0)) { [weak self, weak front] in
            guard let front = front, self?.openWindows.contains(front) == true else { return }
            NSApp.activate(ignoringOtherApps: true)
            front.makeKeyAndOrderFront(nil)
        }
    }

    /// A click on the icon that shows the batteries. False if the settings aren't minimized.
    func restoreSettings() -> Bool {
        guard let window = settingsWindow, window.isMiniaturized else { return false }
        NSApp.activate(ignoringOtherApps: true)
        window.deminiaturize(nil)
        window.makeKeyAndOrderFront(nil)
        return true
    }

    /// A click on the icon, or the app opened again. False if it has no window.
    func showWindows() -> Bool {
        guard let front = windows.first else { return false }
        NSApp.activate(ignoringOtherApps: true)
        if front.isMiniaturized { front.deminiaturize(nil) }
        front.makeKeyAndOrderFront(nil)
        return true
    }
}
