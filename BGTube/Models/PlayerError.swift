import Foundation

/// Errors emitted by the official YouTube IFrame Player API or embed layer.
struct PlayerError: Error, Equatable, Identifiable {
    let id = UUID()
    let code: Int?
    let title: String
    let message: String
    let suggestion: String

    static func == (lhs: PlayerError, rhs: PlayerError) -> Bool {
        lhs.code == rhs.code && lhs.title == rhs.title && lhs.message == rhs.message
    }

    /// Maps official YouTube IFrame Player API error codes to clear user-facing copy.
    /// Reference: https://developers.google.com/youtube/iframe_api_reference#onError
    static func fromYouTubeCode(_ code: Int) -> PlayerError {
        switch code {
        case 2:
            return PlayerError(
                code: code,
                title: "Invalid Video ID",
                message: "YouTube rejected the video parameter in this URL.",
                suggestion: "Check that you copied a complete YouTube video link."
            )
        case 5:
            return PlayerError(
                code: code,
                title: "Player Playback Error",
                message: "The video could not be played in the embedded HTML5 player.",
                suggestion: "Try reloading or opening the video directly in YouTube."
            )
        case 100:
            return PlayerError(
                code: code,
                title: "Video Not Found",
                message: "This video was removed or marked as private by the uploader.",
                suggestion: "Verify the link points to an available public or unlisted video."
            )
        case 101, 150:
            return PlayerError(
                code: code,
                title: "Embedding Restricted",
                message: "The video owner does not allow playback in embedded players.",
                suggestion: "Tap Open in YouTube to watch it in the official app."
            )
        case 153:
            return PlayerError(
                code: code,
                title: "Embed Configuration Required",
                message: "YouTube requires a verified HTTPS referrer header to load this embed (Error 153).",
                suggestion: "Update AppConstants.embedOrigin to your HTTPS domain in Xcode, or open the video in YouTube."
            )
        default:
            return PlayerError(
                code: code,
                title: "Playback Unavailable",
                message: "YouTube returned error code \(code) while loading this video.",
                suggestion: "Try another video or open this link in the YouTube app."
            )
        }
    }

    static let networkFailure = PlayerError(
        code: nil,
        title: "Connection Issue",
        message: "The official YouTube player could not be reached.",
        suggestion: "Check your internet connection and tap Retry."
    )
}
