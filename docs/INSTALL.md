# PodWalk Installation Guide & FAQ

<p align="center">
  <a href="../README.md">← Back to README</a> •
  <b>English</b> •
  <a href="INSTALL.zh-TW.md">繁體中文</a>
</p>

No Mac or paid Apple Developer account is required — you can install PodWalk on **iOS 16.0+** using a **free Apple ID**.

> [!IMPORTANT]
> **Account Safety Recommendation — Use a Secondary (Burner) Apple ID**:
> Sideloading tools (Sideloadly, AltStore, SideStore, BariStore) require signing in with an Apple ID to generate a 7-day free signing certificate. To keep your main iCloud / App Store account completely isolated from Apple security cooldowns or third-party login issues, **we strongly recommend registering a dedicated free secondary Apple ID** solely for sideloading rather than using your primary Apple ID.
>
> *Tip for brand-new Apple IDs: After registering a new secondary account, sign in normally once (e.g., via `account.apple.com` or the App Store) and avoid rapid repeated login retries in sideloading tools, which can trigger Apple's automated 24-hour account security review.*

---

## Method 1: Direct Download + Sideloadly (Windows / macOS)

1. Open the **[Releases](https://github.com/tkuwill/podwalk-ios/releases/latest)** page and download **`PodWalk.ipa`** directly (no unzipping needed).
2. Connect your iPhone to your PC/Mac via USB and tap **Trust** on your iPhone.
3. Open [Sideloadly](https://sideloadly.io/), drag `PodWalk.ipa` into the window, sign in with your Apple ID, and click **Start**.
   - *Tip: If overwriting an older version gets stuck, unlock your iPhone, remove the old app first, and click Start again.*
4. **First-time setup on iPhone**:
   - Turn on **Settings → Privacy & Security → Developer Mode** (reboot if prompted).
   - Trust your Apple ID certificate under **Settings → General → VPN & Device Management**.
5. *(Optional — Wireless 7-Day Auto-Refresh)*:
   - Open the **Apple Devices** app on Windows (or iTunes / Finder on macOS) and enable **Show this iPhone when on Wi-Fi**.
   - Toggle on the **Automatic Refresh (`🔄`)** icon next to **Start** in Sideloadly. Your app will now refresh automatically whenever your computer and iPhone share the same Wi-Fi network or iPhone hotspot.

---

## Method 2: AltStore Classic / SideStore / BariStore Source (Auto-Updates)

> [!WARNING]
> **Known SideStore Outage — New Logins Currently Broken (`-20970`)**:
> Due to recent Apple authentication changes, official SideStore builds are currently failing **new sign-ins** with the misleading error *"Your account information was entered incorrectly (-20970)"*.
> - **Not logged in yet?** Use **Method 1 (Sideloadly)** for desktop installs, or **[BariStore](https://github.com/barismd/BariStore)** below if you want PC-free on-device refresh while waiting for an official patch on [SideStore GitHub Issues](https://github.com/SideStore/SideStore/issues).
> - **Already logged in to SideStore?** **Do not log out** until an official fix is released.
> - **Safety tip**: Do not spam login retries (may trigger a 24-hour Apple ID security cooldown), and avoid installing untrusted unofficial patched SideStore IPAs.

If you use [BariStore](https://github.com/barismd/BariStore) *(PC-free via `a-Shell`, does **not** consume one of the 3 free sideload App slots — follow its official GitHub guide for initial setup)*, [AltStore Classic](https://altstore.io/), or [SideStore](https://sidestore.io/), add PodWalk's official source to install and receive automatic updates:

1. Open BariStore, AltStore Classic, or SideStore → **Sources** → **`+`**.
2. Paste this URL:
   ```text
   https://raw.githubusercontent.com/tkuwill/podwalk-ios/master/source.json
   ```
3. Install **PodWalk** from the added source.

> **Important**: Avoid mixing Sideloadly and BariStore/SideStore/AltStore with the same free Apple ID — signing on one revokes the other's certificate.

---

## Method 3: Build Yourself via GitHub Actions

1. Fork or clone this repository and push to `main` or `master`.
2. Go to the **Actions** tab → select the latest completed `Build PodWalk iOS IPA` run.
3. Download **`PodWalk-iOS-IPA`** under **Artifacts** and unzip it to obtain `PodWalk.ipa`.
4. Install `PodWalk.ipa` using Method 1 or Method 2 above.

---

## Frequently Asked Questions (FAQ)

### Does PodWalk support Spotify, YouTube Music, KKBOX, or MP3 files from the Files app?
No. PodWalk connects exclusively to iOS's native `MediaPlayer` library:
- **Supported**: Apple Music library tracks (including Lossless / Dolby Atmos) **and** local music synced into the built-in iOS Music app via Finder, Apple Devices, or iTunes (no Apple Music subscription needed for your own synced files).
- **Not Supported**: Spotify, YouTube Music, KKBOX, Tidal, or direct folder/MP3/FLAC imports via the iOS Files app.

### My library shows Demo Mode or 0 songs after granting permission.
1. Open iPhone **Settings → Apps → Music** and verify **Sync Library** is turned on (for Apple Music subscribers), or confirm your local tracks appear inside the built-in **Music** app.
2. In PodWalk, tap the top-right **Music / Demo** pill → **Re-Sync Apple Music Library**.

### Why doesn't the EQ badge change the actual sound?
iOS does not allow third-party apps to intercept or modify audio streams from Apple Music / `MPMusicPlayerController`. The on-screen EQ badge in Digital PW-463 is a nostalgic visual indicator. To adjust real Apple Music EQ, go to iPhone **Settings → Apps → Music → EQ**.

### Why didn't MyMood Channels automatically include a new song I just added?
By design (inspired by classic portable players), general library sync and **MyMood Channels** analysis are separated:
- Re-syncing your library updates Songs, Albums, Artists, and Playlists without altering your analyzed mood channels.
- When you enter **MyMood Channels**, PodWalk alerts you if unanalyzed songs are detected. Press **`OPTION → Update Channels`** to analyze and add them into the 10 channels.

### Why do some songs appear in unexpected MyMood Channels?
> **Note**: Mood classification is influenced by both **listener subjectivity** and **iOS metadata constraints**, so tracks may occasionally appear in unexpected channels or differ from your intuition.

1. **Mood perception is inherently subjective**: Even for the exact same song, one listener may hear it as *Emotional*, another as *Mellow* or *Relax*, or feel it fits multiple channels — there is no single "correct" label.
2. **Why classic standalone players achieved ~100% coverage vs. iOS DRM limits**: Classic standalone portable players with acoustic analysis (such as 12-tone analysis) could directly read raw local MP3/PCM waveforms — measuring each track's actual tempo, beat regularity, harmonic tone, and loudness dynamics to plot **nearly 100% of songs** onto a continuous tempo-by-mood coordinate map. On iOS, however, Apple Music DRM prevents third-party apps from accessing raw audio waveforms, and most streaming tracks omit BPM. PodWalk therefore classifies tracks using **100% automatic sanitized metadata rules** (excluding artist/album names and movie/drama promotional brackets, combining `genre`, `duration`, arrangement tags, `bpm` when available, and cross-mood conflict filtering).
3. **Channel coverage varies by library (quality over blind guessing)**: Because acoustic waveform analysis is unavailable on iOS streaming tracks, not every song in your library is forced into the 8 mood channels. Libraries with local BPM tags or specific subgenres (`Jazz`, `Acoustic`, `Metal`, `Electronic`, etc.) achieve higher coverage; Apple Music streaming libraries dominated by broad pop tags (`Mandopop`, `Cantopop`, `J-Pop`, `Pop`) will intentionally leave tracks without clear cues uncategorized to avoid wild mismatches — all tracks remain included in **All Songs Shuffle**. This is by design rather than an incomplete scan.

To preserve the authentic classic portable-player spirit of letting the device decide and surprise you, PodWalk intentionally does not offer manual channel editing or exclusion. General rules continue to be refined from real-world listening while staying fully automatic.

### Why don't I see lyrics on some tracks?
PodWalk reads locally embedded lyrics exposed by iOS (`MPMediaItem.lyrics`). Streaming-only tracks whose lyrics are fetched dynamically inside Apple Music are not accessible to third-party apps due to iOS privacy/API limits.

### What is the MyMood Channels time-of-day schedule? Does it auto-switch?
Starting from `v2.0.10`, **MyMood Channels** follows the exact classic portable-player schedule (based on your device's local clock). In **`v2.1.3`**, time-of-day selection was refined so each slot combines songs that fit **either** of its paired moods (rather than averaging the two), keeping every time slot well-stocked and balanced:

| Time-of-Day Channel | Hours | Paired Mood Pool (`v2.1.3+`) |
| :--- | :--- | :--- |
| **Morning** | `05:00 – 09:59` | Relax + Upbeat |
| **Daytime** | `10:00 – 15:59` | Upbeat + Energetic |
| **Evening** | `16:00 – 18:59` | Lounge + Mellow |
| **Night** | `19:00 – 23:59` | Emotional + Lounge |
| **Midnight** | `00:00 – 04:59` | Mellow + Relax |

Real-device all-day testing (without closing the app) confirmed smooth automatic slot switching across the full day (`09:17` **Morning** → `10:57` **Daytime** → `16:11` **Evening** → `22:14` **Night** → `04:57` **Midnight**). After updating to `v2.0.10+`, the `00:00` (**Midnight**) and `05:00` (**Morning**) boundaries align precisely with classic hardware.

### Real-Device Compatibility & Clock Alarm Behavior
PodWalk has been tested on real hardware across multiple iOS versions:

| iOS Version | Tested Device | Built-in Apple Music (Lock-Screen Alarm) | PodWalk Behavior |
| :--- | :--- | :--- | :--- |
| **iOS 17** | iPhone SE (2nd Gen) | Auto-resumes after alarm | Auto-resumes normally |
| **iOS 18** | iPhone 16e | Auto-resumes after alarm | Auto-resumes normally |
| **iOS 26** | iPhone 17e | **Stays paused after alarm (iOS 26 system bug)** | Stays paused on Lock Screen due to the iOS 26 system bug, but **auto-resumes immediately once you unlock/return to PodWalk** |
| **iOS 27.3.1** | iPhone 17e | Auto-resumes after alarm | **Auto-resumes normally** (verified on `v2.0.10` both after switching to Clock and locking, and when locking while PodWalk stays in the foreground) |

On **iOS 26**, the Clock app fails to send the system interruption-ended resume signal after an alarm is dismissed, affecting even Apple's own Music app. On **iOS 27.3.1**, Apple fixed this behavior and lock-screen alarm auto-resume works normally again. If you are on iOS 26, either unlock back into PodWalk (it will auto-resume immediately) or tap Play on the Lock Screen media widget.
