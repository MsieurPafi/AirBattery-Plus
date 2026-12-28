//
//  BatteryWidget4.swift
//  AirBatteryWidgetExtension
//
//  The devices chosen by the user, in the order they chose (D-041). A widget of its own, with its
//  own kind: turning the existing ones into configurable widgets could leave those already placed
//  stuck (https://developer.apple.com/forums/thread/661247).
//

import WidgetKit
import SwiftUI
import AppIntents

struct ChosenDevicesEntry: TimelineEntry {
    let date: Date
    let devices: [Device]
    let family: WidgetFamily
    let mainApp: Bool
}

@available(macOS 14, *)
struct ChosenDevicesProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> ChosenDevicesEntry {
        return ChosenDevicesEntry(date: Date(), devices: [], family: context.family, mainApp: true)
    }

    func snapshot(for configuration: DevicesIntent, in context: Context) async -> ChosenDevicesEntry {
        let devices = WidgetDevices()
        let chosen = (configuration.devices ?? []).compactMap { devices.shown($0.id) }
        let isRunning = NSWorkspace.shared.runningApplications.contains { $0.bundleIdentifier == AppIdentifiers.app }
        return ChosenDevicesEntry(date: Date(), devices: Array((chosen.isEmpty ? devices.listed.filter { $0.hasBattery } : chosen).prefix(context.family == .systemLarge ? 8 : 4)),
                                  family: context.family, mainApp: isRunning)
    }

    func timeline(for configuration: DevicesIntent, in context: Context) async -> Timeline<ChosenDevicesEntry> {
        return Timeline(entries: [await snapshot(for: configuration, in: context)], policy: .atEnd)
    }
}

private extension Device {
    var widgetName: String { return (hasBattery && (Date().timeIntervalSince1970 - lastUpdate) / 60 > 10 ? "⚠︎ " : "") + displayName }
    var widgetLevel: String { return hasBattery ? "\(batteryLevel)%" : "–" }
}

struct ChosenDevicesView: View {
    let entry: ChosenDevicesEntry

    var body: some View {
        Group {
            if !entry.mainApp {
                Text("AirBattery Plus is not running\nLaunch the app to make the widget work")
                    .multilineTextAlignment(.center)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(.gray)
            } else if entry.family == .systemLarge {
                rows
            } else {
                rings
            }
        }
        .widgetURL(AppIdentifiers.url("reloadwingets"))
    }

    private var rings: some View {
        HStack(alignment: .top, spacing: 6) {
            ForEach(0..<4, id: \.self) { index in
                let item = index < entry.devices.count ? entry.devices[index] : nil
                VStack(spacing: 9) {
                    BatteryRing(item: item)
                    Text(item?.widgetName ?? " ")
                        .font(.system(size: 11))
                        .multilineTextAlignment(.center)
                        .lineLimit(2)
                        .frame(height: 28, alignment: .top)
                }
                .frame(maxWidth: .infinity)
                .accessibilityElement(children: .combine)
            }
        }
        .padding(.horizontal, 14)
        .offset(y: 5)
    }

    private var rows: some View {
        VStack(spacing: 0) {
            ForEach(entry.devices.indices, id: \.self) { index in
                let item = entry.devices[index]
                if index > 0 { Divider() }
                HStack(spacing: 0) {
                    Image(getDeviceIcon(item))
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .frame(width: 22, height: 22)
                        .frame(width: 24)
                        .padding(.trailing, 12)
                    Text(item.widgetName)
                        .font(.system(size: 12))
                        .lineLimit(1)
                    Spacer(minLength: 8)
                    Text(item.widgetLevel)
                        .font(.system(size: 12).monospacedDigit())
                        .foregroundColor(item.hasBattery && item.batteryLevel <= 10 ? .darkMyRed : .primary)
                        .padding(.trailing, item.hasBattery ? 5 : 0)
                    if item.hasBattery { BatteryView(item: item).scaleEffect(0.85) }
                }
                .frame(height: 42)
                .accessibilityElement(children: .combine)
            }
            Spacer(minLength: 0)
        }
        .padding(.vertical, 14)
        .padding(.horizontal, 18)
    }
}

/// A level as an open ring, with the device's icon inside and the percentage in the opening. Empty
/// for a device that isn't listed, faded without a device.
struct BatteryRing: View {
    let item: Device?
    private let size: CGFloat = 66
    private let lineWidth: CGFloat = 6
    private let opening = 0.78

    var body: some View {
        ZStack {
            arc(1).opacity(0.15)
            if let item = item {
                if item.hasBattery && item.batteryLevel > 0 {
                    arc(Double(min(item.batteryLevel, 100)) / 100).foregroundColor(Color(getPowerColor(item)))
                }
                Image(getDeviceIcon(item))
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(width: 28, height: 28)
                    .opacity(item.hasBattery ? 1 : 0.5)
                if item.isCharging != 0 {
                    Image("batt_bolt_mask")
                        .resizable().scaledToFit()
                        .frame(width: 12)
                        .blendMode(.destinationOut)
                        .offset(y: -size / 2 - 0.5)
                    Image("batt_bolt")
                        .resizable().scaledToFit()
                        .frame(width: 10)
                        .foregroundColor(item.batteryLevel == 100 ? .myGreen : .primary)
                        .offset(y: -size / 2 - 0.5)
                }
                Text(item.widgetLevel)
                    .font(.system(size: 11, weight: .medium).monospacedDigit())
                    .offset(y: size / 2 - 5)
            }
        }
        .frame(width: size, height: size)
        .compositingGroup()
    }

    private func arc(_ level: Double) -> some View {
        return Circle()
            .trim(from: 0, to: level * opening)
            .stroke(style: StrokeStyle(lineWidth: lineWidth, lineCap: .round, lineJoin: .round))
            .rotationEffect(.degrees(90 + (1 - opening) * 180))
    }
}

@available(macOS 14, *)
struct chosenDevicesWidget: Widget {
    let kind: String = "widget.battery.part5"

    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: kind, intent: DevicesIntent.self, provider: ChosenDevicesProvider()) { entry in
            ChosenDevicesView(entry: entry)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .ignoresSafeArea()
                .widgetBackground(Color("WidgetBackground"))
        }
        .configurationDisplayName("Batteries")
        .description("Shows the devices you choose, in the order you choose")
        .disableContentMarginsIfNeeded()
        .supportedFamilies([.systemMedium, .systemLarge])
    }
}
