import SwiftUI
import UIKit
import WebKit

struct WebRemoteView: UIViewRepresentable {
    let url: URL
    let activity: RemoteActivityManager

    func makeCoordinator() -> Coordinator {
        Coordinator(activity: activity, allowedHost: url.host)
    }

    func makeUIView(context: Context) -> WKWebView {
        let content = WKUserContentController()
        content.add(context.coordinator, name: "dreamos")
        content.addUserScript(WKUserScript(source: Self.bridgeScript, injectionTime: .atDocumentStart, forMainFrameOnly: true))
        content.addUserScript(WKUserScript(source: Self.fullScreenStyle, injectionTime: .atDocumentEnd, forMainFrameOnly: true))

        let configuration = WKWebViewConfiguration()
        configuration.userContentController = content
        configuration.allowsInlineMediaPlayback = true

        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.navigationDelegate = context.coordinator
        webView.scrollView.contentInsetAdjustmentBehavior = .never
        webView.scrollView.bounces = false
        webView.isOpaque = false
        webView.backgroundColor = UIColor(red: 0.027, green: 0.047, blue: 0.078, alpha: 1)
        webView.scrollView.backgroundColor = webView.backgroundColor
        webView.load(URLRequest(url: url, cachePolicy: .useProtocolCachePolicy, timeoutInterval: 15))
        context.coordinator.webView = webView
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {
        context.coordinator.allowedHost = url.host
        if webView.url != url {
            webView.load(URLRequest(url: url, cachePolicy: .useProtocolCachePolicy, timeoutInterval: 15))
        }
    }

    private static let bridgeScript = #"""
    (() => {
      try {
        Object.defineProperty(navigator, 'vibrate', {
          configurable: true,
          value: function () {
            window.webkit.messageHandlers.dreamos.postMessage({type: 'haptic'});
            return true;
          }
        });
      } catch (_) {}
      const originalFetch = window.fetch.bind(window);
      window.fetch = function(input, init) {
        const requestURL = typeof input === 'string' ? input : input.url;
        return originalFetch(input, init).then(response => {
          try {
            if (requestURL.includes('/api/status')) {
              response.clone().json().then(status => {
                window.webkit.messageHandlers.dreamos.postMessage({
                  type: 'status', tv: status.tv || 'TV', app: status.app || 'Connected',
                  volume: Number(status.volume) || 0, max: Number(status.max) || 0,
                  connected: true
                });
              }).catch(() => {});
            }
          } catch (_) {}
          return response;
        }).catch(error => {
          if (requestURL.includes('/api/status')) {
            try {
              window.webkit.messageHandlers.dreamos.postMessage({
                type: 'status', tv: 'Webmote', app: 'Offline', volume: 0, max: 0, connected: false
              });
            } catch (_) {}
          }
          throw error;
        });
      };
    })();
    """#

    private static let fullScreenStyle = #"""
    (() => {
      const style = document.createElement('style');
      style.textContent = `
        html, body { width: 100% !important; min-height: 100% !important; overflow-x: hidden !important; }
        body { min-height: 100svh !important; min-height: 100dvh !important; }
        .app { width: 100% !important; max-width: none !important; min-height: 100svh !important; min-height: 100dvh !important; }
        #power { width: 62px !important; height: 62px !important; flex: 0 0 62px !important; }
        #power svg { width: 29px !important; height: 29px !important; }
      `;
      (document.head || document.documentElement).appendChild(style);
    })();
    """#

    final class Coordinator: NSObject, WKScriptMessageHandler, WKNavigationDelegate {
        private let activity: RemoteActivityManager
        var allowedHost: String?
        weak var webView: WKWebView?

        init(activity: RemoteActivityManager, allowedHost: String?) {
            self.activity = activity
            self.allowedHost = allowedHost
        }

        func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
            guard let payload = message.body as? [String: Any],
                  let type = payload["type"] as? String else { return }
            if type == "haptic" {
                let generator = UISelectionFeedbackGenerator()
                generator.prepare()
                generator.selectionChanged()
            } else if type == "status" {
                activity.update(
                    tvName: payload["tv"] as? String ?? "TV",
                    application: payload["app"] as? String ?? "Connected",
                    volume: payload["volume"] as? Int ?? 0,
                    maxVolume: payload["max"] as? Int ?? 0,
                    connected: payload["connected"] as? Bool ?? true
                )
            }
        }

        func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction,
                     decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
            guard let destination = navigationAction.request.url,
                  ["http", "https"].contains(destination.scheme?.lowercased() ?? ""),
                  destination.host == allowedHost else {
                decisionHandler(.cancel)
                return
            }
            decisionHandler(.allow)
        }

        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
            activity.update(tvName: "Webmote", application: "Reconnecting…", volume: 0, maxVolume: 0, connected: false)
        }

        func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
            activity.update(tvName: "Webmote", application: "Offline", volume: 0, maxVolume: 0, connected: false)
        }
    }
}
