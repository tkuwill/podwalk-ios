# PodWalk — iPod Classic / Walkman 雙模式 Apple Music 播放器（iOS 18+）

專為 **iPhone 16e（6.1 吋 `390 × 844 pt`）** 與 **iOS 18+** 打造的復古隨身聽 App，直接透過 iOS 原生 `MediaPlayer` 引擎串接您的 Apple Music 資料庫（支援無損音質、杜比全景聲、背景播放、鎖定畫面控制與 AirPods 操作），**免費 Apple ID 側載即可使用**。

## 主要特色

- **iPod Classic 模式**
  - 經典分層 LCD 螢幕（主畫面採 iPod Classic 6th/7th Gen 經典左右分割封面預覽）。
  - 高精度 **Click Wheel 轉盤**：極座標角度演算法（`atan2`）+ 防誤觸死區保護 + Taptic Engine 逐格震動回饋 + 可選經典轉盤音效。
  - 正在播放頁按「中間鍵」可切換進度條拉動模式，轉動轉盤即可微調進度。
  - 支援三款機身配色：**經典銀**、**曜石黑**、**黑紅特別版**。
- **Sony Walkman 卡帶模式**
  - 擬真雙軸轉動卡帶動畫：左右捲軸會依歌曲進度自動變化磁帶捲量。
  - 背光數位 LCD 顯示面板 + 機械按鍵下壓手感與重擊震動回饋（`REW`、`PLAY/PAUSE`、`FF`、`STOP`、`EJECT 選歌`）。
  - 支援三款機身風格：**TPS-L2 經典藍銀**、**WM 鈦灰金屬**、**黑金夜光**。
- **絕不卡死設計**
  - 非同步背景載入 Apple Music 資料庫，曲庫再大也不會凍結畫面。
  - 內建 **展示模式（Demo Mode）**，未授權或尚未加入歌曲前即可立即體驗所有介面、轉盤與卡帶動畫。

---

## 如何在 Windows 上免 Mac 雲端編譯並安裝到 iPhone 16e

### 步驟 1：上傳到 GitHub 自動編譯 `.ipa`
1. 在 GitHub 建立一個新的 Repository（例如 `podwalk-ios`，建議設為 Public 可免費無限次使用 macOS 雲端編譯；Private 也有每月免費額度）。
2. 將整個 `retro-music-ios/` 資料夾的內容推送到該 Repository 的 `main` 分支：
   ```powershell
   cd retro-music-ios
   git init
   git add .
   git commit -m "Initial PodWalk iOS 18 app"
   git branch -M main
   git remote add origin https://github.com/<你的帳號>/podwalk-ios.git
   git push -u origin main
   ```
3. 打開 GitHub 網頁的 **Actions** 分頁，等待 `Build PodWalk iOS IPA` 執行完成（約 2～4 分鐘）。
4. 點進該次執行結果，在最下方的 **Artifacts** 下載 `PodWalk-iOS18-IPA`，解壓縮即可取得 `PodWalk.ipa`。

### 步驟 2：在 Windows 用 Sideloadly 裝進 iPhone 16e
1. 在 Windows 安裝 [Sideloadly](https://sideloadly.io/)（並安裝 Apple 官方版 iTunes / iCloud，勿用 Microsoft Store 版）。
2. 用 USB-C 線連接 **iPhone 16e** 與電腦，在手機上點「信任此電腦」。
3. 開啟 Sideloadly，把 `PodWalk.ipa` 拖進去，輸入您的免費 Apple ID，按下 **Start**。
4. 安裝完成後，到 iPhone 的：
   - **設定 → 隱私權與安全性 → 開發者模式**（開啟並重開機）
   - **設定 → 一般 → VPN 與裝置管理** → 信任您的 Apple ID 憑證
5. 打開 **PodWalk**，允許存取「媒體與 Apple Music」即可開始聽歌！

> **無線續簽建議**：如果您希望每 7 天不必插線就能自動續簽，推薦在 iPhone 16e 上安裝 **SideStore**，之後就能直接在手機上匯入 `PodWalk.ipa` 並無線續簽。

---

## 使用小提醒
- 免費 Apple ID 側載版會讀取您 Apple Music **資料庫**中所有歌曲、專輯、藝人與歌單。
- 若想聽尚未加入資料庫的新歌，只要先在系統內建「音樂」App 點擊「+ 加入資料庫」，再回到 PodWalk 點右上角重新同步即可。
