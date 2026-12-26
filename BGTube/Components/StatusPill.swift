import SwiftUI

/// Compact animated status indicator for playback states.
struct StatusPill: View {
    let state: PlaybackState

    private var tintColor: Color {
        switch state {
        case .playing:
            return AppTheme.accentBright
        case .ready, .paused:
            return AppTheme.textSecondary
        case .loading, .buffering:
            return AppTheme.warning
        case .ended:
            return AppTheme.success
        case .error:
            return AppTheme.danger
        case .idle:
            return AppTheme.textTertiary
        }
    }

    var body: some View {
        HStack(spacing: 6) {
            Circle()
                .fill(tintColor)
                .frame(width: 6, height: 6)
                .shadow(color: state.isPlaying ? tintColor.opacity(0.85) : .clear, radius: 4)

            Text(state.statusLabel)
                .font(.caption2.weight(.semibold))
                .foregroundColor(tintColor)
                .lineLimit(1)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(
            Capsule(style: .continuous)
                .fill(tintColor.opacity(0.14))
        )
        .overlay(
            Capsule(style: .continuous)
                .strokeBorder(tintColor.opacity(0.28), lineWidth: 1)
        )
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Playback status: \(state.statusLabel)")
    }
}
