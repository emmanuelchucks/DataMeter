import AppKit
import SwiftUI

/// DataMeter lives in the menu bar. It shows in the Dock and the app switcher
/// only while one of its windows (dashboard, Settings) is open or minimized.
@MainActor
final class WindowPresence {
    static let shared = WindowPresence()
    static let dashboardID = "dashboard"

    private var openDashboardAction: (() -> Void)?
    private var dashboardRequested = false

    func start() {
        let center = NotificationCenter.default
        let names: [Notification.Name] = [
            NSWindow.didBecomeKeyNotification,
            NSWindow.didBecomeMainNotification,
            NSWindow.didChangeOcclusionStateNotification,
            NSWindow.willCloseNotification,
            NSWindow.didMiniaturizeNotification,
            NSWindow.didDeminiaturizeNotification,
        ]
        for name in names {
            center.addObserver(forName: name, object: nil, queue: .main) { _ in
                MainActor.assumeIsolated { WindowPresence.shared.refresh() }
            }
        }
    }

    /// Re-checks on the next run loop pass, so a closing window has left the list and an
    /// opening one is in it. Window views also call this on appear: a window SwiftUI shows
    /// behind another app's posts none of the notifications above.
    func refresh() {
        DispatchQueue.main.async { MainActor.assumeIsolated { self.updateActivationPolicy() } }
    }

    /// Called by the menu bar label, which SwiftUI creates at launch.
    func register(openDashboard: @escaping () -> Void) {
        openDashboardAction = openDashboard
        if dashboardRequested {
            dashboardRequested = false
            showDashboard()
        }
    }

    func showDashboard() {
        guard let openDashboardAction else {
            dashboardRequested = true
            return
        }
        openDashboardAction()
        NSApp.activate()
    }

    func showSettings(_ openSettings: OpenSettingsAction) {
        openSettings()
        NSApp.activate()
    }

    private func updateActivationPolicy() {
        let hasAppWindow = NSApp.windows.contains { window in
            !(window is NSPanel)
                && window.styleMask.contains(.titled)
                && (window.isVisible || window.isMiniaturized)
        }
        let policy: NSApplication.ActivationPolicy = hasAppWindow ? .regular : .accessory
        guard NSApp.activationPolicy() != policy else { return }
        NSApp.setActivationPolicy(policy)
        if policy == .regular { NSApp.activate() }
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        MainActor.assumeIsolated {
            WindowPresence.shared.start()
            // Launched at login: stay in the menu bar. Opened by hand: show the dashboard.
            if !Self.wasLaunchedAtLogin {
                WindowPresence.shared.showDashboard()
            }
        }
    }

    /// Opening DataMeter again from Finder or Spotlight while it runs.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if !flag {
            MainActor.assumeIsolated { WindowPresence.shared.showDashboard() }
        }
        return true
    }

    /// Only valid during applicationDidFinishLaunching, while the open event is current.
    private static var wasLaunchedAtLogin: Bool {
        let event = NSAppleEventManager.shared().currentAppleEvent
        return event?.eventID == kAEOpenApplication
            && event?.paramDescriptor(forKeyword: keyAEPropData)?.enumCodeValue == keyAELaunchedAsLogInItem
    }
}
