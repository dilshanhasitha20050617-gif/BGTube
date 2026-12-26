import XCTest
@testable import BGTube

final class YouTubeURLParserTests: XCTestCase {
    func testStandardWatchURL() {
        let state = YouTubeURLParser.validate("https://www.youtube.com/watch?v=dQw4w9WgXcQ")
        XCTAssertEqual(state.video?.id, "dQw4w9WgXcQ")
        XCTAssertNil(state.video?.startSeconds)
    }

    func testShortYoutuBeURLWithStartTime() {
        let state = YouTubeURLParser.validate("https://youtu.be/dQw4w9WgXcQ?si=abc123&t=1m30s")
        XCTAssertEqual(state.video?.id, "dQw4w9WgXcQ")
        XCTAssertEqual(state.video?.startSeconds, 90)
    }

    func testShortsAndLiveAndEmbedURLs() {
        XCTAssertEqual(YouTubeURLParser.parse("https://www.youtube.com/shorts/M7lc1UVf-VE")?.id, "M7lc1UVf-VE")
        XCTAssertEqual(YouTubeURLParser.parse("https://www.youtube.com/live/M7lc1UVf-VE")?.id, "M7lc1UVf-VE")
        XCTAssertEqual(YouTubeURLParser.parse("https://www.youtube.com/embed/M7lc1UVf-VE?start=42")?.startSeconds, 42)
        XCTAssertEqual(YouTubeURLParser.parse("https://www.youtube-nocookie.com/embed/M7lc1UVf-VE")?.id, "M7lc1UVf-VE")
    }

    func testMobileAndMusicSubdomainsWithoutScheme() {
        XCTAssertEqual(YouTubeURLParser.parse("m.youtube.com/watch?v=M7lc1UVf-VE")?.id, "M7lc1UVf-VE")
        XCTAssertEqual(YouTubeURLParser.parse("music.youtube.com/watch?v=M7lc1UVf-VE")?.id, "M7lc1UVf-VE")
        XCTAssertEqual(YouTubeURLParser.parse("youtu.be/M7lc1UVf-VE")?.id, "M7lc1UVf-VE")
    }

    func testRejectsEmptyInput() {
        XCTAssertEqual(YouTubeURLParser.validate("   "), .empty)
    }

    func testRejectsNonYouTubeAndSpoofedHosts() {
        XCTAssertFalse(YouTubeURLParser.validate("https://vimeo.com/123456").isValid)
        XCTAssertFalse(YouTubeURLParser.validate("https://youtube.com.evil.com/watch?v=dQw4w9WgXcQ").isValid)
        XCTAssertFalse(YouTubeURLParser.validate("https://fake-youtube.com/watch?v=dQw4w9WgXcQ").isValid)
        XCTAssertFalse(YouTubeURLParser.validate("javascript:alert(1)").isValid)
    }

    func testRejectsMalformedVideoID() {
        XCTAssertFalse(YouTubeURLParser.validate("https://www.youtube.com/watch?v=short").isValid)
        XCTAssertFalse(YouTubeURLParser.validate("https://youtu.be/bad!id$here").isValid)
    }

    func testRejectsPlaylistOnlyURLWithHelpfulMessage() {
        let state = YouTubeURLParser.validate("https://www.youtube.com/playlist?list=PL1234567890")
        guard case let .invalid(message) = state else {
            return XCTFail("Expected invalid state for playlist URL")
        }
        XCTAssertTrue(message.lowercased().contains("playlist"))
    }
}
