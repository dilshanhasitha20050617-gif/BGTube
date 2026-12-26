# BG Tube

A clean, minimal **SwiftUI** iOS companion player for YouTube, designed with an OLED dark black interface and purple accents for **iPhone 12** (iOS 16.0+).

## Features

- **Dark OLED & Purple UI** — Pure dark black background (`#030305`), layered obsidian cards, rounded pill controls, subtle purple glows, spring animations, and tactile haptics.
- **YouTube URL Input & Paste** — Rounded URL field with clear button, keyboard `.URL` / `.go` submit, and one-tap **Paste** button reading from `UIPasteboard`.
- **Strict URL Validation** — Validates standard `youtube.com/watch?v=...`, `youtu.be/...`, `m.youtube.com`, `music.youtube.com`, `/shorts/`, `/live/`, `/embed/`, and `youtube-nocookie.com` links, enforces YouTube's 11-character video ID format, parses start timestamps (`t=`, `start=`), and rejects invalid/non-YouTube hosts with clear inline feedback.
- **Official YouTube Playback Preview** — Embeds videos using YouTube's official **IFrame Player API** (`https://www.youtube.com/iframe_api`) inside `WKWebView` with responsive 16:9 framing, loading/error overlays, and an **Open in YouTube** fallback.
- **Play / Pause & Transport Controls** — Play/Pause hero button, ±10-second skip controls, mute toggle, interactive scrubber slider, elapsed/total timestamps, and official YouTube `oEmbed` title/channel metadata.
- **Compliant Background Audio Configuration** — Configures `AVAudioSession` (`.playback` category) and `UIBackgroundModes: audio` so background audio works **wherever permitted by YouTube and iOS**, with interruption and headphone-disconnect handling.
- **Lock Screen & Control Center Controls** — Publishes Now Playing metadata (title, channel, thumbnail artwork, duration, elapsed time, playback rate) via `MPNowPlayingInfoCenter` and handles remote Play/Pause/Skip/Seek commands via `MPRemoteCommandCenter` where supported.

## Compliance & Background Playback Limitations

BG Tube **does not** bypass YouTube restrictions, DRM, or platform policies:

- Playback uses the official YouTube IFrame Player API directly; no stream URL extraction, scraping, or custom decoders are used.
- No `visibilitychange` / `document.hidden` spoofing or silent-audio keep-alive hacks are included.
- **Important:** YouTube's embedded player and iOS frequently pause embedded `WKWebView` video/audio when the app moves to the background or the screen locks (depending on account status, video licensing, and iOS policies). When playback pauses in the background, BG Tube truthfully notifies you on return rather than claiming unsupported background playback works.

## Project Structure

```text
BGTube/
├── project.yml                              # Optional XcodeGen manifest
├── BGTube.xcodeproj/                        # Ready-to-open Xcode project & shared scheme
│   ├── project.pbxproj
│   └── xcshareddata/xcschemes/BGTube.xcscheme
├── BGTube/
│   ├── App/
│   │   ├── BGTubeApp.swift                  # @main entry point & scenePhase observer
│   │   └── AppConstants.swift               # Embed origin config, API URLs, constants
│   ├── Models/
│   │   ├── YouTubeVideo.swift               # Validated video model & canonical URLs
│   │   ├── PlaybackState.swift              # Player lifecycle state enum
│   │   ├── URLValidationState.swift         # Form validation result enum
│   │   └── PlayerError.swift                # Official YouTube error code mapping (incl. 153)
│   ├── Services/
│   │   ├── AudioSessionManager.swift        # AVAudioSession, interruptions & route changes
│   │   ├── NowPlayingService.swift          # MPNowPlayingInfoCenter & MPRemoteCommandCenter
│   │   ├── YouTubeMetadataService.swift     # Official YouTube oEmbed metadata fetch
│   │   └── YouTubePlayerController.swift    # @MainActor state & command coordinator
│   ├── Utilities/
│   │   ├── YouTubeURLParser.swift           # Strict URL validator & ID/timestamp parser
│   │   ├── TimeFormatter.swift              # m:ss / h:mm:ss formatter
│   │   └── Haptics.swift                    # Subtle tactile feedback helper
│   ├── Theme/
│   │   ├── AppTheme.swift                   # Dark black & purple design tokens
│   │   └── ViewModifiers.swift              # Reusable card & rounded button styles
│   ├── Views/
│   │   ├── ContentView.swift                # Main responsive iPhone 12 UI
│   │   └── BackgroundInfoSheet.swift        # Transparent playback & policy modal
│   ├── Components/
│   │   ├── HeaderBar.swift                  # Brand mark, live status pill, info button
│   │   ├── URLInputCard.swift               # URL field, Paste & Load buttons, validation
│   │   ├── PlayerContainerView.swift        # 16:9 viewport, empty/loading/error overlays
│   │   ├── YouTubeWebView.swift             # WKWebView wrapper for official IFrame API
│   │   ├── PlaybackControlsCard.swift       # Play/Pause, skip ±10s, mute, scrubber
│   │   ├── StatusPill.swift                 # Compact animated state pill
│   │   └── SystemAudioStatusCard.swift      # Lock Screen & audio session status card
│   └── Resources/
│       ├── Info.plist                       # UIBackgroundModes: [audio], dark mode
│       ├── PrivacyInfo.xcprivacy            # Privacy manifest
│       └── Assets.xcassets/                 # AccentColor, LaunchBackground, AppIcon slot
└── BGTubeTests/
    └── YouTubeURLParserTests.swift          # XCTest coverage for URL parsing & validation
```

## Setup Instructions (macOS + Xcode)

### Requirements

- macOS with **Xcode 15 or newer** (iOS 16.0+ SDK)
- An **iPhone 12** (physical device recommended for testing Lock Screen / audio session behavior) or the **iPhone 12 Simulator**
- An Apple ID (free personal team works for local device testing)

### Steps

1. **Open the Project**
   - Double-click `BGTube/BGTube.xcodeproj` to open it in Xcode.
   - *(Optional)* If you use [XcodeGen](https://github.com/yonaskolb/XcodeGen), you can also regenerate the project anytime by running `xcodegen generate` inside `BGTube/`.

2. **Configure Signing**
   - Select the **BGTube** project in the Project Navigator → **BGTube** target → **Signing & Capabilities**.
   - Select your **Team**.
   - Update **Bundle Identifier** if `com.bgtube.app` is already registered to another team (e.g., `com.<yourname>.bgtube`).

3. **Verify Background Modes Capability**
   - Under **Signing & Capabilities**, confirm **Background Modes** includes **Audio, AirPlay, and Picture in Picture** (already configured in `BGTube/Resources/Info.plist`).

4. **Configure Your Embed Origin (Important for YouTube Error 153)**
   - YouTube's IFrame Player API requires embeds inside iOS `WKWebView` to supply a valid HTTPS `Referer` / `origin` header.
   - Open `BGTube/App/AppConstants.swift` and replace:
     ```swift
     static let embedOrigin = "https://bgtube.example.com"
     ```
     with an HTTPS domain you own (or a lightweight HTTPS page you host for embedding).
   - If a video shows **Error 153 ("Embed Configuration Required")**, verify your `embedOrigin` and network access, or tap **Open in YouTube**.

5. **Add an App Icon (Optional)**
   - Drop a `1024×1024` PNG into `BGTube/Resources/Assets.xcassets/AppIcon.appiconset/` in Xcode.

6. **Build & Run on iPhone 12**
   - Choose **iPhone 12** (simulator or plugged-in device) in the Xcode destination picker.
   - Press `Cmd + R` to build and launch.
   - Press `Cmd + U` to run the `YouTubeURLParserTests` unit test suite.

## Suggested Verification Checklist in Xcode

1. Tap **Paste** with a valid YouTube link in the clipboard → verify green "Valid link" indicator appears.
2. Tap **Load Video** → verify the official YouTube embedded preview loads inside the 16:9 rounded viewport.
3. Paste an invalid URL (e.g., `https://example.com` or a playlist link) → verify inline validation message appears and **Load Video** stays disabled.
4. Test **Play / Pause**, **±10s skip**, **Mute**, and the **progress scrubber**.
5. Lock the iPhone 12 or switch apps during playback → confirm whether iOS/YouTube permits continued playback or pauses cleanly with the honest foreground notice.
6. Verify **Control Center / Lock Screen** displays title, channel, thumbnail, and working transport controls while an active playback session is permitted.

## Note on Verification Environment

This project was created in a Linux environment where `xcodebuild`, `swiftc`, and the iOS Simulator are not installed. All Swift source files, `Info.plist`, `PrivacyInfo.xcprivacy`, asset catalogs, `project.yml`, `BGTube.xcodeproj/project.pbxproj`, and `BGTube.xcscheme` have been structurally verified, and the first full compile/runtime test should be performed in Xcode on macOS.
