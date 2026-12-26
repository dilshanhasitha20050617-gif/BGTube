import Foundation

/// Strict, unit-testable parser and validator for YouTube video URLs.
enum YouTubeURLParser {
    private static let allowedHosts: Set<String> = [
        "youtube.com",
        "www.youtube.com",
        "m.youtube.com",
        "music.youtube.com",
        "youtube-nocookie.com",
        "www.youtube-nocookie.com",
        "youtu.be",
        "www.youtu.be"
    ]

    private static let videoIDRegex = try! NSRegularExpression(pattern: "^[A-Za-z0-9_-]{11}$")

    /// Validates raw user input and returns a typed `URLValidationState`.
    static func validate(_ rawInput: String) -> URLValidationState {
        let trimmed = rawInput.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            return .empty
        }

        // Normalize URLs pasted without an explicit scheme (e.g. "youtu.be/abc12345678").
        let candidateString: String
        if trimmed.contains("://") {
            candidateString = trimmed
        } else {
            candidateString = "https://\(trimmed)"
        }

        guard let components = URLComponents(string: candidateString),
              let scheme = components.scheme?.lowercased(),
              scheme == "https" || scheme == "http",
              let host = components.host?.lowercased() else {
            return .invalid(message: "Enter a valid YouTube URL (for example, youtube.com/watch?v=... or youtu.be/...).")
        }

        guard allowedHosts.contains(host) else {
            return .invalid(message: "Only official YouTube links are supported.")
        }

        guard let extractedID = extractVideoID(from: components, host: host) else {
            if let path = Optional(components.path.lowercased()),
               path.contains("/playlist"),
               components.queryItems?.contains(where: { $0.name == "list" }) == true {
                return .invalid(message: "Playlist links aren't supported yet. Paste a specific video URL instead.")
            }
            return .invalid(message: "Could not find a valid 11-character YouTube video ID in this link.")
        }

        guard isValidVideoID(extractedID) else {
            return .invalid(message: "The YouTube video ID appears incomplete or malformed.")
        }

        // Rebuild canonical HTTPS URL for storage.
        var normalizedComponents = components
        normalizedComponents.scheme = "https"
        let normalizedURL = normalizedComponents.url ?? URL(string: "https://www.youtube.com/watch?v=\(extractedID)")!

        let startSeconds = extractStartTime(from: components)
        return .valid(YouTubeVideo(id: extractedID, originalURL: normalizedURL, startSeconds: startSeconds))
    }

    /// Convenience helper returning a `YouTubeVideo` when valid.
    static func parse(_ rawInput: String) -> YouTubeVideo? {
        validate(rawInput).video
    }

    /// Checks whether a candidate string matches YouTube's 11-character base64url-style video ID format.
    static func isValidVideoID(_ id: String) -> Bool {
        let range = NSRange(location: 0, length: id.utf16.count)
        return videoIDRegex.firstMatch(in: id, options: [], range: range) != nil
    }

    /// Parses YouTube start-time query parameters such as `t=90`, `t=1m30s`, `t=1h2m3s`, or `start=45`.
    static func parseStartTime(_ rawValue: String) -> Int? {
        let value = rawValue.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !value.isEmpty else { return nil }

        if let seconds = Int(value), seconds >= 0 {
            return seconds
        }

        // Handle "90s" style
        if value.hasSuffix("s"),
           value.dropLast().allSatisfy(\.isNumber),
           let seconds = Int(value.dropLast()) {
            return seconds
        }

        // Handle "1h2m3s", "2m10s", "5m", etc.
        let pattern = #"^(?:(\d+)h)?(?:(\d+)m)?(?:(\d+)s)?$"#
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let match = regex.firstMatch(in: value, range: NSRange(location: 0, length: value.utf16.count)) else {
            return nil
        }

        let hours = intGroup(1, in: match, source: value) ?? 0
        let minutes = intGroup(2, in: match, source: value) ?? 0
        let seconds = intGroup(3, in: match, source: value) ?? 0

        let total = hours * 3600 + minutes * 60 + seconds
        return total > 0 ? total : nil
    }

    // MARK: - Private helpers

    private static func extractVideoID(from components: URLComponents, host: String) -> String? {
        let pathSegments = components.path
            .split(separator: "/")
            .map(String.init)
            .filter { !$0.isEmpty }

        // Short links: https://youtu.be/<VIDEO_ID>
        if host == "youtu.be" || host == "www.youtu.be" {
            return pathSegments.first
        }

        // Standard watch links: /watch?v=<VIDEO_ID>
        if pathSegments.first?.lowercased() == "watch" {
            if let v = components.queryItems?.first(where: { $0.name == "v" })?.value, !v.isEmpty {
                return v
            }
        }

        // Embedded, Shorts, Live, and legacy /v/ formats:
        // /embed/<VIDEO_ID>, /shorts/<VIDEO_ID>, /live/<VIDEO_ID>, /v/<VIDEO_ID>
        if pathSegments.count >= 2 {
            let prefix = pathSegments[0].lowercased()
            if ["embed", "shorts", "live", "v"].contains(prefix) {
                return pathSegments[1]
            }
        }

        // Fallback when a query parameter `v` is present on root path (e.g. youtube.com/?v=...)
        if pathSegments.isEmpty,
           let v = components.queryItems?.first(where: { $0.name == "v" })?.value,
           !v.isEmpty {
            return v
        }

        return nil
    }

    private static func extractStartTime(from components: URLComponents) -> Int? {
        guard let items = components.queryItems else { return nil }
        for key in ["t", "start"] {
            if let raw = items.first(where: { $0.name.lowercased() == key })?.value,
               let seconds = parseStartTime(raw),
               seconds > 0 {
                return seconds
            }
        }
        return nil
    }

    private static func intGroup(_ index: Int, in match: NSTextCheckingResult, source: String) -> Int? {
        let nsRange = match.range(at: index)
        guard nsRange.location != NSNotFound,
              let range = Range(nsRange, in: source) else {
            return nil
        }
        return Int(source[range])
    }
}
