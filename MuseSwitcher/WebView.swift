import SwiftUI
import UIKit
import WebKit

struct WebViewContainer: UIViewRepresentable {
    let webView: WKWebView

    func makeUIView(context: Context) -> WKWebView {
        context.coordinator.parentWebView = webView
        webView.navigationDelegate = context.coordinator
        webView.uiDelegate = context.coordinator
        if webView.scrollView.refreshControl == nil {
            let refresh = UIRefreshControl()
            refresh.addTarget(context.coordinator,
                              action: #selector(Coordinator.refresh(_:)),
                              for: .valueChanged)
            webView.scrollView.refreshControl = refresh
        }
        return webView
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {
        context.coordinator.parentWebView = uiView
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    final class Coordinator: NSObject, WKNavigationDelegate, WKUIDelegate {
        weak var parentWebView: WKWebView?
        private var pendingPopupWebView: WKWebView?

        @objc func refresh(_ sender: UIRefreshControl) {
            if let parent = parentWebView {
                parent.reload()
            } else {
                var view: UIView? = sender.superview
                while let current = view, !(current is WKWebView) {
                    view = current.superview
                }
                (view as? WKWebView)?.reload()
            }
            sender.endRefreshing()
        }

        // Links/popups that would open a new window load in the same account's
        // web view so they stay inside that account's isolated data store.
        // Also handles deferred window.open("", "_blank") followed by location assignment,
        // which some SPA pages (e.g. Spaces) use.
        func webView(_ webView: WKWebView,
                     createWebViewWith configuration: WKWebViewConfiguration,
                     for navigationAction: WKNavigationAction,
                     windowFeatures: WKWindowFeatures) -> WKWebView? {
            guard navigationAction.targetFrame == nil else { return nil }
            if let url = navigationAction.request.url,
               url.absoluteString != "about:blank",
               let scheme = url.scheme?.lowercased(),
               scheme == "http" || scheme == "https" {
                webView.load(URLRequest(url: url))
                return nil
            }
            // Capture deferred navigation from window.open() without an initial URL.
            let popup = WKWebView(frame: .zero, configuration: configuration)
            popup.navigationDelegate = self
            popup.customUserAgent = webView.customUserAgent
            pendingPopupWebView = popup
            return popup
        }

        func webView(_ webView: WKWebView,
                     decidePolicyFor navigationAction: WKNavigationAction,
                     decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
            if webView === pendingPopupWebView {
                if let url = navigationAction.request.url,
                   let scheme = url.scheme?.lowercased(),
                   scheme == "http" || scheme == "https" {
                    parentWebView?.load(URLRequest(url: url))
                    pendingPopupWebView = nil
                    decisionHandler(.cancel)
                    return
                }
                decisionHandler(.allow)
                return
            }

            if let url = navigationAction.request.url,
               let scheme = url.scheme?.lowercased(),
               !["http", "https", "about", "blob", "data"].contains(scheme) {
                UIApplication.shared.open(url)
                decisionHandler(.cancel)
                return
            }
            decisionHandler(.allow)
        }

        func webView(_ webView: WKWebView,
                     didFail navigation: WKNavigation!,
                     withError error: Error) {
            if webView === pendingPopupWebView {
                pendingPopupWebView = nil
            }
        }

        func webView(_ webView: WKWebView,
                     didFailProvisionalNavigation navigation: WKNavigation!,
                     withError error: Error) {
            if webView === pendingPopupWebView {
                pendingPopupWebView = nil
            }
        }

        // Allow camera/microphone only for Muse's own pages (voice features),
        // never silently for arbitrary sites the page might navigate to.
        func webView(_ webView: WKWebView,
                     requestMediaCapturePermissionFor origin: WKSecurityOrigin,
                     initiatedByFrame frame: WKFrameInfo,
                     type: WKMediaCaptureType,
                     decisionHandler: @escaping (WKPermissionDecision) -> Void) {
            let host = origin.host.lowercased()
            if host == "muse.ai" || host.hasSuffix(".muse.ai") {
                decisionHandler(.grant)
            } else {
                decisionHandler(.prompt)
            }
        }
    }
}
