import SwiftUI

/// Rounded 16:9 viewport hosting the embedded YouTube preview with idle, loading, and error states.
struct PlayerContainerView: View {
    @ObservedObject var controller: YouTubePlayerController
    @Environment(\.openURL) private var openURL

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: AppTheme.cornerRadiusXL, style: .continuous)
                .fill(Color.black)

            if let video = controller.currentVideo {
                YouTubeWebView(
                    video: video,
                    reloadToken: controller.reloadToken,
                    controller: controller
                )
                .id("\(video.id)-\(video.startSeconds ?? 0)-\(controller.reloadToken)")
                .opacity(errorState == nil ? 1 : 0)

                if case .loading = controller.playbackState {
                    loadingOverlay
                } else if let error = errorState {
                    errorOverlay(error: error, video: video)
                }
            } else {
                emptyStateOverlay
            }
        }
        .aspectRatio(16.0 / 9.0, contentMode: .fit)
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.cornerRadiusXL, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: AppTheme.cornerRadiusXL, style: .continuous)
                .strokeBorder(
                    controller.playbackState.isPlaying
                        ? AppTheme.accentPrimary.opacity(0.65)
                        : AppTheme.borderSubtle,
                    lineWidth: controller.playbackState.isPlaying ? 1.5 : 1
                )
        )
        .shadow(
            color: controller.playbackState.isPlaying
                ? AppTheme.accentPrimary.opacity(0.28)
                : Color.black.opacity(0.5),
            radius: controller.playbackState.isPlaying ? 26 : 14,
            x: 0,
            y: 10
        )
        .animation(AppTheme.smoothSpring, value: controller.playbackState)
        .animation(AppTheme.smoothSpring, value: controller.currentVideo?.id)
    }

    private var errorState: PlayerError? {
        if case let .error(error) = controller.playbackState {
            return error
        }
        return nil
    }

    private var emptyStateOverlay: some View {
        ZStack {
            RadialGradient(
                colors: [AppTheme.accentPrimary.opacity(0.20), Color.clear],
                center: .center,
                startRadius: 8,
                endRadius: 170
            )

            VStack(spacing: 12) {
                ZStack {
                    Circle()
                        .fill(AppTheme.surfaceElevated)
                        .frame(width: 60, height: 60)
                        .overlay(
                            Circle()
                                .strokeBorder(AppTheme.accentPrimary.opacity(0.35), lineWidth: 1)
                        )

                    Image(systemName: "play.rectangle.fill")
                        .font(.system(size: 24))
                        .foregroundStyle(AppTheme.accentGradient)
                }

                VStack(spacing: 4) {
                    Text("Ready for Playback")
                        .font(.headline.weight(.semibold))
                        .foregroundColor(AppTheme.textPrimary)

                    Text("Paste a YouTube link above to load the official embedded preview.")
                        .font(.caption)
                        .foregroundColor(AppTheme.textSecondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 24)
                }
            }
        }
    }

    private var loadingOverlay: some View {
        ZStack {
            Color.black.opacity(0.76)

            VStack(spacing: 12) {
                ProgressView()
                    .progressViewStyle(.circular)
                    .tint(AppTheme.accentBright)
                    .scaleEffect(1.15)

                Text("Loading YouTube player…")
                    .font(.caption.weight(.medium))
                    .foregroundColor(AppTheme.textSecondary)
            }
        }
        .transition(.opacity)
    }

    private func errorOverlay(error: PlayerError, video: YouTubeVideo) -> some View {
        ZStack {
            Color.black.opacity(0.94)

            VStack(spacing: 10) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.system(size: 24))
                    .foregroundColor(AppTheme.danger)

                Text(error.title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(AppTheme.textPrimary)

                Text(error.message)
                    .font(.caption2)
                    .foregroundColor(AppTheme.textSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 18)

                HStack(spacing: 10) {
                    Button {
                        controller.reloadCurrentVideo()
                    } label: {
                        Label("Retry", systemImage: "arrow.clockwise")
                            .font(.caption.weight(.semibold))
                    }
                    .buttonStyle(ObsidianSecondaryButtonStyle())

                    Button {
                        openURL(video.watchURL)
                    } label: {
                        Label("Open in YouTube", systemImage: "arrow.up.right")
                            .font(.caption.weight(.semibold))
                    }
                    .buttonStyle(PurplePrimaryButtonStyle())
                }
                .padding(.top, 2)
            }
            .padding(14)
        }
        .transition(.opacity)
    }
}
