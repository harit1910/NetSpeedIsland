import SwiftUI

@main
struct NetSpeedIslandApp: App {
    @StateObject private var monitor = NetworkSpeedMonitor()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(monitor)
                .onChange(of: scenePhase) { newPhase in
                    switch newPhase {
                    case .active:
                        monitor.handleAppBecameActive()
                    case .background:
                        monitor.handleAppEnteredBackground()
                    default:
                        break
                    }
                }
        }
    }
}
