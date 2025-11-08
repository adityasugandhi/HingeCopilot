import SwiftUI

@main
struct HingeCopilotApp: App {
    @StateObject private var appState = AppState()

    init() {
        // Request necessary permissions on launch
        PermissionsManager.shared.checkAllPermissions()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(appState)
                .frame(minWidth: 1000, minHeight: 700)
        }
        .defaultSize(width: 1200, height: 800)
    }
}
