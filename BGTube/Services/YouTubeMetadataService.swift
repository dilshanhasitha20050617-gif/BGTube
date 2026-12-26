import Foundation

/// Fetches public video title and channel name from YouTube's official oEmbed endpoint.
/// No API key or scraping is required.
enum YouTubeMetadataService {
    struct OEmbedResponse: Decodable {
        let title: String?
        let authorName: String?

        enum CodingKeys: String, CodingKey {
            case title
            case authorName = "author_name"
        }
    }

    static func fetchMetadata(for video: YouTubeVideo) async -> OEmbedResponse? {
        guard var components = URLComponents(string: AppConstants.youTubeOEmbedEndpoint) else {
            return nil
        }

        components.queryItems = [
            URLQueryItem(name: "url", value: video.watchURL.absoluteString),
            URLQueryItem(name: "format", value: "json")
        ]

        guard let url = components.url else { return nil }

        var request = URLRequest(url: url)
        request.timeoutInterval = 8

        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let httpResponse = response as? HTTPURLResponse,
                  (200...299).contains(httpResponse.statusCode) else {
                return nil
            }
            return try JSONDecoder().decode(OEmbedResponse.self, from: data)
        } catch {
            return nil
        }
    }
}
