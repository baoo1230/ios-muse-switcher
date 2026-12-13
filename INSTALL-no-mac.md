# 沒有 Mac：編譯與安裝路線

## 編譯（不用 Mac）

用 GitHub Actions 的 macOS runner 在雲端編譯：
專案推上 GitHub → Actions → 手動觸發
`Build unsigned IPA` → 下載 artifact 裡的
`MuseSwitcher-unsigned.ipa`。

編出來的是「未簽名」IPA，不能直接裝，
要再用安裝者自己的 Apple 帳號簽名。

## 安裝（不用 Mac，但免費路線要一台 Windows）

### 路線 A：AltStore Classic（Windows PC）

1. Windows 裝 Apple 官網版 iTunes 與 iCloud（不要 Microsoft Store 版）。
2. 裝 AltServer（altstore.io），iPhone 用 USB 接上、點信任。
3. iTunes 開啟「透過 Wi-Fi 同步」，AltServer 選 Install AltStore。
4. iPhone 開啟開發者模式（設定 → 隱私權與安全性 → 開發者模式），
   並信任自己的 Apple 帳號（設定 → 一般 → VPN 與裝置管理）。
5. AltStore → My Apps → ＋ → 選 IPA，用自己的免費 Apple 帳號簽名安裝。
6. 之後每 7 天到期前，iPhone 與開著 AltServer 的 Windows
   在同一 Wi-Fi 時會自動續簽；也可以手動按 Refresh All。

限制：免費帳號簽的 app 7 天到期、同時最多 3 個側載 app；
只能簽裝在自己的手機。

### 路線 B：SideStore（第一次要電腦，之後手機自己續簽）

第一次安裝仍需電腦（Windows／Mac／Linux 都可）產生配對檔；
之後靠手機上的本機 VPN 在 Wi-Fi 下自己續簽，
不用電腦常開。設定步驟比 AltStore 多，
且配對檔失效時（例如 iOS 大更新後）要再接一次電腦。

### 路線 C：付費開發者帳號 + TestFlight（完全不用電腦）

Apple Developer Program US$99/年，雲端編譯後上傳 TestFlight，
邀請安裝者用 TestFlight app 安裝，效期約一年、不用續簽。
這是唯一「安裝者完全不用碰電腦」的正規路線。

## 不建議

- 付費簽名服務（共用企業證書）：證書隨時可能被 Apple 撤銷，
  app 會突然打不開；把 Apple 帳號密碼交給陌生服務也有風險。
- 來路不明的「免電腦安裝」工具：這類工具會經手 Apple 帳號密碼，
  只用官方來源、且先查證再用；新工具（例如宣稱 iOS 27
  可全程在手機上安裝的）尚未經我們實測，不先推薦。
