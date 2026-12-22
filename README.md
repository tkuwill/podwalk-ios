# PodWalk — 三模式復古隨身聽 Apple Music 播放器（iOS 18+）

專為 **iPhone 16e（6.1 吋 `390 × 844 pt`）** 與 **iOS 18+** 打造的懷舊多模式隨身聽 App，透過 iOS 原生 `MediaPlayer` 框架串接您的 Apple Music 資料庫（支援無損音質、杜比全景聲、背景播放、鎖定畫面控制與 AirPods 操作），**免費 Apple ID 透過 SideStore / Sideloadly 側載即可使用**。

## 三大復古模式（頂部一鍵切換）

1. **Classic Wheel（轉盤機模式）**
   - 經典分層 LCD 螢幕（主選單左右分割封面預覽、正在播放進度拉動模式）。
   - 高精度極座標旋轉盤（`atan2`）+ 防誤觸死區保護 + Taptic Engine 逐格震動回饋 + 可選轉盤音效。
   - 支援三款機身配色：**經典銀**、**曜石黑**、**黑紅特別版**。
2. **Cassette Deck（卡帶機模式）**
   - 擬真雙軸轉動卡帶動畫：左右捲軸依歌曲進度自動變化磁帶捲量。
   - 背光數位 LCD 螢幕 + 機械按鍵下壓手感與重擊震動回饋（`REW`、`PLAY/PAUSE`、`FF`、`STOP`、`選歌`）。
   - 支援三款機身風格：**1979 經典藍銀**、**鈦灰金屬**、**黑金夜光**。
3. **Digital PW-463（數位隨身聽模式）**
   - 陽極氧化金屬機身（**PW-463 寶藍 / 曜石黑 / 魅惑紅**）與黑框高對比深色螢幕。
   - 支援 **3×3 九宮格主選單**、**12 段動態頻譜條**、`BACK / HOME` 與 `OPTION` 雙側鍵、五向金屬圓盤與中央銀色播放鍵。
   - *註：因 iOS 系統不開放第三方 App 攔截 Apple Music 串流音訊，畫面上的 EQ 徽章僅為懷舊視覺顯示；如需調整 Apple Music 實際等化器，請至 iPhone「設定 → App → 音樂 → 等化器」。*

## 防卡死與內建試聽引擎
- **非同步背景載入**：讀取 Apple Music 資料庫不阻塞主執行緒，大型曲庫依然流暢。
- **內建 Lo-Fi 展示模式（Demo Mode）**：使用原生 `AVAudioEngine` 即時合成溫暖復古旋律，未授權或尚未加入歌曲前就能直接測試所有播放、暫停、切歌與拉動進度條功能。

---

## 如何在 Windows 上免 Mac 雲端編譯並安裝到 iPhone 16e

### 步驟 1：透過 GitHub Actions 自動編譯 `.ipa`
1. 推送程式碼到 GitHub 倉庫（`main` 或 `master` 分支）。
2. 打開 GitHub 網頁的 **Actions** 分頁，等待 `Build PodWalk iOS IPA` 執行完成。
3. 在該次執行的 **Artifacts** 下載 `PodWalk-iOS18-IPA`，解壓縮取得 `PodWalk.ipa`。

### 步驟 2：側載至 iPhone 16e（SideStore 或 Sideloadly）
- **SideStore（推薦無線續簽）**：直接在手機上匯入 `PodWalk.ipa` 安裝，每 7 天可於手機端無線續簽。
- **Sideloadly（Windows USB-C）**：
  1. 連接 iPhone 16e 與電腦並信任此電腦。
  2. 開啟 [Sideloadly](https://sideloadly.io/)，拖入 `PodWalk.ipa`、輸入 Apple ID 並按 **Start**（若覆蓋舊版卡在 83%，請先解鎖手機刪除舊版後重試）。
  3. 初次安裝請至 iPhone **設定 → 隱私權與安全性 → 開發者模式** 開啟，並於 **設定 → 一般 → VPN 與裝置管理** 信任憑證。

---

## 開源授權與商標免責聲明（License & Trademark Disclaimer）

- **開源授權**：本專案依據本倉庫內之 `LICENSE`（GPL-3.0）條款開源釋出。
- **免責聲明（中文）**：
  PodWalk 是一個非營利、獨立開發的開源復古音樂播放器致敬專案，與 Apple Inc.、Sony Corporation 或其關聯企業均無任何隸屬、贊助或背書關係。本專案僅透過 iOS 公開的官方 `MediaPlayer` / `AVFoundation` 框架播放使用者合法訂閱之個人媒體資料庫，不提供任何音樂下載、不繞過數位版權管理（DRM）亦不規避訂閱驗證。文中或技術討論提及之任何第三方品牌或產品名稱均屬其各自權利人所有。
- **Disclaimer (English)**:
  PodWalk is an independent, non-commercial, open-source retro music player tribute project. It is not affiliated with, endorsed by, sponsored by, or associated with Apple Inc., Sony Corporation, or any of their subsidiaries. This app strictly uses public Apple iOS frameworks (`MediaPlayer`, `AVFoundation`) to play media already authorized in the user's own library, does not download copyrighted content, and does not circumvent any DRM or subscription mechanisms. All third-party trademarks, product names, and logos mentioned for reference remain the property of their respective owners.
