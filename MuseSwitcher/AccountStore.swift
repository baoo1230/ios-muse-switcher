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

    /// Live web views are kept per account so switching tabs does not reload
    /// the page or lose scroll position.
    private var webViews: [UUID: WKWebView] = [:]

    private static let accountsKey = "muse-switcher-accounts-v1"
    private static let selectedKey = "muse-switcher-selected-v1"
    static let homeURL = URL(string: "https://muse.ai/")!

    init() {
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
        let osVersion = UIDevice.current.systemVersion.replacingOccurrences(of: ".", with: "_")
        let shortVersion = UIDevice.current.systemVersion
        if UIDevice.current.userInterfaceIdiom == .pad {
            webView.customUserAgent = "Mozilla/5.0 (iPad; CPU OS \(osVersion) like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/\(shortVersion) Mobile/15E148 Safari/604.1"
        } else {
            webView.customUserAgent = "Mozilla/5.0 (iPhone; CPU iPhone OS \(osVersion) like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/\(shortVersion) Mobile/15E148 Safari/604.1"
        }
        webView.allowsBackForwardNavigationGestures = true
        webView.scrollView.keyboardDismissMode = .interactive
        webViews[account.id] = webView
        webView.load(URLRequest(url: Self.homeURL))
        return webView
    }

    private func save() {
        if let data = try? JSONEncoder().encode(accounts) {
            UserDefaults.standard.set(data, forKey: Self.accountsKey)
        }
    }
}
