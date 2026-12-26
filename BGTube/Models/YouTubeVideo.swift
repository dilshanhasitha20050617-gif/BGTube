import Foundation

/// A validated YouTube video reference parsed from a user-supplied URL.
struct YouTubeVideo: Identifiable, Equatable, Hashable {
    let id: String
    let originalURL: URL
    let startSeconds: Int?
    var title: String?
    var authorName: String?

    init(
        id: String,
        originalURL: URL,
        startSeconds: Int? = nil,
        title: String? = nil,
        authorName: String? = nil
    ) {
        self.id = id
        self.originalURL = originalURL
        self.startSeconds = startSeconds
        self.title = title
        self.authorName = authorName
    }

    /// Canonical watch URL on youtube.com.
    var watchURL: URL {
        var components = URLComponents()
        components.scheme = "https"
        components.host = "www.youtube.com"
        components.path = "/watch"
        var items = [URLQueryItem(name: "v", value: id)]
        if let startSeconds, startSeconds > 0 {
            items.append(URLQueryItem(name: "t", value: "\(startSeconds)s"))
        }
        components.queryItems = items
        return components.url ?? originalURL
    }

    /// Official high-quality thumbnail URL provided by YouTube.
    var thumbnailURL: URL? {
        URL(string: "https://i.ytimg.com/vi/\(id)/hqdefault.jpg")
    }

    /// Display title with a safe fallback before oEmbed or player metadata loads.
    var displayTitle: String {
        if let title = title?.trimmingCharacters(in: .whitespacesAndNewlines), !title.isEmpty {
            return title
        }
        return "YouTube Video"
    }

    /// Display channel name with a safe fallback.
    var displayAuthor: String {
        if let author = authorName?.trimmingCharacters(in: .whitespacesAndNewlines), !author.isEmpty {
            return author
        }
        return "YouTube"
    }
}
