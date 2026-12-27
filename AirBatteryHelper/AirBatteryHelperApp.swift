//
//  AirBatteryHelperApp.swift
//  AirBatteryHelper
//
//  Created by apple on 2024/2/21.
//

import Cocoa

class HelperAppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ aNotification: Notification) {
        let runningApps = NSWorkspace.shared.runningApplications
        let isRunning = runningApps.contains {
            $0.bundleIdentifier == AppIdentifiers.app
        }
        
        if isRunning {
            quit()
        } else {
            var path = Bundle.main.bundleURL
            for _ in 1...4 {
                path = path.deletingLastPathComponent()
            }
            NSWorkspace.shared.openApplication(at: path, configuration: NSWorkspace.OpenConfiguration(), completionHandler: { _, error in
                if let error = error {
                    Log.app.error("Couldn't open the app from the login helper: \(error.localizedDescription, privacy: .public)")
                }
                DispatchQueue.main.async { self.quit() }
            })
        }
    }

    /// The helper's work ends once the app is open. launchd starts it again when it doesn't exit
    /// normally (KeepAlive, SuccessfulExit = false): left running, a helper killed with the app
    /// (Activity Monitor) came back and reopened the app. macOS 12 keeps it running:
    /// LoginItem.isEnabled relies on it there.
    private func quit() {
        if #available(macOS 13.0, *) { NSApp.terminate(nil) }
    }
}
