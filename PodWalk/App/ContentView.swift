import SwiftUI

struct ContentView: View {
    @StateObject private var musicManager = AppleMusicManager()
    @StateObject private var settings = AppSettings()
    @State private var showPermissionsSheet = false
    @State private var didCheckInitialAuth = false

    var body: some View {
        ZStack {
            if settings.playerMode == .ipod {
                IPodView(
                    musicManager: musicManager,
                    settings: settings,
                    onOpenPermissions: { showPermissionsSheet = true }
                )
                .transition(.opacity)
            } else {
                WalkmanView(
                    musicManager: musicManager,
                    settings: settings,
                    onOpenPermissions: { showPermissionsSheet = true }
                )
                .transition(.opacity)
            }
        }
        .preferredColorScheme(settings.playerMode == .ipod && settings.ipodChassis == .silver ? .light : .dark)
        .sheet(isPresented: $showPermissionsSheet) {
            PermissionOnboardingView(musicManager: musicManager)
        }
        .onAppear {
            if !didCheckInitialAuth {
                didCheckInitialAuth = true
                if musicManager.authState == .notDetermined {
                    showPermissionsSheet = true
                }
            }
        }
    }
}
