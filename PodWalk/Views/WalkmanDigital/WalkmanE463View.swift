import SwiftUI

private enum E463ScreenPage: Equatable {
    case nowPlaying
    case coverScroll
    case homeGrid
    case playlists
    case playlistTracks(PodPlaylist)
    case albums
    case albumTracks(PodAlbum)
    case artists
    case artistTracks(PodArtist)
    case songs

    var headerTitle: String {
        switch self {
        case .nowPlaying: return "Now Playing"
        case .coverScroll: return "Cover Scroll"
        case .homeGrid: return "HOME"
        case .playlists: return "Playlists"
        case .playlistTracks(let p): return p.name
        case .albums: return "Albums"
        case .albumTracks(let a): return a.title
        case .artists: return "Artists"
        case .artistTracks(let a): return a.name
        case .songs: return "All Songs"
        }
    }
}

private struct E463GridTile: Identifiable {
    let id: Int
    let title: String
    let icon: String
    let tint: Color
}

/// Sony Walkman NWZ-E463 Digital Music Player Interface
struct WalkmanE463View: View {
    @ObservedObject var musicManager: AppleMusicManager
    @ObservedObject var settings: AppSettings
    let onOpenPermissions: () -> Void

    @State private var pageStack: [E463ScreenPage] = [.nowPlaying]
    @State private var gridIndex: Int = 0
    @State private var listIndex: Int = 0
    @State private var showOptionOverlay: Bool = false

    // Cover Scroll / Walkman Waterfall & Progressive List Hold state
    @State private var coverScrollIndex: Int = 0
    @State private var isWaterfallScrolling: Bool = false
    @State private var isListFastScrolling: Bool = false
    @State private var waterfallDirection: Int = 0
    @State private var waterfallTimer: Timer? = nil
    @State private var waterfallTickCount: Int = 0
    @State private var verticalHoldStartDate: Date? = nil

    // Left/Right Long-Press Fast Seek state
    @State private var fastSeekDirection: Int = 0
    @State private var fastSeekTimer: Timer? = nil
    @State private var fastSeekTickCount: Int = 0

    private var currentPage: E463ScreenPage {
        pageStack.last ?? .nowPlaying
    }

    private var coverBrowseTracks: [PodTrack] {
        if !musicManager.currentQueue.isEmpty {
            return musicManager.currentQueue
        }
        return musicManager.songs
    }

    private let homeTiles: [E463GridTile] = [
        E463GridTile(id: 0, title: "正在播放", icon: "play.circle.fill", tint: Color(hex: 0x38BDF8)),
        E463GridTile(id: 1, title: "全部歌曲", icon: "music.note", tint: Color(hex: 0x60A5FA)),
        E463GridTile(id: 2, title: "專輯", icon: "square.stack.fill", tint: Color(hex: 0x818CF8)),
        E463GridTile(id: 3, title: "藝人", icon: "person.2.fill", tint: Color(hex: 0x34D399)),
        E463GridTile(id: 4, title: "播放列表", icon: "music.note.list", tint: Color(hex: 0xFBBF24)),
        E463GridTile(id: 5, title: "隨機播放", icon: "shuffle", tint: Color(hex: 0xF472B6)),
        E463GridTile(id: 6, title: "等化器 EQ", icon: "slider.vertical.3", tint: Color(hex: 0xFB923C)),
        E463GridTile(id: 7, title: "機身配色", icon: "paintpalette.fill", tint: Color(hex: 0xA78BFA)),
        E463GridTile(id: 8, title: "睡眠定時", icon: "moon.zzz.fill", tint: Color(hex: 0x2DD4BF))
    ]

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
                        .padding(.bottom, isCompact ? 6 : 10)

                    // Glossy Black-Bezel NWZ-E463 Screen
                    e463Screen(isCompact: isCompact)
                        .frame(height: screenH)
                        .padding(.horizontal, horizontalPad)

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

                    // Signature NWZ-E463 Lower Deck (BACK/OPTION + 5-way metallic pad)
                    WalkmanE463PadView(
                        color: settings.e463Color,
                        haptics: settings.hapticsEnabled,
                        sound: settings.clickSoundEnabled,
                        padDiameter: padSize,
                        onBackHome: handleBackOrHome,
                        onOption: {
                            withAnimation(.easeInOut(duration: 0.2)) {
                                showOptionOverlay.toggle()
                            }
                        },
                        onUp: handleUp,
                        onDown: handleDown,
                        onLeft: handleLeft,
                        onRight: handleRight,
                        onCenter: handleCenter,
                        onUpLongPressStart: { startVerticalHold(direction: -1) },
                        onUpLongPressEnd: { stopVerticalHold() },
                        onDownLongPressStart: { startVerticalHold(direction: 1) },
                        onDownLongPressEnd: { stopVerticalHold() },
                        onLeftLongPressStart: { startHorizontalHold(direction: -1) },
                        onLeftLongPressEnd: { stopHorizontalHold() },
                        onRightLongPressStart: { startHorizontalHold(direction: 1) },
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
        }
        .onDisappear {
            stopAllHoldTimers()
        }
    }

    // MARK: - Top Utility Bar

    private var topUtilityBar: some View {
        HStack(spacing: 8) {
            ModeSwitcherPill(settings: settings, isLightSurface: false)

            Spacer(minLength: 4)

            Button {
                onOpenPermissions()
            } label: {
                HStack(spacing: 5) {
                    Circle()
                        .fill(musicManager.isDemoMode ? Color.orange : Color.green)
                        .frame(width: 7, height: 7)
                    Text(musicManager.isDemoMode ? "音樂庫" : "Music")
                        .font(.system(size: 11, weight: .semibold))
                }
                .foregroundColor(.white.opacity(0.95))
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(Color.white.opacity(0.15))
                .clipShape(Capsule())
            }
        }
    }

    // MARK: - NWZ-E463 Glossy Screen Container

    private func e463Screen(isCompact: Bool) -> some View {
        ZStack {
            // Deep Sony XMB-inspired glossy backdrop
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
                    case .coverScroll:
                        coverScrollScreen(isCompact: isCompact)
                    case .homeGrid:
                        homeGridScreen(isCompact: isCompact)
                    default:
                        listScreen
                    }

                    if showOptionOverlay {
                        optionOverlay
                            .transition(.opacity.combined(with: .move(edge: .bottom)))
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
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

            Text(currentPage.headerTitle)
                .font(.system(size: 11.5, weight: .bold))
                .foregroundColor(.white)
                .lineLimit(1)

            Spacer()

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

    // MARK: - 1. Now Playing Screen (NWZ-E463 Signature)

    private func nowPlayingScreen(isCompact: Bool) -> some View {
        VStack(spacing: isCompact ? 5 : 8) {
            // Track number + Audio badges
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

            // Artwork + Title/Artist/Album
            HStack(spacing: isCompact ? 10 : 12) {
                ArtworkView(track: musicManager.currentTrack, size: isCompact ? 84 : 104, cornerRadius: 5)
                    .overlay(
                        RoundedRectangle(cornerRadius: 5)
                            .stroke(Color.white.opacity(0.28), lineWidth: 1)
                    )
                    .shadow(color: .black.opacity(0.45), radius: 6, x: 0, y: 3)

                VStack(alignment: .leading, spacing: 5) {
                    Text(musicManager.currentTrack?.title ?? "未在播放")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(.white)
                        .lineLimit(2)

                    Text(musicManager.currentTrack?.artist ?? "按 BACK 開啟九宮格選單")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(highlightAccent)
                        .lineLimit(1)

                    Text(musicManager.currentTrack?.album ?? "")
                        .font(.system(size: 11))
                        .foregroundColor(.white.opacity(0.65))
                        .lineLimit(1)

                    Spacer(minLength: 2)

                    // Live retro 12-band spectrum visualizer
                    E463SpectrumView(isPlaying: musicManager.isPlaying, accent: highlightAccent)
                        .frame(height: 22)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.horizontal, 12)

            Spacer(minLength: 4)

            // Thin glowing E463 progress bar + times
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
                        Text("◀◀ 快退中")
                            .font(.system(size: 9.5, weight: .heavy, design: .monospaced))
                            .foregroundColor(highlightAccent)
                    } else if fastSeekDirection > 0 {
                        Text("快轉中 ▶▶")
                            .font(.system(size: 9.5, weight: .heavy, design: .monospaced))
                            .foregroundColor(highlightAccent)
                    } else {
                        Text("▲▼ 瀏覽封面 · 長按 ◀▶ 快轉")
                            .font(.system(size: 9, weight: .medium))
                            .foregroundColor(.white.opacity(0.55))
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

    // MARK: - 1B. Walkman Cover Scroll / Left-Tilted Waterfall Browser

    private func coverScrollScreen(isCompact: Bool) -> some View {
        let tracks = coverBrowseTracks
        let count = tracks.count
        let safeIdx = count > 0 ? max(0, min(coverScrollIndex, count - 1)) : 0
        let selectedTrack = count > 0 ? tracks[safeIdx] : nil

        let artSize: CGFloat = isCompact ? 86 : 104
        let windowRadius = isWaterfallScrolling ? 5 : 3
        let lowerBound = max(0, safeIdx - windowRadius)
        let upperBound = count > 0 ? min(count - 1, safeIdx + windowRadius) : -1
        let visibleIndices: [Int] = lowerBound <= upperBound ? Array(lowerBound...upperBound) : []

        return Group {
            if tracks.isEmpty {
                VStack(spacing: 6) {
                    Image(systemName: "square.stack.fill")
                        .font(.system(size: 24))
                        .foregroundColor(.white.opacity(0.5))
                    Text("目前沒有可瀏覽的專輯曲目")
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundColor(.white.opacity(0.7))
                }
            } else {
                HStack(spacing: isCompact ? 8 : 10) {
                    // Left: Vertical Album Cover Stack (flat on tap, left-tilted waterfall on long press)
                    ZStack {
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

                            ArtworkView(track: tracks[idx], size: artSize, cornerRadius: 5)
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
                                .onTapGesture {
                                    if isCenter {
                                        playSelectedCoverAndExit()
                                    } else {
                                        withAnimation(.spring(response: 0.24, dampingFraction: 0.82)) {
                                            coverScrollIndex = idx
                                        }
                                        HapticManager.shared.wheelTick(haptics: settings.hapticsEnabled, sound: settings.clickSoundEnabled)
                                    }
                                }
                        }
                    }
                    .frame(width: artSize + 24)
                    .frame(maxHeight: .infinity)
                    .clipped()
                    .animation(.interactiveSpring(response: 0.22, dampingFraction: 0.84), value: coverScrollIndex)
                    .animation(.spring(response: 0.34, dampingFraction: 0.80), value: isWaterfallScrolling)

                    // Right: Highlighted Track & Album Metadata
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

                        Text(selectedTrack?.title ?? "未知歌曲")
                            .font(.system(size: isCompact ? 14 : 15.5, weight: .bold))
                            .foregroundColor(.white)
                            .lineLimit(2)

                        Text(selectedTrack?.artist ?? "")
                            .font(.system(size: isCompact ? 11.5 : 12.5, weight: .semibold))
                            .foregroundColor(highlightAccent)
                            .lineLimit(1)

                        Text(selectedTrack?.album ?? "")
                            .font(.system(size: isCompact ? 10.5 : 11, weight: .regular))
                            .foregroundColor(.white.opacity(0.68))
                            .lineLimit(2)

                        Spacer(minLength: 2)

                        VStack(alignment: .leading, spacing: 2) {
                            Text("按中間 ▶ 立即播放")
                                .font(.system(size: 9.5, weight: .bold))
                                .foregroundColor(.white.opacity(0.85))
                            Text("單按 ▲▼ 直向 · 長按瀑布")
                                .font(.system(size: 8.5, weight: .medium))
                                .foregroundColor(.white.opacity(0.5))
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, isCompact ? 8 : 12)
                    .padding(.trailing, count > 5 ? 20 : 10)
                }
                .padding(.leading, 8)
                .overlay(alignment: .trailing) {
                    if count > 5 {
                        RetroVerticalScrollbar(
                            totalCount: count,
                            currentIndex: safeIdx,
                            visibleCount: 5,
                            theme: .walkmanDark(accent: highlightAccent),
                            hapticsEnabled: settings.hapticsEnabled,
                            clickSoundEnabled: settings.clickSoundEnabled
                        ) { scrubbedIdx in
                            coverScrollIndex = scrubbedIdx
                        }
                    }
                }
            }
        }
    }

    // MARK: - 2. Iconic 3x3 NWZ-E463 Home Grid

    private func homeGridScreen(isCompact: Bool) -> some View {
        let columns = Array(repeating: GridItem(.flexible(), spacing: isCompact ? 6 : 8), count: 3)
        return VStack(spacing: isCompact ? 4 : 6) {
            LazyVGrid(columns: columns, spacing: isCompact ? 6 : 8) {
                ForEach(homeTiles) { tile in
                    let isSelected = (tile.id == gridIndex)
                    Button {
                        gridIndex = tile.id
                        HapticManager.shared.ipodButtonPress(haptics: settings.hapticsEnabled, sound: settings.clickSoundEnabled)
                        activateHomeTile(tile.id)
                    } label: {
                        VStack(spacing: isCompact ? 3 : 4) {
                            Image(systemName: tile.icon)
                                .font(.system(size: isCompact ? 17 : 20, weight: .semibold))
                                .foregroundColor(isSelected ? .white : tile.tint)
                            Text(tile.title)
                                .font(.system(size: isCompact ? 9.5 : 10.5, weight: isSelected ? .bold : .medium))
                                .foregroundColor(.white)
                                .lineLimit(1)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, isCompact ? 6 : 10)
                        .background(
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .fill(isSelected ? highlightAccent.opacity(0.38) : Color.white.opacity(0.07))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .stroke(isSelected ? highlightAccent : Color.white.opacity(0.08), lineWidth: isSelected ? 1.8 : 0.8)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 12)
            .padding(.top, 10)

            Spacer(minLength: 2)

            Text(homeFooterHint)
                .font(.system(size: 10, weight: .medium, design: .monospaced))
                .foregroundColor(.white.opacity(0.65))
                .padding(.bottom, 6)
        }
    }

    private var homeFooterHint: String {
        switch gridIndex {
        case 6: return "目前 EQ：\(settings.e463EQ.rawValue)（按中間鍵切換）"
        case 7: return "目前配色：\(settings.e463Color.rawValue)（按中間鍵切換）"
        case 8: return "睡眠定時：\(musicManager.sleepTimerMinutes.map { "\($0) 分鐘" } ?? "關閉")"
        default: return "使用五向圓盤瀏覽 · 中間鍵確認"
        }
    }

    // MARK: - 3. Dark List Screen (Songs / Albums / Artists / Playlists)

    private struct E463ListItem: Identifiable {
        let id: String
        let title: String
        let subtitle: String?
    }

    private var currentListItems: [E463ListItem] {
        switch currentPage {
        case .playlists:
            return musicManager.playlists.map { E463ListItem(id: $0.id, title: $0.name, subtitle: "\($0.tracks.count) 首") }
        case .playlistTracks(let p):
            return p.tracks.map { E463ListItem(id: $0.id, title: $0.title, subtitle: $0.artist) }
        case .albums:
            return musicManager.albums.map { E463ListItem(id: $0.id, title: $0.title, subtitle: $0.artist) }
        case .albumTracks(let a):
            return a.tracks.map { E463ListItem(id: $0.id, title: $0.title, subtitle: $0.duration.formattedMMSS) }
        case .artists:
            return musicManager.artists.map { E463ListItem(id: $0.id, title: $0.name, subtitle: "\($0.tracks.count) 首") }
        case .artistTracks(let a):
            return a.tracks.map { E463ListItem(id: $0.id, title: $0.title, subtitle: $0.album) }
        case .songs:
            return musicManager.songs.map { E463ListItem(id: $0.id, title: $0.title, subtitle: $0.artist) }
        default:
            return []
        }
    }

    private var listScreen: some View {
        let items = currentListItems
        let safeIdx = items.isEmpty ? 0 : max(0, min(listIndex, items.count - 1))

        return Group {
            if items.isEmpty {
                VStack(spacing: 6) {
                    Image(systemName: "music.note.list")
                        .font(.system(size: 24))
                        .foregroundColor(.white.opacity(0.5))
                    Text("目前沒有曲目")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(.white.opacity(0.7))
                }
            } else {
                ZStack(alignment: .trailing) {
                    ScrollViewReader { proxy in
                        ScrollView(.vertical, showsIndicators: false) {
                            LazyVStack(spacing: 2) {
                                ForEach(Array(items.enumerated()), id: \.element.id) { idx, item in
                                    let isSelected = (idx == safeIdx)
                                    Button {
                                        isListFastScrolling = false
                                        listIndex = idx
                                        HapticManager.shared.ipodButtonPress(haptics: settings.hapticsEnabled, sound: settings.clickSoundEnabled)
                                        activateListItem(at: idx)
                                    } label: {
                                        HStack {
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
                                        .padding(.vertical, 7)
                                        .background(
                                            RoundedRectangle(cornerRadius: 6, style: .continuous)
                                                .fill(isSelected ? highlightAccent.opacity(0.45) : Color.clear)
                                        )
                                    }
                                    .buttonStyle(.plain)
                                    .id(idx)
                                }
                            }
                            .padding(.vertical, 4)
                            .padding(.leading, 6)
                            .padding(.trailing, items.count > 5 ? 18 : 6)
                        }
                        .onChange(of: listIndex) { newValue in
                            if isListFastScrolling {
                                proxy.scrollTo(newValue, anchor: .center)
                            } else {
                                withAnimation(.easeOut(duration: 0.12)) {
                                    proxy.scrollTo(newValue, anchor: .center)
                                }
                            }
                        }
                    }

                    if items.count > 5 {
                        RetroVerticalScrollbar(
                            totalCount: items.count,
                            currentIndex: safeIdx,
                            visibleCount: 6,
                            theme: .walkmanDark(accent: highlightAccent),
                            hapticsEnabled: settings.hapticsEnabled,
                            clickSoundEnabled: settings.clickSoundEnabled
                        ) { scrubbedIdx in
                            isListFastScrolling = true
                            listIndex = scrubbedIdx
                        }
                    }
                }
            }
        }
    }

    // MARK: - Option Quick Overlay

    private var optionOverlay: some View {
        VStack(spacing: 8) {
            HStack {
                Text("OPTION 快速設定")
                    .font(.system(size: 11.5, weight: .heavy, design: .monospaced))
                    .foregroundColor(highlightAccent)
                Spacer()
                Button("關閉") {
                    withAnimation { showOptionOverlay = false }
                }
                .font(.system(size: 11, weight: .bold))
                .foregroundColor(.white)
            }

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                optionActionButton("EQ：\(settings.e463EQ.rawValue)") { settings.cycleE463EQ() }
                optionActionButton("配色：\(settings.e463Color.rawValue)") { settings.cycleE463Color() }
                optionActionButton("隨機：\(musicManager.shuffleOption.rawValue)") { musicManager.cycleShuffle() }
                optionActionButton("循環：\(musicManager.repeatOption.rawValue)") { musicManager.cycleRepeat() }
                optionActionButton("睡眠：\(musicManager.sleepTimerMinutes.map { "\($0)m" } ?? "關")") { musicManager.cycleSleepTimer() }
                optionActionButton("同步 Apple Music") {
                    showOptionOverlay = false
                    onOpenPermissions()
                }
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.black.opacity(0.86))
    }

    private func optionActionButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button {
            HapticManager.shared.ipodButtonPress(haptics: settings.hapticsEnabled, sound: settings.clickSoundEnabled)
            action()
        } label: {
            Text(title)
                .font(.system(size: 11, weight: .bold))
                .foregroundColor(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 9)
                .padding(.horizontal, 6)
                .background(Color.white.opacity(0.12))
                .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .stroke(Color.white.opacity(0.18), lineWidth: 0.8)
                )
        }
        .buttonStyle(.plain)
    }

    // MARK: - 5-Way Hardware Navigation Logic

    private func handleBackOrHome() {
        stopAllHoldTimers()
        if showOptionOverlay {
            withAnimation { showOptionOverlay = false }
            return
        }
        if currentPage == .coverScroll {
            withAnimation(.easeInOut(duration: 0.18)) {
                pageStack = [.nowPlaying]
            }
            return
        }
        if currentPage == .nowPlaying {
            pageStack = [.homeGrid]
            return
        }
        if currentPage == .homeGrid {
            pageStack = [.nowPlaying]
            return
        }
        if pageStack.count > 1 {
            pageStack.removeLast()
            listIndex = 0
        } else {
            pageStack = [.homeGrid]
        }
    }

    private func handleUp() {
        switch currentPage {
        case .nowPlaying:
            enterCoverScroll(initialStep: -1)
        case .coverScroll:
            stepCoverScroll(by: -1)
        case .homeGrid:
            gridIndex = (gridIndex - 3 + 9) % 9
        default:
            isListFastScrolling = false
            let count = currentListItems.count
            guard count > 0 else { return }
            listIndex = max(0, listIndex - 1)
        }
    }

    private func handleDown() {
        switch currentPage {
        case .nowPlaying:
            enterCoverScroll(initialStep: 1)
        case .coverScroll:
            stepCoverScroll(by: 1)
        case .homeGrid:
            gridIndex = (gridIndex + 3) % 9
        default:
            isListFastScrolling = false
            let count = currentListItems.count
            guard count > 0 else { return }
            listIndex = min(count - 1, listIndex + 1)
        }
    }

    private func handleLeft() {
        switch currentPage {
        case .nowPlaying:
            musicManager.previousTrack()
        case .coverScroll:
            jumpCoverAlbum(direction: -1)
        case .homeGrid:
            gridIndex = (gridIndex - 1 + 9) % 9
        default:
            handleBackOrHome()
        }
    }

    private func handleRight() {
        switch currentPage {
        case .nowPlaying:
            musicManager.nextTrack()
        case .coverScroll:
            jumpCoverAlbum(direction: 1)
        case .homeGrid:
            gridIndex = (gridIndex + 1) % 9
        default:
            activateListItem(at: listIndex)
        }
    }

    private func handleCenter() {
        stopAllHoldTimers()
        if showOptionOverlay {
            withAnimation { showOptionOverlay = false }
            return
        }
        switch currentPage {
        case .nowPlaying:
            musicManager.togglePlayPause()
        case .coverScroll:
            playSelectedCoverAndExit()
        case .homeGrid:
            activateHomeTile(gridIndex)
        default:
            activateListItem(at: listIndex)
        }
    }

    // MARK: - Cover Scroll & Long-Press Helpers

    private func syncedCurrentCoverIndex() -> Int {
        let tracks = coverBrowseTracks
        guard !tracks.isEmpty else { return 0 }
        if let cur = musicManager.currentTrack,
           let matched = tracks.firstIndex(where: { $0.id == cur.id }) {
            return matched
        }
        return max(0, min(musicManager.currentQueueIndex, tracks.count - 1))
    }

    private func enterCoverScroll(initialStep: Int, waterfall: Bool = false) {
        let tracks = coverBrowseTracks
        guard !tracks.isEmpty else { return }
        let baseIdx = syncedCurrentCoverIndex()
        let targetIdx = (baseIdx + initialStep + tracks.count) % tracks.count
        coverScrollIndex = targetIdx
        withAnimation(.easeInOut(duration: 0.18)) {
            pageStack = [.coverScroll]
            if waterfall {
                isWaterfallScrolling = true
            }
        }
    }

    private func stepCoverScroll(by delta: Int) {
        let count = coverBrowseTracks.count
        guard count > 0 else { return }
        let next = (coverScrollIndex + delta + count) % count
        coverScrollIndex = next
    }

    private func jumpCoverAlbum(direction: Int) {
        let tracks = coverBrowseTracks
        let count = tracks.count
        guard count > 1 else { return }
        let currentAlbum = tracks[max(0, min(coverScrollIndex, count - 1))].album
        var cursor = coverScrollIndex
        for _ in 0..<count {
            cursor = (cursor + direction + count) % count
            if tracks[cursor].album != currentAlbum {
                coverScrollIndex = cursor
                return
            }
        }
        stepCoverScroll(by: direction)
    }

    private func playSelectedCoverAndExit() {
        let tracks = coverBrowseTracks
        guard !tracks.isEmpty else {
            pageStack = [.nowPlaying]
            return
        }
        let safeIdx = max(0, min(coverScrollIndex, tracks.count - 1))
        musicManager.play(tracks: tracks, startingAt: safeIdx)
        withAnimation(.easeInOut(duration: 0.2)) {
            isWaterfallScrolling = false
            pageStack = [.nowPlaying]
        }
    }

    private func startVerticalHold(direction: Int) {
        stopVerticalHold()
        verticalHoldStartDate = Date()

        switch currentPage {
        case .nowPlaying:
            guard !coverBrowseTracks.isEmpty else { return }
            enterCoverScroll(initialStep: direction, waterfall: true)
            startWaterfallTimer(direction: direction)

        case .coverScroll:
            guard !coverBrowseTracks.isEmpty else { return }
            withAnimation(.spring(response: 0.30, dampingFraction: 0.80)) {
                isWaterfallScrolling = true
            }
            stepCoverScroll(by: direction)
            startWaterfallTimer(direction: direction)

        case .homeGrid:
            break

        default:
            // Progressive acceleration list scroll on long press (starts gentle, ramps smoothly)
            let total = currentListItems.count
            guard total > 0 else { return }
            isListFastScrolling = true
            waterfallDirection = direction
            waterfallTickCount = 0
            listIndex = max(0, min(total - 1, listIndex + direction))

            waterfallTimer = Timer.scheduledTimer(withTimeInterval: 0.085, repeats: true) { _ in
                Task { @MainActor in
                    let count = currentListItems.count
                    guard count > 0 else { return }
                    waterfallTickCount += 1
                    let elapsed = Date().timeIntervalSince(verticalHoldStartDate ?? Date())
                    let step = progressiveListStep(elapsed: elapsed, totalCount: count)
                    let next = max(0, min(count - 1, listIndex + direction * step))
                    if next != listIndex {
                        listIndex = next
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
        case ..<0.50: return 1
        case ..<1.15: return 3
        case ..<1.85: return 7
        case ..<2.65: return 15
        case ..<3.50: return 28
        default: return max(40, totalCount / 25)
        }
    }

    private func progressiveWaterfallStep(elapsed: TimeInterval, totalCount: Int) -> Int {
        switch elapsed {
        case ..<0.45: return 1
        case ..<1.05: return 2
        case ..<1.75: return 5
        case ..<2.55: return 10
        case ..<3.45: return 20
        default: return max(30, totalCount / 30)
        }
    }

    private func startWaterfallTimer(direction: Int) {
        waterfallDirection = direction
        waterfallTickCount = 0
        verticalHoldStartDate = Date()
        waterfallTimer?.invalidate()
        waterfallTimer = Timer.scheduledTimer(withTimeInterval: 0.085, repeats: true) { _ in
            Task { @MainActor in
                guard isWaterfallScrolling else { return }
                waterfallTickCount += 1
                let elapsed = Date().timeIntervalSince(verticalHoldStartDate ?? Date())
                let step = progressiveWaterfallStep(elapsed: elapsed, totalCount: coverBrowseTracks.count)
                stepCoverScroll(by: direction * step)
                if waterfallTickCount % 2 == 0 {
                    HapticManager.shared.wheelTick(haptics: settings.hapticsEnabled, sound: settings.clickSoundEnabled)
                }
            }
        }
    }

    private func stopVerticalHold() {
        waterfallTimer?.invalidate()
        waterfallTimer = nil
        waterfallDirection = 0
        waterfallTickCount = 0
        verticalHoldStartDate = nil
        isListFastScrolling = false
        if isWaterfallScrolling {
            withAnimation(.spring(response: 0.36, dampingFraction: 0.80)) {
                isWaterfallScrolling = false
            }
        }
    }

    private func startHorizontalHold(direction: Int) {
        guard currentPage == .nowPlaying else { return }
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
    }

    private func stopHorizontalHold() {
        fastSeekTimer?.invalidate()
        fastSeekTimer = nil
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
        switch idx {
        case 0: pageStack = [.nowPlaying]
        case 1: pageStack = [.homeGrid, .songs]
        case 2: pageStack = [.homeGrid, .albums]
        case 3: pageStack = [.homeGrid, .artists]
        case 4: pageStack = [.homeGrid, .playlists]
        case 5:
            if !musicManager.songs.isEmpty {
                musicManager.shuffleOption = .songs
                let rand = Int.random(in: 0..<musicManager.songs.count)
                musicManager.play(tracks: musicManager.songs, startingAt: rand)
                pageStack = [.nowPlaying]
            }
        case 6: settings.cycleE463EQ()
        case 7: settings.cycleE463Color()
        case 8: musicManager.cycleSleepTimer()
        default: break
        }
    }

    private func activateListItem(at idx: Int) {
        let safeIdx = max(0, idx)
        switch currentPage {
        case .playlists:
            guard safeIdx < musicManager.playlists.count else { return }
            pageStack.append(.playlistTracks(musicManager.playlists[safeIdx]))
            listIndex = 0
        case .playlistTracks(let p):
            guard safeIdx < p.tracks.count else { return }
            musicManager.play(tracks: p.tracks, startingAt: safeIdx)
            pageStack = [.nowPlaying]
        case .albums:
            guard safeIdx < musicManager.albums.count else { return }
            pageStack.append(.albumTracks(musicManager.albums[safeIdx]))
            listIndex = 0
        case .albumTracks(let a):
            guard safeIdx < a.tracks.count else { return }
            musicManager.play(tracks: a.tracks, startingAt: safeIdx)
            pageStack = [.nowPlaying]
        case .artists:
            guard safeIdx < musicManager.artists.count else { return }
            pageStack.append(.artistTracks(musicManager.artists[safeIdx]))
            listIndex = 0
        case .artistTracks(let a):
            guard safeIdx < a.tracks.count else { return }
            musicManager.play(tracks: a.tracks, startingAt: safeIdx)
            pageStack = [.nowPlaying]
        case .songs:
            guard safeIdx < musicManager.songs.count else { return }
            musicManager.play(tracks: musicManager.songs, startingAt: safeIdx)
            pageStack = [.nowPlaying]
        default:
            break
        }
    }

    // MARK: - Anodized NWZ-E463 Palettes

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

/// Retro 12-band spectrum visualizer for the NWZ-E463 Now Playing display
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
