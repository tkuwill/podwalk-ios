# PodWalk 安裝教學與常見問題

<p align="center">
  <a href="../README.zh-TW.md">← 返回 README</a> •
  <a href="INSTALL.md">English</a> •
  <b>繁體中文</b>
</p>

完全不需要 Mac 或付費開發者帳號——只要有**免費 Apple ID**，就能把 PodWalk 側載到 **iOS 16.0+** 的 iPhone 上使用。

> [!IMPORTANT]
> **帳號安全建議：請使用「小號／副帳號」免費 Apple ID**
> 所有側載工具（Sideloadly、AltStore、SideStore、BariStore）都需要登入 Apple ID 以申請 7 天免費開發者簽章。為了讓你的主力 iCloud／App Store 帳號完全隔離風險、避免觸發 Apple 安全冷卻或第三方登入問題，**強烈建議另外申請一隻專用的免費 Apple ID 副帳號（小號）**來側載，不要直接填入主帳號。
>
> *新辦小號提醒：剛註冊完的全新小號，建議先正常登入一次（例如瀏覽器登入 `account.apple.com` 或 App Store 正常啟用一下），並避免短時間內在側載工具反覆嘗試登入，否則容易觸發 Apple 的 24 小時自動安全審查。*

---

## 方法一：直接下載 IPA ＋ Sideloadly（Windows / macOS 推薦）

1. 開啟 **[Releases](https://github.com/tkuwill/podwalk-ios/releases/latest)** 頁面，直接點擊下載 **`PodWalk.ipa`**（免登入 GitHub、免解壓縮）。
2. 用傳輸線連接 iPhone 與電腦，並在手機上點選**信任此電腦**。
3. 開啟 [Sideloadly](https://sideloadly.io/)，拖入 `PodWalk.ipa`、登入 Apple ID 並按 **Start**。
   - *小提示：若覆蓋舊版時卡住，請先解鎖手機、手動刪除舊版 PodWalk 後再重試一次。*
4. **首次安裝必做（iPhone 端）**：
   - 前往 **設定 → 隱私權與安全性 → 開發者模式** 開啟（若提示重新開機請依指示重開）。
   - 前往 **設定 → 一般 → VPN 與裝置管理**，點選你的 Apple ID 並按**信任**。
5. *（選用：免插線自動 Wi-Fi 7 天續簽）*：
   - 在 Windows 的「**Apple 裝置（Apple Devices）**」App（或 macOS Finder／iTunes）勾選「**在 Wi-Fi 網路上顯示此 iPhone**」。
   - 在 Sideloadly 的 Start 左側開啟 **自動續簽（`🔄`）** 圖示。之後只要電腦與手機在同一個 Wi-Fi（或電腦連手機熱點）就會自動續滿 7 天。

---

## 方法二：AltStore Classic / SideStore / BariStore 軟體源（支援自動更新）

> [!WARNING]
> **SideStore 已知災情：目前無法進行新登入（錯誤碼 `-20970`）**
> 由於 Apple 近期收緊登入驗證機制，官方版 SideStore 目前在全球範圍內無法完成**全新登入**，會誤報「`Your account information was entered incorrectly. (-20970)`」（並非密碼打錯）。
> - **尚未登入 SideStore**：電腦安裝請暫時改用 **方法一（Sideloadly）**；若希望免電腦在手機上自動更新／續簽，目前可改用下方的 **[BariStore](https://github.com/barismd/BariStore)**，並留意 [SideStore 官方 GitHub Issues](https://github.com/SideStore/SideStore/issues) 等待修復。
> - **原本已經登入 SideStore**：在官方修好之前**請勿登出**。
> - **安全提醒**：切勿反覆嘗試登入（容易觸發 Apple ID 24 小時安全冷卻），也不要下載來路不明的民間魔改修復版 SideStore IPA。

若你使用 [BariStore](https://github.com/barismd/BariStore) *（免電腦，跑在 `a-Shell` 內，**不佔用免費帳號的 3 個側載 App 名額**——初始設定請依 BariStore 官方 GitHub 最新教學操作）*、[AltStore Classic](https://altstore.io/) 或 [SideStore](https://sidestore.io/)，可直接訂閱官方軟體源並自動接收新版推送：

1. 開啟 BariStore、AltStore Classic 或 SideStore → **Sources** → **`+`**。
2. 貼上以下網址：
   ```text
   https://raw.githubusercontent.com/tkuwill/podwalk-ios/master/source.json
   ```
3. 在新增的軟體源中找到 **PodWalk** 並點選安裝。

> **重要提醒**：請勿以同一個免費 Apple ID 同時混用 Sideloadly 與 BariStore／SideStore／AltStore，以免簽章憑證互相覆蓋失效。

---

## 方法三：透過 GitHub Actions 自行雲端編譯

1. Fork 或推送程式碼到你的 GitHub 倉庫（`main` 或 `master` 分支）。
2. 打開 **Actions** 分頁 → 點進最新一次完成的 `Build PodWalk iOS IPA`。
3. 下載 **Artifacts** 內的 **`PodWalk-iOS-IPA`**，解壓縮取得 `PodWalk.ipa`。
4. 依照上方「方法一」或「方法二」安裝到 iPhone。

---

## 常見問題（FAQ）

### 支援 Spotify、YouTube Music、KKBOX，或從「檔案」App 丟 MP3 嗎？
不支援。PodWalk 僅透過 iOS 官方 `MediaPlayer` 框架讀取系統音樂資料庫：
- **支援**：Apple Music 資料庫歌曲（支援無損／杜比全景聲），以及透過 Finder／Apple 裝置／iTunes 同步進 iOS 內建「音樂」App 的**本機音樂**（即使沒訂閱 Apple Music 也能完整使用）。
- **不支援**：Spotify、YouTube Music、KKBOX、Tidal，或直接從「檔案」App 匯入 MP3／FLAC。

### 授權後還是顯示展示模式（Demo Mode）或沒有歌？
1. 若為 Apple Music 訂閱戶，請確認 iPhone **設定 → App → 音樂 → 同步資料庫** 已開啟；若為本機檔案，請先確認內建「音樂」App 內已有同步好的歌曲。
2. 回到 PodWalk 點右上角 **Music／Demo** 膠囊 → **重新同步 Apple Music 資料庫**。

### 為什麼 PW-463 畫面上的 EQ 切換沒有改變實際音質？
因為 iOS 系統限制，第三方 App 無法攔截或修改 Apple Music／系統播放器的音訊輸出。PW-463 上的 EQ 標籤屬於懷舊視覺指示；若想調整 Apple Music 實際等化器，請至 iPhone **設定 → App → 音樂 → 等化器** 設定。

### 加了新歌，為什麼「我的心情」頻道沒有自動把它算進去？
這是比照經典隨身聽刻意分離的設計：
- 「重新同步資料庫」只會更新歌曲／專輯／歌手／播放列表，不會偷改心情頻道。
- 進入「我的心情」時若偵測到尚未分析的新歌，上方會跳出提示膠囊；只要按 **`OPTION → 更新頻道`**，就會把新歌分析進 10 個頻道並回報新增首數。

### 為什麼有些歌曲會出現在很意外的「我的心情」頻道？
> **使用說明**：心情頻道的歸類同時受到 **聽感主觀性** 與 **iOS 系統標籤限制** 影響，偶爾會出現與個人預期不同或較意外的結果。

1. **聽感本身具有主觀性**：同一首歌對不同閱聽人而言，本來就可能有人覺得屬於「抒情」、有人覺得屬於「輕柔」、或覺得放哪個頻道都合適，並沒有唯一標準答案。
2. **為何當年實體機幾乎能 100% 歸類，而 iOS App 無法？（DRM 與聲學分析差異）**：當年實體隨身聽（如經典 12 音階分析技術）能直接讀取 MP3／本機音檔的原始波形，量測每首歌真實的節拍快慢、鼓點規律、和弦音色與能量動態，將曲庫中**幾乎 100% 的歌曲**都精準對應到「快慢 × 情緒」的聲學座標上，因此幾乎每首歌都能自然落進對應頻道。但在 iOS 上，受限於 Apple Music DRM 保護，第三方 App 無法讀取音訊波形，且多數串流歌曲沒有提供 BPM，因此 PodWalk 只能透過 **100% 全自動的淨化標籤規則**（排除歌手／專輯名與宣傳括號干擾，結合曲風、歌長、編曲標籤、BPM〔若有〕與歌名語意互斥過濾）來推測歸類。
3. **覆蓋率會因個人曲庫而異（寧缺勿濫）**：正因無法進行波形聲學分析，並非曲庫中的每一首歌都會被硬塞進 8 個心情頻道。若曲庫包含本機 BPM 標籤或細分曲風（如 `Jazz`、`Acoustic`、`Metal`、`Electronic`），覆蓋率會較高；若以 Apple Music 串流的華語／粵語／日語泛用流行標籤為主，許多缺乏明確線索的曲目會刻意留白以避免瞎猜跑偏（並完整保留在「所有歌曲隨機播放」中），這屬於正常現象而非掃描異常。

為了保留經典隨身聽「完全交給機器決定、充滿驚喜感」的初衷，本功能刻意不提供手動改分或排除功能，後續仍會持續依實機回饋微調通用規則。

### 為什麼部分歌曲看不到歌詞？
PodWalk 讀取的是系統開放的**本機內嵌歌詞**（`MPMediaItem.lyrics`）。Apple Music 串流即時抓下來的動態歌詞，受 iOS 權限限制不開放給第三方 App 讀取。

### 「我的心情」時段頻道是如何劃分的？會自動切換嗎？
自 `v2.0.10` 起，**MyMood Channels／我的心情** 的時段切點已完全對齊經典隨身聽官方規格（依手機當地時間自動判定）；並於 **`v2.1.3`** 優化了時段收歌邏輯，從原本「雙頻道取平均」改為「**符合對應的任一氣氛即入選**」，解決上午、傍晚、午夜曲數偏少的問題：

| 時段頻道 | 時間範圍 | 對應收歌組合（`v2.1.3+`） |
| :--- | :--- | :--- |
| **上午（Morning）** | `05:00 – 09:59` | 休閒 ＋ 歡樂 |
| **白天（Daytime）** | `10:00 – 15:59` | 歡樂 ＋ 活力 |
| **傍晚（Evening）** | `16:00 – 18:59` | 沙發音樂 ＋ 輕柔 |
| **夜晚（Night）** | `19:00 – 23:59` | 抒情 ＋ 沙發音樂 |
| **午夜（Midnight）** | `00:00 – 04:59` | 輕柔 ＋ 休閒 |

經實機全天候不關閉 App 測試，時段自動切換機制已確認穩定運作（`09:17` **上午** → `10:57` **白天** → `16:11` **傍晚** → `22:14` **夜晚** → `04:57` **午夜**）；切點亦與經典實機完全同步（`00:00` 進午夜、`05:00` 進上午）。

### 各版本 iOS 實機測試結果＆鬧鐘響完續播行為
以下為目前實機跨版本測試結果：

| iOS 版本 | 實測機型 | Apple 內建「音樂」App（鎖屏鬧鐘後） | PodWalk 表現 |
| :--- | :--- | :--- | :--- |
| **iOS 17** | iPhone SE（第 2 代） | 正常自動續播 | 正常自動續播 |
| **iOS 18** | iPhone 16e | 正常自動續播 | 正常自動續播 |
| **iOS 26** | iPhone 17e | **會停掉不續播（iOS 26 系統 Bug）** | 鎖屏受 iOS 26 系統 Bug 影響不會背景續播，但**一解鎖回到 PodWalk 即自動接續播放** |
| **iOS 27.3.1** | iPhone 17e | 正常自動續播 | **正常自動續播**（`v2.0.10` 實測：播歌後切到鬧鐘頁面鎖屏、以及 PodWalk 停在前景直接鎖屏，鬧鐘響完皆會自動續播） |

在 **iOS 26** 上，系統「時鐘」鬧鐘按停止後不會派發中斷結束的續播訊號，連 Apple 內建「音樂」App 也會一起停掉；此問題已在 **iOS 27.3.1** 由系統端修復。若目前仍停留在 iOS 26，只需解鎖回到 PodWalk（會自動接續播放），或在鎖定畫面音樂小工具上點一下播放鍵即可。
