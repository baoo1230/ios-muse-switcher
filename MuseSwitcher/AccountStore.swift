import Foundation
import UIKit
import WebKit

struct MuseAccount: Identifiable, Codable, Equatable {
    var id: UUID
    var name: String
    /// Identifies this account's persistent WKWebsiteDataStore.
    /// One UUID = one isolated cookie jar / storage = one Muse login.
    var storeID: UUID

    init(name: String) {
        self.id = UUID()
        self.name = name
        self.storeID = UUID()
    }
}

@MainActor
final class AccountStore: ObservableObject {
    @Published var accounts: [MuseAccount] {
        didSet { save() }
    }
    @Published var selectedID: UUID? {
        didSet {
            UserDefaults.standard.set(selectedID?.uuidString, forKey: Self.selectedKey)
        }
    }
    @Published var pageZoom: Double {
        didSet {
            let clamped = min(max((pageZoom * 10).rounded() / 10, 0.8), 2.0)
            if pageZoom != clamped {
                pageZoom = clamped
                return
            }
            UserDefaults.standard.set(pageZoom, forKey: Self.pageZoomKey)
            for webView in webViews.values {
                webView.pageZoom = pageZoom
            }
        }
    }
    @Published var useMobileLayout: Bool {
        didSet {
            UserDefaults.standard.set(useMobileLayout, forKey: Self.mobileLayoutKey)
            applyUserAgentAndReloadAll()
        }
    }

    /// Live web views are kept per account so switching tabs does not reload
    /// the page or lose scroll position.
    private var webViews: [UUID: WKWebView] = [:]

    private static let accountsKey = "muse-switcher-accounts-v1"
    private static let selectedKey = "muse-switcher-selected-v1"
    private static let pageZoomKey = "muse-switcher-page-zoom-v1"
    private static let mobileLayoutKey = "muse-switcher-mobile-layout-v1"
    static let homeURL = URL(string: "https://muse.ai/")!

    static var defaultPageZoom: Double {
        UIDevice.current.userInterfaceIdiom == .pad ? 1.2 : 1.0
    }

    init() {
        if let savedZoom = UserDefaults.standard.object(forKey: Self.pageZoomKey) as? Double {
            pageZoom = min(max((savedZoom * 10).rounded() / 10, 0.8), 2.0)
        } else {
            pageZoom = Self.defaultPageZoom
        }
        if let savedMobile = UserDefaults.standard.object(forKey: Self.mobileLayoutKey) as? Bool {
            useMobileLayout = savedMobile
        } else {
            useMobileLayout = false
        }
        if let data = UserDefaults.standard.data(forKey: Self.accountsKey),
           let decoded = try? JSONDecoder().decode([MuseAccount].self, from: data),
           !decoded.isEmpty {
            accounts = decoded
        } else {
            accounts = [MuseAccount(name: "帳號 1"), MuseAccount(name: "帳號 2")]
        }
        if let raw = UserDefaults.standard.string(forKey: Self.selectedKey),
           let id = UUID(uuidString: raw),
           accounts.contains(where: { $0.id == id }) {
            selectedID = id
        } else {
            selectedID = accounts.first?.id
        }
    }

    var selectedAccount: MuseAccount? {
        accounts.first(where: { $0.id == selectedID }) ?? accounts.first
    }

    func addAccount() {
        let account = MuseAccount(name: "帳號 \(accounts.count + 1)")
        accounts.append(account)
        selectedID = account.id
    }

    func rename(_ account: MuseAccount, to name: String) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty,
              let index = accounts.firstIndex(where: { $0.id == account.id }) else { return }
        accounts[index].name = trimmed
    }

    /// Clears only this account's login/storage. Other accounts are untouched.
    func clearLogin(_ account: MuseAccount) {
        webViews[account.id]?.stopLoading()
        webViews.removeValue(forKey: account.id)
        WKWebsiteDataStore.remove(forIdentifier: account.storeID) { _ in }
    }

    func delete(_ account: MuseAccount) {
        guard accounts.count > 1 else { return }
        clearLogin(account)
        accounts.removeAll(where: { $0.id == account.id })
        if selectedID == account.id {
            selectedID = accounts.first?.id
        }
    }

    func webView(for account: MuseAccount) -> WKWebView {
        if let existing = webViews[account.id] {
            return existing
        }
        let configuration = WKWebViewConfiguration()
        // iOS 17+: a persistent, isolated data store per account.
        // This is the iOS equivalent of the Android version's WebView profiles.
        configuration.websiteDataStore = WKWebsiteDataStore(forIdentifier: account.storeID)
        configuration.allowsInlineMediaPlayback = true
        configuration.mediaTypesRequiringUserActionForPlayback = []
        // Allow JS window.open() so features like Spaces open reliably in the same tab.
        configuration.preferences.javaScriptCanOpenWindowsAutomatically = true
        configuration.defaultWebpagePreferences.allowsContentJavaScript = true

        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.customUserAgent = userAgent(forMobileLayout: useMobileLayout)
        webView.pageZoom = pageZoom
        webView.allowsBackForwardNavigationGestures = true
        webView.scrollView.keyboardDismissMode = .interactive
        webViews[account.id] = webView
        webView.load(URLRequest(url: Self.homeURL))
        return webView
    }

    func resetPageZoom() {
        pageZoom = Self.defaultPageZoom
    }

    private func userAgent(forMobileLayout mobile: Bool) -> String {
        let osVersion = UIDevice.current.systemVersion.replacingOccurrences(of: ".", with: "_")
        let shortVersion = UIDevice.current.systemVersion
        if UIDevice.current.userInterfaceIdiom == .pad && !mobile {
            return "Mozilla/5.0 (iPad; CPU OS \(osVersion) like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/\(shortVersion) Mobile/15E148 Safari/604.1"
        }
        return "Mozilla/5.0 (iPhone; CPU iPhone OS \(osVersion) like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/\(shortVersion) Mobile/15E148 Safari/604.1"
    }

    private func applyUserAgentAndReloadAll() {
        let ua = userAgent(forMobileLayout: useMobileLayout)
        for webView in webViews.values {
            webView.customUserAgent = ua
            webView.reload()
        }
    }

    private func save() {
        if let data = try? JSONEncoder().encode(accounts) {
            UserDefaults.standard.set(data, forKey: Self.accountsKey)
        }
    }
}
