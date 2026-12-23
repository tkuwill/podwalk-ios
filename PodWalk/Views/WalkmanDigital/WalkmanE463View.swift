import SwiftUI

private enum E463ScreenPage: Hashable {
    case nowPlaying
    case lyrics
    case coverScroll
    case myMoodChannels
    case homeGrid
    case playlists
    case playlistTracks(PodPlaylist)
    case albums
    case albumTracks(PodAlbum)
    case artists
    case artistTracks(PodArtist)
    case songs

    func headerTitle(_ lang: AppLanguage) -> String {
        switch self {
        case .nowPlaying: return L10n.t(.nowPlaying, lang)
        case .lyrics: return L10n.t(.lyricsTitle, lang)
        case .coverScroll: return L10n.t(.coverScroll, lang)
        case .myMoodChannels: return L10n.t(.myMoodTitle, lang)
        case .homeGrid: return "HOME"
        case .playlists: return L10n.t(.playlists, lang)
        case .playlistTracks(let p): return p.name
        case .albums: return L10n.t(.albums, lang)
        case .albumTracks(let a): return a.title
        case .artists: return L10n.t(.artists, lang)
        case .artistTracks(let a): return a.name
        case .songs: return L10n.t(.allSongs, lang)
        }
    }
}

private enum E463OptionPage: Hashable {
    case root
    case eq
    case color
    case coverSettings
    case coverUnit
    case coverStyle
    case screensaver
    case shuffle
    case repeatMode
    case sleep
    case language
    case feedback

    func title(_ lang: AppLanguage) -> String {
        switch self {
        case .root: return L10n.t(.optionTitle, lang)
        case .eq: return L10n.t(.optionEQ, lang)
        case .color: return L10n.t(.optionColor, lang)
        case .coverSettings: return L10n.t(.optionCoverSettings, lang)
        case .coverUnit: return L10n.t(.optionCoverUnit, lang)
        case .coverStyle: return L10n.t(.optionCoverStyle, lang)
        case .screensaver: return L10n.t(.optionScreensaver, lang)
        case .shuffle: return L10n.t(.optionShuffle, lang)
        case .repeatMode: return L10n.t(.optionRepeat, lang)
        case .sleep: return L10n.t(.optionSleep, lang)
        case .language: return L10n.t(.optionLanguage, lang)
        case .feedback: return L10n.t(.optionFeedback, lang)
        }
    }
}

private struct E463OptionRow: Identifiable {
    let id: String
    let title: String
    let value: String?
    let hasSubmenu: Bool
    let isChecked: Bool
}

private struct E463GridTile: Identifiable {
    let id: Int
    let title: String
    let icon: String
    let tint: Color
}

private struct E463CoverEntry {
    let id: String
    let track: PodTrack?
    let primaryTitle: String
    let secondaryTitle: String
    let tertiaryTitle: String
    let album: PodAlbum?
    let songIndex: Int?
}

/// Digital Walkman PW-463 Interface — 100% hardware-button controlled screen (non-touchscreen display)
struct WalkmanE463View: View {
    @ObservedObject var musicManager: AppleMusicManager
    @ObservedObject var settings: AppSettings
    let onOpenPermissions: () -> Void

    @State private var pageStack: [E463ScreenPage] = [.nowPlaying]
    @State private var gridIndex: Int = 4
    @State private var listIndex: Int = 0
    @State private var savedPageIndices: [E463ScreenPage: Int] = [:]
    @State private var savedPageWindowStarts: [E463ScreenPage: Int] = [:]
    @State private var listVisibleCount: Int = 6
    @State private var moodChannelIndex: Int = 0

    // Authentic Walkman hierarchical OPTION menu stack (100% hardware-button controlled)
    @State private var optionStack: [E463OptionPage] = []
    @State private var optionSelectionStack: [Int] = []
    @State private var optionWindowStartStack: [Int] = []
    @State private var optionVisibleCount: Int = 6

    // Cover Scroll / Walkman Conveyor & Card Cascade state
    @State private var coverScrollIndex: Int = 0
    @State private var isWaterfallScrolling: Bool = false
    @State private var isTapSliding: Bool = false
    @State private var isConfirmingCover: Bool = false
    @State private var lastCoverStepDirection: Int = 1
    @State private var tapSlideResetTimer: Timer? = nil
    @State private var isListFastScrolling: Bool = false
    @State private var waterfallDirection: Int = 0
    @State private var waterfallTimer: Timer? = nil
    @State private var waterfallTickCount: Int = 0
    @State private var verticalHoldStartDate: Date? = nil

    // Left/Right Long-Press Fast Seek state
    @State private var fastSeekDirection: Int = 0
    @State private var fastSeekTimer: Timer? = nil
    @State private var fastSeekTickCount: Int = 0

    // Toast hint when user tries switching player modes while inside MyMood Channels
    @State private var showModeLockedToast: Bool = false
    @State private var modeLockedToastWorkItem: DispatchWorkItem? = nil

    // Classic Sony Walkman physical HOLD lock switch state
    @State private var isHoldLocked: Bool = false
    @State private var showHoldOverlay: Bool = false
    @State private var holdOverlayWorkItem: DispatchWorkItem? = nil

    // Standby screensaver & embedded lyrics scroll state
    @State private var lastInteractionDate: Date = Date()
    @State private var isScreensaverActive: Bool = false
    @State private var idleCheckTimer: Timer? = nil
    @State private var lyricsScrollLine: Int = 0
    @State private var lyricsVisibleLineCount: Int = 8
    @State private var horizontalIndexTimer: Timer? = nil

    private var lang: AppLanguage { settings.language }

    private var currentPage: E463ScreenPage {
        pageStack.last ?? .nowPlaying
    }

    private var isOptionOpen: Bool {
        !optionStack.isEmpty
    }

    private var currentOptionPage: E463OptionPage? {
        optionStack.last
    }

    private var currentOptionSelection: Int {
        optionSelectionStack.last ?? 0
    }

    private var coverBrowseTracks: [PodTrack] {
        if !musicManager.currentQueue.isEmpty {
            return musicManager.currentQueue
        }
        return musicManager.songs
    }

    private var coverEntries: [E463CoverEntry] {
        switch settings.e463CoverBrowseUnit {
        case .albums:
            if !musicManager.albums.isEmpty {
                return musicManager.albums.map { album in
                    E463CoverEntry(
                        id: "alb_\(album.id)",
                        track: album.representativeTrack,
                        primaryTitle: album.title,
                        secondaryTitle: album.artist,
                        tertiaryTitle: L10n.tracksCount(album.tracks.count, lang),
                        album: album,
                        songIndex: nil
                    )
                }
            }
            // Fallback to songs if albums list is empty
            return coverBrowseTracks.enumerated().map { idx, song in
                E463CoverEntry(
                    id: "trk_\(idx)_\(song.id)",
                    track: song,
                    primaryTitle: song.title,
                    secondaryTitle: song.artist,
                    tertiaryTitle: song.album,
                    album: nil,
                    songIndex: idx
                )
            }

        case .songs:
            return coverBrowseTracks.enumerated().map { idx, song in
                E463CoverEntry(
                    id: "trk_\(idx)_\(song.id)",
                    track: song,
                    primaryTitle: song.title,
                    secondaryTitle: song.artist,
                    tertiaryTitle: song.album,
                    album: nil,
                    songIndex: idx
                )
            }
        }
    }

    private var homeTiles: [E463GridTile] {
        [
            E463GridTile(id: 0, title: L10n.t(.e463HomeMyMood, lang), icon: "heart.fill", tint: Color(hex: 0xFACC15)),
            E463GridTile(id: 1, title: L10n.t(.albums, lang), icon: "square.stack.fill", tint: Color(hex: 0x818CF8)),
            E463GridTile(id: 2, title: L10n.t(.artists, lang), icon: "person.2.fill", tint: Color(hex: 0x34D399)),
            E463GridTile(id: 3, title: L10n.t(.playlists, lang), icon: "music.note.list", tint: Color(hex: 0xFBBF24)),
            E463GridTile(id: 4, title: L10n.t(.allSongs, lang), icon: "music.note", tint: Color(hex: 0x60A5FA)),
            E463GridTile(id: 5, title: L10n.t(.shuffleSongs, lang), icon: "shuffle", tint: Color(hex: 0xF472B6)),
            E463GridTile(id: 6, title: L10n.t(.e463HomeColor, lang), icon: "paintpalette.fill", tint: Color(hex: 0xA78BFA)),
            E463GridTile(id: 7, title: L10n.t(.e463HomeSleep, lang), icon: "moon.zzz.fill", tint: Color(hex: 0x2DD4BF)),
            E463GridTile(id: 8, title: L10n.t(.nowPlaying, lang), icon: "play.circle.fill", tint: Color(hex: 0x38BDF8))
        ]
    }

    var body: some View {
        ZStack {
            chassisBackground
                .ignoresSafeArea()

            GeometryReader { geo in
                let availH = geo.size.height
                let availW = geo.size.width
                let isCompact = availH < 680
                let horizontalPad: CGFloat = availW <= 375 ? 14 : 18
                let screenH = min(352, max(206, availH * (isCompact ? 0.39 : 0.44)))
                let padReserve: CGFloat = isCompact ? 156 : 168
                let padSize = min(240, min(availW - 76, max(154, (availH - screenH - padReserve) * 0.88)))

                VStack(spacing: 0) {
                    // Top Utility Bar (3-Mode Switcher + Apple Music status)
                    topUtilityBar
                        .padding(.horizontal, horizontalPad)
                        .padding(.top, isCompact ? 4 : 8)
                        .padding(.bottom, isCompact ? 4 : 6)

                    // Classic Sony Walkman physical HOLD slider switch
                    walkmanHoldSwitchBar
                        .padding(.horizontal, horizontalPad + 4)
                        .padding(.bottom, isCompact ? 4 : 6)

                    // Glossy Black-Bezel PW-463 Screen (Strictly non-touch hardware display)
                    e463Screen(isCompact: isCompact)
                        .frame(height: screenH)
                        .padding(.horizontal, horizontalPad)
                        .allowsHitTesting(false)

                    // Metallic "P." Retro Emblem below screen
                    HStack(spacing: 6) {
                        Text("P.")
                            .font(.system(size: isCompact ? 14 : 16, weight: .black, design: .serif))
                            .italic()
                            .foregroundColor(.white.opacity(0.9))
                        Text("PW-463")
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .tracking(1.6)
                            .foregroundColor(.white.opacity(0.55))
                    }
                    .padding(.top, isCompact ? 4 : 8)
                    .padding(.bottom, isCompact ? 3 : 6)

                    Spacer(minLength: 2)

                    // Signature Lower Deck (BACK/OPTION + 5-way metallic pad — locked when HOLD is ON)
                    WalkmanE463PadView(
                        color: settings.e463Color,
                        haptics: settings.hapticsEnabled && !isHoldLocked,
                        sound: settings.clickSoundEnabled && !isHoldLocked,
                        padDiameter: padSize,
                        onBackHome: { guard !checkHoldLocked() else { return }; handleBackOrHome() },
                        onOption: { guard !checkHoldLocked() else { return }; handleOptionToggle() },
                        onUp: { guard !checkHoldLocked() else { return }; handleUp() },
                        onDown: { guard !checkHoldLocked() else { return }; handleDown() },
                        onLeft: { guard !checkHoldLocked() else { return }; handleLeft() },
                        onRight: { guard !checkHoldLocked() else { return }; handleRight() },
                        onCenter: { guard !checkHoldLocked() else { return }; handleCenter() },
                        onUpLongPressStart: { guard !checkHoldLocked() else { return }; startVerticalHold(direction: -1) },
                        onUpLongPressEnd: { stopVerticalHold() },
                        onDownLongPressStart: { guard !checkHoldLocked() else { return }; startVerticalHold(direction: 1) },
                        onDownLongPressEnd: { stopVerticalHold() },
                        onLeftLongPressStart: { guard !checkHoldLocked() else { return }; startHorizontalHold(direction: -1) },
                        onLeftLongPressEnd: { stopHorizontalHold() },
                        onRightLongPressStart: { guard !checkHoldLocked() else { return }; startHorizontalHold(direction: 1) },
                        onRightLongPressEnd: { stopHorizontalHold() }
                    )

                    Spacer(minLength: 4)

                    // Bottom Brushed Metallic PODWALK Wordmark + Speaker Dots
                    HStack(spacing: 10) {
                        HStack(spacing: 3) {
                            ForEach(0..<4, id: \.self) { _ in
                                Circle().fill(Color.black.opacity(0.45)).frame(width: 3, height: 3)
                            }
                        }
                        Text("PODWALK")
                            .font(.system(size: 11, weight: .heavy, design: .rounded))
                            .tracking(3.2)
                            .foregroundColor(.white.opacity(0.72))
                        HStack(spacing: 3) {
                            ForEach(0..<4, id: \.self) { _ in
                                Circle().fill(Color.black.opacity(0.45)).frame(width: 3, height: 3)
                            }
                        }
                    }
                    .padding(.bottom, isCompact ? 6 : 10)
                }
                .frame(width: geo.size.width, height: geo.size.height)
            }

            if showModeLockedToast {
                VStack {
                    HStack(spacing: 6) {
                        Image(systemName: "lock.fill")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundColor(Color(hex: 0xFACC15))
                        Text(L10n.t(.myMoodModeSwitchLocked, lang))
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundColor(.white)
                            .lineLimit(2)
                            .multilineTextAlignment(.center)
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(Color(hex: 0x10131A).opacity(0.94))
                    .clipShape(Capsule())
                    .overlay(
                        Capsule()
                            .stroke(Color(hex: 0xFACC15).opacity(0.55), lineWidth: 1)
                    )
                    .shadow(color: .black.opacity(0.45), radius: 10, x: 0, y: 4)
                    .padding(.horizontal, 20)
                    .padding(.top, 52)
                    Spacer()
                }
                .allowsHitTesting(false)
                .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .onAppear {
            lastInteractionDate = Date()
            startIdleScreensaverTimer()
        }
        .onDisappear {
            stopAllHoldTimers()
            idleCheckTimer?.invalidate()
            idleCheckTimer = nil
            modeLockedToastWorkItem?.cancel()
            modeLockedToastWorkItem = nil
            holdOverlayWorkItem?.cancel()
            holdOverlayWorkItem = nil
        }
        .onChange(of: musicManager.currentTrack?.id) { _ in
            lyricsScrollLine = 0
        }
    }

    private func startIdleScreensaverTimer() {
        idleCheckTimer?.invalidate()
        idleCheckTimer = Timer.scheduledTimer(withTimeInterval: 2.0, repeats: true) { _ in
            Task { @MainActor in
                guard !isScreensaverActive,
                      currentPage == .nowPlaying,
                      !isOptionOpen,
                      settings.e463Screensaver != .off else { return }
                if Date().timeIntervalSince(lastInteractionDate) >= 25.0 {
                    withAnimation(.easeInOut(duration: 0.45)) {
                        isScreensaverActive = true
                    }
                }
            }
        }
    }

    @discardableResult
    private func wakeFromScreensaverIfNeeded() -> Bool {
        lastInteractionDate = Date()
        if isScreensaverActive {
            withAnimation(.easeOut(duration: 0.22)) {
                isScreensaverActive = false
            }
            return true
        }
        return false
    }

    private func triggerModeLockedHint() {
        HapticManager.shared.lockedBump(haptics: settings.hapticsEnabled)
        modeLockedToastWorkItem?.cancel()
        withAnimation(.spring(response: 0.28, dampingFraction: 0.85)) {
            showModeLockedToast = true
        }
        let work = DispatchWorkItem {
            withAnimation(.easeOut(duration: 0.22)) {
                showModeLockedToast = false
            }
        }
        modeLockedToastWorkItem = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.2, execute: work)
    }

    private func dismissModeLockedHint() {
        modeLockedToastWorkItem?.cancel()
        modeLockedToastWorkItem = nil
        if showModeLockedToast {
            withAnimation(.easeOut(duration: 0.16)) {
                showModeLockedToast = false
            }
        }
    }

    // MARK: - Classic Sony Walkman Physical HOLD Switch

    private var walkmanHoldSwitchBar: some View {
        HStack {
            Spacer()
            Button {
                HapticManager.shared.walkmanMechanicalClick(haptics: settings.hapticsEnabled, sound: settings.clickSoundEnabled)
                withAnimation(.spring(response: 0.24, dampingFraction: 0.82)) {
                    isHoldLocked.toggle()
                    if isHoldLocked {
                        stopAllHoldTimers()
                        triggerWalkmanHoldFlash(playHaptic: false)
                    } else {
                        holdOverlayWorkItem?.cancel()
                        showHoldOverlay = false
                    }
                }
            } label: {
                HStack(spacing: 6) {
                    Text("HOLD")
                        .font(.system(size: 8.5, weight: .black, design: .monospaced))
                        .tracking(1.2)
                        .foregroundColor(isHoldLocked ? Color(hex: 0xFACC15) : Color.white.opacity(0.62))

                    ZStack(alignment: isHoldLocked ? .trailing : .leading) {
                        Capsule()
                            .fill(isHoldLocked ? Color(hex: 0xEA580C) : Color.black.opacity(0.45))
                            .frame(width: 34, height: 14)
                            .overlay(
                                Capsule()
                                    .stroke(Color.white.opacity(0.20), lineWidth: 0.8)
                            )

                        Capsule()
                            .fill(
                                LinearGradient(
                                    colors: [Color(hex: 0xF3F4F6), Color(hex: 0x9CA3AF)],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                            .frame(width: 19, height: 11)
                            .shadow(color: .black.opacity(0.4), radius: 1, x: 0, y: 1)
                            .padding(.horizontal, 1.5)
                    }
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(Color.white.opacity(0.12))
                .clipShape(Capsule())
            }
            .buttonStyle(.plain)
        }
    }

    private func checkHoldLocked() -> Bool {
        guard isHoldLocked else { return false }
        triggerWalkmanHoldFlash(playHaptic: true)
        return true
    }

    private func triggerWalkmanHoldFlash(playHaptic: Bool) {
        if playHaptic {
            HapticManager.shared.lockedBump(haptics: settings.hapticsEnabled)
        }
        holdOverlayWorkItem?.cancel()
        withAnimation(.easeOut(duration: 0.14)) {
            showHoldOverlay = true
        }
        let work = DispatchWorkItem {
            withAnimation(.easeOut(duration: 0.22)) {
                showHoldOverlay = false
            }
        }
        holdOverlayWorkItem = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.25, execute: work)
    }

    // MARK: - Top Utility Bar

    private var topUtilityBar: some View {
        HStack(spacing: 8) {
            ModeSwitcherPill(
                settings: settings,
                isLightSurface: false,
                isLocked: currentPage == .myMoodChannels,
                onLockedTap: triggerModeLockedHint
            )

            Spacer(minLength: 4)

            Button {
                onOpenPermissions()
            } label: {
                HStack(spacing: 5) {
                    Circle()
                        .fill(musicManager.isDemoMode ? Color.orange : Color.green)
                        .frame(width: 7, height: 7)
                    Text(musicManager.isDemoMode ? L10n.t(.libraryPillDemo, lang) : L10n.t(.libraryPillMusic, lang))
                        .font(.system(size: 11, weight: .semibold))
                        .lineLimit(1)
                }
                .foregroundColor(.white.opacity(0.95))
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(Color.white.opacity(0.15))
                .clipShape(Capsule())
            }
        }
    }

    // MARK: - PW-463 Glossy Screen Container (Non-Touch)

    private func e463Screen(isCompact: Bool) -> some View {
        ZStack {
            LinearGradient(
                colors: screenBackdropColors,
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            VStack(spacing: 0) {
                screenStatusBar
                Divider().background(Color.white.opacity(0.14))

                ZStack {
                    switch currentPage {
                    case .nowPlaying:
                        nowPlayingScreen(isCompact: isCompact)
                    case .lyrics:
                        lyricsScreen(isCompact: isCompact)
                    case .coverScroll:
                        coverScrollScreen(isCompact: isCompact)
                    case .myMoodChannels:
                        MyMoodChannelsView(
                            musicManager: musicManager,
                            language: lang,
                            scrollPosition: moodChannelIndex,
                            isCompact: isCompact
                        )
                    case .homeGrid:
                        homeGridScreen(isCompact: isCompact)
                    default:
                        listScreen
                    }

                    if let optPage = currentOptionPage {
                        optionMenuView(page: optPage, isCompact: isCompact)
                            .transition(.opacity.combined(with: .move(edge: .bottom)))
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }

            if isScreensaverActive && settings.e463Screensaver != .off {
                WalkmanScreensaverView(
                    style: settings.e463Screensaver,
                    accent: highlightAccent,
                    track: musicManager.currentTrack,
                    isPlaying: musicManager.isPlaying,
                    language: lang,
                    isCompact: isCompact
                )
                .transition(.opacity)
            }

            if showHoldOverlay && isHoldLocked {
                ZStack {
                    Color.black.opacity(0.45)
                    HStack(spacing: 8) {
                        Image(systemName: "lock.fill")
                            .font(.system(size: 16, weight: .black))
                            .foregroundColor(Color(hex: 0xFACC15))
                        Text("HOLD")
                            .font(.system(size: 16, weight: .black, design: .monospaced))
                            .tracking(2.4)
                            .foregroundColor(.white)
                    }
                    .padding(.horizontal, 22)
                    .padding(.vertical, 12)
                    .background(Color(hex: 0x0B0E14).opacity(0.94))
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .stroke(Color(hex: 0xFACC15).opacity(0.75), lineWidth: 1.4)
                    )
                    .shadow(color: .black.opacity(0.65), radius: 12, x: 0, y: 4)
                }
                .transition(.opacity)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .stroke(Color.black, lineWidth: 5)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 11, style: .continuous)
                .stroke(Color.white.opacity(0.24), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.55), radius: 8, x: 0, y: 4)
    }

    private var screenStatusBar: some View {
        HStack(spacing: 6) {
            Image(systemName: musicManager.isPlaying ? "play.fill" : "pause.fill")
                .font(.system(size: 9.5, weight: .bold))
                .foregroundColor(highlightAccent)

            Text(currentOptionPage?.title(lang) ?? currentPage.headerTitle(lang))
                .font(.system(size: 11.5, weight: .bold))
                .foregroundColor(.white)
                .lineLimit(1)

            Spacer()

            if isHoldLocked {
                HStack(spacing: 2.5) {
                    Image(systemName: "lock.fill")
                        .font(.system(size: 8.5, weight: .black))
                    Text("HOLD")
                        .font(.system(size: 7.5, weight: .black, design: .monospaced))
                }
                .foregroundColor(.black)
                .padding(.horizontal, 4.5)
                .padding(.vertical, 1.5)
                .background(Color(hex: 0xFACC15))
                .cornerRadius(3)
            }

            Text(settings.e463EQ.rawValue)
                .font(.system(size: 8.5, weight: .heavy, design: .monospaced))
                .foregroundColor(highlightAccent)
                .padding(.horizontal, 5)
                .padding(.vertical, 1.5)
                .background(highlightAccent.opacity(0.18))
                .cornerRadius(3)

            if musicManager.shuffleOption == .songs {
                Image(systemName: "shuffle")
                    .font(.system(size: 9.5, weight: .bold))
                    .foregroundColor(.white.opacity(0.85))
            }
            if musicManager.repeatOption != .none {
                Image(systemName: musicManager.repeatOption == .one ? "repeat.1" : "repeat")
                    .font(.system(size: 9.5, weight: .bold))
                    .foregroundColor(.white.opacity(0.85))
            }

            if musicManager.isDemoMode {
                Text("DEMO")
                    .font(.system(size: 8, weight: .black, design: .rounded))
                    .foregroundColor(.black)
                    .padding(.horizontal, 4)
                    .padding(.vertical, 1)
                    .background(Color.orange)
                    .cornerRadius(3)
            }

            Image(systemName: "battery.100")
                .font(.system(size: 11))
                .foregroundColor(Color(hex: 0x4ADE80))
        }
        .padding(.horizontal, 10)
        .frame(height: 26)
        .background(Color.black.opacity(0.45))
    }

    // MARK: - 1. Now Playing Screen

    private func nowPlayingScreen(isCompact: Bool) -> some View {
        VStack(spacing: isCompact ? 5 : 8) {
            HStack {
                if musicManager.currentQueueCount > 0 {
                    Text("\(musicManager.currentQueueIndex + 1) / \(musicManager.currentQueueCount)")
                        .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                        .foregroundColor(.white.opacity(0.75))
                }
                Spacer()
                HStack(spacing: 4) {
                    audioBadge("HI-FI STEREO")
                    audioBadge("24-BIT")
                }
            }
            .padding(.horizontal, 12)
            .padding(.top, isCompact ? 5 : 8)

            HStack(spacing: isCompact ? 10 : 12) {
                ArtworkView(track: musicManager.currentTrack, size: isCompact ? 84 : 104, cornerRadius: 5)
                    .overlay(
                        RoundedRectangle(cornerRadius: 5)
                            .stroke(Color.white.opacity(0.28), lineWidth: 1)
                    )
                    .shadow(color: .black.opacity(0.45), radius: 6, x: 0, y: 3)

                VStack(alignment: .leading, spacing: 5) {
                    Text(musicManager.currentTrack?.title ?? L10n.t(.notPlaying, lang))
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(.white)
                        .lineLimit(2)

                    Text(musicManager.currentTrack?.artist ?? L10n.t(.e463ArtistDefaultHint, lang))
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(highlightAccent)
                        .lineLimit(1)

                    Text(musicManager.currentTrack?.album ?? "")
                        .font(.system(size: 11))
                        .foregroundColor(.white.opacity(0.65))
                        .lineLimit(1)

                    Spacer(minLength: 2)

                    E463SpectrumView(isPlaying: musicManager.isPlaying, accent: highlightAccent)
                        .frame(height: 22)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.horizontal, 12)

            Spacer(minLength: 4)

            VStack(spacing: 4) {
                GeometryReader { barGeo in
                    let ratio = musicManager.duration > 0
                        ? max(0, min(1, musicManager.currentTime / musicManager.duration))
                        : 0
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(Color.white.opacity(0.18))
                            .frame(height: 5)
                        Capsule()
                            .fill(
                                LinearGradient(
                                    colors: [highlightAccent, Color.white],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .frame(width: max(4, barGeo.size.width * ratio), height: 5)
                            .shadow(color: highlightAccent.opacity(0.8), radius: 4, x: 0, y: 0)
                    }
                }
                .frame(height: 6)

                HStack {
                    Text(musicManager.currentTime.formattedMMSS)
                        .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                        .foregroundColor(.white)
                    Spacer()
                    if fastSeekDirection < 0 {
                        Text(L10n.t(.e463FastRew, lang))
                            .font(.system(size: 9.5, weight: .heavy, design: .monospaced))
                            .foregroundColor(highlightAccent)
                    } else if fastSeekDirection > 0 {
                        Text(L10n.t(.e463FastFF, lang))
                            .font(.system(size: 9.5, weight: .heavy, design: .monospaced))
                            .foregroundColor(highlightAccent)
                    } else {
                        Text(L10n.t(.e463HintNowPlaying, lang))
                            .font(.system(size: 9, weight: .medium))
                            .foregroundColor(.white.opacity(0.55))
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                    }
                    Spacer()
                    Text(musicManager.duration.formattedMMSS)
                        .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                        .foregroundColor(.white.opacity(0.8))
                }
            }
            .padding(.horizontal, 12)
            .padding(.bottom, 10)
        }
    }

    private func audioBadge(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 7.5, weight: .bold, design: .monospaced))
            .foregroundColor(.white.opacity(0.85))
            .padding(.horizontal, 4)
            .padding(.vertical, 1.5)
            .overlay(
                RoundedRectangle(cornerRadius: 2.5)
                    .stroke(Color.white.opacity(0.35), lineWidth: 0.7)
            )
    }

    // MARK: - 1B. Cover Scroll Screen (Dual Styles: Real Walkman Conveyor Belt vs. Card Cascade)

    private func coverScrollScreen(isCompact: Bool) -> some View {
        let entries = coverEntries
        let count = entries.count
        let safeIdx = count > 0 ? max(0, min(coverScrollIndex, count - 1)) : 0

        return Group {
            if entries.isEmpty {
                VStack(spacing: 6) {
                    Image(systemName: "square.stack.fill")
                        .font(.system(size: 24))
                        .foregroundColor(.white.opacity(0.5))
                    Text(L10n.t(.emptyCoverTracks, lang))
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundColor(.white.opacity(0.7))
                }
            } else {
                switch settings.e463CoverStyle {
                case .walkmanConveyor:
                    walkmanConveyorCoverView(entries: entries, safeIdx: safeIdx, isCompact: isCompact)
                case .cardCascade:
                    cardCascadeCoverView(entries: entries, safeIdx: safeIdx, isCompact: isCompact)
                }
            }
        }
    }

    /// Authentic NWZ-E453 Real-Hardware Cover Belt:
    /// All covers lie on ONE flat, coplanar vertical filmstrip (zero staircase effect).
    /// Pressing DOWN shifts the whole flat belt left & tilts left; pressing UP shifts right & tilts right.
    /// Stopping smoothly pulls the belt back to dead-center flat with the golden selection frame.
    private func walkmanConveyorCoverView(entries: [E463CoverEntry], safeIdx: Int, isCompact: Bool) -> some View {
        let count = entries.count
        let selected = entries[safeIdx]
        let isSliding = isWaterfallScrolling || isTapSliding
        let showText = settings.e463CoverShowText
        let artSize: CGFloat = isCompact ? (showText ? 92 : 104) : (showText ? 112 : 126)

        let windowRadius = isSliding ? 4 : 2
        let lowerBound = max(0, safeIdx - windowRadius)
        let upperBound = min(count - 1, safeIdx + windowRadius)
        let visibleIndices: [Int] = lowerBound <= upperBound ? Array(lowerBound...upperBound) : []

        // Unified rigid-plane transform applied to the ENTIRE flat belt (matches real NWZ-E453 00:02 & 00:07)
        let isMovingDown = (lastCoverStepDirection >= 0)
        let beltScale: CGFloat = isSliding ? 0.66 : 1.0
        let beltOffsetX: CGFloat = isSliding ? (isMovingDown ? -26.0 : 26.0) : 0.0
        let beltTiltY: Double = isSliding ? (isMovingDown ? 30.0 : -30.0) : 0.0
        let beltTiltZ: Double = isSliding ? (isMovingDown ? -7.0 : 7.0) : 0.0

        return ZStack {
            // Single flat coplanar conveyor belt container
            ZStack {
                ForEach(visibleIndices, id: \.self) { idx in
                    let offset = idx - safeIdx
                    let absOffset = abs(offset)
                    let isCenter = (offset == 0)

                    // Uniform coplanar vertical spacing along the flat belt (zero per-card tilt or x-step!)
                    let ySpacing: CGFloat = artSize * 1.14
                    let yOffset: CGFloat = CGFloat(offset) * ySpacing + (showText ? -14 : 0)

                    let itemScale: CGFloat = {
                        if isConfirmingCover {
                            return isCenter ? 1.38 : 0.60
                        }
                        if isSliding {
                            // Keep all covers uniform size on the flat belt so the strip looks completely flat
                            return 1.0
                        } else {
                            return isCenter ? 1.0 : 0.78
                        }
                    }()

                    let opacity: Double = {
                        if isConfirmingCover {
                            return isCenter ? 1.0 : 0.0
                        }
                        if isSliding {
                            return max(0.16, 0.92 - Double(absOffset) * 0.20)
                        } else {
                            if isCenter { return 1.0 }
                            if absOffset == 1 { return 0.42 }
                            return 0.0
                        }
                    }()

                    let frameColor: Color = (isCenter && !isSliding) ? Color(hex: 0xFCD34D) : Color.white.opacity(0.18)
                    let frameWidth: CGFloat = (isCenter && !isSliding) ? 2.4 : 0.8

                    ArtworkView(track: entries[idx].track, size: artSize, cornerRadius: 3)
                        .overlay(
                            RoundedRectangle(cornerRadius: 3, style: .continuous)
                                .stroke(frameColor, lineWidth: frameWidth)
                        )
                        .shadow(
                            color: (isCenter && !isSliding) ? Color(hex: 0xFCD34D).opacity(0.45) : Color.black.opacity(0.45),
                            radius: (isCenter && !isSliding) ? 10 : 4,
                            x: 0,
                            y: 2
                        )
                        .scaleEffect(itemScale)
                        .offset(y: yOffset)
                        .opacity(opacity)
                        .zIndex(isCenter ? 10 : 1)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .scaleEffect(beltScale)
            .rotationEffect(.degrees(beltTiltZ))
            .rotation3DEffect(
                .degrees(beltTiltY),
                axis: (x: 0, y: 1, z: 0),
                perspective: 0.48
            )
            .offset(x: beltOffsetX)
            .animation(isSliding ? .easeOut(duration: 0.16) : .interactiveSpring(response: 0.24, dampingFraction: 0.85), value: safeIdx)
            .animation(.spring(response: 0.30, dampingFraction: 0.84), value: isSliding)
            .animation(.spring(response: 0.28, dampingFraction: 0.84), value: isMovingDown)
            .animation(.easeOut(duration: 0.20), value: isConfirmingCover)

            // Optional sleek bottom metadata strip (centered covers stay unobstructed!)
            if showText && !isConfirmingCover {
                VStack(spacing: 0) {
                    // Top subtle index badge
                    HStack {
                        Text("\(safeIdx + 1) / \(count)")
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .foregroundColor(.white.opacity(0.8))
                            .padding(.horizontal, 7)
                            .padding(.vertical, 2.5)
                            .background(Color.black.opacity(0.55))
                            .clipShape(Capsule())

                        if isWaterfallScrolling {
                            Text(waterfallDirection < 0 ? "▲▲ FAST" : "▼▼ FAST")
                                .font(.system(size: 8.5, weight: .black, design: .monospaced))
                                .foregroundColor(.black)
                                .padding(.horizontal, 5)
                                .padding(.vertical, 2)
                                .background(highlightAccent)
                                .cornerRadius(3)
                        }
                        Spacer()
                    }
                    .padding(.horizontal, 10)
                    .padding(.top, 6)

                    Spacer()

                    // Bottom semi-transparent track/album info bar
                    VStack(spacing: 2) {
                        Text(selected.primaryTitle)
                            .font(.system(size: isCompact ? 12 : 13, weight: .bold))
                            .foregroundColor(.white)
                            .lineLimit(1)

                        HStack(spacing: 5) {
                            Text(selected.secondaryTitle)
                                .font(.system(size: 10.5, weight: .semibold))
                                .foregroundColor(highlightAccent)
                                .lineLimit(1)
                            if !selected.tertiaryTitle.isEmpty {
                                Text("·")
                                    .font(.system(size: 10))
                                    .foregroundColor(.white.opacity(0.5))
                                Text(selected.tertiaryTitle)
                                    .font(.system(size: 10))
                                    .foregroundColor(.white.opacity(0.72))
                                    .lineLimit(1)
                            }
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.horizontal, count > 5 ? 20 : 12)
                    .padding(.vertical, isCompact ? 5 : 7)
                    .background(
                        LinearGradient(
                            colors: [Color.black.opacity(0.0), Color.black.opacity(0.78), Color.black.opacity(0.92)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                }
            }
        }
        .overlay(alignment: .trailing) {
            if count > 5 && !isConfirmingCover {
                RetroVerticalScrollbar(
                    totalCount: count,
                    currentIndex: safeIdx,
                    visibleCount: 5,
                    theme: .walkmanDark(accent: highlightAccent),
                    onScrubIndex: { _ in }
                )
            }
        }
    }

    /// Signature PodWalk Card Cascade:
    /// Dramatic left-tilted overlapping card waterfall on long press, straight vertical on single tap.
    private func cardCascadeCoverView(entries: [E463CoverEntry], safeIdx: Int, isCompact: Bool) -> some View {
        let count = entries.count
        let selected = entries[safeIdx]
        let showText = settings.e463CoverShowText
        let artSize: CGFloat = isCompact ? (showText ? 86 : 104) : (showText ? 104 : 122)

        let windowRadius = isWaterfallScrolling ? 5 : 3
        let lowerBound = max(0, safeIdx - windowRadius)
        let upperBound = min(count - 1, safeIdx + windowRadius)
        let visibleIndices: [Int] = lowerBound <= upperBound ? Array(lowerBound...upperBound) : []

        let coverStack = ZStack {
            ForEach(visibleIndices, id: \.self) { idx in
                let offset = idx - safeIdx
                let absOffset = abs(offset)
                let isCenter = (offset == 0)

                let ySpacing: CGFloat = isWaterfallScrolling
                    ? (isCompact ? 24 : 29)
                    : (artSize * 0.88)
                let yOffset: CGFloat = CGFloat(offset) * ySpacing

                let xOffset: CGFloat = isWaterfallScrolling
                    ? (-10.0 - CGFloat(absOffset) * 3.5)
                    : 0.0

                let scale: CGFloat = {
                    if isConfirmingCover {
                        return isCenter ? 1.32 : 0.45
                    }
                    if isWaterfallScrolling {
                        return max(0.68, 0.96 - CGFloat(absOffset) * 0.055)
                    } else {
                        if isCenter { return 1.0 }
                        if absOffset == 1 { return 0.72 }
                        if absOffset == 2 { return 0.54 }
                        return 0.42
                    }
                }()

                let opacity: Double = {
                    if isConfirmingCover {
                        return isCenter ? 1.0 : 0.0
                    }
                    if isWaterfallScrolling {
                        return max(0.18, 1.0 - Double(absOffset) * 0.16)
                    } else {
                        if isCenter { return 1.0 }
                        if absOffset == 1 { return 0.52 }
                        if absOffset == 2 { return 0.22 }
                        return 0.0
                    }
                }()

                let tiltAngle: Double = isWaterfallScrolling ? -48.0 : 0.0

                ArtworkView(track: entries[idx].track, size: artSize, cornerRadius: 5)
                    .overlay(
                        RoundedRectangle(cornerRadius: 5, style: .continuous)
                            .stroke(
                                isCenter ? highlightAccent : Color.white.opacity(0.24),
                                lineWidth: isCenter ? 2.0 : 0.8
                            )
                    )
                    .shadow(
                        color: isCenter ? highlightAccent.opacity(0.45) : Color.black.opacity(0.55),
                        radius: isCenter ? 8 : 4,
                        x: isWaterfallScrolling ? 5 : 0,
                        y: 3
                    )
                    .scaleEffect(scale)
                    .rotation3DEffect(
                        .degrees(tiltAngle),
                        axis: (x: 0, y: 1, z: 0),
                        anchor: .leading,
                        perspective: 0.48
                    )
                    .offset(x: xOffset, y: yOffset)
                    .opacity(opacity)
                    .zIndex(100.0 - Double(absOffset))
            }
        }
        .frame(width: showText ? (artSize + 24) : nil)
        .frame(maxWidth: showText ? nil : .infinity, maxHeight: .infinity)
        .clipped()
        .animation(.interactiveSpring(response: 0.22, dampingFraction: 0.84), value: safeIdx)
        .animation(.spring(response: 0.34, dampingFraction: 0.80), value: isWaterfallScrolling)
        .animation(.easeOut(duration: 0.20), value: isConfirmingCover)

        return Group {
            if showText {
                HStack(spacing: isCompact ? 8 : 10) {
                    coverStack

                    VStack(alignment: .leading, spacing: isCompact ? 4 : 6) {
                        HStack(spacing: 6) {
                            Text("\(safeIdx + 1) / \(count)")
                                .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                                .foregroundColor(.white.opacity(0.78))

                            if isWaterfallScrolling {
                                Text(waterfallDirection < 0 ? "▲▲ FAST" : "▼▼ FAST")
                                    .font(.system(size: 8.5, weight: .black, design: .monospaced))
                                    .foregroundColor(.black)
                                    .padding(.horizontal, 5)
                                    .padding(.vertical, 1.5)
                                    .background(highlightAccent)
                                    .cornerRadius(3)
                            }
                        }

                        Spacer(minLength: 2)

                        Text(selected.primaryTitle)
                            .font(.system(size: isCompact ? 14 : 15.5, weight: .bold))
                            .foregroundColor(.white)
                            .lineLimit(2)

                        Text(selected.secondaryTitle)
                            .font(.system(size: isCompact ? 11.5 : 12.5, weight: .semibold))
                            .foregroundColor(highlightAccent)
                            .lineLimit(1)

                        Text(selected.tertiaryTitle)
                            .font(.system(size: isCompact ? 10.5 : 11, weight: .regular))
                            .foregroundColor(.white.opacity(0.68))
                            .lineLimit(2)

                        Spacer(minLength: 2)

                        VStack(alignment: .leading, spacing: 2) {
                            Text(L10n.t(.e463CoverPressPlay, lang))
                                .font(.system(size: 9.5, weight: .bold))
                                .foregroundColor(.white.opacity(0.85))
                            Text(L10n.t(.e463CoverHint, lang))
                                .font(.system(size: 8.5, weight: .medium))
                                .foregroundColor(.white.opacity(0.5))
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, isCompact ? 8 : 12)
                    .padding(.trailing, count > 5 ? 18 : 10)
                }
                .padding(.leading, 8)
            } else {
                coverStack
            }
        }
        .overlay(alignment: .trailing) {
            if count > 5 && !isConfirmingCover {
                RetroVerticalScrollbar(
                    totalCount: count,
                    currentIndex: safeIdx,
                    visibleCount: 5,
                    theme: .walkmanDark(accent: highlightAccent),
                    onScrubIndex: { _ in }
                )
            }
        }
    }

    // MARK: - 2. Iconic 3x3 Home Grid

    private func homeGridScreen(isCompact: Bool) -> some View {
        let columns = Array(repeating: GridItem(.flexible(), spacing: isCompact ? 6 : 8), count: 3)
        return VStack(spacing: isCompact ? 4 : 6) {
            LazyVGrid(columns: columns, spacing: isCompact ? 6 : 8) {
                ForEach(homeTiles) { tile in
                    let isSelected = (tile.id == gridIndex)
                    VStack(spacing: isCompact ? 3 : 4) {
                        Image(systemName: tile.icon)
                            .font(.system(size: isCompact ? 17 : 20, weight: .semibold))
                            .foregroundColor(isSelected ? .white : tile.tint)
                        Text(tile.title)
                            .font(.system(size: isCompact ? 9.5 : 10.5, weight: isSelected ? .bold : .medium))
                            .foregroundColor(.white)
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, isCompact ? 6 : 10)
                    .padding(.horizontal, 2)
                    .background(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(isSelected ? highlightAccent.opacity(0.38) : Color.white.opacity(0.07))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .stroke(isSelected ? highlightAccent : Color.white.opacity(0.08), lineWidth: isSelected ? 1.8 : 0.8)
                    )
                }
            }
            .padding(.horizontal, 12)
            .padding(.top, 10)

            Spacer(minLength: 2)

            Text(homeFooterHint)
                .font(.system(size: 10, weight: .medium, design: .monospaced))
                .foregroundColor(.white.opacity(0.65))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .padding(.horizontal, 10)
                .padding(.bottom, 6)
        }
    }

    private var homeFooterHint: String {
        switch gridIndex {
        case 0: return L10n.t(.myMoodTitle, lang)
        case 6: return "\(L10n.t(.e463HomeFooterColor, lang)): \(settings.e463Color.localizedName(lang))"
        case 7: return "\(L10n.t(.e463HomeFooterSleep, lang)): \(musicManager.sleepTimerMinutes.map { L10n.minutes($0, lang) } ?? L10n.t(.off, lang))"
        default: return L10n.t(.e463HomeFooterDefault, lang)
        }
    }

    // MARK: - 3. Dark List Screen (Songs / Albums / Artists / Playlists)

    private struct E463ListItem: Identifiable {
        let id: String
        let title: String
        let subtitle: String?
        let trackID: String?
    }

    private var currentListItems: [E463ListItem] {
        switch currentPage {
        case .playlists:
            return musicManager.playlists.map { E463ListItem(id: $0.id, title: $0.name, subtitle: L10n.tracksCount($0.tracks.count, lang), trackID: nil) }
        case .playlistTracks(let p):
            return p.tracks.map { E463ListItem(id: $0.id, title: $0.title, subtitle: $0.artist, trackID: $0.id) }
        case .albums:
            return musicManager.albums.map { E463ListItem(id: $0.id, title: $0.title, subtitle: $0.artist, trackID: nil) }
        case .albumTracks(let a):
            return a.tracks.map { E463ListItem(id: $0.id, title: $0.title, subtitle: $0.duration.formattedMMSS, trackID: $0.id) }
        case .artists:
            return musicManager.artists.map { E463ListItem(id: $0.id, title: $0.name, subtitle: L10n.tracksCount($0.tracks.count, lang), trackID: nil) }
        case .artistTracks(let a):
            return a.tracks.map { E463ListItem(id: $0.id, title: $0.title, subtitle: $0.album, trackID: $0.id) }
        case .songs:
            return musicManager.songs.map { E463ListItem(id: $0.id, title: $0.title, subtitle: $0.artist, trackID: $0.id) }
        default:
            return []
        }
    }

    private static func sectionBucketLabel(for text: String) -> String {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let first = trimmed.first else { return "etc." }
        let upper = String(first).uppercased()
        if let scalar = upper.unicodeScalars.first {
            if scalar.value >= 65 && scalar.value <= 90 {
                return upper
            }
            if scalar.value >= 48 && scalar.value <= 57 {
                return "0-9"
            }
        }
        return "etc."
    }

    private var supportsAlphabetIndexBar: Bool {
        switch currentPage {
        case .songs, .albums, .artists: return true
        default: return false
        }
    }

    private func computeSectionBuckets(for items: [E463ListItem]) -> [(label: String, firstIndex: Int)] {
        guard supportsAlphabetIndexBar, items.count > 10 else { return [] }
        var seen = Set<String>()
        var result: [(label: String, firstIndex: Int)] = []
        for (idx, item) in items.enumerated() {
            let label = Self.sectionBucketLabel(for: item.title)
            if !seen.contains(label) {
                seen.insert(label)
                result.append((label: label, firstIndex: idx))
            }
        }
        return result.count > 1 ? result : []
    }

    private func jumpListSectionBucket(by delta: Int) {
        let items = currentListItems
        let buckets = computeSectionBuckets(for: items)
        guard buckets.count > 1 else { return }
        let safeIdx = max(0, min(listIndex, items.count - 1))
        let currentLabel = Self.sectionBucketLabel(for: items[safeIdx].title)
        let currentBucketIdx = buckets.firstIndex(where: { $0.label == currentLabel }) ?? 0
        let nextBucketIdx = (currentBucketIdx + delta + buckets.count) % buckets.count
        let targetIdx = buckets[nextBucketIdx].firstIndex
        let maxStart = max(0, items.count - listVisibleCount)
        listIndex = targetIdx
        savedPageIndices[currentPage] = targetIdx
        savedPageWindowStarts[currentPage] = max(0, min(targetIdx, maxStart))
    }

    private var listScreen: some View {
        let items = currentListItems
        let safeIdx = items.isEmpty ? 0 : max(0, min(listIndex, items.count - 1))
        let buckets = computeSectionBuckets(for: items)

        return Group {
            if items.isEmpty {
                VStack(spacing: 6) {
                    Image(systemName: "music.note.list")
                        .font(.system(size: 24))
                        .foregroundColor(.white.opacity(0.5))
                    Text(L10n.t(.emptyTracks, lang))
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(.white.opacity(0.7))
                }
            } else {
                VStack(spacing: 0) {
                    if buckets.count > 1 {
                        let curLabel = Self.sectionBucketLabel(for: items[safeIdx].title)
                        let curPos = buckets.firstIndex(where: { $0.label == curLabel }) ?? 0
                        let prevLabel = buckets[(curPos - 1 + buckets.count) % buckets.count].label
                        let nextLabel = buckets[(curPos + 1) % buckets.count].label

                        HStack(spacing: 0) {
                            Text(prevLabel)
                                .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                                .foregroundColor(.white.opacity(0.45))
                                .frame(maxWidth: .infinity)

                            HStack(spacing: 6) {
                                Text("◀")
                                    .font(.system(size: 8.5, weight: .black))
                                    .foregroundColor(Color(hex: 0xFACC15))
                                Text(curLabel)
                                    .font(.system(size: 11.5, weight: .heavy, design: .monospaced))
                                    .foregroundColor(Color(hex: 0xFACC15))
                                Text("▶")
                                    .font(.system(size: 8.5, weight: .black))
                                    .foregroundColor(Color(hex: 0xFACC15))
                            }
                            .frame(maxWidth: .infinity)

                            Text(nextLabel)
                                .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                                .foregroundColor(.white.opacity(0.45))
                                .frame(maxWidth: .infinity)
                        }
                        .frame(height: 22)
                        .background(
                            LinearGradient(
                                colors: [Color.white.opacity(0.11), Color.white.opacity(0.04)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        Divider().background(Color.white.opacity(0.14))
                    }

                    GeometryReader { geo in
                        let verticalPad: CGFloat = 4
                        let rowSpacing: CGFloat = 2
                        let targetRowH: CGFloat = 42
                        let usableH = max(44, geo.size.height - verticalPad * 2)
                        let visibleCount = max(3, Int(floor((usableH + rowSpacing) / (targetRowH + rowSpacing))))
                        let showScrollbar = items.count > visibleCount
                        let fallbackStart = max(0, min(safeIdx - visibleCount / 2, max(0, items.count - visibleCount)))
                        let startIdx = HardwareViewportMath.adjustedWindowStart(
                            currentStart: savedPageWindowStarts[currentPage] ?? fallbackStart,
                            selectedIndex: safeIdx,
                            visibleCount: visibleCount,
                            totalCount: items.count
                        )
                        let endIdx = min(items.count, startIdx + visibleCount)
                        let exactRowH: CGFloat = items.count > visibleCount
                            ? (usableH - CGFloat(visibleCount - 1) * rowSpacing) / CGFloat(visibleCount)
                            : targetRowH

                        ZStack(alignment: .trailing) {
                            VStack(spacing: rowSpacing) {
                                ForEach(startIdx..<endIdx, id: \.self) { idx in
                                    let item = items[idx]
                                    let isSelected = (idx == safeIdx)
                                    let isCurrentlyPlaying = item.trackID != nil
                                        && item.trackID == musicManager.currentTrack?.id
                                    HStack(spacing: 8) {
                                        if isCurrentlyPlaying {
                                            NowPlayingIndicatorBadge(size: 15)
                                        }
                                        VStack(alignment: .leading, spacing: 1) {
                                            Text(item.title)
                                                .font(.system(size: 13, weight: isSelected ? .bold : .medium))
                                                .foregroundColor(.white)
                                                .lineLimit(1)
                                            if let sub = item.subtitle, !sub.isEmpty {
                                                Text(sub)
                                                    .font(.system(size: 10))
                                                    .foregroundColor(isSelected ? .white.opacity(0.88) : .white.opacity(0.55))
                                                    .lineLimit(1)
                                            }
                                        }
                                        Spacer()
                                        if isSelected {
                                            Image(systemName: "play.fill")
                                                .font(.system(size: 9))
                                                .foregroundColor(.white)
                                        }
                                    }
                                    .padding(.horizontal, 12)
                                    .frame(maxWidth: .infinity)
                                    .frame(height: exactRowH)
                                    .background(
                                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                                            .fill(isSelected ? highlightAccent.opacity(0.45) : Color.clear)
                                    )
                                }
                                Spacer(minLength: 0)
                            }
                            .padding(.vertical, verticalPad)
                            .padding(.leading, 6)
                            .padding(.trailing, showScrollbar ? 16 : 6)
                            .frame(width: geo.size.width, height: geo.size.height, alignment: .top)
                            .clipped()

                            if showScrollbar {
                                RetroVerticalScrollbar(
                                    totalCount: items.count,
                                    currentIndex: safeIdx,
                                    visibleCount: visibleCount,
                                    theme: .walkmanDark(accent: highlightAccent),
                                    onScrubIndex: { _ in }
                                )
                            }
                        }
                        .onAppear {
                            if listVisibleCount != visibleCount {
                                listVisibleCount = visibleCount
                            }
                        }
                        .onChange(of: visibleCount) { newVal in
                            if listVisibleCount != newVal {
                                listVisibleCount = newVal
                            }
                        }
                    }
                }
            }
        }
    }

    // MARK: - 3B. Embedded Lyrics Screen (Hardware-Scrolled)

    private var currentLyricsLines: [String] {
        guard let raw = musicManager.currentTrack?.embeddedLyrics else { return [] }
        return raw.components(separatedBy: .newlines)
    }

    private func lyricsScreen(isCompact: Bool) -> some View {
        let lines = currentLyricsLines

        return VStack(spacing: 0) {
            if let track = musicManager.currentTrack {
                HStack(spacing: 6) {
                    Image(systemName: "quote.bubble.fill")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(highlightAccent)
                    Text(track.title)
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(.white)
                        .lineLimit(1)
                    Spacer()
                    Text(track.artist)
                        .font(.system(size: 10, weight: .medium))
                        .foregroundColor(.white.opacity(0.62))
                        .lineLimit(1)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(Color.white.opacity(0.06))

                Divider().background(Color.white.opacity(0.14))
            }

            if lines.isEmpty {
                VStack(spacing: 8) {
                    Spacer()
                    Image(systemName: "text.quote")
                        .font(.system(size: 26))
                        .foregroundColor(.white.opacity(0.45))
                    Text(L10n.t(.lyricsUnavailable, lang))
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(.white.opacity(0.85))
                    Text(L10n.t(.lyricsUnavailableDetail, lang))
                        .font(.system(size: 10))
                        .foregroundColor(.white.opacity(0.55))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 20)
                    Spacer()
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                GeometryReader { geo in
                    let lineH: CGFloat = isCompact ? 19 : 21
                    let visibleCount = max(4, Int(floor((geo.size.height - 10) / lineH)))
                    let maxStart = max(0, lines.count - visibleCount)
                    let startLine = max(0, min(lyricsScrollLine, maxStart))
                    let endLine = min(lines.count, startLine + visibleCount)

                    ZStack(alignment: .trailing) {
                        VStack(alignment: .leading, spacing: 0) {
                            ForEach(startLine..<endLine, id: \.self) { idx in
                                Text(lines[idx].isEmpty ? " " : lines[idx])
                                    .font(.system(size: isCompact ? 11.5 : 12.5, weight: .medium))
                                    .foregroundColor(.white.opacity(0.92))
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.8)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .frame(height: lineH)
                            }
                            Spacer(minLength: 0)
                        }
                        .padding(.vertical, 5)
                        .padding(.leading, 12)
                        .padding(.trailing, lines.count > visibleCount ? 18 : 12)
                        .frame(width: geo.size.width, height: geo.size.height, alignment: .topLeading)

                        if lines.count > visibleCount {
                            RetroVerticalScrollbar(
                                totalCount: max(1, maxStart + 1),
                                currentIndex: startLine,
                                visibleCount: visibleCount,
                                theme: .walkmanDark(accent: highlightAccent),
                                onScrubIndex: { _ in }
                            )
                        }
                    }
                    .onAppear { lyricsVisibleLineCount = visibleCount }
                    .onChange(of: visibleCount) { lyricsVisibleLineCount = $0 }
                }
            }

            Text(L10n.t(.lyricsScrollHint, lang))
                .font(.system(size: 8.5, weight: .medium, design: .monospaced))
                .foregroundColor(.white.opacity(0.52))
                .lineLimit(1)
                .padding(.vertical, 4)
                .frame(maxWidth: .infinity)
                .background(Color.black.opacity(0.35))
        }
    }

    // MARK: - 4. Authentic Walkman Hierarchical OPTION Menu (100% Hardware-Controlled)

    private func optionRows(for page: E463OptionPage) -> [E463OptionRow] {
        switch page {
        case .root:
            let sleepText = musicManager.sleepTimerMinutes.map { L10n.minutes($0, lang) } ?? L10n.t(.off, lang)
            var baseRows: [E463OptionRow] = []
            if currentPage == .myMoodChannels {
                baseRows.append(
                    E463OptionRow(id: "opt_update_mood", title: L10n.t(.myMoodUpdateChannels, lang), value: nil, hasSubmenu: false, isChecked: false)
                )
            }
            if currentPage == .nowPlaying {
                baseRows.append(
                    E463OptionRow(id: "opt_lyrics", title: L10n.t(.optionLyrics, lang), value: nil, hasSubmenu: false, isChecked: false)
                )
            }
            baseRows.append(contentsOf: [
                E463OptionRow(id: "opt_eq", title: L10n.t(.optionEQ, lang), value: settings.e463EQ.rawValue, hasSubmenu: true, isChecked: false),
                E463OptionRow(id: "opt_color", title: L10n.t(.optionColor, lang), value: settings.e463Color.localizedName(lang), hasSubmenu: true, isChecked: false),
                E463OptionRow(id: "opt_cover", title: L10n.t(.optionCoverSettings, lang), value: settings.e463CoverStyle.localizedName(lang), hasSubmenu: true, isChecked: false),
                E463OptionRow(id: "opt_screensaver", title: L10n.t(.optionScreensaver, lang), value: settings.e463Screensaver.localizedName(lang), hasSubmenu: true, isChecked: false),
                E463OptionRow(id: "opt_shuffle", title: L10n.t(.optionShuffle, lang), value: musicManager.shuffleOption.localizedName(lang), hasSubmenu: true, isChecked: false),
                E463OptionRow(id: "opt_repeat", title: L10n.t(.optionRepeat, lang), value: musicManager.repeatOption.localizedName(lang), hasSubmenu: true, isChecked: false),
                E463OptionRow(id: "opt_sleep", title: L10n.t(.optionSleep, lang), value: sleepText, hasSubmenu: true, isChecked: false),
                E463OptionRow(id: "opt_lang", title: L10n.t(.optionLanguage, lang), value: lang.nativeName, hasSubmenu: true, isChecked: false),
                E463OptionRow(id: "opt_feedback", title: L10n.t(.optionFeedback, lang), value: nil, hasSubmenu: true, isChecked: false),
                E463OptionRow(id: "opt_sync", title: L10n.t(.optionSyncMusic, lang), value: nil, hasSubmenu: false, isChecked: false)
            ])
            return baseRows

        case .eq:
            return WalkmanEQPreset.allCases.map { preset in
                E463OptionRow(id: "eq_\(preset.rawValue)", title: preset.rawValue, value: nil, hasSubmenu: false, isChecked: settings.e463EQ == preset)
            }

        case .color:
            return WalkmanE463Color.allCases.map { color in
                E463OptionRow(id: "clr_\(color.rawValue)", title: color.localizedName(lang), value: nil, hasSubmenu: false, isChecked: settings.e463Color == color)
            }

        case .coverSettings:
            return [
                E463OptionRow(id: "cov_unit", title: L10n.t(.optionCoverUnit, lang), value: settings.e463CoverBrowseUnit.localizedName(lang), hasSubmenu: true, isChecked: false),
                E463OptionRow(id: "cov_style", title: L10n.t(.optionCoverStyle, lang), value: settings.e463CoverStyle.localizedName(lang), hasSubmenu: true, isChecked: false),
                E463OptionRow(id: "cov_text", title: L10n.t(.optionCoverShowText, lang), value: settings.e463CoverShowText ? L10n.t(.on, lang) : L10n.t(.off, lang), hasSubmenu: false, isChecked: settings.e463CoverShowText)
            ]

        case .coverUnit:
            return WalkmanCoverBrowseUnit.allCases.map { unit in
                E463OptionRow(id: "cunit_\(unit.rawValue)", title: unit.localizedName(lang), value: nil, hasSubmenu: false, isChecked: settings.e463CoverBrowseUnit == unit)
            }

        case .coverStyle:
            return WalkmanCoverScrollStyle.allCases.map { style in
                E463OptionRow(id: "cstyle_\(style.rawValue)", title: style.localizedName(lang), value: nil, hasSubmenu: false, isChecked: settings.e463CoverStyle == style)
            }

        case .screensaver:
            return WalkmanScreensaverStyle.allCases.map { style in
                E463OptionRow(id: "ss_\(style.rawValue)", title: style.localizedName(lang), value: nil, hasSubmenu: false, isChecked: settings.e463Screensaver == style)
            }

        case .shuffle:
            return ShuffleOption.allCases.map { opt in
                E463OptionRow(id: "shuf_\(opt.rawValue)", title: opt.localizedName(lang), value: nil, hasSubmenu: false, isChecked: musicManager.shuffleOption == opt)
            }

        case .repeatMode:
            return RepeatOption.allCases.map { opt in
                E463OptionRow(id: "rep_\(opt.rawValue)", title: opt.localizedName(lang), value: nil, hasSubmenu: false, isChecked: musicManager.repeatOption == opt)
            }

        case .sleep:
            let presets = AppleMusicManager.sleepTimerPresets
            return presets.map { mins in
                let label = mins.map { L10n.minutes($0, lang) } ?? L10n.t(.off, lang)
                return E463OptionRow(id: "slp_\(mins ?? 0)", title: label, value: nil, hasSubmenu: false, isChecked: musicManager.sleepTimerPresetMinutes == mins)
            }

        case .language:
            return AppLanguage.allCases.map { l in
                E463OptionRow(id: "lang_\(l.rawValue)", title: l.nativeName, value: l.shortCode, hasSubmenu: false, isChecked: settings.language == l)
            }

        case .feedback:
            return [
                E463OptionRow(id: "fb_haptics", title: L10n.t(.feedbackHaptics, lang), value: settings.hapticsEnabled ? L10n.t(.on, lang) : L10n.t(.off, lang), hasSubmenu: false, isChecked: settings.hapticsEnabled),
                E463OptionRow(id: "fb_sound", title: L10n.t(.feedbackClickSound, lang), value: settings.clickSoundEnabled ? L10n.t(.on, lang) : L10n.t(.off, lang), hasSubmenu: false, isChecked: settings.clickSoundEnabled)
            ]
        }
    }

    private func optionMenuView(page: E463OptionPage, isCompact: Bool) -> some View {
        let rows = optionRows(for: page)
        let safeIdx = rows.isEmpty ? 0 : max(0, min(currentOptionSelection, rows.count - 1))

        return VStack(spacing: 0) {
            HStack(spacing: 6) {
                if optionStack.count > 1 {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 9.5, weight: .bold))
                        .foregroundColor(highlightAccent)
                }
                Text(page.title(lang))
                    .font(.system(size: 11.5, weight: .heavy, design: .monospaced))
                    .foregroundColor(highlightAccent)
                    .lineLimit(1)
                Spacer()
                Text("\(safeIdx + 1)/\(rows.count)")
                    .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                    .foregroundColor(.white.opacity(0.6))
            }
            .padding(.horizontal, 12)
            .padding(.vertical, isCompact ? 6 : 8)
            .background(Color.white.opacity(0.06))

            Divider().background(Color.white.opacity(0.14))

            GeometryReader { geo in
                let verticalPad: CGFloat = 5
                let rowSpacing: CGFloat = 2
                let targetRowH: CGFloat = isCompact ? 30 : 34
                let usableH = max(36, geo.size.height - verticalPad * 2)
                let visibleCount = max(3, Int(floor((usableH + rowSpacing) / (targetRowH + rowSpacing))))
                let showScrollbar = rows.count > visibleCount
                let currentStart = optionWindowStartStack.last ?? 0
                let startIdx = HardwareViewportMath.adjustedWindowStart(
                    currentStart: currentStart,
                    selectedIndex: safeIdx,
                    visibleCount: visibleCount,
                    totalCount: rows.count
                )
                let endIdx = min(rows.count, startIdx + visibleCount)
                let exactRowH: CGFloat = rows.count > visibleCount
                    ? (usableH - CGFloat(visibleCount - 1) * rowSpacing) / CGFloat(visibleCount)
                    : targetRowH

                ZStack(alignment: .trailing) {
                    VStack(spacing: rowSpacing) {
                        ForEach(startIdx..<endIdx, id: \.self) { idx in
                            let row = rows[idx]
                            let isSelected = (idx == safeIdx)
                            HStack(spacing: 8) {
                                if row.isChecked {
                                    Image(systemName: "checkmark.circle.fill")
                                        .font(.system(size: 12, weight: .bold))
                                        .foregroundColor(isSelected ? .white : highlightAccent)
                                }

                                Text(row.title)
                                    .font(.system(size: isCompact ? 12 : 13, weight: isSelected ? .bold : .medium))
                                    .foregroundColor(.white)
                                    .lineLimit(1)

                                Spacer(minLength: 4)

                                if let value = row.value {
                                    Text(value)
                                        .font(.system(size: 10.5, weight: .semibold))
                                        .foregroundColor(isSelected ? .white.opacity(0.95) : .white.opacity(0.6))
                                        .lineLimit(1)
                                }

                                if row.hasSubmenu {
                                    Image(systemName: "chevron.right")
                                        .font(.system(size: 10, weight: .bold))
                                        .foregroundColor(isSelected ? .white : .white.opacity(0.45))
                                }
                            }
                            .padding(.horizontal, 11)
                            .frame(maxWidth: .infinity)
                            .frame(height: exactRowH)
                            .background(
                                RoundedRectangle(cornerRadius: 6, style: .continuous)
                                    .fill(isSelected ? highlightAccent.opacity(0.48) : Color.clear)
                            )
                        }
                        Spacer(minLength: 0)
                    }
                    .padding(.vertical, verticalPad)
                    .padding(.leading, 8)
                    .padding(.trailing, showScrollbar ? 18 : 8)
                    .frame(width: geo.size.width, height: geo.size.height, alignment: .top)
                    .clipped()

                    if showScrollbar {
                        RetroVerticalScrollbar(
                            totalCount: rows.count,
                            currentIndex: safeIdx,
                            visibleCount: visibleCount,
                            theme: .walkmanDark(accent: highlightAccent),
                            onScrubIndex: { _ in }
                        )
                    }
                }
                .onAppear {
                    if optionVisibleCount != visibleCount {
                        optionVisibleCount = visibleCount
                    }
                }
                .onChange(of: visibleCount) { newVal in
                    if optionVisibleCount != newVal {
                        optionVisibleCount = newVal
                    }
                }
            }
            .frame(maxHeight: .infinity)

            Text(L10n.t(.optionNavHint, lang))
                .font(.system(size: 8.5, weight: .medium, design: .monospaced))
                .foregroundColor(.white.opacity(0.58))
                .lineLimit(1)
                .minimumScaleFactor(0.75)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .frame(maxWidth: .infinity)
                .background(Color.black.opacity(0.4))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(hex: 0x070A12).opacity(0.95))
    }

    // MARK: - Option Stack Helpers

    private func handleOptionToggle() {
        stopAllHoldTimers()
        if wakeFromScreensaverIfNeeded() { return }
        withAnimation(.easeInOut(duration: 0.18)) {
            if isOptionOpen {
                optionStack = []
                optionSelectionStack = []
                optionWindowStartStack = []
            } else {
                optionStack = [.root]
                optionSelectionStack = [0]
                optionWindowStartStack = [0]
            }
        }
    }

    private func openOptionSubmenuDirectly(_ page: E463OptionPage) {
        stopAllHoldTimers()
        let initIdx = initialSelectionIndex(for: page)
        let count = optionRows(for: page).count
        let start = HardwareViewportMath.adjustedWindowStart(
            currentStart: 0,
            selectedIndex: initIdx,
            visibleCount: optionVisibleCount,
            totalCount: count
        )
        withAnimation(.easeInOut(duration: 0.18)) {
            optionStack = [page]
            optionSelectionStack = [initIdx]
            optionWindowStartStack = [start]
        }
    }

    private func pushOptionSubmenu(_ page: E463OptionPage) {
        let initIdx = initialSelectionIndex(for: page)
        let count = optionRows(for: page).count
        let start = HardwareViewportMath.adjustedWindowStart(
            currentStart: 0,
            selectedIndex: initIdx,
            visibleCount: optionVisibleCount,
            totalCount: count
        )
        withAnimation(.easeInOut(duration: 0.16)) {
            optionStack.append(page)
            optionSelectionStack.append(initIdx)
            optionWindowStartStack.append(start)
        }
    }

    private func popOptionMenu() {
        withAnimation(.easeInOut(duration: 0.16)) {
            if optionStack.count > 1 {
                optionStack.removeLast()
                if optionSelectionStack.count > 1 {
                    optionSelectionStack.removeLast()
                }
                if optionWindowStartStack.count > 1 {
                    optionWindowStartStack.removeLast()
                }
            } else {
                optionStack = []
                optionSelectionStack = []
                optionWindowStartStack = []
            }
        }
    }

    private func setCurrentOptionSelection(_ idx: Int) {
        guard let page = currentOptionPage else { return }
        let count = optionRows(for: page).count
        let clamped = count > 0 ? max(0, min(idx, count - 1)) : 0
        if optionSelectionStack.isEmpty {
            optionSelectionStack = [clamped]
        } else {
            optionSelectionStack[optionSelectionStack.count - 1] = clamped
        }
        let prevStart = optionWindowStartStack.last ?? 0
        let nextStart = HardwareViewportMath.adjustedWindowStart(
            currentStart: prevStart,
            selectedIndex: clamped,
            visibleCount: optionVisibleCount,
            totalCount: count
        )
        if optionWindowStartStack.isEmpty {
            optionWindowStartStack = [nextStart]
        } else {
            optionWindowStartStack[optionWindowStartStack.count - 1] = nextStart
        }
    }

    private func moveOptionSelection(by delta: Int) {
        guard let page = currentOptionPage else { return }
        let count = optionRows(for: page).count
        guard count > 0 else { return }
        let next = (currentOptionSelection + delta + count) % count
        setCurrentOptionSelection(next)
    }

    private func initialSelectionIndex(for page: E463OptionPage) -> Int {
        switch page {
        case .root: return 0
        case .eq: return WalkmanEQPreset.allCases.firstIndex(of: settings.e463EQ) ?? 0
        case .color: return WalkmanE463Color.allCases.firstIndex(of: settings.e463Color) ?? 0
        case .coverSettings: return 0
        case .coverUnit: return WalkmanCoverBrowseUnit.allCases.firstIndex(of: settings.e463CoverBrowseUnit) ?? 0
        case .coverStyle: return WalkmanCoverScrollStyle.allCases.firstIndex(of: settings.e463CoverStyle) ?? 0
        case .screensaver: return WalkmanScreensaverStyle.allCases.firstIndex(of: settings.e463Screensaver) ?? 0
        case .shuffle: return ShuffleOption.allCases.firstIndex(of: musicManager.shuffleOption) ?? 0
        case .repeatMode: return RepeatOption.allCases.firstIndex(of: musicManager.repeatOption) ?? 0
        case .sleep:
            let presets = AppleMusicManager.sleepTimerPresets
            return presets.firstIndex(of: musicManager.sleepTimerPresetMinutes) ?? 0
        case .language: return AppLanguage.allCases.firstIndex(of: settings.language) ?? 0
        case .feedback: return 0
        }
    }

    private func activateCurrentOptionItem() {
        guard let page = currentOptionPage else { return }
        let rows = optionRows(for: page)
        guard !rows.isEmpty else { return }
        let idx = max(0, min(currentOptionSelection, rows.count - 1))

        switch page {
        case .root:
            let rowId = rows[idx].id
            switch rowId {
            case "opt_update_mood":
                optionStack = []
                optionSelectionStack = []
                optionWindowStartStack = []
                musicManager.refreshAndAnalyzeMoodChannels(language: lang)
            case "opt_lyrics":
                optionStack = []
                optionSelectionStack = []
                optionWindowStartStack = []
                lyricsScrollLine = 0
                pageStack.append(.lyrics)
            case "opt_eq": pushOptionSubmenu(.eq)
            case "opt_color": pushOptionSubmenu(.color)
            case "opt_cover": pushOptionSubmenu(.coverSettings)
            case "opt_screensaver": pushOptionSubmenu(.screensaver)
            case "opt_shuffle": pushOptionSubmenu(.shuffle)
            case "opt_repeat": pushOptionSubmenu(.repeatMode)
            case "opt_sleep": pushOptionSubmenu(.sleep)
            case "opt_lang": pushOptionSubmenu(.language)
            case "opt_feedback": pushOptionSubmenu(.feedback)
            case "opt_sync":
                optionStack = []
                optionSelectionStack = []
                onOpenPermissions()
            default: break
            }

        case .eq:
            let all = WalkmanEQPreset.allCases
            if idx < all.count { settings.e463EQ = all[idx] }
            popOptionMenu()

        case .color:
            let all = WalkmanE463Color.allCases
            if idx < all.count { settings.e463Color = all[idx] }
            popOptionMenu()

        case .coverSettings:
            switch idx {
            case 0: pushOptionSubmenu(.coverUnit)
            case 1: pushOptionSubmenu(.coverStyle)
            case 2: settings.e463CoverShowText.toggle()
            default: break
            }

        case .coverUnit:
            let all = WalkmanCoverBrowseUnit.allCases
            if idx < all.count {
                settings.e463CoverBrowseUnit = all[idx]
                coverScrollIndex = syncedCurrentCoverIndex()
            }
            popOptionMenu()

        case .coverStyle:
            let all = WalkmanCoverScrollStyle.allCases
            if idx < all.count { settings.e463CoverStyle = all[idx] }
            popOptionMenu()

        case .screensaver:
            let all = WalkmanScreensaverStyle.allCases
            if idx < all.count {
                settings.e463Screensaver = all[idx]
                lastInteractionDate = Date()
            }
            popOptionMenu()

        case .shuffle:
            let all = ShuffleOption.allCases
            if idx < all.count { musicManager.setShuffle(all[idx]) }
            popOptionMenu()

        case .repeatMode:
            let all = RepeatOption.allCases
            if idx < all.count { musicManager.setRepeat(all[idx]) }
            popOptionMenu()

        case .sleep:
            let presets = AppleMusicManager.sleepTimerPresets
            if idx < presets.count { musicManager.setSleepTimer(minutes: presets[idx]) }
            popOptionMenu()

        case .language:
            let all = AppLanguage.allCases
            if idx < all.count { settings.language = all[idx] }
            popOptionMenu()

        case .feedback:
            if idx == 0 {
                settings.hapticsEnabled.toggle()
            } else if idx == 1 {
                settings.clickSoundEnabled.toggle()
            }
        }
    }

    // MARK: - 5-Way Hardware Navigation Logic

    private func handleBackOrHome() {
        stopAllHoldTimers()
        if wakeFromScreensaverIfNeeded() { return }
        if isOptionOpen {
            popOptionMenu()
            return
        }
        if currentPage == .lyrics {
            if pageStack.count > 1 {
                pageStack.removeLast()
            } else {
                pageStack = [.nowPlaying]
            }
            return
        }
        if currentPage == .coverScroll {
            withAnimation(.easeInOut(duration: 0.18)) {
                if pageStack.count > 1 {
                    pageStack.removeLast()
                } else {
                    pageStack = [.nowPlaying]
                }
            }
            return
        }
        if currentPage == .myMoodChannels {
            dismissModeLockedHint()
            musicManager.exitMoodChannelsToHome()
            pageStack = [.homeGrid]
            return
        }
        if currentPage == .nowPlaying {
            // Authentic Walkman BACK behavior:
            // Return to the exact position in the previous list (or sync to current track if entered via Cover Scroll Albums).
            if pageStack.count > 1 {
                pageStack.removeLast()
                if let saved = savedPageIndices[currentPage] {
                    let count = currentListItems.count
                    listIndex = count > 0 ? max(0, min(saved, count - 1)) : 0
                } else {
                    syncListIndexToCurrentTrack()
                }
            } else {
                pageStack = [.homeGrid]
            }
            return
        }
        if currentPage == .homeGrid {
            musicManager.restorePreMoodTrackAndPlayIfNeeded()
            pageStack = [.nowPlaying]
            return
        }
        if pageStack.count > 1 {
            pageStack.removeLast()
            if let saved = savedPageIndices[currentPage] {
                let count = currentListItems.count
                listIndex = count > 0 ? max(0, min(saved, count - 1)) : 0
            } else {
                listIndex = 0
            }
        } else {
            pageStack = [.homeGrid]
        }
    }

    private func setListIndex(_ newIndex: Int) {
        let count = currentListItems.count
        guard count > 0 else {
            listIndex = 0
            return
        }
        let clamped = max(0, min(newIndex, count - 1))
        let prevStart = savedPageWindowStarts[currentPage] ?? 0
        let nextStart = HardwareViewportMath.adjustedWindowStart(
            currentStart: prevStart,
            selectedIndex: clamped,
            visibleCount: listVisibleCount,
            totalCount: count
        )
        listIndex = clamped
        savedPageIndices[currentPage] = clamped
        savedPageWindowStarts[currentPage] = nextStart
    }

    private func syncListIndexToCurrentTrack() {
        guard let cur = musicManager.currentTrack else {
            listIndex = 0
            savedPageWindowStarts[currentPage] = 0
            return
        }
        let items = currentListItems
        if let idx = items.firstIndex(where: { $0.id == cur.id }) {
            let centeredStart = max(0, min(idx - listVisibleCount / 2, max(0, items.count - listVisibleCount)))
            listIndex = idx
            savedPageIndices[currentPage] = idx
            savedPageWindowStarts[currentPage] = centeredStart
        } else {
            listIndex = 0
            savedPageWindowStarts[currentPage] = 0
        }
    }

    private func handleUp() {
        if wakeFromScreensaverIfNeeded() { return }
        if isOptionOpen {
            moveOptionSelection(by: -1)
            return
        }
        switch currentPage {
        case .nowPlaying:
            enterCoverScroll(initialStep: -1)
        case .lyrics:
            lyricsScrollLine = max(0, lyricsScrollLine - 1)
        case .coverScroll:
            stepCoverScroll(by: -1, triggerTapTilt: true)
        case .myMoodChannels:
            stepMoodChannel(by: -1, commitPlaybackNow: true)
        case .homeGrid:
            gridIndex = (gridIndex - 3 + 9) % 9
        default:
            isListFastScrolling = false
            let count = currentListItems.count
            guard count > 0 else { return }
            setListIndex((listIndex - 1 + count) % count)
        }
    }

    private func handleDown() {
        if wakeFromScreensaverIfNeeded() { return }
        if isOptionOpen {
            moveOptionSelection(by: 1)
            return
        }
        switch currentPage {
        case .nowPlaying:
            enterCoverScroll(initialStep: 1)
        case .lyrics:
            let maxStart = max(0, currentLyricsLines.count - lyricsVisibleLineCount)
            lyricsScrollLine = min(maxStart, lyricsScrollLine + 1)
        case .coverScroll:
            stepCoverScroll(by: 1, triggerTapTilt: true)
        case .myMoodChannels:
            stepMoodChannel(by: 1, commitPlaybackNow: true)
        case .homeGrid:
            gridIndex = (gridIndex + 3) % 9
        default:
            isListFastScrolling = false
            let count = currentListItems.count
            guard count > 0 else { return }
            setListIndex((listIndex + 1) % count)
        }
    }

    private func handleLeft() {
        if wakeFromScreensaverIfNeeded() { return }
        if isOptionOpen {
            popOptionMenu()
            return
        }
        switch currentPage {
        case .nowPlaying, .lyrics, .myMoodChannels:
            musicManager.previousTrack()
        case .coverScroll:
            jumpCoverAlbum(direction: -1)
        case .homeGrid:
            gridIndex = (gridIndex - 1 + 9) % 9
        default:
            if computeSectionBuckets(for: currentListItems).count > 1 {
                jumpListSectionBucket(by: -1)
            } else {
                handleBackOrHome()
            }
        }
    }

    private func handleRight() {
        if wakeFromScreensaverIfNeeded() { return }
        if isOptionOpen {
            activateCurrentOptionItem()
            return
        }
        switch currentPage {
        case .nowPlaying, .lyrics, .myMoodChannels:
            musicManager.nextTrack()
        case .coverScroll:
            jumpCoverAlbum(direction: 1)
        case .homeGrid:
            gridIndex = (gridIndex + 1) % 9
        default:
            if computeSectionBuckets(for: currentListItems).count > 1 {
                jumpListSectionBucket(by: 1)
            } else {
                activateListItem(at: listIndex)
            }
        }
    }

    private func handleCenter() {
        stopAllHoldTimers()
        if wakeFromScreensaverIfNeeded() { return }
        if isOptionOpen {
            activateCurrentOptionItem()
            return
        }
        switch currentPage {
        case .nowPlaying, .lyrics:
            musicManager.togglePlayPause()
        case .coverScroll:
            playSelectedCoverAndExit()
        case .myMoodChannels:
            activateSelectedMoodChannel()
        case .homeGrid:
            activateHomeTile(gridIndex)
        default:
            activateListItem(at: listIndex)
        }
    }

    private func currentMoodChannel() -> MyMoodChannel? {
        let channels = musicManager.moodChannels
        guard !channels.isEmpty else { return nil }
        let idx = ((moodChannelIndex % channels.count) + channels.count) % channels.count
        return channels[idx]
    }

    private func stepMoodChannel(by delta: Int, commitPlaybackNow: Bool) {
        musicManager.ensureMoodChannelsReady()
        guard !musicManager.moodChannels.isEmpty else { return }
        // Keep moodChannelIndex monotonic so the vertical strip glides smoothly even across 9 <-> 0 wrap-around!
        moodChannelIndex += delta

        if commitPlaybackNow {
            syncMoodChannelPlaybackOnSwitch()
        }
    }

    private func syncMoodChannelPlaybackOnSwitch() {
        guard let chosen = currentMoodChannel() else { return }
        if musicManager.isPlaying {
            // Animation-first 0.32s debounced switch + fresh random song so rapid browsing never triggers system IPC
            musicManager.playMoodChannel(chosen, useExistingPreview: false, delaySeconds: 0.32)
        } else {
            // While paused, roll a fresh random song preview so switching back-and-forth always shows a new track
            musicManager.stagePausedMoodChannel(chosen)
        }
    }

    private func activateSelectedMoodChannel() {
        guard let selected = currentMoodChannel() else { return }
        if musicManager.activeMoodChannelKind == selected.kind {
            musicManager.togglePlayPause()
        } else {
            // Play the exact freshly rolled preview song shown on screen!
            musicManager.playMoodChannel(selected, useExistingPreview: true, delaySeconds: 0)
        }
    }

    // MARK: - Cover Scroll & Long-Press Helpers

    private func syncedCurrentCoverIndex() -> Int {
        let entries = coverEntries
        guard !entries.isEmpty else { return 0 }

        switch settings.e463CoverBrowseUnit {
        case .albums:
            if let cur = musicManager.currentTrack {
                if let matched = entries.firstIndex(where: { $0.album?.tracks.contains(where: { $0.id == cur.id }) == true }) {
                    return matched
                }
                if let matchedByName = entries.firstIndex(where: { $0.primaryTitle == cur.album }) {
                    return matchedByName
                }
            }
            return 0

        case .songs:
            if let cur = musicManager.currentTrack,
               let matched = entries.firstIndex(where: { $0.track?.id == cur.id }) {
                return matched
            }
            return max(0, min(musicManager.currentQueueIndex, entries.count - 1))
        }
    }

    private func enterCoverScroll(initialStep: Int, waterfall: Bool = false) {
        let entries = coverEntries
        guard !entries.isEmpty else { return }
        let baseIdx = syncedCurrentCoverIndex()
        let targetIdx = (baseIdx + initialStep + entries.count) % entries.count
        coverScrollIndex = targetIdx
        lastCoverStepDirection = initialStep >= 0 ? 1 : -1

        withAnimation(.easeInOut(duration: 0.18)) {
            pageStack.append(.coverScroll)
            if waterfall {
                isWaterfallScrolling = true
            }
        }
        if !waterfall && settings.e463CoverStyle == .walkmanConveyor {
            triggerBriefConveyorSlide()
        }
    }

    private func stepCoverScroll(by delta: Int, triggerTapTilt: Bool = false) {
        let count = coverEntries.count
        guard count > 0 else { return }
        lastCoverStepDirection = delta >= 0 ? 1 : -1
        let next = (coverScrollIndex + delta + count) % count
        coverScrollIndex = next

        if triggerTapTilt && settings.e463CoverStyle == .walkmanConveyor {
            triggerBriefConveyorSlide()
        }
    }

    private func triggerBriefConveyorSlide() {
        tapSlideResetTimer?.invalidate()
        isTapSliding = true
        tapSlideResetTimer = Timer.scheduledTimer(withTimeInterval: 0.28, repeats: false) { _ in
            Task { @MainActor in
                isTapSliding = false
            }
        }
    }

    private func jumpCoverAlbum(direction: Int) {
        let entries = coverEntries
        let count = entries.count
        guard count > 1 else { return }

        if settings.e463CoverBrowseUnit == .albums {
            stepCoverScroll(by: direction, triggerTapTilt: true)
            return
        }

        let currentAlbum = entries[max(0, min(coverScrollIndex, count - 1))].tertiaryTitle
        var cursor = coverScrollIndex
        for _ in 0..<count {
            cursor = (cursor + direction + count) % count
            if entries[cursor].tertiaryTitle != currentAlbum {
                lastCoverStepDirection = direction >= 0 ? 1 : -1
                coverScrollIndex = cursor
                if settings.e463CoverStyle == .walkmanConveyor {
                    triggerBriefConveyorSlide()
                }
                return
            }
        }
        stepCoverScroll(by: direction, triggerTapTilt: true)
    }

    private func playSelectedCoverAndExit() {
        let entries = coverEntries
        guard !entries.isEmpty else {
            pageStack = [.nowPlaying]
            return
        }
        let safeIdx = max(0, min(coverScrollIndex, entries.count - 1))
        let chosen = entries[safeIdx]

        // Start playback immediately
        if let album = chosen.album, !album.tracks.isEmpty {
            musicManager.play(tracks: album.tracks, startingAt: 0)
        } else if let songIdx = chosen.songIndex {
            musicManager.play(tracks: coverBrowseTracks, startingAt: songIdx)
        }

        // Authentic Walkman NWZ-E453 zoom-in confirmation transition before showing Now Playing
        isWaterfallScrolling = false
        isTapSliding = false
        withAnimation(.easeOut(duration: 0.18)) {
            isConfirmingCover = true
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.20) {
            withAnimation(.easeInOut(duration: 0.18)) {
                isConfirmingCover = false
                if let album = chosen.album {
                    // Authentic Walkman stack: pressing BACK from Now Playing reveals this album's song list,
                    // and pressing BACK again reveals Albums centered right on this album!
                    let albumIdx = musicManager.albums.firstIndex(where: { $0.id == album.id }) ?? 0
                    let centeredAlbumStart = max(0, min(albumIdx - listVisibleCount / 2, max(0, musicManager.albums.count - listVisibleCount)))
                    savedPageIndices = [.albums: albumIdx]
                    savedPageWindowStarts = [.albums: centeredAlbumStart]
                    listIndex = 0
                    pageStack = [.homeGrid, .albums, .albumTracks(album), .nowPlaying]
                } else {
                    pageStack = [.nowPlaying]
                }
            }
        }
    }

    private func startVerticalHold(direction: Int) {
        stopVerticalHold()
        if wakeFromScreensaverIfNeeded() { return }
        verticalHoldStartDate = Date()

        if isOptionOpen {
            moveOptionSelection(by: direction)
            waterfallTimer = Timer.scheduledTimer(withTimeInterval: 0.14, repeats: true) { _ in
                Task { @MainActor in
                    guard isOptionOpen else { return }
                    moveOptionSelection(by: direction)
                    HapticManager.shared.wheelTick(haptics: settings.hapticsEnabled, sound: settings.clickSoundEnabled)
                }
            }
            return
        }

        switch currentPage {
        case .nowPlaying:
            guard !coverEntries.isEmpty else { return }
            enterCoverScroll(initialStep: direction, waterfall: true)
            startWaterfallTimer(direction: direction)

        case .lyrics:
            let maxStart = max(0, currentLyricsLines.count - lyricsVisibleLineCount)
            lyricsScrollLine = max(0, min(maxStart, lyricsScrollLine + direction))
            waterfallTimer = Timer.scheduledTimer(withTimeInterval: 0.12, repeats: true) { _ in
                Task { @MainActor in
                    let maxS = max(0, currentLyricsLines.count - lyricsVisibleLineCount)
                    let next = max(0, min(maxS, lyricsScrollLine + direction))
                    if next != lyricsScrollLine {
                        lyricsScrollLine = next
                    }
                }
            }

        case .coverScroll:
            guard !coverEntries.isEmpty else { return }
            lastCoverStepDirection = direction >= 0 ? 1 : -1
            withAnimation(.spring(response: 0.30, dampingFraction: 0.80)) {
                isWaterfallScrolling = true
            }
            stepCoverScroll(by: direction)
            startWaterfallTimer(direction: direction)

        case .myMoodChannels:
            stepMoodChannel(by: direction, commitPlaybackNow: false)
            waterfallTimer = Timer.scheduledTimer(withTimeInterval: 0.22, repeats: true) { _ in
                Task { @MainActor in
                    stepMoodChannel(by: direction, commitPlaybackNow: false)
                    HapticManager.shared.wheelTick(haptics: settings.hapticsEnabled, sound: settings.clickSoundEnabled)
                }
            }

        case .homeGrid:
            break

        default:
            let total = currentListItems.count
            guard total > 0 else { return }
            isListFastScrolling = true
            waterfallDirection = direction
            waterfallTickCount = 0
            setListIndex(((listIndex + direction) % total + total) % total)

            waterfallTimer = Timer.scheduledTimer(withTimeInterval: 0.085, repeats: true) { _ in
                Task { @MainActor in
                    let count = currentListItems.count
                    guard count > 0 else { return }
                    waterfallTickCount += 1
                    let elapsed = Date().timeIntervalSince(verticalHoldStartDate ?? Date())
                    let step = progressiveListStep(elapsed: elapsed, totalCount: count)
                    let next = ((listIndex + direction * step) % count + count) % count
                    if next != listIndex {
                        setListIndex(next)
                        if waterfallTickCount % 2 == 0 {
                            HapticManager.shared.wheelTick(haptics: settings.hapticsEnabled, sound: settings.clickSoundEnabled)
                        }
                    }
                }
            }
        }
    }

    private func progressiveListStep(elapsed: TimeInterval, totalCount: Int) -> Int {
        switch elapsed {
        case ..<0.60: return 1
        case ..<1.35: return 2
        case ..<2.20: return 4
        case ..<3.15: return 8
        default: return 14
        }
    }

    private func progressiveWaterfallStep(elapsed: TimeInterval, totalCount: Int) -> Int {
        if settings.e463CoverStyle == .walkmanConveyor {
            // Graceful NWZ-E453 conveyor belt cadence matching real hardware video
            switch elapsed {
            case ..<1.45: return 1
            case ..<2.85: return 2
            default: return min(3, max(1, totalCount / 40))
            }
        } else {
            switch elapsed {
            case ..<0.70: return 1
            case ..<1.55: return 2
            case ..<2.50: return 4
            default: return min(6, max(1, totalCount / 30))
            }
        }
    }

    private func startWaterfallTimer(direction: Int) {
        waterfallDirection = direction
        lastCoverStepDirection = direction >= 0 ? 1 : -1
        waterfallTickCount = 0
        verticalHoldStartDate = Date()
        waterfallTimer?.invalidate()
        let interval: TimeInterval = (settings.e463CoverStyle == .walkmanConveyor) ? 0.15 : 0.105
        waterfallTimer = Timer.scheduledTimer(withTimeInterval: interval, repeats: true) { _ in
            Task { @MainActor in
                guard isWaterfallScrolling else { return }
                waterfallTickCount += 1
                let elapsed = Date().timeIntervalSince(verticalHoldStartDate ?? Date())
                let step = progressiveWaterfallStep(elapsed: elapsed, totalCount: coverEntries.count)
                stepCoverScroll(by: direction * step)
                if settings.e463CoverStyle == .walkmanConveyor || waterfallTickCount % 2 == 0 {
                    HapticManager.shared.wheelTick(haptics: settings.hapticsEnabled, sound: settings.clickSoundEnabled)
                }
            }
        }
    }

    private func stopVerticalHold() {
        let wasHoldingMoodChannel = (currentPage == .myMoodChannels && waterfallTimer != nil)
        waterfallTimer?.invalidate()
        waterfallTimer = nil
        tapSlideResetTimer?.invalidate()
        tapSlideResetTimer = nil
        waterfallDirection = 0
        waterfallTickCount = 0
        verticalHoldStartDate = nil
        isListFastScrolling = false
        isTapSliding = false
        if isWaterfallScrolling {
            withAnimation(.spring(response: 0.36, dampingFraction: 0.80)) {
                isWaterfallScrolling = false
            }
        }
        if wasHoldingMoodChannel {
            syncMoodChannelPlaybackOnSwitch()
        }
    }

    private func startHorizontalHold(direction: Int) {
        if wakeFromScreensaverIfNeeded() { return }
        guard !isOptionOpen else { return }
        if currentPage == .nowPlaying || currentPage == .lyrics || currentPage == .myMoodChannels {
            stopHorizontalHold()
            fastSeekDirection = direction
            fastSeekTickCount = 0
            musicManager.beginFastSeek()
            musicManager.stepFastSeek(delta: Double(direction) * 4.0)

            fastSeekTimer = Timer.scheduledTimer(withTimeInterval: 0.14, repeats: true) { _ in
                Task { @MainActor in
                    guard fastSeekDirection == direction else { return }
                    fastSeekTickCount += 1
                    let delta = fastSeekTickCount > 10 ? 8.0 : 4.0
                    musicManager.stepFastSeek(delta: Double(direction) * delta)
                    if fastSeekTickCount % 2 == 0 {
                        HapticManager.shared.wheelTick(haptics: settings.hapticsEnabled, sound: settings.clickSoundEnabled)
                    }
                }
            }
            return
        }
        if computeSectionBuckets(for: currentListItems).count > 1 {
            stopHorizontalHold()
            jumpListSectionBucket(by: direction)
            horizontalIndexTimer = Timer.scheduledTimer(withTimeInterval: 0.24, repeats: true) { _ in
                Task { @MainActor in
                    jumpListSectionBucket(by: direction)
                    HapticManager.shared.wheelTick(haptics: settings.hapticsEnabled, sound: settings.clickSoundEnabled)
                }
            }
        }
    }

    private func stopHorizontalHold() {
        fastSeekTimer?.invalidate()
        fastSeekTimer = nil
        horizontalIndexTimer?.invalidate()
        horizontalIndexTimer = nil
        if fastSeekDirection != 0 {
            fastSeekDirection = 0
            fastSeekTickCount = 0
            musicManager.endFastSeek()
        }
    }

    private func stopAllHoldTimers() {
        stopVerticalHold()
        stopHorizontalHold()
    }

    private func activateHomeTile(_ idx: Int) {
        listIndex = 0
        savedPageIndices.removeAll()
        savedPageWindowStarts.removeAll()
        switch idx {
        case 0:
            musicManager.savePreMoodPlaybackSnapshot()
            musicManager.ensureMoodChannelsReady()
            moodChannelIndex = 0
            pageStack = [.homeGrid, .myMoodChannels]
            // Rules 3 & 4: Entering MyMood Channels always starts playing the channel's song from the beginning
            if let firstChannel = musicManager.moodChannels.first {
                musicManager.playMoodChannel(firstChannel)
            }
        case 1: pageStack = [.homeGrid, .albums]
        case 2: pageStack = [.homeGrid, .artists]
        case 3: pageStack = [.homeGrid, .playlists]
        case 4: pageStack = [.homeGrid, .songs]
        case 5:
            if !musicManager.songs.isEmpty {
                musicManager.setShuffle(.songs)
                let rand = Int.random(in: 0..<musicManager.songs.count)
                musicManager.play(tracks: musicManager.songs, startingAt: rand)
                pageStack = [.nowPlaying]
            }
        case 6: openOptionSubmenuDirectly(.color)
        case 7: openOptionSubmenuDirectly(.sleep)
        case 8:
            // Rule 7: If returning from MyMood Channels, resume playing the last song from before entering MyMood
            musicManager.restorePreMoodTrackAndPlayIfNeeded()
            pageStack = [.nowPlaying]
        default: break
        }
    }

    private func activateListItem(at idx: Int) {
        let safeIdx = max(0, idx)
        let originPage = currentPage
        switch originPage {
        case .playlists:
            guard safeIdx < musicManager.playlists.count else { return }
            savedPageIndices[originPage] = safeIdx
            let child = E463ScreenPage.playlistTracks(musicManager.playlists[safeIdx])
            savedPageIndices[child] = 0
            savedPageWindowStarts[child] = 0
            pageStack.append(child)
            listIndex = 0
        case .playlistTracks(let p):
            guard safeIdx < p.tracks.count else { return }
            savedPageIndices[originPage] = safeIdx
            musicManager.play(tracks: p.tracks, startingAt: safeIdx)
            pageStack.append(.nowPlaying)
        case .albums:
            guard safeIdx < musicManager.albums.count else { return }
            savedPageIndices[originPage] = safeIdx
            let child = E463ScreenPage.albumTracks(musicManager.albums[safeIdx])
            savedPageIndices[child] = 0
            savedPageWindowStarts[child] = 0
            pageStack.append(child)
            listIndex = 0
        case .albumTracks(let a):
            guard safeIdx < a.tracks.count else { return }
            savedPageIndices[originPage] = safeIdx
            musicManager.play(tracks: a.tracks, startingAt: safeIdx)
            pageStack.append(.nowPlaying)
        case .artists:
            guard safeIdx < musicManager.artists.count else { return }
            savedPageIndices[originPage] = safeIdx
            let child = E463ScreenPage.artistTracks(musicManager.artists[safeIdx])
            savedPageIndices[child] = 0
            savedPageWindowStarts[child] = 0
            pageStack.append(child)
            listIndex = 0
        case .artistTracks(let a):
            guard safeIdx < a.tracks.count else { return }
            savedPageIndices[originPage] = safeIdx
            musicManager.play(tracks: a.tracks, startingAt: safeIdx)
            pageStack.append(.nowPlaying)
        case .songs:
            guard safeIdx < musicManager.songs.count else { return }
            savedPageIndices[originPage] = safeIdx
            musicManager.play(tracks: musicManager.songs, startingAt: safeIdx)
            pageStack.append(.nowPlaying)
        default:
            break
        }
    }

    // MARK: - Anodized PW-463 Palettes

    private var chassisBackground: some View {
        Group {
            switch settings.e463Color {
            case .deepBlue:
                LinearGradient(
                    colors: [Color(hex: 0x1E5CB3), Color(hex: 0x113B7C), Color(hex: 0x09214A)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            case .obsidianBlack:
                LinearGradient(
                    colors: [Color(hex: 0x2B2F36), Color(hex: 0x17191E), Color(hex: 0x0C0D10)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            case .crimsonRed:
                LinearGradient(
                    colors: [Color(hex: 0xB82032), Color(hex: 0x7A101E), Color(hex: 0x450710)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            }
        }
    }

    private var screenBackdropColors: [Color] {
        switch settings.e463Color {
        case .deepBlue: return [Color(hex: 0x0A1B33), Color(hex: 0x071020), Color(hex: 0x03070F)]
        case .obsidianBlack: return [Color(hex: 0x151B26), Color(hex: 0x0B0F17), Color(hex: 0x05070B)]
        case .crimsonRed: return [Color(hex: 0x290B14), Color(hex: 0x14060B), Color(hex: 0x080305)]
        }
    }

    private var highlightAccent: Color {
        switch settings.e463Color {
        case .deepBlue: return Color(hex: 0x38BDF8)
        case .obsidianBlack: return Color(hex: 0x60A5FA)
        case .crimsonRed: return Color(hex: 0xFB7185)
        }
    }
}

/// Retro 12-band spectrum visualizer for the PW-463 Now Playing display
private struct E463SpectrumView: View {
    let isPlaying: Bool
    let accent: Color

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 15.0, paused: !isPlaying)) { context in
            let t = context.date.timeIntervalSinceReferenceDate
            HStack(alignment: .bottom, spacing: 3) {
                ForEach(0..<12, id: \.self) { i in
                    barView(height: barHeight(index: i, time: t))
                }
            }
        }
    }

    private func barHeight(index: Int, time: Double) -> CGFloat {
        guard isPlaying else { return 3.2 }
        let idx = Double(index)
        let phase = time * (3.2 + idx * 0.45) + idx * 0.8
        let wave = 0.25 + 0.75 * abs(sin(phase))
        return max(3.0, CGFloat(22.0 * wave))
    }

    private func barView(height: CGFloat) -> some View {
        RoundedRectangle(cornerRadius: 1.5)
            .fill(
                LinearGradient(
                    colors: [Color.white, accent],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            .frame(maxWidth: .infinity)
            .frame(height: height)
    }
}
