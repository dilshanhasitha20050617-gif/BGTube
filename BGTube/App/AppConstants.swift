import Foundation

/// Central configuration and constants for BG Tube.
///
/// Important about `embedOrigin`:
/// Since July 2025, YouTube's IFrame Player API requires embeds inside iOS `WKWebView`
/// to identify themselves with a valid HTTPS `Referer` / `origin` (otherwise YouTube
/// may display Error 153: "Video player configuration error").
/// Replace `embedOrigin` with a domain you own (or an HTTPS page you host) for
/// production distribution.
enum AppConstants {
    static let appName = "BG Tube"
    static let bundleIdentifier = "com.bgtube.app"
    static let versionString = "1.0.0"

    /// Default HTTPS origin passed as `baseURL` to `WKWebView.loadHTMLString`
    /// and as the YouTube IFrame API `origin` parameter.
    ///
    /// Replace with your own verified HTTPS origin before releasing to the App Store.
    static let embedOrigin = "https://bgtube.example.com"

    static var embedBaseURL: URL {
        URL(string: embedOrigin)!
    }

    /// Official YouTube IFrame Player API host.
    static let youTubeIFrameAPIURL = "https://www.youtube.com/iframe_api"

    /// Official YouTube oEmbed endpoint for fetching public title/author metadata.
    static let youTubeOEmbedEndpoint = "https://www.youtube.com/oembed"

    /// Skip interval used by in-app and Lock Screen skip controls.
    static let skipIntervalSeconds: TimeInterval = 10

    /// Interval (in seconds) between progress updates emitted from the embedded player.
    static let progressUpdateIntervalMs = 500

    /// Allowed hosts for embedded YouTube navigation inside `WKWebView`.
    static let allowedEmbedHosts: Set<String> = [
        "www.youtube.com",
        "youtube.com",
        "m.youtube.com",
        "www.youtube-nocookie.com",
        "youtube-nocookie.com",
        "accounts.google.com",
        "consent.youtube.com",
        "consent.google.com"
    ]
}
