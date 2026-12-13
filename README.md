# Muse 快速切換帳號 iOS 版（私人用，不上架）

跟 Android 版同一個構想：一個 app、上方分頁切換帳號，
每個分頁登入不同 Muse 帳號、同時保持登入、互不串號。

## 原理

- iOS 17 起，`WKWebsiteDataStore(forIdentifier:)` 可以給每個帳號
  一份獨立且持久的網站資料（Cookie、localStorage、IndexedDB）。
  一個 UUID = 一個帳號 = 一份登入狀態，跟 Android 版的
  WebView Profile 是同一個概念。
- app 本身不讀取、不儲存任何密碼或 Cookie，只保管分頁名稱與 UUID。
- 功能：分頁切換、＋新增帳號、長按分頁改名／清除該帳號登入／
  刪除分頁、下拉重新整理、上一頁／下一頁／重新整理／回首頁。

## 跟 PWA 多圖示版的差別

PWA 版是 iOS 系統把同一個網站裝多次，所以變成一堆分開的 app；
這個原生版才是單一 app 內分頁切換。代價是安裝門檻：
iOS app 一定要簽名才能裝到 iPhone 上，沒有 Android 那種
直接丟 APK 安裝的路。

## 安裝路線（三選一）

1. **有 Mac + Xcode（免費）**：用免費 Apple 帳號（Personal Team）
   簽名裝到自己的 iPhone。限制：7 天到期要重新裝一次、
   每台裝置最多 3 個這種 app、只能裝自己的裝置。
2. **沒 Mac，用 AltStore / SideStore**：先用 GitHub Actions
   （macOS runner）編出未簽名 IPA，再用 AltStore/SideStore
   以免費 Apple 帳號簽名安裝；一樣是 7 天到期，
   靠 AltStore 在同一 Wi-Fi 下自動續簽。
3. **Apple Developer Program（US$99/年）**：TestFlight 或
   Ad Hoc 安裝，效期約一年、可分享給別人裝（例如 nina），
   不用每 7 天續簽。

注意：免費簽名只能裝「簽名者自己」的裝置。nina 要裝，
要用她自己的 Apple 帳號簽（路線 1 或 2），或用付費帳號
TestFlight 邀請她（路線 3）。

## 編譯

阿弟的電腦是 Linux、沒有 Xcode，無法在本機編譯或簽名 iOS app。
本專案附 `.github/workflows/build-unsigned-ipa.yml`，
推上 GitHub 後手動觸發即可在 macOS runner 上編出未簽名 IPA。
本機有 Mac 的話：`brew install xcodegen && xcodegen generate`，
再用 Xcode 開 `MuseSwitcher.xcodeproj`。

## 未驗證

- 程式碼尚未實際編譯過（無 Mac 環境），第一次編譯可能要修小錯。
- muse.ai 在 WKWebView 裡登入是否順利未實測
  （Android 版登入也尚未實測）；若登入流程擋內嵌 WebView，
  需要再想辦法（例如改用 ASWebAuthenticationSession 輔助登入，
  但那跟分頁隔離的 Cookie 不互通，未必可行）。
- WKWebView 沒有 Web Push，app 內不會有 Muse 推播通知；
  要通知仍需保留官方 app 或 PWA 圖示。
- 需要 iOS 17 以上（分頁隔離 API 的最低版本）。
