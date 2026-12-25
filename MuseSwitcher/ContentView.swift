import SwiftUI

// 介面配色與 Android v1.1.0 一致：暖炭黑底 + 米白 + 陶土橘，
// 帳號頭像各有代表色。
private extension Color {
    static let ink = Color(red: 0x1C / 255, green: 0x19 / 255, blue: 0x17 / 255)
    static let cream = Color(red: 0xF7 / 255, green: 0xF1 / 255, blue: 0xE8 / 255)
    static let muted = Color(red: 0xA8 / 255, green: 0x9F / 255, blue: 0x93 / 255)
    static let accentOrange = Color(red: 0xE0 / 255, green: 0x7A / 255, blue: 0x4E / 255)
    static let avatarColors: [Color] = [
        Color(red: 0xC9 / 255, green: 0x6F / 255, blue: 0x4A / 255),
        Color(red: 0x2A / 255, green: 0x9D / 255, blue: 0x8F / 255),
        Color(red: 0x5B / 255, green: 0x6A / 255, blue: 0xBF / 255),
        Color(red: 0x9B / 255, green: 0x5D / 255, blue: 0xE5 / 255),
        Color(red: 0xD9 / 255, green: 0xA4 / 255, blue: 0x41 / 255),
        Color(red: 0xC7 / 255, green: 0x51 / 255, blue: 0x7A / 255),
    ]
}

struct ContentView: View {
    @EnvironmentObject private var store: AccountStore
    @State private var editingAccount: MuseAccount?
    @State private var draftName = ""
    @State private var clearingAccount: MuseAccount?
    @State private var deletingAccount: MuseAccount?
    @State private var progress: Double = 1
    @State private var canGoBack = false
    @State private var canGoForward = false

    private var appVersion: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.2.0"
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            if let account = store.selectedAccount {
                let webView = store.webView(for: account)
                // Keying by account id swaps in that account's own web view
                // (and its isolated login) when the tab changes.
                WebViewContainer(webView: webView)
                    .id(account.id)
                    .background(Color.white)
                    .overlay(alignment: .top) {
                        if progress < 1 {
                            ProgressView(value: progress)
                                .progressViewStyle(.linear)
                                .tint(.accentOrange)
                                .frame(height: 3)
                        }
                    }
                    .onAppear {
                        progress = webView.estimatedProgress
                        canGoBack = webView.canGoBack
                        canGoForward = webView.canGoForward
                    }
                    .onReceive(webView.publisher(for: \.estimatedProgress)) { value in
                        progress = value
                    }
                    .onReceive(webView.publisher(for: \.canGoBack)) { value in
                        canGoBack = value
                    }
                    .onReceive(webView.publisher(for: \.canGoForward)) { value in
                        canGoForward = value
                    }
            }
            bottomBar
        }
        .background(Color.ink.ignoresSafeArea())
        .alert("改名", isPresented: Binding(
            get: { editingAccount != nil },
            set: { if !$0 { editingAccount = nil } }
        )) {
            TextField("帳號名稱", text: $draftName)
            Button("取消", role: .cancel) { editingAccount = nil }
            Button("儲存") {
                if let account = editingAccount {
                    store.rename(account, to: draftName)
                }
                editingAccount = nil
            }
        }
        .confirmationDialog(
            "清除這個帳號的登入？其他帳號不受影響。",
            isPresented: Binding(
                get: { clearingAccount != nil },
                set: { if !$0 { clearingAccount = nil } }
            ),
            titleVisibility: .visible
        ) {
            Button("清除登入", role: .destructive) {
                if let account = clearingAccount {
                    store.clearLogin(account)
                    canGoBack = false
                    canGoForward = false
                    progress = 1
                    // Force the tab to rebuild with a fresh web view.
                    let id = account.id
                    store.selectedID = nil
                    DispatchQueue.main.async { store.selectedID = id }
                }
                clearingAccount = nil
            }
            Button("取消", role: .cancel) { clearingAccount = nil }
        }
        .confirmationDialog(
            "刪除這個帳號分頁？它的登入資料會一併清除。",
            isPresented: Binding(
                get: { deletingAccount != nil },
                set: { if !$0 { deletingAccount = nil } }
            ),
            titleVisibility: .visible
        ) {
            Button("刪除", role: .destructive) {
                if let account = deletingAccount {
                    store.delete(account)
                }
                deletingAccount = nil
            }
            Button("取消", role: .cancel) { deletingAccount = nil }
        }
    }

    private var header: some View {
        VStack(spacing: 12) {
            HStack(alignment: .center, spacing: 8) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Muse 帳號切換")
                        .font(.title3.weight(.bold))
                        .foregroundColor(.cream)
                    Text("v\(appVersion) · \(store.accounts.count) 個帳號 · 長按分頁管理")
                        .font(.caption)
                        .foregroundColor(.muted)
                }
                Spacer()
                if let account = store.selectedAccount {
                    iconButton("arrow.clockwise", label: "重新整理") {
                        store.webView(for: account).reload()
                    }
                }
                iconButton("plus", label: "新增帳號") {
                    store.addAccount()
                }
            }
            tabBar
        }
        .padding(.horizontal, 16)
        .padding(.top, 10)
        .padding(.bottom, 14)
        .background(
            LinearGradient(
                colors: [
                    Color(red: 0x2A / 255, green: 0x24 / 255, blue: 0x20 / 255),
                    Color(red: 0x16 / 255, green: 0x13 / 255, blue: 0x11 / 255),
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea(edges: .top)
        )
    }

    private func iconButton(
        _ systemName: String, label: String, action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.body.weight(.medium))
                .foregroundColor(.cream)
                .frame(width: 40, height: 40)
                .background(Color.white.opacity(0.15), in: Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }

    private var tabBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(Array(store.accounts.enumerated()), id: \.element.id) { index, account in
                    let active = account.id == store.selectedID
                    Button {
                        store.selectedID = account.id
                    } label: {
                        HStack(spacing: 8) {
                            Text(String(account.name.prefix(1)))
                                .font(.footnote.weight(.bold))
                                .foregroundColor(.white)
                                .frame(width: 28, height: 28)
                                .background(
                                    LinearGradient(
                                        colors: [
                                            Color.avatarColors[index % Color.avatarColors.count],
                                            Color.avatarColors[index % Color.avatarColors.count]
                                                .opacity(0.72),
                                        ],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    ),
                                    in: Circle()
                                )
                            Text(account.name)
                                .font(.subheadline.weight(active ? .bold : .regular))
                                .foregroundColor(
                                    active
                                        ? .ink
                                        : Color(red: 0xE7 / 255, green: 0xE0 / 255, blue: 0xD4 / 255))
                        }
                        .padding(.leading, 6)
                        .padding(.trailing, 16)
                        .padding(.vertical, 6)
                        .background(
                            active ? Color.cream : Color.white.opacity(0.12),
                            in: Capsule()
                        )
                        .overlay(
                            Capsule().stroke(
                                active ? Color.clear : Color.white.opacity(0.25),
                                lineWidth: 1
                            )
                        )
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("切換到\(account.name)")
                    .contextMenu {
                        Button("改名") {
                            draftName = account.name
                            editingAccount = account
                        }
                        Button("清除登入", role: .destructive) {
                            clearingAccount = account
                        }
                        if store.accounts.count > 1 {
                            Button("刪除分頁", role: .destructive) {
                                deletingAccount = account
                            }
                        }
                    }
                }
            }
        }
    }

    private var bottomBar: some View {
        HStack {
            if let account = store.selectedAccount {
                let webView = store.webView(for: account)
                Button { webView.goBack() } label: {
                    Image(systemName: "chevron.left")
                }
                .disabled(!canGoBack)
                Spacer()
                Button { webView.goForward() } label: {
                    Image(systemName: "chevron.right")
                }
                .disabled(!canGoForward)
                Spacer()
                Button { webView.reload() } label: {
                    Image(systemName: "arrow.clockwise")
                }
                Spacer()
                Menu {
                    Section("網頁縮放（\(Int((store.pageZoom * 100).rounded()))%）") {
                        Button {
                            store.pageZoom += 0.1
                        } label: {
                            Label("放大（+10%）", systemImage: "plus.magnifyingglass")
                        }
                        .disabled(store.pageZoom >= 2.0)

                        Button {
                            store.pageZoom -= 0.1
                        } label: {
                            Label("縮小（-10%）", systemImage: "minus.magnifyingglass")
                        }
                        .disabled(store.pageZoom <= 0.8)

                        Button {
                            store.resetPageZoom()
                        } label: {
                            Label(
                                "重設（\(Int((AccountStore.defaultPageZoom * 100).rounded()))%）",
                                systemImage: "arrow.counterclockwise"
                            )
                        }
                    }
                    Section("版面模式") {
                        Button {
                            store.useMobileLayout.toggle()
                        } label: {
                            Label(
                                store.useMobileLayout ? "切回預設版面" : "切換手機排版",
                                systemImage: store.useMobileLayout ? "ipad" : "iphone"
                            )
                        }
                    }
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "textformat.size")
                        Text("\(Int((store.pageZoom * 100).rounded()))%")
                            .font(.caption.monospacedDigit())
                    }
                }
                .accessibilityLabel("網頁縮放與版面")
                Spacer()
                Button {
                    webView.load(URLRequest(url: AccountStore.homeURL))
                } label: {
                    Image(systemName: "house")
                }
            }
        }
        .font(.body)
        .foregroundColor(.cream)
        .tint(.cream)
        .padding(.horizontal, 28)
        .padding(.vertical, 10)
        .background(Color.ink)
    }
}
