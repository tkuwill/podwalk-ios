import SwiftUI

struct IPodView: View {
    @ObservedObject var musicManager: AppleMusicManager
    @ObservedObject var settings: AppSettings
    let onOpenPermissions: () -> Void

    @State private var pageStack: [IPodMenuPage] = [.root]
    @State private var selectionStack: [Int] = [0]
    @State private var windowStartStack: [Int] = [0]
    @State private var visibleRowCount: Int = 7
    @State private var isScrubbing: Bool = false
    @State private var isHoldLocked: Bool = false
    @State private var holdLockPulse: Bool = false

    private var lang: AppLanguage { settings.language }

    private var currentPage: IPodMenuPage {
        pageStack.last ?? .root
    }

    private var currentSelection: Int {
        selectionStack.last ?? 0
    }

    private var currentWindowStart: Int {
        windowStartStack.last ?? 0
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
                let screenH = min(344, max(195, availH * (isCompact ? 0.40 : 0.43)))
                let topReserve: CGFloat = isCompact ? 56 : 74
                let wheelSize = min(290, min(availW - horizontalPad * 2 - 24, max(180, (availH - screenH - topReserve) * 0.88)))

                VStack(spacing: 0) {
                    // Top bar pinned inside safe area
                    topUtilityBar
                        .padding(.horizontal, horizontalPad)
                        .padding(.top, isCompact ? 4 : 8)
                        .padding(.bottom, isCompact ? 4 : 6)

                    // Classic iPod top-edge physical orange HOLD slider switch
                    holdSwitchBar
                        .padding(.horizontal, horizontalPad + 4)
                        .padding(.bottom, isCompact ? 4 : 6)

                    // Classic iPod LCD Screen (Strictly non-touch hardware display)
                    IPodScreenView(
                        musicManager: musicManager,
                        language: lang,
                        page: currentPage,
                        rows: currentRows,
                        selectedIndex: clampedSelection,
                        windowStart: currentWindowStart,
                        isScrubbing: isScrubbing,
                        isHoldLocked: isHoldLocked,
                        holdPulse: holdLockPulse,
                        onVisibleRowCountChange: { count in
                            if visibleRowCount != count {
                                visibleRowCount = count
                            }
                        }
                    )
                    .frame(height: screenH)
                    .padding(.horizontal, horizontalPad)
                    .allowsHitTesting(false)

                    Spacer(minLength: isCompact ? 8 : 14)

                    // Precision Click Wheel (locked when HOLD switch is engaged)
                    ClickWheelView(
                        chassis: settings.ipodChassis,
                        hapticsEnabled: settings.hapticsEnabled && !isHoldLocked,
                        clickSoundEnabled: settings.clickSoundEnabled && !isHoldLocked,
                        sensitivity: settings.wheelSensitivity,
                        wheelDiameter: wheelSize,
                        onScroll: { step in
                            guard !isHoldLocked else { triggerHoldLockedFeedback(); return }
                            handleWheelScroll(step)
                        },
                        onMenuTap: {
                            guard !isHoldLocked else { triggerHoldLockedFeedback(); return }
                            handleMenuBack()
                        },
                        onCenterTap: {
                            guard !isHoldLocked else { triggerHoldLockedFeedback(); return }
                            handleCenterAction()
                        },
                        onPlayPauseTap: {
                            guard !isHoldLocked else { triggerHoldLockedFeedback(); return }
                            musicManager.togglePlayPause()
                        },
                        onNextTap: {
                            guard !isHoldLocked else { triggerHoldLockedFeedback(); return }
                            musicManager.nextTrack()
                        },
                        onPrevTap: {
                            guard !isHoldLocked else { triggerHoldLockedFeedback(); return }
                            musicManager.previousTrack()
                        }
                    )

                    Spacer(minLength: isCompact ? 8 : 14)
                }
                .frame(width: geo.size.width, height: geo.size.height)
            }
        }
    }

    // MARK: - Top Utility Bar

    private var topUtilityBar: some View {
        HStack(spacing: 8) {
            ModeSwitcherPill(settings: settings, isLightSurface: settings.ipodChassis == .silver)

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
                .foregroundColor(utilityTextColor)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(utilityPillBackground)
                .clipShape(Capsule())
            }
        }
    }

    // MARK: - Classic Top-Edge Physical HOLD Switch

    private var holdSwitchBar: some View {
        HStack {
            Spacer()
            Button {
                HapticManager.shared.walkmanMechanicalClick(haptics: settings.hapticsEnabled, sound: settings.clickSoundEnabled)
                withAnimation(.spring(response: 0.24, dampingFraction: 0.82)) {
                    isHoldLocked.toggle()
                }
            } label: {
                HStack(spacing: 6) {
                    Text("HOLD")
                        .font(.system(size: 8.5, weight: .black, design: .monospaced))
                        .tracking(1.2)
                        .foregroundColor(isHoldLocked ? Color(hex: 0xF97316) : utilityTextColor.opacity(0.65))

                    // Recessed metallic slider channel revealing classic orange strip when locked
                    ZStack(alignment: isHoldLocked ? .trailing : .leading) {
                        Capsule()
                            .fill(isHoldLocked ? Color(hex: 0xEA580C) : Color.black.opacity(settings.ipodChassis == .silver ? 0.22 : 0.55))
                            .frame(width: 34, height: 14)
                            .overlay(
                                Capsule()
                                    .stroke(Color.white.opacity(settings.ipodChassis == .silver ? 0.45 : 0.16), lineWidth: 0.8)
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
                            .shadow(color: .black.opacity(0.35), radius: 1, x: 0, y: 1)
                            .padding(.horizontal, 1.5)
                    }
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(utilityPillBackground)
                .clipShape(Capsule())
            }
            .buttonStyle(.plain)
        }
    }

    private func triggerHoldLockedFeedback() {
        HapticManager.shared.lockedBump(haptics: settings.hapticsEnabled)
        withAnimation(.easeOut(duration: 0.14)) {
            holdLockPulse = true
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.1) {
            withAnimation(.easeOut(duration: 0.2)) {
                holdLockPulse = false
            }
        }
    }

    // MARK: - Menu Rows Generation

    private var currentRows: [IPodMenuRow] {
        switch currentPage {
        case .root:
            return [
                IPodMenuRow(id: "music", title: L10n.t(.music, lang)),
                IPodMenuRow(id: "playlists", title: L10n.t(.playlists, lang), badge: "\(musicManager.playlists.count)"),
                IPodMenuRow(id: "shuffle", title: L10n.t(.shuffleSongs, lang), hasDisclosure: false),
                IPodMenuRow(id: "walkman", title: L10n.t(.switchPlayerMode, lang), hasDisclosure: false),
                IPodMenuRow(id: "settings", title: L10n.t(.settings, lang)),
                IPodMenuRow(id: "nowPlaying", title: L10n.t(.nowPlaying, lang))
            ]
        case .music:
            return [
                IPodMenuRow(id: "m_coverflow", title: L10n.t(.ipodCoverFlow, lang), badge: "\(musicManager.albums.count)"),
                IPodMenuRow(id: "m_playlists", title: L10n.t(.playlists, lang), badge: "\(musicManager.playlists.count)"),
                IPodMenuRow(id: "m_artists", title: L10n.t(.artists, lang), badge: "\(musicManager.artists.count)"),
                IPodMenuRow(id: "m_albums", title: L10n.t(.albums, lang), badge: "\(musicManager.albums.count)"),
                IPodMenuRow(id: "m_songs", title: L10n.t(.songs, lang), badge: "\(musicManager.songs.count)")
            ]
        case .coverFlow:
            return []
        case .playlists:
            return musicManager.playlists.map {
                IPodMenuRow(id: $0.id, title: $0.name, badge: "\($0.tracks.count)")
            }
        case .playlistTracks(let playlist):
            return playlist.tracks.map {
                IPodMenuRow(id: $0.id, title: $0.title, subtitle: $0.artist, hasDisclosure: false, trackID: $0.id)
            }
        case .artists:
            return musicManager.artists.map {
                IPodMenuRow(id: $0.id, title: $0.name, badge: "\($0.tracks.count)")
            }
        case .artistTracks(let artist):
            return artist.tracks.map {
                IPodMenuRow(id: $0.id, title: $0.title, subtitle: $0.album, hasDisclosure: false, trackID: $0.id)
            }
        case .albums:
            return musicManager.albums.map {
                IPodMenuRow(id: $0.id, title: $0.title, subtitle: $0.artist, badge: "\($0.tracks.count)")
            }
        case .albumTracks(let album):
            return album.tracks.map {
                IPodMenuRow(id: $0.id, title: $0.title, subtitle: $0.duration.formattedMMSS, hasDisclosure: false, trackID: $0.id)
            }
        case .songs:
            return musicManager.songs.map {
                IPodMenuRow(id: $0.id, title: $0.title, subtitle: $0.artist, hasDisclosure: false, trackID: $0.id)
            }
        case .settings:
            let sleepText = musicManager.sleepTimerMinutes.map { L10n.minutes($0, lang) } ?? L10n.t(.off, lang)
            return [
                IPodMenuRow(id: "s_chassis", title: L10n.t(.ipodChassis, lang), hasDisclosure: false, badge: settings.ipodChassis.localizedName(lang)),
                IPodMenuRow(id: "s_shuffle", title: L10n.t(.ipodShuffle, lang), hasDisclosure: false, badge: musicManager.shuffleOption.localizedName(lang)),
                IPodMenuRow(id: "s_repeat", title: L10n.t(.ipodRepeat, lang), hasDisclosure: false, badge: musicManager.repeatOption.localizedName(lang)),
                IPodMenuRow(id: "s_haptics", title: L10n.t(.ipodHaptics, lang), hasDisclosure: false, badge: settings.hapticsEnabled ? L10n.t(.on, lang) : L10n.t(.off, lang)),
                IPodMenuRow(id: "s_click", title: L10n.t(.ipodClickSound, lang), hasDisclosure: false, badge: settings.clickSoundEnabled ? L10n.t(.on, lang) : L10n.t(.off, lang)),
                IPodMenuRow(id: "s_sleep", title: L10n.t(.ipodSleepTimer, lang), hasDisclosure: false, badge: sleepText),
                IPodMenuRow(id: "s_lang", title: L10n.t(.ipodLanguage, lang), hasDisclosure: true, badge: lang.shortCode),
                IPodMenuRow(id: "s_sync", title: L10n.t(.ipodSyncMusic, lang), hasDisclosure: false)
            ]
        case .language:
            return AppLanguage.allCases.map { l in
                IPodMenuRow(
                    id: "lang_\(l.rawValue)",
                    title: l.nativeName,
                    hasDisclosure: false,
                    badge: settings.language == l ? "✓" : nil
                )
            }
        case .nowPlaying:
            return []
        }
    }

    private var clampedSelection: Int {
        if currentPage == .coverFlow {
            guard !musicManager.albums.isEmpty else { return 0 }
            return max(0, min(currentSelection, musicManager.albums.count - 1))
        }
        guard !currentRows.isEmpty else { return 0 }
        return max(0, min(currentSelection, currentRows.count - 1))
    }

    // MARK: - Navigation & Wheel Logic

    private func setCurrentSelection(_ newIndex: Int) {
        let count = (currentPage == .coverFlow) ? musicManager.albums.count : currentRows.count
        let clamped = count > 0 ? max(0, min(newIndex, count - 1)) : 0
        if selectionStack.isEmpty {
            selectionStack = [clamped]
        } else {
            selectionStack[selectionStack.count - 1] = clamped
        }
        let adjustedStart = HardwareViewportMath.adjustedWindowStart(
            currentStart: currentWindowStart,
            selectedIndex: clamped,
            visibleCount: visibleRowCount,
            totalCount: count
        )
        if windowStartStack.isEmpty {
            windowStartStack = [adjustedStart]
        } else {
            windowStartStack[windowStartStack.count - 1] = adjustedStart
        }
    }

    private func pushPage(_ page: IPodMenuPage) {
        isScrubbing = false
        pageStack.append(page)
        selectionStack.append(0)
        windowStartStack.append(0)
    }

    private func handleMenuBack() {
        if isScrubbing {
            isScrubbing = false
            return
        }
        guard pageStack.count > 1 else { return }
        pageStack.removeLast()
        if selectionStack.count > 1 {
            selectionStack.removeLast()
        }
        if windowStartStack.count > 1 {
            windowStartStack.removeLast()
        }
    }

    private func handleWheelScroll(_ step: Int) {
        if currentPage == .nowPlaying {
            if isScrubbing {
                musicManager.seekBy(delta: Double(step) * 5.0)
            }
            return
        }

        if currentPage == .coverFlow {
            let count = musicManager.albums.count
            guard count > 0 else { return }
            let next = ((clampedSelection + step) % count + count) % count
            setCurrentSelection(next)
            return
        }

        let count = currentRows.count
        guard count > 0 else { return }
        let next = ((clampedSelection + step) % count + count) % count
        setCurrentSelection(next)
    }

    private func handleCenterAction() {
        if currentPage == .nowPlaying {
            isScrubbing.toggle()
            return
        }

        if currentPage == .coverFlow {
            let idx = clampedSelection
            guard idx < musicManager.albums.count else { return }
            pushPage(.albumTracks(musicManager.albums[idx]))
            return
        }

        let idx = clampedSelection
        guard idx < currentRows.count else { return }

        switch currentPage {
        case .root:
            switch idx {
            case 0: pushPage(.music)
            case 1: pushPage(.playlists)
            case 2:
                if !musicManager.songs.isEmpty {
                    musicManager.shuffleOption = .songs
                    let randomIdx = Int.random(in: 0..<musicManager.songs.count)
                    musicManager.play(tracks: musicManager.songs, startingAt: randomIdx)
                    pushPage(.nowPlaying)
                }
            case 3:
                HapticManager.shared.modeSwitch(haptics: settings.hapticsEnabled)
                settings.toggleMode()
            case 4: pushPage(.settings)
            case 5: pushPage(.nowPlaying)
            default: break
            }

        case .music:
            switch idx {
            case 0:
                pushPage(.coverFlow)
                // Start Cover Flow centered on the currently playing song's album if available!
                if let cur = musicManager.currentTrack,
                   let matched = musicManager.albums.firstIndex(where: { $0.tracks.contains(where: { $0.id == cur.id }) || $0.title == cur.album }) {
                    setCurrentSelection(matched)
                }
            case 1: pushPage(.playlists)
            case 2: pushPage(.artists)
            case 3: pushPage(.albums)
            case 4: pushPage(.songs)
            default: break
            }

        case .coverFlow:
            break

        case .playlists:
            let playlist = musicManager.playlists[idx]
            pushPage(.playlistTracks(playlist))

        case .playlistTracks(let playlist):
            musicManager.play(tracks: playlist.tracks, startingAt: idx)
            pushPage(.nowPlaying)

        case .artists:
            let artist = musicManager.artists[idx]
            pushPage(.artistTracks(artist))

        case .artistTracks(let artist):
            musicManager.play(tracks: artist.tracks, startingAt: idx)
            pushPage(.nowPlaying)

        case .albums:
            let album = musicManager.albums[idx]
            pushPage(.albumTracks(album))

        case .albumTracks(let album):
            musicManager.play(tracks: album.tracks, startingAt: idx)
            pushPage(.nowPlaying)

        case .songs:
            musicManager.play(tracks: musicManager.songs, startingAt: idx)
            pushPage(.nowPlaying)

        case .settings:
            switch idx {
            case 0: settings.cycleIPodChassis()
            case 1: musicManager.cycleShuffle()
            case 2: musicManager.cycleRepeat()
            case 3: settings.hapticsEnabled.toggle()
            case 4: settings.clickSoundEnabled.toggle()
            case 5: musicManager.cycleSleepTimer()
            case 6:
                pushPage(.language)
                if let langIdx = AppLanguage.allCases.firstIndex(of: settings.language) {
                    setCurrentSelection(langIdx)
                }
            case 7: onOpenPermissions()
            default: break
            }

        case .language:
            let all = AppLanguage.allCases
            if idx < all.count {
                settings.language = all[idx]
            }
            handleMenuBack()

        case .nowPlaying:
            break
        }
    }

    // MARK: - Chassis Aesthetics

    private var chassisBackground: some View {
        Group {
            switch settings.ipodChassis {
            case .silver:
                LinearGradient(
                    colors: [Color(hex: 0xDFE2E8), Color(hex: 0xC9CDD5), Color(hex: 0xB8BDC7)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            case .black:
                LinearGradient(
                    colors: [Color(hex: 0x22252A), Color(hex: 0x15171B), Color(hex: 0x0E0F12)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            case .u2Red:
                LinearGradient(
                    colors: [Color(hex: 0x1E2025), Color(hex: 0x111216), Color(hex: 0x0A0B0E)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            }
        }
    }

    private var utilityTextColor: Color {
        settings.ipodChassis == .silver ? Color(hex: 0x2D3138) : Color.white.opacity(0.9)
    }

    private var utilityPillBackground: Color {
        settings.ipodChassis == .silver ? Color.black.opacity(0.08) : Color.white.opacity(0.12)
    }
}
