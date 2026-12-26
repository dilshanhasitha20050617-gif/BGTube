import SwiftUI

/// Compact compliance and capability card summarizing audio session & Lock Screen support.
struct SystemAudioStatusCard: View {
    let isSessionActive: Bool
    let onLearnMore: () -> Void

    var body: some View {
        Button(action: onLearnMore) {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(AppTheme.accentSubtle)
                        .frame(width: 40, height: 40)

                    Image(systemName: "waveform")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundColor(AppTheme.accentBright)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text("Lock Screen & Background Audio")
                        .font(.subheadline.weight(.semibold))
                        .foregroundColor(AppTheme.textPrimary)

                    Text(
                        isSessionActive
                            ? "iOS audio session active • Permitted playback only"
                            : "Enabled where permitted by YouTube and iOS"
                    )
                    .font(.caption)
                    .foregroundColor(AppTheme.textSecondary)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundColor(AppTheme.textTertiary)
            }
            .obsidianCard(cornerRadius: AppTheme.cornerRadiusLG, padding: 14)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Lock Screen and Background Audio details")
    }
}
