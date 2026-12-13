import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var store: AccountStore
    @State private var editingAccount: MuseAccount?
    @State private var draftName = ""
    @State private var clearingAccount: MuseAccount?
    @State private var deletingAccount: MuseAccount?

    var body: some View {
        VStack(spacing: 0) {
            tabBar
            Divider()
            if let account = store.selectedAccount {
                // Keying by account id swaps in that account's own web view
                // (and its isolated login) when the tab changes.
                WebViewContainer(webView: store.webView(for: account))
                    .id(account.id)
                    .ignoresSafeArea(edges: .bottom)
            }
            Divider()
            bottomBar
        }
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

    private var tabBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(store.accounts) { account in
                    Button {
                        store.selectedID = account.id
                    } label: {
                        Text(account.name)
                            .font(.subheadline.weight(
                                account.id == store.selectedID ? .bold : .regular))
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(
                                account.id == store.selectedID
                                    ? Color.accentColor.opacity(0.18)
                                    : Color.secondary.opacity(0.10),
                                in: Capsule())
                    }
                    .buttonStyle(.plain)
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
                Button {
                    store.addAccount()
                } label: {
                    Image(systemName: "plus")
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(Color.secondary.opacity(0.10), in: Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("新增帳號")
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
        }
    }

    private var bottomBar: some View {
        HStack {
            if let account = store.selectedAccount {
                let webView = store.webView(for: account)
                Button { webView.goBack() } label: {
                    Image(systemName: "chevron.left")
                }
                .disabled(!webView.canGoBack)
                Spacer()
                Button { webView.goForward() } label: {
                    Image(systemName: "chevron.right")
                }
                .disabled(!webView.canGoForward)
                Spacer()
                Button { webView.reload() } label: {
                    Image(systemName: "arrow.clockwise")
                }
                Spacer()
                Button {
                    webView.load(URLRequest(url: AccountStore.homeURL))
                } label: {
                    Image(systemName: "house")
                }
            }
        }
        .font(.body)
        .padding(.horizontal, 28)
        .padding(.vertical, 10)
    }
}
