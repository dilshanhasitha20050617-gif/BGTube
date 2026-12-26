import SwiftUI

/// Top navigation bar featuring BG Tube's minimal mark, live playback pill, and info trigger.
struct HeaderBar: View {
    let playbackState: PlaybackState
    let onInfoTap: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(AppTheme.accentGradient)
                    .frame(width: 40, height: 40)
                    .shadow(color: AppTheme.accentPrimary.opacity(0.42), radius: 10, x: 0, y: 4)

                Image(systemName: "play.fill")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(.white)
                    .offset(x: 1)
            }
            .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 2) {
                Text(AppConstants.appName)
                    .font(.title3.weight(.bold))
                    .foregroundColor(AppTheme.textPrimary)

                Text("YouTube Companion Player")
                    .font(.caption)
                    .foregroundColor(AppTheme.textSecondary)
            }

            Spacer()

            if playbackState != .idle {
                StatusPill(state: playbackState)
                    .transition(.scale(scale: 0.88).combined(with: .opacity))
            }

            Button(action: onInfoTap) {
                Image(systemName: "info.circle")
                    .font(.system(size: 18, weight: .medium))
                    .foregroundColor(AppTheme.textSecondary)
                    .frame(width: 36, height: 36)
                    .background(Circle().fill(AppTheme.surface))
                    .overlay(Circle().strokeBorder(AppTheme.borderSubtle, lineWidth: 1))
            }
            .accessibilityLabel("Background playback information")
        }
        .animation(AppTheme.smoothSpring, value: playbackState)
    }
}
