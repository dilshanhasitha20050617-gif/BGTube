import SwiftUI

/// Rounded playback transport card with Play/Pause hero button, skip controls, scrubber, and Lock Screen metadata info.
struct PlaybackControlsCard: View {
    @ObservedObject var controller: YouTubePlayerController
    @Environment(\.openURL) private var openURL

    @State private var isScrubbing = false
    @State private var scrubValue: TimeInterval = 0

    private var canControl: Bool {
        controller.currentVideo != nil && controller.playbackState.canControlPlayback
    }

    private var displayedTime: TimeInterval {
        isScrubbing ? scrubValue : controller.currentTime
    }

    var body: some View {
        VStack(spacing: 16) {
            // Video Metadata Header
            HStack(alignment: .top, spacing: 12) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(controller.currentVideo?.displayTitle ?? "No Video Loaded")
                        .font(.headline.weight(.semibold))
                        .foregroundColor(controller.currentVideo == nil ? AppTheme.textSecondary : AppTheme.textPrimary)
                        .lineLimit(2)

                    Text(controller.currentVideo?.displayAuthor ?? "Validate a YouTube URL to enable controls")
                        .font(.caption)
                        .foregroundColor(AppTheme.textSecondary)
                        .lineLimit(1)
                }

                Spacer(minLength: 8)

                if let video = controller.currentVideo {
                    Menu {
                        Button {
                            openURL(video.watchURL)
                        } label: {
                            Label("Open in YouTube", systemImage: "arrow.up.right.square")
                        }

                        Button {
                            controller.reloadCurrentVideo()
                        } label: {
                            Label("Reload Preview", systemImage: "arrow.clockwise")
                        }

                        Button(role: .destructive) {
                            controller.resetPlayer()
                        } label: {
                            Label("Clear Video", systemImage: "trash")
                        }
                    } label: {
                        Image(systemName: "ellipsis")
                            .font(.subheadline.weight(.semibold))
                            .foregroundColor(AppTheme.textSecondary)
                            .frame(width: 34, height: 34)
                            .background(Circle().fill(AppTheme.surfaceElevated))
                            .overlay(Circle().strokeBorder(AppTheme.borderSubtle, lineWidth: 1))
                    }
                    .accessibilityLabel("Video options")
                }
            }

            // Progress Scrubber
            VStack(spacing: 6) {
                Slider(
                    value: Binding(
                        get: {
                            guard controller.duration > 0 else { return 0 }
                            return min(max(0, displayedTime), controller.duration)
                        },
                        set: { newValue in
                            scrubValue = newValue
                        }
                    ),
                    in: 0...max(controller.duration, 1),
                    onEditingChanged: { editing in
                        isScrubbing = editing
                        if editing {
                            scrubValue = controller.currentTime
                        } else {
                            controller.seek(to: scrubValue)
                        }
                    }
                )
                .tint(AppTheme.accentPrimary)
                .disabled(!canControl || controller.duration <= 0)
                .accessibilityLabel("Playback position")

                HStack {
                    Text(TimeFormatter.format(displayedTime))
                        .font(.caption2.monospacedDigit())
                        .foregroundColor(AppTheme.textSecondary)

                    Spacer()

                    Text(controller.duration > 0 ? TimeFormatter.format(controller.duration) : "--:--")
                        .font(.caption2.monospacedDigit())
                        .foregroundColor(AppTheme.textSecondary)
                }
            }

            // Primary Transport Controls
            HStack(spacing: 22) {
                Button {
                    controller.toggleMute()
                } label: {
                    Image(systemName: controller.isMuted ? "speaker.slash.fill" : "speaker.wave.2.fill")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(controller.isMuted ? AppTheme.accentBright : AppTheme.textSecondary)
                }
                .buttonStyle(CircularControlButtonStyle(diameter: 44, isHighlighted: controller.isMuted))
                .disabled(controller.currentVideo == nil)
                .opacity(controller.currentVideo == nil ? 0.45 : 1)
                .accessibilityLabel(controller.isMuted ? "Unmute audio" : "Mute audio")

                Button {
                    controller.skipBackward()
                } label: {
                    Image(systemName: "gobackward.10")
                        .font(.system(size: 19, weight: .semibold))
                        .foregroundColor(AppTheme.textPrimary)
                }
                .buttonStyle(CircularControlButtonStyle(diameter: 50))
                .disabled(!canControl)
                .opacity(canControl ? 1 : 0.45)
                .accessibilityLabel("Skip back 10 seconds")

                // Play / Pause Hero Button
                Button {
                    controller.togglePlayPause()
                } label: {
                    ZStack {
                        Circle()
                            .fill(
                                canControl
                                    ? AnyShapeStyle(AppTheme.heroButtonGradient)
                                    : AnyShapeStyle(AppTheme.surfaceElevated)
                            )
                            .frame(width: 72, height: 72)
                            .shadow(
                                color: canControl ? AppTheme.accentPrimary.opacity(0.45) : .clear,
                                radius: 18,
                                x: 0,
                                y: 8
                            )

                        if controller.playbackState.isLoadingOrBuffering {
                            ProgressView()
                                .progressViewStyle(.circular)
                                .tint(.white)
                        } else {
                            Image(systemName: controller.playbackState.isPlaying ? "pause.fill" : "play.fill")
                                .font(.system(size: 26, weight: .bold))
                                .foregroundColor(.white.opacity(canControl ? 1 : 0.45))
                                .offset(x: controller.playbackState.isPlaying ? 0 : 2)
                        }
                    }
                }
                .buttonStyle(.plain)
                .disabled(!canControl)
                .scaleEffect(controller.playbackState.isPlaying ? 1.03 : 1.0)
                .animation(AppTheme.smoothSpring, value: controller.playbackState.isPlaying)
                .accessibilityLabel(controller.playbackState.isPlaying ? "Pause video" : "Play video")

                Button {
                    controller.skipForward()
                } label: {
                    Image(systemName: "goforward.10")
                        .font(.system(size: 19, weight: .semibold))
                        .foregroundColor(AppTheme.textPrimary)
                }
                .buttonStyle(CircularControlButtonStyle(diameter: 50))
                .disabled(!canControl)
                .opacity(canControl ? 1 : 0.45)
                .accessibilityLabel("Skip forward 10 seconds")

                if let video = controller.currentVideo {
                    Button {
                        openURL(video.watchURL)
                    } label: {
                        Image(systemName: "arrow.up.right")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(AppTheme.textSecondary)
                    }
                    .buttonStyle(CircularControlButtonStyle(diameter: 44))
                    .accessibilityLabel("Open video in YouTube app")
                } else {
                    Color.clear
                        .frame(width: 44, height: 44)
                        .accessibilityHidden(true)
                }
            }
            .frame(maxWidth: .infinity)

            // Honest Background Playback Notice
            if let notice = controller.lastBackgroundNotice {
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "moon.zzz.fill")
                        .font(.caption)
                        .foregroundColor(AppTheme.accentBright)
                        .padding(.top, 1)

                    Text(notice)
                        .font(.caption)
                        .foregroundColor(AppTheme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)

                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .background(
                    RoundedRectangle(cornerRadius: AppTheme.cornerRadiusSM, style: .continuous)
                        .fill(AppTheme.accentSubtle)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: AppTheme.cornerRadiusSM, style: .continuous)
                        .strokeBorder(AppTheme.accentPrimary.opacity(0.28), lineWidth: 1)
                )
                .transition(.opacity.combined(with: .move(edge: .bottom)))
            }
        }
        .obsidianCard(cornerRadius: AppTheme.cornerRadiusXL, padding: 18)
        .animation(AppTheme.smoothSpring, value: controller.lastBackgroundNotice)
        .animation(AppTheme.smoothSpring, value: controller.currentVideo?.title)
    }
}
