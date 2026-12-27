# Settings

[Guide](README.md) · [Français](../fr/settings.md)

Open the settings with ⚙︎ at the top of the device list. Default values are in brackets.

## General

- **Launch at Login** [off].
- **Show AirBattery Plus**: Dock, Menu Bar, Both or None [Menu Bar]. See [Using the app](using-the-app.md#where-it-shows).
- **Command Line Tool**: installs or removes `abtp` ([Command line](command-line.md)).
- **Updates › Check automatically**: asked on the app's second launch. **Download automatically** installs them without asking first. **Receive beta versions** [off] also offers test versions: new features earlier, but less tested. If you turn it off, you keep your version until the next final one. **Check…**, next to the version, checks now. See [Getting started](getting-started.md#update).

## Menu Bar & Dock

Menu bar:

- **Dynamic Battery Icon** [on]: the menu bar icon shows this Mac's battery.
- **Colorful Battery Icon**, **Battery Icon Style** (macOS or iOS), **Show Percentage** (hidden, inside or outside the icon).
- **Remove Offline Device** [after 20 min]: devices that stop reporting leave the list.
- **Hide percentage when above** [90%]: next to the battery icons, the percentage is hidden above this level.

Dock:

- **Appearance**: automatic, light or dark.
- **Built-in Battery Style**: shows this Mac's battery in the Dock icon as an icon or a percentage, or hides it.
- **Carousel Mode** [on]: the Dock icon cycles through all your devices.

## Nearbility

Where batteries are read from (details in [Supported devices](devices.md)):

- **Search on the network** [on]: iPhone, iPad, Apple Watch over USB or Wi-Fi.
- **Search over Bluetooth** [off], with **Authorized Devices › Manage…**.
- **Search for accessories** [on], **Other brands** [on], **All devices in range** [off, beta].
- **Apple Pencil from your iPad** [off, beta].
- **Refresh every** [1 min]: how often batteries are read. Relaunch the app to apply a change.
- **Group earbuds** [5%]: below this difference, left and right earbuds show as one device.

## Nearcast

Create or join a group, share its code, see the connected Macs: see [Nearcast](nearcast.md).

## Widget

- **Reverse Device List**.
- **Refresh Interval**: same as Nearbility [default], or left to macOS. With *Same as Nearbility*, the app asks macOS to reload the widgets as often as **Refresh every** in Nearbility (every minute by default). There is no separate interval for the widgets.
- **Single Device Widget** (macOS 12 and 13 only).
- **Reload All Widgets**: if a widget looks stuck.

## Devices

One switch per device: turn it off to block the device. A blocked device is ignored everywhere (menu, Dock, widgets, alerts, Nearcast) and stays in this list, so you can turn it on again. AirPods and their case share one switch.

- **Order** [Default]: by name, lowest or highest battery first, or **My Order**. Also applies to the menu, the Dock and the widgets. Your Mac stays at the top.
- **Six dots** at the start of a row: drag it to move the device. The order becomes **My Order**, starting from the one shown. With the keyboard, select the handle, then use the up and down arrows. An Apple Watch follows its iPhone, an Apple Pencil its iPad, and earbuds their case. A device that isn't in your order yet goes last.
- **Pencil**: opens **Name and Icon** (see [Using the app](using-the-app.md#name-and-icon)).
- **New Devices** [Show Them]: with **Block Them**, a new device stays blocked until you turn it on here. The devices you already see stay shown. An iPhone or iPad read only over Bluetooth, and never authorized, isn't in the list: allow it by name first, then [authorize it](devices.md).
- **Also Block by Name** (or **Also Allow by Name**): for a device that isn't in the list yet. Enter its exact name.

Settings made with the former **Blocklist** and **Allowlist Mode** are kept. To only move a device out of the way, [hide it](using-the-app.md#hide-a-device) instead.
