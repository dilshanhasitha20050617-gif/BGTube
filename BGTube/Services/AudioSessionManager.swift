import AVFoundation
import Foundation

/// Manages iOS `AVAudioSession` configuration for media playback.
///
/// Configuring `.playback` lets iOS continue audio in the background when the
/// `audio` UIBackgroundMode is enabled **and** the active media source permits it.
/// BG Tube never bypasses YouTube's or iOS's background playback restrictions.
@MainActor
final class AudioSessionManager: ObservableObject {
    @Published private(set) var isSessionConfigured = false
    @Published private(set) var isSessionActive = false
    @Published private(set) var lastStatusMessage: String?

    var onInterruptionBegan: (() -> Void)?
    var onInterruptionEndedShouldResume: ((Bool) -> Void)?
    var onRouteBecameUnavailable: (() -> Void)?

    private var interruptionObserver: NSObjectProtocol?
    private var routeChangeObserver: NSObjectProtocol?

    init() {
        registerObservers()
    }

    deinit {
        if let interruptionObserver {
            NotificationCenter.default.removeObserver(interruptionObserver)
        }
        if let routeChangeObserver {
            NotificationCenter.default.removeObserver(routeChangeObserver)
        }
    }

    /// Configures the shared audio session for media playback without overriding restrictions.
    func configureSession() {
        let session = AVAudioSession.sharedInstance()
        do {
            try session.setCategory(.playback, mode: .default, options: [])
            isSessionConfigured = true
            lastStatusMessage = nil
        } catch {
            isSessionConfigured = false
            lastStatusMessage = "Audio session could not be configured: \(error.localizedDescription)"
        }
    }

    /// Activates the audio session when playback begins.
    func activateSession() {
        if !isSessionConfigured {
            configureSession()
        }
        let session = AVAudioSession.sharedInstance()
        do {
            try session.setActive(true, options: [])
            isSessionActive = true
            lastStatusMessage = nil
        } catch {
            isSessionActive = false
            lastStatusMessage = "Could not activate audio session: \(error.localizedDescription)"
        }
    }

    /// Deactivates the audio session when idle or ended, notifying other audio apps.
    func deactivateSession() {
        guard isSessionActive else { return }
        let session = AVAudioSession.sharedInstance()
        do {
            try session.setActive(false, options: [.notifyOthersOnDeactivation])
            isSessionActive = false
        } catch {
            lastStatusMessage = nil
        }
    }

    // MARK: - System Observers

    private func registerObservers() {
        interruptionObserver = NotificationCenter.default.addObserver(
            forName: AVAudioSession.interruptionNotification,
            object: AVAudioSession.sharedInstance(),
            queue: .main
        ) { [weak self] notification in
            let userInfo = notification.userInfo
            let rawType = userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt
            let rawOptions = userInfo?[AVAudioSessionInterruptionOptionKey] as? UInt
            Task { @MainActor [weak self] in
                self?.handleInterruption(rawType: rawType, rawOptions: rawOptions)
            }
        }

        routeChangeObserver = NotificationCenter.default.addObserver(
            forName: AVAudioSession.routeChangeNotification,
            object: AVAudioSession.sharedInstance(),
            queue: .main
        ) { [weak self] notification in
            let rawReason = notification.userInfo?[AVAudioSessionRouteChangeReasonKey] as? UInt
            Task { @MainActor [weak self] in
                self?.handleRouteChange(rawReason: rawReason)
            }
        }
    }

    private func handleInterruption(rawType: UInt?, rawOptions: UInt?) {
        guard let rawType, let type = AVAudioSession.InterruptionType(rawValue: rawType) else {
            return
        }

        switch type {
        case .began:
            isSessionActive = false
            onInterruptionBegan?()
        case .ended:
            let options = AVAudioSession.InterruptionOptions(rawValue: rawOptions ?? 0)
            let shouldResume = options.contains(.shouldResume)
            if shouldResume {
                activateSession()
            }
            onInterruptionEndedShouldResume?(shouldResume)
        @unknown default:
            break
        }
    }

    private func handleRouteChange(rawReason: UInt?) {
        guard let rawReason, let reason = AVAudioSession.RouteChangeReason(rawValue: rawReason) else {
            return
        }

        if reason == .oldDeviceUnavailable {
            onRouteBecameUnavailable?()
        }
    }
}
