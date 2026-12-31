# PodWalk — iOS 三模式復古隨身聽播放器

> **由 [Antigravity](https://antigravity.google/) 生成** — 本 App 全程與 Google DeepMind 打造的 **Antigravity** 協作開發與生成。

<p align="center">
  <a href="README.md">English</a> •
  <b>繁體中文</b> •
  <a href="docs/INSTALL.zh-TW.md">安裝教學與常見問題</a> •
  <a href="https://github.com/tkuwill/podwalk-ios/releases/latest">下載 IPA</a>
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

**PodWalk** 是一款免費開源的三模式復古隨身聽 App，支援 **iOS 16.0+** 與全尺寸 iPhone 螢幕自適應（4.7 吋 SE 至 6.9 吋 Pro Max）。透過 iOS 原生 `MediaPlayer` 框架播放曲庫，**使用免費 Apple ID 側載即可使用**（免 Mac、免付費開發者帳號）。

---

## 設計初衷：為什麼做 PodWalk？

市面上的播放器不是需要付費、外觀不合胃口，就是塞滿太多東西——演算法推薦、電台、各種花俏欄位，原本只是想安靜聽首歌，點進去卻又開始滑手機，很難專心。**PodWalk** 希望回歸最純粹的起點：**讓播放器只為「好好聽音樂」而存在**。

- **為音樂而生的操作**：早期隨身聽的按鍵與選單也許有時代感，但每一個設計都只服務於選歌與播放，沒有多餘干擾。
- **保留真正隨機播放的驚喜感**：現代 App 即使開了隨機播放，仍能偷看、刪改或插播底下的待播清單；而在經典隨身聽裡，你永遠不知道下一首會響起什麼歌。
- **隨心切換、偶爾回味**：**MyMood Channels／我的心情** 延續經典情境頻道的盲盒驚喜感，同時保留一個溫柔的小升級——遇到特別喜歡的歌，依然可以開啟**單曲循環**反覆回味。

---

## 相容性說明

| 項目 | 支援範圍 |
| :--- | :--- |
| **系統版本** | **iOS 16.0 以上**（實機測試通過 **iOS 17**、**iOS 18**、**iOS 26**、**iOS 27.3.1**） |
| **音樂來源** | **Apple Music 資料庫，以及已同步至 iOS 內建「音樂」App 的本機音樂**（透過 Finder／Apple 裝置／iTunes 匯入）。*不支援 Spotify、YouTube Music、KKBOX 或直接從「檔案」App 匯入音檔。* |
| **支援機型尺寸** | **4.7 吋（iPhone SE 第 2 / 3 代）**、**5.4 吋（mini）**、**6.1 吋（標準版 / 16e / 17e）**、**6.7–6.9 吋（Plus / Pro Max）** |
| **內建 8 國語言** | **繁體中文**、**English**、**日本語**、**한국어**、**Français**、**Deutsch**、**Русский**、**Español** |
| **不支援機型** | 停留在 iOS 15 以下的舊裝置（如 iOS 12 的 iPhone 6） |

> [!NOTE]
> **關於「我的心情」自動分類說明**：每個人對同一首歌的氛圍感受原本就帶有主觀性（例如同一首歌有人覺得偏「抒情」、有人覺得偏「輕柔」，或兩者皆可）。此外，受限於 iOS 與 Apple Music DRM 無法讀取原始音訊波形（且多數串流歌曲沒有提供 BPM），**MyMood Channels／我的心情** 採用 100% 全自動的標籤與歌名語意規則推測（曲風、歌長、BPM〔若有〕與淨化後的歌名特徵），而非聲學波形分析；偶爾出現與個人直覺不同或較意外的歸類屬於正常現象，詳見 [常見問題](docs/INSTALL.zh-TW.md#為什麼有些歌曲會出現在很意外的我的心情頻道)。

---

## 三大復古模式（頂部一鍵切換）

### 1. Classic Wheel（轉盤機）
- 純硬體非觸控 LCD 螢幕，100% 由高精度極座標轉盤（`atan2`）操控，支援快速旋轉加速、Taptic 逐格震動與可選轉盤音效。
- 經典黑底倒影 **3D 唱片牆（Album Flow）**、分割封面主選單、**真硬體視窗清單**（按 `MENU` 零跳動原位返回、頂底循環跳轉）與頂緣**橘色實體 `HOLD` 鎖定開關**。
- 三款機身配色：**經典銀**、**曜石黑**、**黑紅特別版**。

### 2. Cassette Deck（卡帶機）
- 擬真雙軸轉動卡帶動畫，內建 **4 款經典磁帶殼**（**Type I 鐵帶**、**Type II 鉻帶**、**Type IV 黑金金屬帶**、**90 年代透明冰晶殼**）＋可切換**手寫磁帶貼紙**／**標準字體**。
- **Side A / Side B 翻面彩蛋**：3D 翻轉動畫＋**即時合成金屬機械「喀—嚓！」音效**與雙段震動，帶輪反轉並切換至歌單另一半。
- 三款機身風格：**1979 經典藍銀**、**鈦灰金屬**、**黑金夜光**。

### 3. Digital PW-463（數位隨身聽）
- 純硬體非觸控高對比深色螢幕，100% 由實體按鍵操作：
  - **MyMood Channels／我的心情**：10 個時段與情境頻道（無縫循環滑動、頻道內鎖定模式切換、退出後自動斷點接續原本歌曲與秒數，並分離曲庫同步與頻道分析——偵測未分析新歌自動提醒，按 `OPTION → 更新頻道` 手動分析入列）。*（詳見上方自動分類說明）*
  - **雙風格 `▲`/`▼` 封面瀏覽**：**3D 立體輸送帶**／**卡片側疊**、**逐張專輯不重複**（按 `BACK` 看該專輯曲目）／**逐首歌曲**、曲目文字開關。
  - **硬體清單與字母索引列**：頂部金色 **`◀ A · B · C · etc. ▶`** 快速跳轉、真硬體視窗（返回第一幀即停在原位）、頂底循環、全清單常駐綠色播放方塊（播放／暫停皆顯示）。
  - **其他亮點**：**復古時鐘／經典波紋螢幕保護**、**本機內嵌歌詞檢視**（`MPMediaItem.lyrics`）、狀態列標題右側常駐閃爍 **`HOLD` 黃標**、**背景／鎖定畫面睡眠定時器**、**12 段動態頻譜條**，以及三款陽極金屬配色（**寶藍／曜石黑／魅惑紅**）。

> 內建**非同步背景載入**與 **Lo-Fi 展示模式（Demo Mode）**（`AVAudioEngine` 即時合成音訊），未授權前也能直接試聽與操作所有按鍵。

---

## 快速安裝

- **直接下載 IPA（目前推薦）**：前往 **[Releases](https://github.com/tkuwill/podwalk-ios/releases/latest)** 下載 `PodWalk.ipa`，使用 **Sideloadly** 側載至 iPhone。
- **AltStore Classic / SideStore / BariStore 軟體源**（支援自動更新）：
  ```text
  https://raw.githubusercontent.com/tkuwill/podwalk-ios/master/source.json
  ```
- **完整圖文安裝教學與常見問題**（Sideloadly 無線自動續簽、BariStore／SideStore、GitHub Actions 自行編譯、EQ 與音樂來源說明）：
  → **[閱讀 `docs/INSTALL.zh-TW.md`](docs/INSTALL.zh-TW.md)**

> [!IMPORTANT]
> **側載帳號安全與 SideStore 現況提醒**：
> - **建議使用小號／副帳號 Apple ID**：為了保護主帳號安全，使用任何側載工具（Sideloadly／AltStore／SideStore／BariStore）時，強烈建議另辦一隻**專用的免費 Apple ID 副帳號（小號）**，不要直接使用你的主帳號登入。
> - **SideStore 目前無法新登入（`-20970` 災情）**：由於 Apple 收緊驗證機制，SideStore 目前正處於全球性的**無法新登入**狀態。在官方釋出修復版之前，建議改用 **Sideloadly**（電腦端）或 **[BariStore](https://github.com/barismd/BariStore)**（免電腦，跑在 `a-Shell` 內可直接訂閱 `source.json` 且不佔免費側載名額，詳見 [`docs/INSTALL.zh-TW.md`](docs/INSTALL.zh-TW.md#方法二altstore-classic--sidestore--baristore-軟體源支援自動更新)）。

---

## 貢獻者

- **[@tkuwill](https://github.com/tkuwill)** — 發起人、復古硬體操作與視覺設計指導、實機測試（iPhone SE 第 2 代／iPhone 16e／iPhone 17e）
- **Antigravity** *(Google DeepMind AI Assistant)* — 程式架構、SwiftUI 與音訊引擎實作、8 國語言與 GitHub Actions 自動化編譯發佈

## 開源授權與商標免責聲明

本專案以 **GPL-3.0** 條款開源（見 [`LICENSE`](LICENSE)）。

PodWalk 是一個非營利、獨立開發的開源復古音樂播放器致敬專案，與 Apple Inc.、Sony Corporation 或其關聯企業均無任何隸屬、贊助或背書關係。本專案僅透過 iOS 公開的官方 `MediaPlayer` / `AVFoundation` 框架播放使用者合法擁有或訂閱之個人媒體資料庫（Apple Music 或已同步之本機音樂），不提供任何音樂下載、不繞過數位版權管理（DRM）亦不規避訂閱驗證。文中提及之任何第三方品牌或產品名稱均屬其各自權利人所有。
