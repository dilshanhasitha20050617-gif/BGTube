import SwiftUI

/// Modal sheet clearly explaining BG Tube's official YouTube integration and playback limits.
struct BackgroundInfoSheet: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ZStack {
                AppTheme.background.ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 16) {
                        infoRow(
                            icon: "play.tv.fill",
                            title: "Official YouTube Embed",
                            detail: "Videos play directly inside YouTube's official IFrame Player API within WKWebView. BG Tube never extracts raw media streams or bypasses DRM."
                        )

                        infoRow(
                            icon: "speaker.wave.2.fill",
                            title: "Background Audio Limits",
                            detail: "BG Tube configures iOS's playback AVAudioSession and Background Modes (Audio). However, YouTube's embedded player and iOS may pause playback when the app enters the background or the device locks. BG Tube does not bypass those restrictions."
                        )

                        infoRow(
                            icon: "lock.iphone",
                            title: "Lock Screen Controls",
                            detail: "Now Playing metadata (title, channel, thumbnail, progress) and remote Play/Pause/Seek commands are published through MPNowPlayingInfoCenter and MPRemoteCommandCenter whenever iOS permits active media routing."
                        )

                        infoRow(
                            icon: "shield.checkered",
                            title: "Embed Configuration (Error 153)",
                            detail: "YouTube requires a valid HTTPS referrer header for embedded playback. Before releasing, replace AppConstants.embedOrigin in Xcode with an HTTPS domain you own."
                        )
                    }
                    .padding(18)
                }
            }
            .navigationTitle("Playback & Compliance")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        dismiss()
                    }
                    .fontWeight(.semibold)
                    .foregroundColor(AppTheme.accentBright)
                }
            }
            .toolbarBackground(AppTheme.background, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
        }
        .preferredColorScheme(.dark)
    }

    private func infoRow(icon: String, title: String, detail: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .fill(AppTheme.accentSubtle)
                    .frame(width: 38, height: 38)

                Image(systemName: icon)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(AppTheme.accentBright)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(AppTheme.textPrimary)

                Text(detail)
                    .font(.caption)
                    .foregroundColor(AppTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .obsidianCard(cornerRadius: AppTheme.cornerRadiusLG, padding: 14)
    }
}
