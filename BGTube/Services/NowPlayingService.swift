import Foundation
import MediaPlayer
import UIKit

/// Integrates with iOS Lock Screen and Control Center media controls
/// via `MPNowPlayingInfoCenter` and `MPRemoteCommandCenter`.
///
/// Controls appear and function whenever iOS and the active YouTube embedded
/// playback session permit media control routing.
@MainActor
final class NowPlayingService {
    struct CommandHandlers {
        var onPlay: () -> Void
        var onPause: () -> Void
        var onTogglePlayPause: () -> Void
        var onSkipForward: (TimeInterval) -> Void
        var onSkipBackward: (TimeInterval) -> Void
        var onSeek: (TimeInterval) -> Void
    }

    private var cachedArtworkVideoID: String?
    private var cachedArtwork: MPMediaItemArtwork?
    private var artworkTask: Task<Void, Never>?
    private var isConfigured = false

    private var commandTargets: [(MPRemoteCommand, Any)] = []

    deinit {
        artworkTask?.cancel()
    }

    /// Registers Lock Screen and Control Center command handlers.
    func configureRemoteCommands(handlers: CommandHandlers) {
        guard !isConfigured else { return }
        isConfigured = true

        let commandCenter = MPRemoteCommandCenter.shared()

        commandCenter.playCommand.isEnabled = true
        let playTarget = commandCenter.playCommand.addTarget { _ in
            Task { @MainActor in handlers.onPlay() }
            return .success
        }
        commandTargets.append((commandCenter.playCommand, playTarget))

        commandCenter.pauseCommand.isEnabled = true
        let pauseTarget = commandCenter.pauseCommand.addTarget { _ in
            Task { @MainActor in handlers.onPause() }
            return .success
        }
        commandTargets.append((commandCenter.pauseCommand, pauseTarget))

        commandCenter.togglePlayPauseCommand.isEnabled = true
        let toggleTarget = commandCenter.togglePlayPauseCommand.addTarget { _ in
            Task { @MainActor in handlers.onTogglePlayPause() }
            return .success
        }
        commandTargets.append((commandCenter.togglePlayPauseCommand, toggleTarget))

        let interval = NSNumber(value: AppConstants.skipIntervalSeconds)

        commandCenter.skipForwardCommand.isEnabled = true
        commandCenter.skipForwardCommand.preferredIntervals = [interval]
        let forwardTarget = commandCenter.skipForwardCommand.addTarget { event in
            let seconds = (event as? MPSkipIntervalCommandEvent)?.interval ?? AppConstants.skipIntervalSeconds
            Task { @MainActor in handlers.onSkipForward(seconds) }
            return .success
        }
        commandTargets.append((commandCenter.skipForwardCommand, forwardTarget))

        commandCenter.skipBackwardCommand.isEnabled = true
        commandCenter.skipBackwardCommand.preferredIntervals = [interval]
        let backwardTarget = commandCenter.skipBackwardCommand.addTarget { event in
            let seconds = (event as? MPSkipIntervalCommandEvent)?.interval ?? AppConstants.skipIntervalSeconds
            Task { @MainActor in handlers.onSkipBackward(seconds) }
            return .success
        }
        commandTargets.append((commandCenter.skipBackwardCommand, backwardTarget))

        commandCenter.changePlaybackPositionCommand.isEnabled = true
        let seekTarget = commandCenter.changePlaybackPositionCommand.addTarget { event in
            guard let positionEvent = event as? MPChangePlaybackPositionCommandEvent else {
                return .commandFailed
            }
            let targetTime = positionEvent.positionTime
            Task { @MainActor in handlers.onSeek(targetTime) }
            return .success
        }
        commandTargets.append((commandCenter.changePlaybackPositionCommand, seekTarget))

        // Disable unsupported track-navigation commands for single-URL mode.
        commandCenter.nextTrackCommand.isEnabled = false
        commandCenter.previousTrackCommand.isEnabled = false
    }

    /// Removes registered remote command targets.
    func tearDown() {
        artworkTask?.cancel()
        artworkTask = nil
        for (command, target) in commandTargets {
            command.removeTarget(target)
        }
        commandTargets.removeAll()
        isConfigured = false
        clearNowPlayingInfo()
    }

    /// Updates Lock Screen metadata and playback progress.
    func updateNowPlaying(
        video: YouTubeVideo,
        elapsedTime: TimeInterval,
        duration: TimeInterval,
        isPlaying: Bool
    ) {
        var info = MPNowPlayingInfoCenter.default().nowPlayingInfo ?? [String: Any]()
        info[MPMediaItemPropertyTitle] = video.displayTitle
        info[MPMediaItemPropertyArtist] = video.displayAuthor
        info[MPMediaItemPropertyMediaType] = MPMediaType.anyAudio.rawValue
        info[MPNowPlayingInfoPropertyElapsedPlaybackTime] = max(0, elapsedTime)
        info[MPNowPlayingInfoPropertyPlaybackRate] = isPlaying ? 1.0 : 0.0
        info[MPNowPlayingInfoPropertyDefaultPlaybackRate] = 1.0

        if duration.isFinite && duration > 0 {
            info[MPMediaItemPropertyPlaybackDuration] = duration
        }

        if cachedArtworkVideoID == video.id, let cachedArtwork {
            info[MPMediaItemPropertyArtwork] = cachedArtwork
        } else {
            info.removeValue(forKey: MPMediaItemPropertyArtwork)
            fetchArtworkIfNeeded(for: video)
        }

        MPNowPlayingInfoCenter.default().nowPlayingInfo = info
    }

    /// Clears Lock Screen metadata when playback ends or the video is cleared.
    func clearNowPlayingInfo() {
        artworkTask?.cancel()
        artworkTask = nil
        cachedArtworkVideoID = nil
        cachedArtwork = nil
        MPNowPlayingInfoCenter.default().nowPlayingInfo = nil
    }

    // MARK: - Thumbnail Artwork

    private func fetchArtworkIfNeeded(for video: YouTubeVideo) {
        guard cachedArtworkVideoID != video.id, let thumbnailURL = video.thumbnailURL else {
            return
        }

        artworkTask?.cancel()
        let videoID = video.id

        artworkTask = Task { [weak self] in
            do {
                let (data, response) = try await URLSession.shared.data(from: thumbnailURL)
                guard !Task.isCancelled,
                      let httpResponse = response as? HTTPURLResponse,
                      (200...299).contains(httpResponse.statusCode),
                      let image = UIImage(data: data) else {
                    return
                }

                let artwork = MPMediaItemArtwork(boundsSize: image.size) { _ in image }

                await MainActor.run {
                    guard let self else { return }
                    self.cachedArtworkVideoID = videoID
                    self.cachedArtwork = artwork
                    if var currentInfo = MPNowPlayingInfoCenter.default().nowPlayingInfo {
                        currentInfo[MPMediaItemPropertyArtwork] = artwork
                        MPNowPlayingInfoCenter.default().nowPlayingInfo = currentInfo
                    }
                }
            } catch {
                // Thumbnail artwork is optional; ignore transient fetch errors.
            }
        }
    }
}
