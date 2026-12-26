import SwiftUI

@main
struct BGTubeApp: App {
    @StateObject private var playerController = YouTubePlayerController()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            ContentView(controller: playerController)
                .preferredColorScheme(.dark)
                .tint(AppTheme.accentPrimary)
        }
        .onChange(of: scenePhase) { newPhase in
            playerController.handleScenePhaseChange(newPhase)
        }
    }
}
