//
//  HelpStyle.swift
//  AirBattery
//
//  Windows and building blocks shared by the help, welcome and What's New screens. The values
//  follow the draft interface rules (2.0, not final): change them here only.
//

import SwiftUI

enum HelpStyle {
    static let margin: CGFloat = 20
    static let titleSize: CGFloat = 17
    static let textSize: CGFloat = 13
    static let detailSize: CGFloat = 11
    static let cardRadius: CGFloat = 10
    static let rowHeight: CGFloat = 40
    static let rowPadding: CGFloat = 12
    static let symbolSize: CGFloat = 18
    static let windowSize = NSSize(width: 400, height: 540)
}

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

    static func show<Content: View>(_ screen: Screen, title: String, size: NSSize = HelpStyle.windowSize,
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

/// Title, sentence, scrolling content, and buttons at the bottom right (main one last).
struct HelpPage<Content: View, Buttons: View>: View {
    let title: String
    let subtitle: String
    @ViewBuilder let content: () -> Content
    @ViewBuilder let buttons: () -> Buttons

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(size: HelpStyle.titleSize, weight: .semibold))
                    .accessibilityAddTraits(.isHeader)
                Text(subtitle)
                    .font(.system(size: HelpStyle.textSize))
                    .foregroundColor(.secondary)
            }
            .fixedSize(horizontal: false, vertical: true)
            ScrollView { content().frame(maxWidth: .infinity, alignment: .leading).padding(1) }
            HStack(spacing: 8) {
                Spacer()
                buttons()
            }
        }
        .padding(HelpStyle.margin)
    }
}

/// Rows separated by thin lines, in a rounded box.
struct HelpCard<Item, Row: View>: View {
    let items: [Item]
    @ViewBuilder let row: (Item) -> Row

    var body: some View {
        VStack(spacing: 0) {
            ForEach(items.indices, id: \.self) { index in
                if index > 0 { Divider() }
                row(items[index])
                    .padding(.horizontal, HelpStyle.rowPadding)
                    .padding(.vertical, 10)
                    .frame(maxWidth: .infinity, minHeight: HelpStyle.rowHeight, alignment: .leading)
            }
        }
        .background(Color(nsColor: .controlBackgroundColor))
        .clipShape(RoundedRectangle(cornerRadius: HelpStyle.cardRadius, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: HelpStyle.cardRadius, style: .continuous)
            .strokeBorder(Color(nsColor: .separatorColor)))
    }
}

/// A symbol, a label, and an explanation under it.
struct HelpRow<Trailing: View>: View {
    let symbol: String
    var color: Color = .accentColor
    var symbolLabel: String?
    let title: String
    var detail: String?
    @ViewBuilder let trailing: () -> Trailing

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Image(systemName: symbol)
                .font(.system(size: HelpStyle.symbolSize))
                .foregroundColor(color)
                .frame(width: 24)
                .accessibilityLabel(symbolLabel ?? "")
                .accessibilityHidden(symbolLabel == nil)
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.system(size: HelpStyle.textSize))
                if let detail = detail {
                    Text(detail)
                        .font(.system(size: HelpStyle.detailSize))
                        .foregroundColor(.secondary)
                }
                trailing()
            }
            .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
    }
}

extension HelpRow where Trailing == EmptyView {
    init(symbol: String, color: Color = .accentColor, symbolLabel: String? = nil, title: String, detail: String? = nil) {
        self.init(symbol: symbol, color: color, symbolLabel: symbolLabel, title: title, detail: detail) { EmptyView() }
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
