import SwiftUI
import UIKit
import WebKit

/// SwiftUI wrapper around `WKWebView` hosting the **official YouTube IFrame Player API**.
///
/// Compliance notes:
/// - Loads strictly from `https://www.youtube.com/iframe_api`.
/// - Includes `referrerpolicy="strict-origin-when-cross-origin"` and a configurable
///   HTTPS `baseURL` (`AppConstants.embedBaseURL`) to satisfy YouTube's embedder identity checks.
/// - Does NOT override `visibilitychange`, spoof `document.hidden`, extract stream URLs,
///   or bypass DRM / background restrictions.
struct YouTubeWebView: UIViewRepresentable {
    let video: YouTubeVideo
    let reloadToken: Int
    @ObservedObject var controller: YouTubePlayerController

    func makeCoordinator() -> Coordinator {
        Coordinator(controller: controller)
    }

    func makeUIView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        configuration.allowsInlineMediaPlayback = true
        configuration.allowsAirPlayForMediaPlayback = true
        configuration.allowsPictureInPictureMediaPlayback = true
        configuration.mediaTypesRequiringUserActionForPlayback = []

        let contentController = WKUserContentController()
        let proxy = WeakScriptMessageHandler(delegate: context.coordinator)
        contentController.add(proxy, name: Coordinator.messageHandlerName)
        configuration.userContentController = contentController

        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.navigationDelegate = context.coordinator
        webView.isOpaque = false
        webView.backgroundColor = .black
        webView.scrollView.isScrollEnabled = false
        webView.scrollView.bounces = false
        webView.scrollView.backgroundColor = .black
        webView.scrollView.contentInsetAdjustmentBehavior = .never

        controller.attachWebView(webView)
        context.coordinator.loadPlayer(in: webView, video: video, reloadToken: reloadToken)
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {
        context.coordinator.controller = controller
        controller.attachWebView(webView)

        if context.coordinator.loadedVideoID != video.id
            || context.coordinator.loadedStartSeconds != video.startSeconds
            || context.coordinator.loadedReloadToken != reloadToken {
            context.coordinator.loadPlayer(in: webView, video: video, reloadToken: reloadToken)
        }
    }

    static func dismantleUIView(_ webView: WKWebView, coordinator: Coordinator) {
        webView.configuration.userContentController.removeScriptMessageHandler(
            forName: Coordinator.messageHandlerName
        )
        webView.stopLoading()
        webView.navigationDelegate = nil
        Task { @MainActor in
            coordinator.controller?.detachWebView()
        }
    }

    // MARK: - Coordinator

    final class Coordinator: NSObject, WKNavigationDelegate, WKScriptMessageHandler {
        static let messageHandlerName = "bgTubeBridge"

        weak var controller: YouTubePlayerController?
        var loadedVideoID: String?
        var loadedStartSeconds: Int?
        var loadedReloadToken: Int = -1

        init(controller: YouTubePlayerController) {
            self.controller = controller
        }

        func loadPlayer(in webView: WKWebView, video: YouTubeVideo, reloadToken: Int) {
            loadedVideoID = video.id
            loadedStartSeconds = video.startSeconds
            loadedReloadToken = reloadToken

            let html = Self.buildEmbedHTML(
                videoID: video.id,
                startSeconds: video.startSeconds ?? 0,
                origin: AppConstants.embedOrigin,
                progressIntervalMs: AppConstants.progressUpdateIntervalMs
            )

            webView.loadHTMLString(html, baseURL: AppConstants.embedBaseURL)
        }

        // MARK: WKScriptMessageHandler

        func userContentController(
            _ userContentController: WKUserContentController,
            didReceive message: WKScriptMessage
        ) {
            guard message.name == Self.messageHandlerName,
                  let body = message.body as? [String: Any],
                  let event = body["event"] as? String else {
                return
            }

            Task { @MainActor [weak self] in
                guard let controller = self?.controller else { return }

                switch event {
                case "ready":
                    controller.handlePlayerReady()
                case "stateChange":
                    if let state = body["state"] as? Int {
                        controller.handlePlayerStateChange(state)
                    } else if let stateNum = body["state"] as? NSNumber {
                        controller.handlePlayerStateChange(stateNum.intValue)
                    }
                case "progress":
                    let current = (body["currentTime"] as? NSNumber)?.doubleValue ?? 0
                    let duration = (body["duration"] as? NSNumber)?.doubleValue ?? 0
                    controller.handleProgressUpdate(currentTime: current, duration: duration)
                case "videoInfo":
                    let title = body["title"] as? String
                    let author = body["author"] as? String
                    controller.handlePlayerVideoMetadata(title: title, author: author)
                case "error":
                    let code = (body["code"] as? NSNumber)?.intValue ?? -1
                    controller.handleYouTubeError(code: code)
                case "apiLoadFailed":
                    controller.handleWebViewLoadFailure()
                default:
                    break
                }
            }
        }

        // MARK: WKNavigationDelegate

        func webView(
            _ webView: WKWebView,
            decidePolicyFor navigationAction: WKNavigationAction,
            decisionHandler: @escaping (WKNavigationActionPolicy) -> Void
        ) {
            guard let url = navigationAction.request.url else {
                decisionHandler(.cancel)
                return
            }

            let scheme = url.scheme?.lowercased() ?? ""
            if scheme == "about" || scheme == "data" {
                decisionHandler(.allow)
                return
            }

            guard let host = url.host?.lowercased() else {
                decisionHandler(.cancel)
                return
            }

            let embedHost = AppConstants.embedBaseURL.host?.lowercased()
            let isEmbedHost = host == embedHost || AppConstants.allowedEmbedHosts.contains(host)
            let isEmbedPath = url.path.lowercased().hasPrefix("/embed/")

            // Route external user-tapped links (e.g. "Watch on YouTube") out of the WebView.
            if navigationAction.navigationType == .linkActivated && !isEmbedPath {
                UIApplication.shared.open(url, options: [:], completionHandler: nil)
                decisionHandler(.cancel)
                return
            }

            // Allow YouTube's internal iframe and embed resources to load normally.
            if let targetFrame = navigationAction.targetFrame, !targetFrame.isMainFrame, isEmbedHost {
                decisionHandler(.allow)
                return
            }

            // Allow the initial local HTML string tied to AppConstants.embedBaseURL.
            if host == embedHost {
                decisionHandler(.allow)
                return
            }

            decisionHandler(isEmbedHost ? .allow : .cancel)
        }

        func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
            let nsError = error as NSError
            if nsError.code == NSURLErrorCancelled { return }
            Task { @MainActor [weak self] in
                self?.controller?.handleWebViewLoadFailure()
            }
        }

        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
            let nsError = error as NSError
            if nsError.code == NSURLErrorCancelled { return }
            Task { @MainActor [weak self] in
                self?.controller?.handleWebViewLoadFailure()
            }
        }

        // MARK: - Official YouTube IFrame Player API HTML

        private static func buildEmbedHTML(
            videoID: String,
            startSeconds: Int,
            origin: String,
            progressIntervalMs: Int
        ) -> String {
            let safeVideoID = escapeForJSString(videoID)
            let safeOrigin = escapeForJSString(origin)
            let safeStart = max(0, startSeconds)

            return """
            <!DOCTYPE html>
            <html lang="en">
            <head>
              <meta charset="utf-8" />
              <meta name="viewport" content="width=device-width, initial-scale=1.0, maximum-scale=1.0, user-scalable=no" />
              <meta name="referrer" content="strict-origin-when-cross-origin" />
              <style>
                * { box-sizing: border-box; margin: 0; padding: 0; }
                html, body {
                  width: 100%;
                  height: 100%;
                  background-color: #000000;
                  overflow: hidden;
                }
                #player, #player iframe {
                  position: absolute;
                  top: 0;
                  left: 0;
                  width: 100%;
                  height: 100%;
                  border: 0;
                }
              </style>
            </head>
            <body>
              <div id="player"></div>
              <script>
                (function () {
                  var bridge = window.webkit && window.webkit.messageHandlers && window.webkit.messageHandlers.bgTubeBridge;
                  var player = null;
                  var progressTimer = null;

                  function post(payload) {
                    if (bridge && typeof bridge.postMessage === 'function') {
                      bridge.postMessage(payload);
                    }
                  }

                  function emitVideoInfo() {
                    if (!player || typeof player.getVideoData !== 'function') return;
                    var data = player.getVideoData() || {};
                    if (data.title || data.author) {
                      post({
                        event: 'videoInfo',
                        title: data.title || '',
                        author: data.author || ''
                      });
                    }
                  }

                  function startProgressPolling() {
                    stopProgressPolling();
                    progressTimer = window.setInterval(function () {
                      if (!player || typeof player.getCurrentTime !== 'function') return;
                      var t = player.getCurrentTime() || 0;
                      var d = (typeof player.getDuration === 'function' ? player.getDuration() : 0) || 0;
                      post({ event: 'progress', currentTime: t, duration: d });
                    }, \(progressIntervalMs));
                  }

                  function stopProgressPolling() {
                    if (progressTimer !== null) {
                      window.clearInterval(progressTimer);
                      progressTimer = null;
                    }
                  }

                  window.bgTubePlayer = {
                    play: function () {
                      if (player && typeof player.playVideo === 'function') player.playVideo();
                    },
                    pause: function () {
                      if (player && typeof player.pauseVideo === 'function') player.pauseVideo();
                    },
                    seekTo: function (seconds) {
                      if (player && typeof player.seekTo === 'function') player.seekTo(seconds, true);
                    },
                    mute: function () {
                      if (player && typeof player.mute === 'function') player.mute();
                    },
                    unMute: function () {
                      if (player && typeof player.unMute === 'function') player.unMute();
                    }
                  };

                  window.onYouTubeIframeAPIReady = function () {
                    player = new YT.Player('player', {
                      width: '100%',
                      height: '100%',
                      videoId: '\(safeVideoID)',
                      playerVars: {
                        playsinline: 1,
                        controls: 1,
                        rel: 0,
                        modestbranding: 1,
                        enablejsapi: 1,
                        origin: '\(safeOrigin)',
                        start: \(safeStart)
                      },
                      events: {
                        onReady: function () {
                          var iframe = document.querySelector('#player iframe') || document.getElementById('player');
                          if (iframe && iframe.tagName === 'IFRAME') {
                            iframe.setAttribute('referrerpolicy', 'strict-origin-when-cross-origin');
                            iframe.setAttribute('allow', 'accelerometer; autoplay; encrypted-media; gyroscope; picture-in-picture; web-share');
                          }
                          emitVideoInfo();
                          var d = (typeof player.getDuration === 'function' ? player.getDuration() : 0) || 0;
                          var t = (typeof player.getCurrentTime === 'function' ? player.getCurrentTime() : 0) || 0;
                          post({ event: 'progress', currentTime: t, duration: d });
                          post({ event: 'ready' });
                        },
                        onStateChange: function (event) {
                          var state = event.data;
                          post({ event: 'stateChange', state: state });
                          if (state === 1) {
                            emitVideoInfo();
                            startProgressPolling();
                          } else {
                            stopProgressPolling();
                            if (player && typeof player.getCurrentTime === 'function') {
                              var t = player.getCurrentTime() || 0;
                              var d = (typeof player.getDuration === 'function' ? player.getDuration() : 0) || 0;
                              post({ event: 'progress', currentTime: t, duration: d });
                            }
                          }
                        },
                        onError: function (event) {
                          stopProgressPolling();
                          post({ event: 'error', code: event.data });
                        }
                      }
                    });
                  };

                  var script = document.createElement('script');
                  script.src = '\(escapeForJSString(AppConstants.youTubeIFrameAPIURL))';
                  script.async = true;
                  script.onerror = function () {
                    post({ event: 'apiLoadFailed' });
                  };
                  document.head.appendChild(script);
                })();
              </script>
            </body>
            </html>
            """
        }

        private static func escapeForJSString(_ value: String) -> String {
            value
                .replacingOccurrences(of: "\\", with: "\\\\")
                .replacingOccurrences(of: "'", with: "\\'")
                .replacingOccurrences(of: "\"", with: "\\\"")
                .replacingOccurrences(of: "\n", with: "")
                .replacingOccurrences(of: "\r", with: "")
        }
    }
}

/// Prevents `WKUserContentController` from retaining the Coordinator strongly.
private final class WeakScriptMessageHandler: NSObject, WKScriptMessageHandler {
    weak var delegate: WKScriptMessageHandler?

    init(delegate: WKScriptMessageHandler) {
        self.delegate = delegate
    }

    func userContentController(
        _ userContentController: WKUserContentController,
        didReceive message: WKScriptMessage
    ) {
        delegate?.userContentController(userContentController, didReceive: message)
    }
}
