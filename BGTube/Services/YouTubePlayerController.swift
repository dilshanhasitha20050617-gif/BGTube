import Foundation
import SwiftUI
import UIKit
import WebKit

/// Central view model coordinating URL validation, the official YouTube IFrame player,
/// `AVAudioSession`, and Lock Screen `MPNowPlayingInfoCenter` / `MPRemoteCommandCenter`.
@MainActor
final class YouTubePlayerController: ObservableObject {
    // MARK: - Input & Validation
    @Published var urlInput: String = "" {
        didSet {
            if urlInput != oldValue {
                validationState = YouTubeURLParser.validate(urlInput)
                pasteNotice = nil
            }
        }
    }
    @Published private(set) var validationState: URLValidationState = .empty
    @Published private(set) var pasteNotice: String?

    // MARK: - Active Video & Playback State
    @Published private(set) var currentVideo: YouTubeVideo?
    @Published private(set) var playbackState: PlaybackState = .idle
    @Published private(set) var currentTime: TimeInterval = 0
    @Published private(set) var duration: TimeInterval = 0
    @Published private(set) var isMuted: Bool = false
    @Published private(set) var isPlayerReady: Bool = false
    @Published private(set) var lastBackgroundNotice: String?

    /// Incremented whenever the user explicitly reloads the active video.
    @Published private(set) var reloadToken: Int = 0

    // MARK: - Dependencies
    let audioSessionManager = AudioSessionManager()
    private let nowPlayingService = NowPlayingService()

    private weak var webView: WKWebView?
    private var metadataTask: Task<Void, Never>?
    private var wasPlayingBeforeBackground = false

    init() {
        audioSessionManager.configureSession()
        wireAudioSessionCallbacks()
        configureRemoteCommands()
    }

    // MARK: - WKWebView Attachment

    func attachWebView(_ webView: WKWebView) {
        self.webView = webView
    }

    func detachWebView() {
        self.webView = nil
        self.isPlayerReady = false
    }

    // MARK: - URL Actions

    /// Reads a string from the iOS pasteboard, validates it, and provides clear feedback.
    func pasteFromClipboard() {
        guard let clipboardString = UIPasteboard.general.string?
            .trimmingCharacters(in: .whitespacesAndNewlines),
              !clipboardString.isEmpty else {
            pasteNotice = "Clipboard is empty"
            Haptics.warning()
            return
        }

        urlInput = clipboardString
        let state = YouTubeURLParser.validate(clipboardString)
        validationState = state

        switch state {
        case .valid:
            pasteNotice = "Valid YouTube link pasted"
            Haptics.success()
        case .invalid:
            pasteNotice = "Clipboard text isn't a valid YouTube video URL"
            Haptics.warning()
        case .empty:
            pasteNotice = "Clipboard is empty"
            Haptics.warning()
        }
    }

    /// Clears the URL field and resets validation.
    func clearInput() {
        urlInput = ""
        validationState = .empty
        pasteNotice = nil
        Haptics.lightImpact()
    }

    /// Validates and loads the URL currently entered in `urlInput`.
    func loadEnteredURL() {
        let state = YouTubeURLParser.validate(urlInput)
        validationState = state

        guard case let .valid(video) = state else {
            Haptics.error()
            return
        }

        loadVideo(video)
    }

    /// Loads a validated `YouTubeVideo` into the official YouTube IFrame player.
    func loadVideo(_ video: YouTubeVideo) {
        Haptics.mediumImpact()
        lastBackgroundNotice = nil
        currentTime = TimeInterval(video.startSeconds ?? 0)
        duration = 0
        isPlayerReady = false
        playbackState = .loading

        // If reloading the exact same video, bump reloadToken so the WebView refreshes cleanly.
        if currentVideo?.id == video.id && currentVideo?.startSeconds == video.startSeconds {
            reloadToken += 1
        }
        currentVideo = video
        fetchMetadata(for: video)
    }

    /// Reloads the active video (useful after a network hiccup or configuration change).
    func reloadCurrentVideo() {
        guard let video = currentVideo else { return }
        lastBackgroundNotice = nil
        isPlayerReady = false
        playbackState = .loading
        reloadToken += 1
        fetchMetadata(for: video)
    }

    /// Resets the player back to the empty welcome state.
    func resetPlayer() {
        metadataTask?.cancel()
        pause()
        currentVideo = nil
        isPlayerReady = false
        currentTime = 0
        duration = 0
        lastBackgroundNotice = nil
        playbackState = .idle
        nowPlayingService.clearNowPlayingInfo()
        audioSessionManager.deactivateSession()
        Haptics.lightImpact()
    }

    // MARK: - Playback Controls

    func togglePlayPause() {
        if playbackState.isPlaying {
            pause()
        } else {
            play()
        }
    }

    func play() {
        guard currentVideo != nil else { return }
        audioSessionManager.activateSession()
        evaluatePlayerCommand("window.bgTubePlayer && window.bgTubePlayer.play();")
        Haptics.lightImpact()
    }

    func pause() {
        evaluatePlayerCommand("window.bgTubePlayer && window.bgTubePlayer.pause();")
        Haptics.lightImpact()
    }

    func seek(to seconds: TimeInterval) {
        guard currentVideo != nil else { return }
        let clamped: TimeInterval
        if duration > 0 {
            clamped = min(max(0, seconds), duration)
        } else {
            clamped = max(0, seconds)
        }
        currentTime = clamped
        evaluatePlayerCommand("window.bgTubePlayer && window.bgTubePlayer.seekTo(\(clamped));")
        syncNowPlaying()
    }

    func skipForward(by seconds: TimeInterval = AppConstants.skipIntervalSeconds) {
        seek(to: currentTime + seconds)
        Haptics.lightImpact()
    }

    func skipBackward(by seconds: TimeInterval = AppConstants.skipIntervalSeconds) {
        seek(to: currentTime - seconds)
        Haptics.lightImpact()
    }

    func toggleMute() {
        isMuted.toggle()
        let command = isMuted
            ? "window.bgTubePlayer && window.bgTubePlayer.mute();"
            : "window.bgTubePlayer && window.bgTubePlayer.unMute();"
        evaluatePlayerCommand(command)
        Haptics.lightImpact()
    }

    // MARK: - Official IFrame Player Events

    func handlePlayerReady() {
        isPlayerReady = true
        if case .loading = playbackState {
            playbackState = .ready
        }
        if isMuted {
            evaluatePlayerCommand("window.bgTubePlayer && window.bgTubePlayer.mute();")
        }
        syncNowPlaying()
    }

    /// Maps YouTube IFrame Player API numeric states:
    /// -1: unstarted, 0: ended, 1: playing, 2: paused, 3: buffering, 5: cued
    func handlePlayerStateChange(_ rawState: Int) {
        switch rawState {
        case -1:
            if currentVideo != nil && !isPlayerReady {
                playbackState = .loading
            }
        case 0:
            playbackState = .ended
            audioSessionManager.deactivateSession()
        case 1:
            playbackState = .playing
            lastBackgroundNotice = nil
            audioSessionManager.activateSession()
        case 2:
            playbackState = .paused
        case 3:
            playbackState = .buffering
        case 5:
            playbackState = .ready
        default:
            break
        }
        syncNowPlaying()
    }

    func handleProgressUpdate(currentTime: TimeInterval, duration: TimeInterval) {
        if currentTime.isFinite && currentTime >= 0 {
            self.currentTime = currentTime
        }
        if duration.isFinite && duration > 0 {
            self.duration = duration
        }
        syncNowPlaying()
    }

    func handlePlayerVideoMetadata(title: String?, author: String?) {
        guard var video = currentVideo else { return }
        var didChange = false

        if let title = title?.trimmingCharacters(in: .whitespacesAndNewlines),
           !title.isEmpty,
           video.title != title {
            video.title = title
            didChange = true
        }
        if let author = author?.trimmingCharacters(in: .whitespacesAndNewlines),
           !author.isEmpty,
           video.authorName != author {
            video.authorName = author
            didChange = true
        }

        if didChange {
            currentVideo = video
            syncNowPlaying()
        }
    }

    func handleYouTubeError(code: Int) {
        playbackState = .error(PlayerError.fromYouTubeCode(code))
        nowPlayingService.clearNowPlayingInfo()
        audioSessionManager.deactivateSession()
        Haptics.error()
    }

    func handleWebViewLoadFailure() {
        playbackState = .error(.networkFailure)
        Haptics.error()
    }

    // MARK: - Scene Lifecycle (Honest & Compliant)

    /// Tracks background/foreground transitions without injecting any bypass logic.
    func handleScenePhaseChange(_ phase: ScenePhase) {
        switch phase {
        case .background:
            wasPlayingBeforeBackground = playbackState.isPlaying
        case .active:
            if wasPlayingBeforeBackground && !playbackState.isPlaying && currentVideo != nil {
                lastBackgroundNotice = "Playback paused in the background. YouTube's embedded player and iOS may restrict background audio for this stream."
            }
            wasPlayingBeforeBackground = false
            syncNowPlaying()
        case .inactive:
            break
        @unknown default:
            break
        }
    }

    // MARK: - Private Helpers

    private func evaluatePlayerCommand(_ script: String) {
        webView?.evaluateJavaScript(script, completionHandler: nil)
    }

    private func fetchMetadata(for video: YouTubeVideo) {
        metadataTask?.cancel()
        let videoID = video.id
        metadataTask = Task { [weak self] in
            guard let response = await YouTubeMetadataService.fetchMetadata(for: video),
                  !Task.isCancelled else {
                return
            }
            await MainActor.run {
                guard let self, self.currentVideo?.id == videoID else { return }
                self.handlePlayerVideoMetadata(title: response.title, author: response.authorName)
            }
        }
    }

    private func syncNowPlaying() {
        guard let video = currentVideo else {
            nowPlayingService.clearNowPlayingInfo()
            return
        }
        nowPlayingService.updateNowPlaying(
            video: video,
            elapsedTime: currentTime,
            duration: duration,
            isPlaying: playbackState.isPlaying
        )
    }

    private func wireAudioSessionCallbacks() {
        audioSessionManager.onInterruptionBegan = { [weak self] in
            self?.pause()
        }
        audioSessionManager.onInterruptionEndedShouldResume = { [weak self] shouldResume in
            guard let self, shouldResume, self.currentVideo != nil else { return }
            self.play()
        }
        audioSessionManager.onRouteBecameUnavailable = { [weak self] in
            self?.pause()
        }
    }

    private func configureRemoteCommands() {
        nowPlayingService.configureRemoteCommands(
            handlers: .init(
                onPlay: { [weak self] in self?.play() },
                onPause: { [weak self] in self?.pause() },
                onTogglePlayPause: { [weak self] in self?.togglePlayPause() },
                onSkipForward: { [weak self] interval in self?.skipForward(by: interval) },
                onSkipBackward: { [weak self] interval in self?.skipBackward(by: interval) },
                onSeek: { [weak self] target in self?.seek(to: target) }
            )
        )
    }
}
