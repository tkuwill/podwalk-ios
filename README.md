# PodWalk — Tri-Mode Retro Music Player for iOS

> **Built with [Antigravity](https://antigravity.google/)** — Designed and generated with **Antigravity** (Google DeepMind's agentic AI assistant).

<p align="center">
  <b>English</b> •
  <a href="README.zh-TW.md">繁體中文</a> •
  <a href="docs/INSTALL.md">Install Guide & FAQ</a> •
  <a href="https://github.com/tkuwill/podwalk-ios/releases/latest">Download IPA</a>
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

**PodWalk** is a free, open-source, tri-mode retro portable music player for **iOS 16.0+** that adapts across all modern iPhone sizes (4.7" SE to 6.9" Pro Max). Powered by iOS's native `MediaPlayer` framework — sideload easily with a **free Apple ID** (no Mac or paid developer account required).

---

## Design Philosophy — Why PodWalk?

Modern music apps show you too much — algorithmic recommendations, radio feeds, and endless clutter that turn quiet listening into another doom-scrolling session. PodWalk was built to stay free and bring back one simple goal: **listening to music without distractions**.

- **Built purely for playback**: Classic portable players could feel tactile and layered, yet every single button existed for one purpose — picking and playing your music.
- **The thrill of true shuffle**: Modern apps expose your "Up Next" queue, letting you peek ahead, delete skips, or reorder tracks until shuffle stops feeling random. PodWalk keeps what's coming next a mystery — just like the golden era of portable audio.
- **Spontaneous mood radio, with a gentle touch**: **MyMood Channels** revives the spirit of classic time-of-day and mood channels where every switch feels unexpected — while adding **Repeat One**, so whenever a song hits just right, you can savor it on loop.

---

## Compatibility

| Requirement | Supported |
| :--- | :--- |
| **iOS Version** | **iOS 16.0 or later** (real-device verified on **iOS 17**, **iOS 18**, **iOS 26**, and **iOS 27.3.1**) |
| **Music Source** | **Apple Music library & local music synced to the iOS Music app** (via Finder / Apple Devices / iTunes). *Spotify, YouTube Music, KKBOX, and direct Files-app MP3/FLAC import are not supported.* |
| **iPhone Screen Sizes** | **4.7" (iPhone SE 2nd/3rd gen)**, **5.4" (mini)**, **6.1" (standard / 16e / 17e)**, and **6.7"–6.9" (Plus / Pro Max)** |
| **In-App Languages (8)** | **繁體中文**, **English**, **日本語**, **한국어**, **Français**, **Deutsch**, **Русский**, **Español** |
| **Unsupported Devices** | Legacy devices stuck on iOS 15 or older (e.g., iPhone 6 on iOS 12) |

> [!NOTE]
> **About MyMood Channels Classification**: Mood perception is naturally subjective — the same track may feel *Emotional* to one listener, *Mellow* to another, or fit both. Additionally, because iOS and Apple Music DRM prevent reading raw audio waveforms (and most streaming tracks omit BPM), **MyMood Channels** uses 100% automatic metadata heuristics (`genre`, `duration`, `bpm` when available, and sanitized title cues) rather than acoustic analysis. Occasional surprises or differing interpretations are part of the classic "let the player decide" experience — see the [FAQ](docs/INSTALL.md#why-do-some-songs-appear-in-unexpected-mymood-channels) for details.

---

## Three Retro Modes (One-Tap Top Switcher)

### 1. Classic Wheel
- Pure non-touchscreen LCD operated 100% by a high-precision polar touch wheel (`atan2`) with velocity acceleration, Taptic tick feedback, and optional click sounds.
- **3D Album Flow** carousel, split-screen root menu, deterministic hardware viewport lists (zero scroll-from-top jumps on `MENU`, instant wrap-around), and a **physical orange `HOLD` switch**.
- 3 finishes: **Classic Silver**, **Obsidian Black**, and **Black/Red Edition**.

### 2. Cassette Deck
- Dual-reel animated cassette with **4 shell styles** (**Type I Normal**, **Type II Chrome**, **Type IV Metal**, **Crystal Clear**) and toggleable **Handwritten Mixtape Label** or **Clean Font**.
- **`FLIP A/B` Auto-Reverse** with 3D flip animation, **synthesized metallic "KA-CLACK!" sound**, dual-stage haptics, and reversed reel motion.
- 3 deck themes: **1979 Classic Blue/Silver**, **Gunmetal Titanium**, and **Amber Nightglow**.

### 3. Digital PW-463
- Pure non-touchscreen glossy display driven 100% by hardware controls:
  - **MyMood Channels**: 10-channel time-of-day & mood radio with seamless looping strip, mode-switch lock while inside channels, exact pre-mood track/timestamp resume on exit, and manual **`OPTION → Update Channels`** analysis with unanalyzed new-song detection. *(See classification note above.)*
  - **Dual-Style `▲`/`▼` Cover Scroll**: **3D Tilted Conveyor Belt** or **Card Cascade**, **Unique Albums** (`BACK → Album Tracks`) or **Songs**, and optional track info text.
  - **Hardware Lists & Alphabet Index**: Top `◀ A · B · C · etc. ▶` quick-jump bar, deterministic viewport (keeps exact row on `BACK`), wrap-around navigation, and green Now Playing badge across all lists (playing & paused).
  - **Extras**: **Retro Clock / Classic Wave screensaver**, **embedded lyrics viewer** (`MPMediaItem.lyrics`), **physical `HOLD` switch** with blinking status badge, **background/lock-screen sleep timer**, **12-band spectrum visualizer**, and 3 anodized colors (**Deep Blue**, **Obsidian Black**, **Crimson Red**).

> Includes **async background library loading** and a **Built-In Lo-Fi Demo Mode** (`AVAudioEngine`) so you can try everything right away before granting Apple Music permission.

---

## Quick Install

- **Direct IPA Download (Recommended)**: Grab `PodWalk.ipa` from **[Releases](https://github.com/tkuwill/podwalk-ios/releases/latest)** and sideload with **Sideloadly**.
- **AltStore Classic / SideStore / BariStore Source** (auto-updates):
  ```text
  https://raw.githubusercontent.com/tkuwill/podwalk-ios/master/source.json
  ```
- **Full Step-by-Step Guide & FAQ** (Sideloadly wireless refresh, BariStore / SideStore, GitHub Actions build, EQ & music source notes):
  → **[Read `docs/INSTALL.md`](docs/INSTALL.md)**

> [!IMPORTANT]
> **Sideloading Account & SideStore Notice**:
> - **Use a secondary/burner Apple ID**: For account safety, we strongly recommend creating a **dedicated secondary free Apple ID** for sideloading tools (Sideloadly / AltStore / SideStore / BariStore) instead of entering your primary Apple ID.
> - **SideStore new-login outage (`-20970`)**: SideStore is currently experiencing a widespread Apple authentication issue that blocks **new sign-ins**. Until SideStore releases an official fix, please use **Sideloadly** (PC) or **[BariStore](https://github.com/barismd/BariStore)** (PC-free via `a-Shell`, uses `source.json`, and does not take up a free sideload slot — see [`docs/INSTALL.md`](docs/INSTALL.md#method-2-altstore-classic--sidestore--baristore-source-auto-updates)).

---

## Contributors

- **[@tkuwill](https://github.com/tkuwill)** — Creator, Product & Retro Hardware Design Direction, Real-Device Testing (iPhone SE 2nd Gen / iPhone 16e / iPhone 17e)
- **Antigravity** *(Google DeepMind AI Assistant)* — Architecture, SwiftUI & AVFoundation Implementation, 8-Language Localization, GitHub Actions CI/CD

## License & Disclaimer

Released under the **GPL-3.0** license ([`LICENSE`](LICENSE)).

PodWalk is an independent, non-commercial, open-source retro music player tribute project. It is not affiliated with, endorsed by, sponsored by, or associated with Apple Inc., Sony Corporation, or any of their subsidiaries. This app strictly uses public Apple iOS frameworks (`MediaPlayer`, `AVFoundation`) to play media already authorized in the user's own library (Apple Music subscription or locally synced music), does not download copyrighted content, and does not circumvent any DRM or subscription mechanisms. All third-party trademarks, product names, and logos mentioned for reference remain the property of their respective owners.
