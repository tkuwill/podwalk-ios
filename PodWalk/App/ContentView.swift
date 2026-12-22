import SwiftUI

struct ContentView: View {
    @StateObject private var musicManager = AppleMusicManager()
    @StateObject private var settings = AppSettings()
    @State private var showPermissionsSheet = false
    @State private var didCheckInitialAuth = false

    var body: some View {
        ZStack {
            switch settings.playerMode {
            case .ipod:
                IPodView(
                    musicManager: musicManager,
                    settings: settings,
                    onOpenPermissions: { showPermissionsSheet = true }
                )
                .transition(.opacity)

            case .walkman:
                WalkmanView(
                    musicManager: musicManager,
                    settings: settings,
                    onOpenPermissions: { showPermissionsSheet = true }
                )
                .transition(.opacity)

            case .walkmanDigital:
                WalkmanE463View(
                    musicManager: musicManager,
                    settings: settings,
                    onOpenPermissions: { showPermissionsSheet = true }
                )
                .transition(.opacity)
            }
        }
        .preferredColorScheme(settings.playerMode == .ipod && settings.ipodChassis == .silver ? .light : .dark)
        .onChange(of: settings.playerMode) { newMode in
            if newMode != .walkmanDigital {
                musicManager.restorePreMoodTrackAndPlayIfNeeded()
            }
        }
        .sheet(isPresented: $showPermissionsSheet) {
            PermissionOnboardingView(musicManager: musicManager, settings: settings)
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
