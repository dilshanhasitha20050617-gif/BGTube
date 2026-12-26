import Foundation

/// High-level playback state mapped from the official YouTube IFrame Player API.
enum PlaybackState: Equatable {
    case idle
    case loading
    case ready
    case playing
    case paused
    case buffering
    case ended
    case error(PlayerError)

    var isPlaying: Bool {
        if case .playing = self { return true }
        return false
    }

    var isLoadingOrBuffering: Bool {
        switch self {
        case .loading, .buffering:
            return true
        default:
            return false
        }
    }

    var canControlPlayback: Bool {
        switch self {
        case .ready, .playing, .paused, .buffering, .ended:
            return true
        case .idle, .loading, .error:
            return false
        }
    }

    var statusLabel: String {
        switch self {
        case .idle: return "Idle"
        case .loading: return "Loading"
        case .ready: return "Ready"
        case .playing: return "Playing"
        case .paused: return "Paused"
        case .buffering: return "Buffering"
        case .ended: return "Ended"
        case .error: return "Unavailable"
        }
    }
}
