# Using the app

[Guide](README.md) · [Français](../fr/using-the-app.md)

## Where it shows

Choose in **Settings › General › Show AirBattery Plus**:

- **Menu Bar** (default): click the icon to see all your devices. The app also appears in the Dock and in ⌘-Tab while one of its windows is open, such as the settings. You can minimize the settings: a click on the Dock icon brings them back.
- **Dock**: the Dock icon shows your devices' batteries. Click it to see the full list. Showing the app in the Dock uses a little more power than the menu bar or widgets.
- **Both**, or **None** (widgets only; open the app again from Applications to reach its settings).

The menu bar icon can show this Mac's battery, like the system's own battery icon (**Dynamic Battery Icon**, in **Settings › Menu Bar & Dock**).

The buttons at the top of the list: ⓧ quits the app, ⓘ shows its version, ⚙︎ opens the settings. With [Nearcast](nearcast.md) on, a fourth one refreshes the other Macs.

## Device actions

Hover over a device in the list to see when it last reported (for your Mac, the time left). The **…** button that appears, or a right-click on the device, opens its actions:

- **Name and Icon…**: see below.
- **Alert…**: get a notification when the device goes below a level (20% by default) or charges above one (80% by default). Choose it again to change the levels, turn each alert on or off, or delete the alert. A bell beside the name shows that the device has one. A notification can be snoozed for 30 minutes.
- **Pin**: the device gets its own icon in the menu bar, with its battery.
- **Copy Name**.
- **Hide** or **Block**: see below.

The devices of your other Macs only have the alert, the pin and the copy.

### Name and icon

The pencil in **Settings › Devices**, or **Name and Icon…** in the device's actions, lets you choose how a device is shown in the menu, the menu bar, the Dock, the alerts and the widgets. Leave the name empty to follow the device's own, and choose **Auto** for the icon of its model. **Restore** goes back to both.

The device itself isn't renamed, and your other Macs keep showing its own name. AirPods have one name for the case and the earbuds; the icon applies to the case. Your Mac, and the devices of your other Macs, can't be changed here.

### Hide a device

In the device's actions:

- **Hide**: the device moves to the hidden section at the bottom of the menu. Click it there to show it again.
- **Block**: the device is ignored everywhere. Turn it on again in **Settings › Devices** (see [Settings](settings.md#devices)), where you can also block every new device.

## Order of the list

**Settings › Devices › Order**: by name, lowest battery first, highest battery first, or **My Order**, which you set by dragging the devices on that page. It applies to the menu, the Dock and the widgets. AirPods stay grouped with their case, an Apple Watch with its iPhone, an Apple Pencil with its iPad: the menu and the Dock window show them indented below it. Your Mac's own battery always stays at the top.

Devices that stop reporting are removed after 20 minutes (**Remove Offline Device**).

## Widgets

Add them from the macOS widget gallery (search for AirBattery Plus). Several widgets are available in small, medium and large sizes: lists of devices with or without percentages, and a widget for a single device.

On macOS 14 and later, two of them let you choose the devices: right-click the widget › **Edit Widget**.

- **Single device** (small): choose the device in the list. A widget set up before by typing a name keeps its device; the list then shows no device until you choose one.
- **Chosen devices** (medium, up to 4, and large, up to 8): add devices and put them in the order you want. Without a choice, the widget shows the first ones of the list.

When the app has just been opened, the widgets keep the last known levels until each device is read again, for 20 minutes at most. After that, a chosen device that isn't seen keeps its place, with "–" instead of its level. So does a device hidden in the menu, which the list no longer offers. A blocked device isn't shown, except in a widget set by typing its name, which keeps the name with "–". On macOS 12 and 13, choose the single device in **Settings › Widget › Single Device Widget**.

Widgets only update while the app is running. If one says AirBattery Plus is not running, launch the app.
