import Foundation

/// Result of validating the text inside the YouTube URL input field.
enum URLValidationState: Equatable {
    case empty
    case valid(YouTubeVideo)
    case invalid(message: String)

    var isValid: Bool {
        if case .valid = self { return true }
        return false
    }

    var video: YouTubeVideo? {
        if case let .valid(video) = self { return video }
        return nil
    }

    var errorMessage: String? {
        if case let .invalid(message) = self { return message }
        return nil
    }
}
