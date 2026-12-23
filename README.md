# PodWalk — Tri-Mode Retro Music Player for iOS

> **Built with [Antigravity](https://antigravity.google/)** — This app was designed and generated with **Antigravity** (Google DeepMind's agentic AI assistant).  
> **由 [Antigravity](https://antigravity.google/) 生成** — 本 App 全程與 Google DeepMind 打造的 **Antigravity** 協作開發與生成。

<p align="center">
  <a href="#english">English</a> • <a href="#繁體中文">繁體中文</a> • <a href="../../releases/latest">Download IPA</a>
</p>

<p align="center">
  <img src="docs/screenshots/classic-wheel-coverflow.jpg" width="23%" alt="Classic Wheel 3D Album Flow & HOLD Switch" />
  <img src="docs/screenshots/classic-wheel-menu.jpg" width="23%" alt="Classic Wheel Split Menu" />
  <img src="docs/screenshots/cassette-deck.jpg" width="23%" alt="Cassette Deck Crystal Clear Shell & Side B" />
  <img src="docs/screenshots/pw463-playing.jpg" width="23%" alt="Digital PW-463 Now Playing" />
</p>
<p align="center">
  <img src="docs/screenshots/pw463-mymood.jpg" width="23%" alt="Digital PW-463 MyMood Channels" />
  <img src="docs/screenshots/pw463-cover-belt.jpg" width="23%" alt="Digital PW-463 3D Conveyor Cover Scroll" />
  <img src="docs/screenshots/pw463-songs-index.jpg" width="23%" alt="Digital PW-463 All Songs Index Bar, Green Badge & HOLD" />
  <img src="docs/screenshots/pw463-screensaver.jpg" width="23%" alt="Digital PW-463 Classic Wave Screensaver" />
</p>

---

<a id="english"></a>

## English

**PodWalk** is a free, open-source, tri-mode retro portable music player for **iOS 16.0+**, designed to adapt across **all modern iPhone screen sizes** — from compact 4.7" screens (iPhone SE 2nd/3rd gen) to 6.1" standard models and 6.7"–6.9" Plus / Pro Max displays.

It connects directly to your Apple Music library via iOS's native `MediaPlayer` framework (supporting Lossless audio, Dolby Atmos, background playback, Lock Screen controls, and AirPods), and can be sideloaded with a **free Apple ID** via **Sideloadly** or **SideStore** — no Mac or paid developer account required.

### Compatibility

| Requirement | Supported |
| :--- | :--- |
| **iOS Version** | **iOS 16.0 or later** (iOS 16 / 17 / 18+) |
| **iPhone Screen Sizes** | Responsive layout for **4.7" (iPhone SE 2nd/3rd gen)**, **5.4" (mini)**, **6.1" (standard / 16e)**, and **6.7"–6.9" (Plus / Pro Max)** |
| **In-App Languages (8)** | **繁體中文**, **English**, **日本語**, **한국어**, **Français**, **Deutsch**, **Русский**, **Español** (switch anytime inside the app) |
| **Unsupported Legacy Devices** | Devices stuck on iOS 15 or older (e.g., iPhone 6 on iOS 12) are not supported, as PodWalk is built with modern SwiftUI (`iOS 16+`). |

### Three Retro Modes (One-Tap Top Switcher)

1. **Classic Wheel**
   - Authentic non-touchscreen LCD display driven 100% by the touch wheel: **3D Album Flow** album carousel with reflective floor, split-screen root menu, **deterministic hardware viewport lists** (zero scroll-from-top jumps when pressing `MENU`, instant top ↔ bottom wrap-around, green Now Playing badge across all lists), and Now Playing scrub mode.
   - Top-edge **physical orange `HOLD` slider switch** that locks all touch wheel inputs and displays a status-bar lock badge.
   - High-precision polar-coordinate touch wheel (`atan2`) with velocity acceleration, dead-zone protection, Taptic Engine tick feedback, and optional classic click sounds.
   - Three chassis finishes: **Classic Silver**, **Obsidian Black**, and **Black/Red Edition**.
2. **Cassette Deck**
   - Realistic dual-reel animated cassette with **4 retro cassette shells** (**Type I Normal Bias**, **Type II Chrome**, **Type IV Black & Gold Metal**, and **90s Crystal Clear**) plus toggleable **Handwritten Mixtape Label** (with ruled notebook lines) or **Clean Font**.
   - **Auto-Reverse `FLIP A/B`** Easter egg with **3D cassette flip animation**, synthesized **metallic mechanical "KA-CLACK!" sound** & dual-stage haptics, reversed reel motion, and Side A / Side B queue jumping.
   - Backlit digital LCD readout with tactile mechanical deck buttons (`REW`, `PLAY/PAUSE`, `FF`, `STOP` restarting cleanly from `0:00`, `Library`) and three deck styles: **1979 Classic Blue/Silver**, **Gunmetal Titanium**, and **Amber Nightglow**.
3. **Digital PW-463**
   - Authentic non-touchscreen glossy dark display operated 100% by hardware controls:
     - **MyMood Channels**: 10-channel time-of-day & mood radio (`▲`/`▼` seamless looping strip, right-edge 10-dot rail, golden triangles, mode-switch lock while inside channels, automatic pre-mood track & timestamp resume on exit, and `OPTION → Update Channels` with unanalyzed new-song detection).
     - **Dual-Style `▲`/`▼` Cover Scroll**: Switch between **3D Tilted Conveyor Belt** and **Card Cascade**, **Unique Albums** (`BACK → Album Tracks`) or **Songs**, and optional **Track Info Text**.
     - **Hardware Lists & Alphabet Index Bar**: Top `◀ A · B · C · etc. ▶` quick-jump section bar on Songs / Albums / Artists (`◀`/`▶` jumps letter buckets), deterministic hardware viewport (preserves exact row position on `BACK`), wrap-around navigation, and classic retro green Now Playing badge (visible while playing or paused across all lists).
     - **Standby Screensaver & Embedded Lyrics**: Idle **Retro Digital Clock** or **Classic Flowing Wave** screensaver (wake on any button) + hardware-scrolled **Embedded Lyrics** viewer (`MPMediaItem.lyrics`).
     - **Physical `HOLD` Lock Switch**: Top slider revealing an always-visible yellow `HOLD` status-bar badge that blinks on locked button presses.
     - **Background / Lock-Screen Sleep Timer**, **12-band live spectrum visualizer**, **hierarchical `OPTION` menu**, **long-press `◀◀`/`▶▶` fast seek**, and 3 anodized finishes (**Deep Blue**, **Obsidian Black**, **Crimson Red**).
   - *Note: Because iOS does not allow third-party apps to intercept Apple Music audio streams, the on-screen EQ badge is a nostalgic visual indicator. To adjust real Apple Music EQ, go to iPhone **Settings → Apps → Music → EQ**.*

### Smooth Performance & Built-In Demo Audio
- **Non-blocking Async Loading**: Reads your Apple Music library on a background thread so even large libraries stay responsive.
- **Built-In Lo-Fi Demo Mode**: Synthesizes warm retro electric-piano loops in real time using native `AVAudioEngine`, letting you test all buttons, wheels, and scrubbing immediately before granting Apple Music permission.

### How to Build & Install via GitHub (No Mac Required)

#### Step 1: Download `PodWalk.ipa`
- **Direct Download (Recommended — No GitHub account required)**:
  1. Open the **[Releases](../../releases/latest)** page on the right sidebar of this repository.
  2. Click **`PodWalk.ipa`** directly to download (no unzipping needed).
- **Or Build Yourself via GitHub Actions**:
  1. Fork or clone this repository and push to `main` or `master`.
  2. Open the **Actions** tab → latest `Build PodWalk iOS IPA` run → download **`PodWalk-iOS-IPA`** under Artifacts and unzip to get `PodWalk.ipa`.

#### Step 2: Sideload to Your iPhone (Sideloadly or SideStore)
- **Sideloadly (Recommended on Windows / macOS)**:
  1. Connect your iPhone to your PC/Mac via USB and tap **Trust** on your iPhone.
  2. Open [Sideloadly](https://sideloadly.io/), drag `PodWalk.ipa` into the window, sign in with your Apple ID, and click **Start**.
  3. *(Optional Wireless Auto-Refresh)*: Enable **Show this iPhone when on Wi-Fi** in the **Apple Devices** app (or iTunes), and toggle on the **Automatic Refresh (`🔄`)** icon next to **Start** in Sideloadly so your app refreshes automatically over Wi-Fi / hotspot every 7 days.
  4. On first install, enable **Settings → Privacy & Security → Developer Mode**, and trust your certificate under **Settings → General → VPN & Device Management**.
- **AltStore Classic / SideStore Source (Auto-Updates)**:
  - Copy the official source URL below and add it under **Sources → `+`** in [AltStore Classic](https://altstore.io/) or [SideStore](https://sidestore.io/) to install and receive automatic updates:
    ```text
    https://raw.githubusercontent.com/tkuwill/podwalk-ios/master/source.json
    ```
  - *(Avoid mixing Sideloadly and SideStore/AltStore with the same free Apple ID, as signing on one revokes the other's certificate.)*

---

<a id="繁體中文"></a>

## 繁體中文

**PodWalk** 是一款免費開源的三模式復古隨身聽 App，支援 **iOS 16.0+** 與**全尺寸 iPhone 螢幕自適應**（從 4.7 吋 iPhone SE 第 2/3 代、mini、6.1 吋標準機型到 6.7–6.9 吋 Plus / Pro Max 皆可滿版順暢使用）。

透過 iOS 原生 `MediaPlayer` 框架直接串接您的 Apple Music 資料庫（支援無損音質、杜比全景聲、背景播放、鎖定畫面控制與 AirPods 操作），**使用免費 Apple ID 透過 Sideloadly 或 SideStore 側載即可使用**，完全不需要 Mac 或付費開發者帳號。

### 相容性說明

| 項目 | 支援範圍 |
| :--- | :--- |
| **系統版本** | **iOS 16.0 以上**（iOS 16 / 17 / 18+） |
| **支援機型尺寸** | 全尺寸動態適配：**4.7 吋（iPhone SE 第 2 / 3 代）**、**5.4 吋（mini）**、**6.1 吋（標準版 / 16e）**、**6.7–6.9 吋（Plus / Pro Max）** |
| **內建 8 國語言** | **繁體中文**、**English**、**日本語**、**한국어**、**Français**、**Deutsch**、**Русский**、**Español**（可於 App 內即時自由切換） |
| **不支援之舊機型** | 停留在 iOS 15 以下的舊裝置（例如最高僅支援至 iOS 12 的 iPhone 6）因系統不支援現代 SwiftUI 框架，無法安裝運行。 |

### 三大復古模式（頂部一鍵切換）

1. **Classic Wheel（轉盤機模式）**
   - 還原純硬體非觸控 LCD 螢幕，100% 由轉盤操控：支援經典黑底倒影 **3D 唱片牆（Album Flow）橫向翻唱片**、主選單左右分割封面預覽、**真硬體視窗清單**（按 `MENU` 返回上一頁零跳動原位還原、頂底循環跳轉、跨所有清單常駐經典綠色播放標誌）與正在播放進度拉動模式。
   - 螢幕頂緣配備經典**橘色實體 `HOLD` 鎖定開關**，推上後鎖住轉盤防誤觸並在狀態列顯示鎖頭。
   - 高精度極座標旋轉盤（`atan2`）＋快速旋轉加速＋防誤觸死區保護＋Taptic Engine 逐格震動回饋與可選轉盤音效。
   - 三款機身配色：**經典銀**、**曜石黑**、**黑紅特別版**。
2. **Cassette Deck（卡帶機模式）**
   - 擬真雙軸轉動卡帶動畫，內建 **4 款經典磁帶殼樣式**（**Type I 鐵帶**、**Type II 鉻帶**、**Type IV 黑金金屬帶**、**90 年代透明冰晶殼**），並可一鍵切換 **手寫磁帶貼紙（附藍線筆記本橫線）** 或 **標準字體**。
   - **Side A / Side B 翻面（Auto-Reverse）彩蛋**：按下 `翻面` 觸發 **3D 卡帶翻轉動畫**、**即時合成三段式金屬機械「喀—嚓！」音效**與雙段震動，反轉帶輪並跳至歌單另一面播放。
   - 背光數位 LCD 螢幕＋機械按鍵手感（`REW`、`PLAY/PAUSE`、`FF`、`STOP` 歸零從頭播、`選歌`），支援三款機身風格：**1979 經典藍銀**、**鈦灰金屬**、**黑金夜光**。
3. **Digital PW-463（數位隨身聽模式）**
   - 還原純硬體非觸控高對比深色螢幕，100% 由實體按鍵操作：
     - **MyMood Channels／我的心情**：10 個時段與情境頻道（無縫上下循環滑動、右側 10 圓點指示列、金色三角形、頻道內自動鎖定模式切換、退出時自動記憶並斷點接續進頻道前的歌與秒數，並分離曲庫同步與頻道分析——偵測未分析新歌自動跳提醒，按 `OPTION → 更新頻道` 手動分析入列）。
     - **雙風格 `▲`/`▼` 專輯封面瀏覽**：可自由切換**3D 立體輸送帶**／**卡片側疊**、**逐張專輯不重複**（按 `BACK` 顯示該專輯所有歌曲）／**逐首歌曲**，以及**曲目文字開關**。
     - **實機字母索引列與真硬體視窗清單**：全部歌曲／專輯／歌手頂部配備金色 **`◀ A · B · C · etc. ▶`** 首字跳轉條（按 `◀`/`▶` 快速跨區），返回上一頁第一幀直接停在原位、頂底循環跳轉，並於所有歌曲清單左側顯示經典綠色播放方塊（播放與暫停皆常駐顯示）。
     - **待機螢幕保護與內嵌歌詞**：閒置自動進入 **復古時鐘** 或 **經典波紋** 待機畫面（按任意鍵喚醒），並支援透過 `OPTION → 顯示歌詞` 讀取本機內嵌歌詞（`MPMediaItem.lyrics`）以 `▲▼` 捲動閱讀。
     - **實體 `HOLD` 鎖定開關**：開啟後狀態列標題右側常駐顯示經典亮黃 **`HOLD`** 方塊，鎖定中誤按任何按鍵會閃爍提醒並攔截操作。
     - 支援**鎖定畫面／背景倒數睡眠定時器**、**12 段動態頻譜條**、**階層式 `OPTION` 選單**、**長按 `◀◀`/`▶▶` 快退快轉**與三款陽極金屬配色（**寶藍／曜石黑／魅惑紅**）。
   - *註：因 iOS 系統不開放第三方 App 攔截 Apple Music 串流音訊，畫面上的 EQ 徽章僅為懷舊視覺顯示；如需調整 Apple Music 實際等化器，請至 iPhone「設定 → App → 音樂 → 等化器」。*

### 防卡死與內建試聽引擎
- **非同步背景載入**：讀取 Apple Music 資料庫不阻塞主執行緒，大型曲庫依然流暢。
- **內建 Lo-Fi 展示模式（Demo Mode）**：使用原生 `AVAudioEngine` 即時合成溫暖復古旋律，未授權或尚未加入歌曲前就能直接測試所有播放、暫停、切歌與拉動進度條功能。

### 如何透過 GitHub 雲端編譯並安裝到 iPhone（免 Mac）

#### 步驟 1：下載 `PodWalk.ipa`
- **直接下載（推薦，免登入 GitHub、免解壓縮）**：
  1. 點開本倉庫右側的 **[Releases](../../releases/latest)** 頁面。
  2. 直接點擊 **`PodWalk.ipa`** 即可下載。
- **或透過 GitHub Actions 自行雲端編譯**：
  1. Fork 或推送程式碼到 GitHub 倉庫（`main` 或 `master` 分支）。
  2. 打開 **Actions** 分頁 → 點進最新一次完成的 `Build PodWalk iOS IPA` → 下載 **Artifacts** 內的 **`PodWalk-iOS-IPA`** 並解壓縮取得 `PodWalk.ipa`。

#### 步驟 2：側載至 iPhone（Sideloadly 或 SideStore）
- **Sideloadly（Windows / macOS 推薦）**：
  1. 用傳輸線連接 iPhone 與電腦並點選信任此電腦。
  2. 開啟 [Sideloadly](https://sideloadly.io/)，拖入 `PodWalk.ipa`、登入 Apple ID 並按 **Start**（若覆蓋舊版卡住，請先解鎖手機刪除舊版後重試）。
  3. *（選用：免插線自動 Wi-Fi 續簽）*：在 Windows 的「**Apple 裝置（Apple Devices）**」App（或 iTunes）中勾選「**在 Wi-Fi 網路上顯示此 iPhone**」，並在 Sideloadly 的 Start 左側開啟 **自動續簽（`🔄`）**，以後電腦與手機同 Wi-Fi 或連手機熱點即可自動續滿 7 天。
  4. 初次安裝請至 iPhone **設定 → 隱私權與安全性 → 開發者模式** 開啟，並於 **設定 → 一般 → VPN 與裝置管理** 信任憑證。
- **AltStore Classic / SideStore 軟體源（支援自動更新）**：
  - 複製以下官方軟體源網址，到 [AltStore Classic](https://altstore.io/) 或 [SideStore](https://sidestore.io/) 的 **Sources → `+`** 貼上，即可一鍵安裝並自動接收未來新版推送：
    ```text
    https://raw.githubusercontent.com/tkuwill/podwalk-ios/master/source.json
    ```
  - *（請勿以同一個免費 Apple ID 同時混用 Sideloadly 與 SideStore／AltStore，以免簽章憑證互相覆蓋。）*

---

## Contributors / 貢獻者

- **[@tkuwill](https://github.com/tkuwill)** — Creator, Product & Retro Hardware Design Direction, Real-Device Testing (iPhone 16e & iPhone SE 2nd Gen) / 發起人、復古硬體操作與視覺設計指導、實機測試
- **Antigravity** *(Google DeepMind AI Assistant)* — Architecture, SwiftUI & AVFoundation Implementation, 8-Language Localization, GitHub Actions CI/CD / 程式架構、SwiftUI 與音訊引擎實作、8 國語言與自動化編譯發佈

---

## License & Trademark Disclaimer / 開源授權與商標免責聲明

- **License**: Released under the **GPL-3.0** license (see [`LICENSE`](LICENSE)).
- **Disclaimer (English)**:
  PodWalk is an independent, non-commercial, open-source retro music player tribute project. It is not affiliated with, endorsed by, sponsored by, or associated with Apple Inc., Sony Corporation, or any of their subsidiaries. This app strictly uses public Apple iOS frameworks (`MediaPlayer`, `AVFoundation`) to play media already authorized in the user's own library, does not download copyrighted content, and does not circumvent any DRM or subscription mechanisms. All third-party trademarks, product names, and logos mentioned for reference remain the property of their respective owners.
- **免責聲明（中文）**：
  PodWalk 是一個非營利、獨立開發的開源復古音樂播放器致敬專案，與 Apple Inc.、Sony Corporation 或其關聯企業均無任何隸屬、贊助或背書關係。本專案僅透過 iOS 公開的官方 `MediaPlayer` / `AVFoundation` 框架播放使用者合法訂閱之個人媒體資料庫，不提供任何音樂下載、不繞過數位版權管理（DRM）亦不規避訂閱驗證。文中或技術討論提及之任何第三方品牌或產品名稱均屬其各自權利人所有。
