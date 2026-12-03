import SwiftUI

@main
struct DataMeterApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var viewModel = UsageViewModel()

    var body: some Scene {
        MenuBarExtra {
            MenuBarRootView()
                .environmentObject(viewModel)
                .frame(width: 280)
        } label: {
            MenuBarLabel()
        }
        .menuBarExtraStyle(.window)

        Window("DataMeter", id: WindowPresence.dashboardID) {
            DashboardView()
                .environmentObject(viewModel)
                .frame(minWidth: 720, minHeight: 460)
        }
        // AppDelegate decides at launch: shown when opened by hand, not at login.
        .defaultLaunchBehavior(.suppressed)
        .restorationBehavior(.disabled)

        Settings {
            SettingsView()
        }
    }
}

private struct MenuBarLabel: View {
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        Image(systemName: "antenna.radiowaves.left.and.right")
            .accessibilityLabel("DataMeter")
            .onAppear {
                WindowPresence.shared.register { openWindow(id: WindowPresence.dashboardID) }
            }
    }
}
