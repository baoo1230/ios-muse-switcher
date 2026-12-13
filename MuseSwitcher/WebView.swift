import SwiftUI
import WebKit

struct WebViewContainer: UIViewRepresentable {
    let webView: WKWebView

    func makeUIView(context: Context) -> WKWebView {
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

    func updateUIView(_ uiView: WKWebView, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator() }

    final class Coordinator: NSObject, WKNavigationDelegate, WKUIDelegate {
        @objc func refresh(_ sender: UIRefreshControl) {
            // The refresh control's superview chain leads back to the web view's scroll view.
            var view: UIView? = sender.superview
            while let current = view, !(current is WKWebView) {
                view = current.superview
            }
            (view as? WKWebView)?.reload()
            sender.endRefreshing()
        }

        // Links that would open a new window load in the same account's web view,
        // so they stay inside that account's isolated data store.
        func webView(_ webView: WKWebView,
                     createWebViewWith configuration: WKWebViewConfiguration,
                     for navigationAction: WKNavigationAction,
                     windowFeatures: WKWindowFeatures) -> WKWebView? {
            if navigationAction.targetFrame == nil,
               let url = navigationAction.request.url {
                webView.load(URLRequest(url: url))
            }
            return nil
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
