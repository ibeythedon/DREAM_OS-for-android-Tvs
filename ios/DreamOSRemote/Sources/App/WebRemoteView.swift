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
        .top #muteBtn { display: grid !important; flex: 0 0 46px; width: 46px; height: 46px; padding: 0; border: 1px solid rgba(255,255,255,.13); border-radius: 50%; background: #18181b; }
        .icon, .round, .rocker, .chip {
          background: rgba(24,24,27,.9) !important; border-color: rgba(255,255,255,.13) !important;
          box-shadow: inset 0 1px 0 rgba(255,255,255,.08), 0 6px 18px rgba(0,0,0,.4) !important;
        }
        /* Reference-style circular D-pad; the touch gesture remains active on its surface. */
        #directionPad, .pad {
          width: min(74vw, 31vh, 276px) !important; aspect-ratio: 1 / 1 !important;
          border-radius: 50% !important; background: #111113 !important;
          border: 1px solid rgba(255,255,255,.14) !important;
          box-shadow: inset 0 1px 0 rgba(255,255,255,.045), 0 12px 28px rgba(0,0,0,.48) !important;
        }
        #directionPad.is-active, .pad.is-active {
          border-color: rgba(255,255,255,.24) !important;
          box-shadow: inset 0 1px 0 rgba(255,255,255,.09), 0 12px 28px rgba(0,0,0,.48) !important;
        }
        .pad .arrow { color: #b8b8bd !important; }
        .pad .arrow svg { visibility: visible !important; }
        .pad .arrow:active, .pad .arrow.on { color: #fff !important; }
        .pad .ok { z-index: 2; color: #f5f5f7 !important; background: #1b1b1e !important; border-color: rgba(255,255,255,.13) !important; }
        .pad .ok:active, .pad .ok.on { background: #303034 !important; color: #fff !important; }
        .dreamos-app-dock { display: flex; justify-content: center; align-items: center; gap: 10px; min-height: 48px; margin-top: auto; }
        .dreamos-app-dock button { display: flex; align-items: center; justify-content: center; gap: 7px; min-width: 0; height: 44px; padding: 0 14px; border: 1px solid rgba(255,255,255,.12); border-radius: 24px; background: #171719; color: #f5f5f7; font: 600 13px/1 system-ui,-apple-system,sans-serif; }
        .dreamos-app-dock img { width: 22px; height: 22px; object-fit: contain; }
        .dreamos-nav { display: flex; justify-content: space-around; align-items: center; gap: 4px; width: 100%; min-height: 64px; margin-top: 2px; padding: 5px; border: 1px solid rgba(255,255,255,.14); border-radius: 30px; background: #111113; }
        .dreamos-nav .nav-item { display: flex; flex: 1; flex-direction: column; align-items: center; justify-content: center; gap: 3px; min-height: 52px; padding: 4px 2px; border: 0 !important; border-radius: 24px; background: transparent !important; box-shadow: none !important; color: #a1a1a6; font: 11px/1.1 system-ui,-apple-system,sans-serif; }
        .dreamos-nav .nav-item svg { width: 22px; height: 22px; }
        .dreamos-nav .nav-item.active { color: #40a9ff; background: #1c1c1f !important; }
        .dreamos-nav .nav-item .tab-label { display: block; }
        .dreamos-nav .nav-item.hidden { display: none !important; }
        .chips { display: none !important; }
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

      // Keep arrow taps, pad taps and swipes mapped to actual remote commands.
      const pad = document.getElementById('directionPad');
      if (pad && !pad.dataset.dreamosArrowInput) {
        pad.dataset.dreamosArrowInput = 'true';
        pad.addEventListener('pointerdown', event => {
          const arrow = event.target.closest && event.target.closest('.arrow');
          if (!arrow) return;
          event.preventDefault(); event.stopImmediatePropagation();
          arrow.setPointerCapture(event.pointerId); arrow.classList.add('on');
        }, true);
        pad.addEventListener('pointerup', event => {
          const arrow = event.target.closest && event.target.closest('.arrow');
          if (!arrow) return;
          event.preventDefault(); event.stopImmediatePropagation(); arrow.classList.remove('on');
          arrow.dispatchEvent(new MouseEvent('click', { bubbles: true, detail: 0 }));
        }, true);
        pad.addEventListener('pointercancel', event => {
          const arrow = event.target.closest && event.target.closest('.arrow');
          if (arrow) arrow.classList.remove('on');
        }, true);
      }

      // Reuse existing app, keyboard and Settings actions in a compact bottom bar.
      const app = document.querySelector('.app'), chips = document.querySelector('.chips');
      const appsButton = document.getElementById('appsBtn'), keyboardButton = document.getElementById('kbBtn');
      const settingsButton = document.querySelector('.top [data-key="settings"]');
      const top = document.querySelector('.top'), muteButton = document.getElementById('muteBtn');
      if (top && muteButton && !muteButton.dataset.dreamosPlaced) {
        muteButton.dataset.dreamosPlaced = 'true';
        top.insertBefore(muteButton, top.querySelector('#fullBtn') || settingsButton || null);
      }
      if (app && chips && !document.querySelector('.dreamos-nav')) {
        const nav = document.createElement('nav'); nav.className = 'dreamos-nav'; nav.setAttribute('aria-label', 'Remote navigation');
        const remoteButton = document.createElement('button'); remoteButton.className = 'nav-item active';
        remoteButton.innerHTML = '<svg viewBox="0 0 24 24" aria-hidden="true"><rect x="7" y="2.5" width="10" height="19" rx="2"/><path d="M10 6h4M10 17.5h4"/></svg><span class="tab-label">Remote</span>';
        remoteButton.addEventListener('click', () => { document.querySelectorAll('.scrim').forEach(sheet => sheet.classList.add('hidden')); nav.querySelectorAll('.nav-item').forEach(item => item.classList.remove('active')); remoteButton.classList.add('active'); });
        nav.appendChild(remoteButton);
        [[appsButton, 'Apps'], [keyboardButton, 'Keyboard'], [settingsButton, 'Settings']].forEach(([button, label]) => {
          if (!button) return;
          button.classList.add('nav-item'); button.classList.remove('chip', 'icon');
          let text = button.querySelector('.tab-label');
          if (!text) { text = document.createElement('span'); text.className = 'tab-label'; text.textContent = label; button.appendChild(text); }
          nav.appendChild(button);
        });
        app.appendChild(nav);
        chips.setAttribute('aria-hidden', 'true');
      }

      // Show only shortcuts for apps the TV itself reports as installed.
      const side = document.querySelector('.side'), controlRow = side && side.querySelector('.row');
      if (side && controlRow && !document.querySelector('.dreamos-app-dock')) {
        const dock = document.createElement('div'); dock.className = 'dreamos-app-dock'; dock.setAttribute('aria-label', 'Favorite apps');
        side.insertBefore(dock, document.querySelector('.chips'));
        const key = localStorage.getItem('webmote-key') || '';
        fetch('/api/apps', { headers: { 'X-Webmote-Key': key } }).then(response => response.ok ? response.json() : []).then(items => {
          const names = [['YouTube', /youtube/i], ['Netflix', /netflix/i], ['Prime Video', /prime video|amazon.*video/i]];
          names.forEach(([label, pattern]) => {
            const item = items.find(candidate => pattern.test(candidate.label || ''));
            if (!item) return;
            const button = document.createElement('button'); button.type = 'button'; button.setAttribute('aria-label', 'Open ' + label);
            const icon = document.createElement('img'); icon.alt = ''; icon.src = '/api/icon/' + encodeURIComponent(item.pkg);
            const caption = document.createElement('span'); caption.textContent = label; button.append(icon, caption);
            button.addEventListener('click', () => fetch('/api/launch', { method: 'POST', headers: { 'Content-Type': 'application/json', 'X-Webmote-Key': key }, body: JSON.stringify({ pkg: item.pkg }) }));
            dock.appendChild(button);
          });
        }).catch(() => {});
      }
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

    override var prefersStatusBarHidden: Bool { false }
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
