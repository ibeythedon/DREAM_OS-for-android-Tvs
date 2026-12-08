import SwiftUI
import UIKit
import WebKit

struct WebRemoteView: UIViewControllerRepresentable {
    let url: URL
    let activity: RemoteActivityManager

    func makeCoordinator() -> Coordinator {
        Coordinator(activity: activity, allowedHost: url.host, connectionURL: url)
    }

    func makeUIViewController(context: Context) -> RemoteScreenController {
        let controller = RemoteScreenController(coordinator: context.coordinator)
        controller.load(url)
        return controller
    }

    func updateUIViewController(_ controller: RemoteScreenController, context: Context) {
        context.coordinator.allowedHost = url.host
        context.coordinator.connectionURL = url
        controller.load(url)
    }

    fileprivate static let bridgeScript = #"""
    (() => {
      const postPairingKey = key => {
        try { window.webkit.messageHandlers.dreamos.postMessage({type: 'pairing', key}); } catch (_) {}
      };
      const storage = Storage.prototype;
      const originalGetItem = storage.getItem;
      const originalSetItem = storage.setItem;
      const originalRemoveItem = storage.removeItem;
      storage.getItem = function(name) {
        const value = originalGetItem.call(this, name);
        if (name === 'webmote-key' && value) postPairingKey(value);
        return value;
      };
      storage.setItem = function(name, value) {
        originalSetItem.call(this, name, value);
        if (name === 'webmote-key' && value) postPairingKey(String(value));
      };
      storage.removeItem = function(name) {
        originalRemoveItem.call(this, name);
        if (name === 'webmote-key') postPairingKey('');
      };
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

    fileprivate static let fullScreenStyle = #"""
    (() => {
      const style = document.createElement('style');
      style.textContent = `
        html, body { width: 100% !important; height: 100% !important; min-height: 100% !important; overflow-x: hidden !important; }
        html, body, .app { background-color: #000 !important; background-image: none !important; }
        body::before { content: none !important; display: none !important; }
        :root {
          --bg: #000 !important; --surface: rgba(18,18,20,.94) !important;
          --surface-2: rgba(28,28,30,.98) !important; --press: rgba(255,255,255,.12) !important;
          --line: rgba(255,255,255,.14) !important; --text: #f5f5f7 !important;
          --muted: #a1a1a6 !important; --accent: #e5e5ea !important; --accent-ink: #050505 !important;
        }
        .top { background: rgba(12,12,14,.88) !important; border-color: rgba(255,255,255,.12) !important; }
        .icon, .round, .rocker, .chip {
          background: rgba(24,24,27,.9) !important; border-color: rgba(255,255,255,.13) !important;
          box-shadow: inset 0 1px 0 rgba(255,255,255,.08), 0 6px 18px rgba(0,0,0,.4) !important;
        }
        /* Keep Webmote's square swipe surface: swipes send directions, taps send OK. */
        #directionPad, .pad {
          width: min(74vw, 31vh, 276px) !important; aspect-ratio: 1 / 1 !important;
          border-radius: 28px !important; background: #0a0a0c !important;
          border: 1px solid rgba(255,255,255,.14) !important;
          box-shadow: inset 0 1px 0 rgba(255,255,255,.06), 0 12px 28px rgba(0,0,0,.48) !important;
        }
        #directionPad.is-active, .pad.is-active {
          border-color: rgba(255,255,255,.24) !important;
          box-shadow: inset 0 1px 0 rgba(255,255,255,.09), 0 12px 28px rgba(0,0,0,.48) !important;
        }
        .vol { background: #09090b !important; border-color: rgba(255,255,255,.14) !important; }
        .vol i { background: linear-gradient(90deg, #b9c0cc, #f5f5f7) !important; box-shadow: none !important; }
        .sheet { background: rgba(10,10,12,.98) !important; }
        body { min-height: 100svh !important; min-height: 100dvh !important; }
        .app { width: 100% !important; height: 100svh !important; height: 100dvh !important; min-height: 0 !important; max-width: none !important; }
        @media (max-width: 460px) { .app { gap: 12px !important; padding-top: calc(env(safe-area-inset-top) + 8px) !important; padding-bottom: calc(env(safe-area-inset-bottom) + 10px) !important; } }
        #power { width: 62px !important; height: 62px !important; flex: 0 0 62px !important; }
        #power svg { width: 29px !important; height: 29px !important; }
      `;
      (document.head || document.documentElement).appendChild(style);
    })();
    """#

    final class Coordinator: NSObject, WKScriptMessageHandler, WKNavigationDelegate {
        private let activity: RemoteActivityManager
        var allowedHost: String?
        var connectionURL: URL?

        init(activity: RemoteActivityManager, allowedHost: String?, connectionURL: URL) {
            self.activity = activity
            self.allowedHost = allowedHost
            self.connectionURL = connectionURL
        }

        func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
            guard let payload = message.body as? [String: Any],
                  let type = payload["type"] as? String else { return }
            if type == "haptic" {
                let generator = UIImpactFeedbackGenerator(style: .heavy)
                generator.prepare()
                generator.impactOccurred(intensity: 0.9)
            } else if type == "pairing" {
                let key = payload["key"] as? String ?? ""
                if key.isEmpty {
                    TVConnectionStore.clear()
                } else if let connectionURL {
                    TVConnectionStore.save(baseURL: connectionURL, key: key)
                }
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

final class RemoteScreenController: UIViewController {
    private let coordinator: WebRemoteView.Coordinator
    private var webView: WKWebView?

    override var prefersStatusBarHidden: Bool { true }
    override var prefersHomeIndicatorAutoHidden: Bool { true }
    override var preferredScreenEdgesDeferringSystemGestures: UIRectEdge { .bottom }

    init(coordinator: WebRemoteView.Coordinator) {
        self.coordinator = coordinator
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported")
    }

    override func loadView() {
        let root = UIView()
        root.backgroundColor = .black
        view = root
    }

    func load(_ url: URL) {
        if webView == nil {
            let content = WKUserContentController()
            content.add(coordinator, name: "dreamos")
            content.addUserScript(WKUserScript(source: WebRemoteView.bridgeScript, injectionTime: .atDocumentStart, forMainFrameOnly: true))
            content.addUserScript(WKUserScript(source: WebRemoteView.fullScreenStyle, injectionTime: .atDocumentEnd, forMainFrameOnly: true))

            let configuration = WKWebViewConfiguration()
            configuration.userContentController = content
            configuration.allowsInlineMediaPlayback = true

            let web = WKWebView(frame: .zero, configuration: configuration)
            web.navigationDelegate = coordinator
            web.scrollView.contentInsetAdjustmentBehavior = .never
            web.scrollView.bounces = false
            web.isOpaque = false
            web.backgroundColor = view.backgroundColor
            web.scrollView.backgroundColor = view.backgroundColor
            web.translatesAutoresizingMaskIntoConstraints = false
            view.addSubview(web)
            NSLayoutConstraint.activate([
                web.leadingAnchor.constraint(equalTo: view.leadingAnchor),
                web.trailingAnchor.constraint(equalTo: view.trailingAnchor),
                web.topAnchor.constraint(equalTo: view.topAnchor),
                web.bottomAnchor.constraint(equalTo: view.bottomAnchor)
            ])
            webView = web
        }
        guard webView?.url != url else { return }
        webView?.load(URLRequest(url: url, cachePolicy: .useProtocolCachePolicy, timeoutInterval: 15))
    }
}
