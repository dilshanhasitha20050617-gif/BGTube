import SwiftUI

/// Root interface for BG Tube, tailored for iPhone 12's Super Retina XDR OLED display.
struct ContentView: View {
    @ObservedObject var controller: YouTubePlayerController
    @FocusState private var isURLFieldFocused: Bool
    @State private var showBackgroundInfo = false

    var body: some View {
        ZStack(alignment: .top) {
            // Pure OLED dark black backdrop with subtle top purple ambient wash.
            AppTheme.background.ignoresSafeArea()

            RadialGradient(
                colors: [
                    AppTheme.accentDeep.opacity(0.26),
                    AppTheme.accentPrimary.opacity(0.08),
                    Color.clear
                ],
                center: .top,
                startRadius: 20,
                endRadius: 360
            )
            .ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 16) {
                    HeaderBar(
                        playbackState: controller.playbackState,
                        onInfoTap: {
                            Haptics.lightImpact()
                            showBackgroundInfo = true
                        }
                    )
                    .padding(.top, 8)

                    URLInputCard(
                        urlInput: $controller.urlInput,
                        validationState: controller.validationState,
                        pasteNotice: controller.pasteNotice,
                        isInputFocused: $isURLFieldFocused,
                        onPaste: controller.pasteFromClipboard,
                        onClear: controller.clearInput,
                        onLoad: controller.loadEnteredURL
                    )

                    PlayerContainerView(controller: controller)

                    PlaybackControlsCard(controller: controller)

                    SystemAudioStatusCard(
                        isSessionActive: controller.audioSessionManager.isSessionActive,
                        onLearnMore: {
                            Haptics.lightImpact()
                            showBackgroundInfo = true
                        }
                    )

                    Text("Powered by the official YouTube IFrame Player API.\nRespects all YouTube playback, DRM, and iOS policies.")
                        .font(.caption2)
                        .foregroundColor(AppTheme.textTertiary)
                        .multilineTextAlignment(.center)
                        .padding(.top, 2)
                        .padding(.bottom, 18)
                }
                .padding(.horizontal, AppTheme.horizontalPadding)
                .frame(maxWidth: 520)
                .frame(maxWidth: .infinity)
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .onTapGesture {
            if isURLFieldFocused {
                isURLFieldFocused = false
            }
        }
        .sheet(isPresented: $showBackgroundInfo) {
            BackgroundInfoSheet()
        }
    }
}

#if DEBUG
struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView(controller: YouTubePlayerController())
            .previewDevice("iPhone 12")
            .preferredColorScheme(.dark)
    }
}
#endif
