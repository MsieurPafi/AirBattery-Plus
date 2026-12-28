//
//  Interface.swift
//  AirBattery
//
//  The look of every window of the app (D-038): settings, help, welcome, battery alerts. The menu,
//  the Dock window and the widgets keep their own. Screens don't set sizes, colors or separators
//  themselves: change them here only.
//

import SwiftUI

enum Style {
    static let margin: CGFloat = 20
    static let cardSpacing: CGFloat = 16
    static let titleSpacing: CGFloat = 4
    static let buttonSpacing: CGFloat = 8

    static let titleSize: CGFloat = 17
    static let textSize: CGFloat = 13
    static let detailSize: CGFloat = 11

    static let cardRadius: CGFloat = 10
    static let line: CGFloat = 1
    static let rowHeight: CGFloat = 40
    static let rowPadding: CGFloat = 12
    static let rowVerticalPadding: CGFloat = 8
    static let rowSpacing: CGFloat = 10
    static let detailSpacing: CGFloat = 3
    static let symbolSize: CGFloat = 18
    static let symbolWidth: CGFloat = 24
    static let deviceIconSize: CGFloat = 32
    static let iconColumns = 6
    static let iconCellHeight: CGFloat = 46
    static let iconCellRadius: CGFloat = 8
    static let iconChoiceSize: CGFloat = 26
    /// With a caption under it.
    static let smallIconChoiceSize: CGFloat = 20
    static let handleWidth: CGFloat = 14
    /// Tint of what is chosen or being moved.
    static let selectionOpacity = 0.12
    static let numberFieldWidth: CGFloat = 44

    static let sidebarWidth: CGFloat = 205
    static let settingsSize = NSSize(width: 670, height: 500)
    static let helpSize = NSSize(width: 400, height: 540)
    static let sheetSize = NSSize(width: 460, height: 500)
    static let reportSize = NSSize(width: 520, height: 520)
    static let alertWidth: CGFloat = 400
    static let sliderLabelWidth: CGFloat = 96
}

/// State of a check, always shown with the same symbol and color.
enum StateSymbol {
    case ok, problem, unknown, error

    var name: String {
        switch self {
        case .ok: return "checkmark.circle.fill"
        case .problem: return "exclamationmark.circle.fill"
        case .unknown: return "minus.circle.fill"
        case .error: return "xmark.circle.fill"
        }
    }

    var color: Color {
        switch self {
        case .ok: return .green
        case .problem: return .orange
        case .unknown: return .secondary
        case .error: return .red
        }
    }
}

// MARK: Pages

/// Title and the sentence under it.
struct PageHeader: View {
    let title: String
    let subtitle: String

    var body: some View {
        VStack(alignment: .leading, spacing: Style.titleSpacing) {
            Text(title)
                .font(.system(size: Style.titleSize, weight: .semibold))
                .accessibilityAddTraits(.isHeader)
            Text(subtitle)
                .font(.system(size: Style.textSize))
                .foregroundColor(.secondary)
        }
        .fixedSize(horizontal: false, vertical: true)
    }
}

/// Buttons of a window: the main one last, at the bottom right.
struct ButtonBar<Leading: View, Buttons: View>: View {
    @ViewBuilder let leading: () -> Leading
    @ViewBuilder let buttons: () -> Buttons

    var body: some View {
        HStack(spacing: Style.buttonSpacing) {
            leading()
            Spacer(minLength: 0)
            buttons()
        }
    }
}

/// Title, sentence, cards that scroll, and buttons if there are any. The cards always scroll: a
/// page taller than the Settings window used to leave the whole window blank (COMPAT note 18).
struct Page<Content: View, Buttons: View>: View {
    let title: String
    let subtitle: String
    @ViewBuilder let content: () -> Content
    @ViewBuilder let buttons: () -> Buttons

    private var hasButtons: Bool { return Buttons.self != EmptyView.self }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            PageHeader(title: title, subtitle: subtitle)
                .padding([.horizontal, .top], Style.margin)
                .padding(.bottom, Style.cardSpacing)
            ScrollView {
                VStack(alignment: .leading, spacing: Style.cardSpacing) { content() }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, Style.margin)
                    .padding(.bottom, hasButtons ? Style.line : Style.margin)
            }
            if hasButtons {
                ButtonBar(leading: {}, buttons: buttons)
                    .padding([.horizontal, .bottom], Style.margin)
                    .padding(.top, Style.cardSpacing)
            }
        }
        // Takes the size it is given, whatever its content: the Settings window gave the page the
        // height it asked for, then overflowed or stayed blank (COMPAT.md, note 18).
        .frame(minWidth: 0, idealWidth: 0, maxWidth: .infinity, minHeight: 0, idealHeight: 0, maxHeight: .infinity, alignment: .topLeading)
    }
}

extension Page where Buttons == EmptyView {
    init(title: String, subtitle: String, @ViewBuilder content: @escaping () -> Content) {
        self.init(title: title, subtitle: subtitle, content: content) { EmptyView() }
    }
}

// MARK: Cards

/// Rows in a rounded box, with an optional title above. Each row brings a line above it, and the
/// card hides the first one: rows that come and go never leave a line behind.
struct Card<Content: View>: View {
    private let title: String?
    private let content: Content

    init(_ title: String? = nil, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Style.buttonSpacing) {
            if let title = title {
                Text(title)
                    .font(.system(size: Style.textSize, weight: .semibold))
                    .accessibilityAddTraits(.isHeader)
            }
            VStack(spacing: 0) { content }
                .padding(.top, -Style.line)
                .background(Color(nsColor: .controlBackgroundColor))
                .clipShape(shape)
                .overlay(shape.strokeBorder(Color(nsColor: .separatorColor), lineWidth: Style.line))
        }
    }

    private var shape: RoundedRectangle { return RoundedRectangle(cornerRadius: Style.cardRadius, style: .continuous) }
}

/// Margins, height and line of a row. `Row` has it; other content of a card uses `.cardRow()`.
struct CardRow: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(.horizontal, Style.rowPadding)
            .padding(.vertical, Style.rowVerticalPadding)
            .frame(maxWidth: .infinity, minHeight: Style.rowHeight, alignment: .leading)
            .padding(.top, Style.line)
            .overlay(Rectangle().fill(Color(nsColor: .separatorColor)).frame(height: Style.line), alignment: .top)
    }
}

extension View {
    func cardRow() -> some View { return modifier(CardRow()) }
}

// MARK: Rows

/// "Beta", next to the name of a function still being tested.
struct BetaBadge: View {
    var body: some View {
        Text("Beta".local)
            .font(.system(size: 10, weight: .medium))
            .foregroundColor(.secondary)
            .padding(.horizontal, 6)
            .padding(.vertical, 1)
            .background(Capsule().fill(Color.secondary.opacity(0.15)))
            .fixedSize()
    }
}

/// A label, an explanation under it, and a control on the right (or below, for a long button).
struct Row<Control: View, Below: View>: View {
    var symbol: String?
    /// Name of a device icon, instead of a symbol.
    var icon: String?
    var color: Color = .accentColor
    /// Read by VoiceOver when the symbol says something the text doesn't.
    var symbolLabel: String?
    let title: String
    var detail: String?
    var more: URL?
    var beta = false
    /// Belongs to the row above, like a Watch to its iPhone.
    var isChild = false
    /// Greyed out, while its control still works.
    var isDimmed = false
    /// At the start of the row, to move it. Rows without one leave its place empty.
    var handle: AnyView?
    @ViewBuilder let control: () -> Control
    @ViewBuilder let below: () -> Below
    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        HStack(spacing: Style.rowSpacing) {
            if let handle = handle { handle.padding(.trailing, isChild ? Style.symbolWidth : 0) }
            if let icon = icon {
                Image(icon)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(width: Style.symbolWidth, height: Style.symbolWidth)
                    .opacity(isDimmed ? 0.5 : 1)
                    .accessibilityHidden(true)
            }
            HStack(alignment: .firstTextBaseline, spacing: Style.rowSpacing) {
                if let symbol = symbol {
                    Image(systemName: symbol)
                        .font(.system(size: Style.symbolSize))
                        .foregroundColor(color)
                        .frame(width: Style.symbolWidth)
                        .accessibilityLabel(symbolLabel ?? "")
                        .accessibilityHidden(symbolLabel == nil)
                }
                VStack(alignment: .leading, spacing: Style.detailSpacing) {
                    HStack(spacing: 6) {
                        Text(title)
                            .font(.system(size: Style.textSize))
                            .foregroundColor(isEnabled && !isDimmed ? .primary : .secondary)
                        if beta { BetaBadge() }
                    }
                    if let detail = detail { detailText(detail) }
                    below()
                }
                .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            control()
        }
        .padding(.leading, isChild && handle == nil ? Style.symbolWidth : 0)
        .cardRow()
    }

    private func detailText(_ detail: String) -> some View {
        var text = AttributedString(detail)
        if let more = more {
            // Chinese has no spaces: word joiners keep the link on one line
            let learnMore = "Learn more".local
            var link = AttributedString(learnMore.contains(" ") ? learnMore : learnMore.map(String.init).joined(separator: "\u{2060}"))
            link.link = more
            text += " " + link
        }
        return Text(text)
            .font(.system(size: Style.detailSize))
            .foregroundColor(.secondary)
    }
}

extension Row where Below == EmptyView {
    init(symbol: String? = nil, icon: String? = nil, color: Color = .accentColor, symbolLabel: String? = nil, title: String, detail: String? = nil,
         more: URL? = nil, beta: Bool = false, isChild: Bool = false, isDimmed: Bool = false, handle: AnyView? = nil, @ViewBuilder control: @escaping () -> Control) {
        self.init(symbol: symbol, icon: icon, color: color, symbolLabel: symbolLabel, title: title, detail: detail, more: more, beta: beta,
                  isChild: isChild, isDimmed: isDimmed, handle: handle, control: control) { EmptyView() }
    }
}

extension Row where Control == EmptyView {
    /// `below` is a view, not a closure: Swift would take the closure after `Row(…)` for it.
    init(symbol: String? = nil, color: Color = .accentColor, symbolLabel: String? = nil, title: String, detail: String? = nil,
         more: URL? = nil, below: Below) {
        self.init(symbol: symbol, color: color, symbolLabel: symbolLabel, title: title, detail: detail, more: more,
                  control: { EmptyView() }, below: { below })
    }
}

extension Row where Control == EmptyView, Below == EmptyView {
    init(symbol: String? = nil, color: Color = .accentColor, symbolLabel: String? = nil, title: String, detail: String? = nil, more: URL? = nil) {
        self.init(symbol: symbol, color: color, symbolLabel: symbolLabel, title: title, detail: detail, more: more,
                  control: { EmptyView() }, below: { EmptyView() })
    }
}

struct ToggleRow: View {
    var symbol: String?
    let title: String
    var detail: String?
    var more: URL?
    var beta = false
    @Binding var isOn: Bool

    var body: some View {
        Row(symbol: symbol, title: title, detail: detail, more: more, beta: beta) {
            SwitchControl(title: title, isOn: $isOn).accessibilityHint(detail ?? "")
        }
    }
}

struct SwitchControl: View {
    let title: String
    @Binding var isOn: Bool

    var body: some View {
        Toggle(title, isOn: $isOn)
            .labelsHidden()
            .toggleStyle(.switch)
            .controlSize(.small)
    }
}

struct PickerRow<Value: Hashable, Options: View>: View {
    let title: String
    var detail: String?
    @Binding var selection: Value
    @ViewBuilder let options: () -> Options

    var body: some View {
        Row(title: title, detail: detail) {
            Picker(title, selection: $selection, content: options)
                .labelsHidden()
                .pickerStyle(.menu)
                .fixedSize()
                .accessibilityHint(detail ?? "")
        }
    }
}

/// A number typed or changed with the arrows, and its unit.
struct NumberRow: View {
    let title: String
    var detail: String?
    let unit: String
    @Binding var value: Int
    let range: ClosedRange<Int>

    var body: some View {
        Row(title: title, detail: detail) {
            HStack(spacing: Style.titleSpacing) {
                TextField(title, value: $value, formatter: NumberFormatter())
                    .labelsHidden()
                    .textFieldStyle(.roundedBorder)
                    .multilineTextAlignment(.trailing)
                    .frame(width: Style.numberFieldWidth)
                    .onChange(of: value) { newValue in
                        value = min(max(newValue, range.lowerBound), range.upperBound)
                    }
                Text(unit).font(.system(size: Style.textSize)).foregroundColor(.secondary)
                Stepper(title, value: $value, in: range).labelsHidden()
            }
            .fixedSize()
        }
    }
}

/// A button with only a symbol: always with a tooltip and a name for VoiceOver.
struct IconButton: View {
    let symbol: String
    let label: String
    let action: () -> Void

    var body: some View {
        Button(action: action) { Image(systemName: symbol) }
            .buttonStyle(.borderless)
            .help(label)
            .accessibilityLabel(label)
    }
}

/// Six dots to drag a row, which also moves with the arrow keys and with VoiceOver.
struct DragHandle: View {
    let label: String
    /// "2 of 5", read by VoiceOver.
    let position: String
    /// -1: up, 1: down.
    let move: (Int) -> Void

    var body: some View {
        VStack(spacing: 3) {
            ForEach(0..<3, id: \.self) { _ in
                HStack(spacing: 3) { ForEach(0..<2, id: \.self) { _ in Circle().frame(width: 2.5, height: 2.5) } }
            }
        }
        .foregroundColor(.secondary)
        .frame(width: Style.handleWidth, height: Style.symbolWidth)
        .contentShape(Rectangle())
        .focusable()
        .onMoveCommand { direction in
            if direction == .up { move(-1) } else if direction == .down { move(1) }
        }
        .help("Drag to move".local)
        .accessibilityElement()
        .accessibilityLabel(label)
        .accessibilityValue(position)
        .accessibilityAdjustableAction { direction in move(direction == .increment ? -1 : 1) }
        .accessibilityAction(named: "Move Up".local) { move(-1) }
        .accessibilityAction(named: "Move Down".local) { move(1) }
    }
}

/// Scrolls a list while something is dragged past its visible part.
final class Scroller {
    fileprivate weak var view: NSView?

    /// Call while dragging.
    func follow() {
        guard let event = NSApp.currentEvent, event.type == .leftMouseDragged else { return }
        view?.autoscroll(with: event)
    }
}

struct ScrollerView: NSViewRepresentable {
    let scroller: Scroller

    func makeNSView(context: Context) -> NSView {
        let view = NSView()
        scroller.view = view
        return view
    }

    func updateNSView(_ view: NSView, context: Context) { scroller.view = view }
}

/// An icon to choose in a grid.
struct IconChoice: View {
    let image: String
    let label: String
    var caption: String?
    let isOn: Bool
    let action: () -> Void

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: Style.iconCellRadius, style: .continuous)
        let size = caption == nil ? Style.iconChoiceSize : Style.smallIconChoiceSize
        Button(action: action) {
            VStack(spacing: Style.detailSpacing) {
                Image(image).resizable().scaledToFit().frame(width: size, height: size)
                if let caption = caption { Text(caption).font(.system(size: Style.detailSize)) }
            }
            .frame(maxWidth: .infinity, minHeight: Style.iconCellHeight)
            .background(shape.fill(Color.accentColor.opacity(isOn ? Style.selectionOpacity : 0)))
            .overlay(shape.strokeBorder(isOn ? Color.accentColor : .clear, lineWidth: Style.line * 2))
            .contentShape(shape)
        }
        .buttonStyle(.plain)
        .help(label)
        .accessibilityLabel(label)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}

extension Int {
    /// "80%", or "80 %" in French.
    var percent: String {
        let french = Bundle.main.preferredLocalizations.first?.hasPrefix("fr") == true
        return french ? "\(self)\u{00a0}%" : "\(self)%"
    }
}

/// Pages of the online guide, in the app's language.
enum Guide {
    static let bluetoothPhone = page("devices", en: "iphone-and-ipad-over-bluetooth", fr: "iphone-et-ipad-en-bluetooth")
    static let pencil = page("devices", en: "apple-pencil", fr: "apple-pencil")
    static let accessories = page("devices", en: "magic-keyboard-mouse-trackpad-and-other-bluetooth-accessories",
                                  fr: "magic-keyboard-mouse-trackpad-et-autres-accessoires-bluetooth")
    static let updates = page("getting-started", en: "install", fr: "installation")

    private static func page(_ name: String, en: String, fr: String) -> URL? {
        let french = Bundle.main.preferredLocalizations.first?.hasPrefix("fr") == true
        return URL(string: "https://github.com/MsieurPafi/AirBattery-Plus/blob/main/docs/guide/\(french ? "fr" : "en")/\(name).md#\(french ? fr : en)")
    }
}
