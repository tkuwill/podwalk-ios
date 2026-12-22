import SwiftUI

struct IPodView: View {
    @ObservedObject var musicManager: AppleMusicManager
    @ObservedObject var settings: AppSettings
    let onOpenPermissions: () -> Void

    @State private var pageStack: [IPodMenuPage] = [.root]
    @State private var selectionStack: [Int] = [0]
    @State private var isScrubbing: Bool = false

    private var currentPage: IPodMenuPage {
        pageStack.last ?? .root
    }

    private var currentSelection: Int {
        selectionStack.last ?? 0
    }

    var body: some View {
        ZStack {
            chassisBackground
                .ignoresSafeArea()

            GeometryReader { geo in
                let availH = geo.size.height
                let availW = geo.size.width
                let screenH = min(318, max(220, availH * 0.43))
                let wheelSize = min(276, min(availW - 64, max(200, (availH - screenH - 76) * 0.88)))

                VStack(spacing: 0) {
                    // Top bar pinned inside safe area
                    topUtilityBar
                        .padding(.horizontal, 18)
                        .padding(.top, 8)
                        .padding(.bottom, 12)

                    // Classic iPod LCD Screen
                    IPodScreenView(
                        musicManager: musicManager,
                        page: currentPage,
                        rows: currentRows,
                        selectedIndex: clampedSelection,
                        isScrubbing: isScrubbing,
                        onRowTap: { idx in
                            setCurrentSelection(idx)
                            HapticManager.shared.ipodButtonPress(haptics: settings.hapticsEnabled, sound: settings.clickSoundEnabled)
                            handleCenterAction()
                        }
                    )
                    .frame(height: screenH)
                    .padding(.horizontal, 18)

                    Spacer(minLength: 14)

                    // Precision Click Wheel
                    ClickWheelView(
                        chassis: settings.ipodChassis,
                        hapticsEnabled: settings.hapticsEnabled,
                        clickSoundEnabled: settings.clickSoundEnabled,
                        sensitivity: settings.wheelSensitivity,
                        wheelDiameter: wheelSize,
                        onScroll: handleWheelScroll,
                        onMenuTap: handleMenuBack,
                        onCenterTap: handleCenterAction,
                        onPlayPauseTap: { musicManager.togglePlayPause() },
                        onNextTap: { musicManager.nextTrack() },
                        onPrevTap: { musicManager.previousTrack() }
                    )

                    Spacer(minLength: 14)
                }
                .frame(width: geo.size.width, height: geo.size.height)
            }
        }
    }

    // MARK: - Top Utility Bar

    private var topUtilityBar: some View {
        HStack {
            Button {
                HapticManager.shared.modeSwitch(haptics: settings.hapticsEnabled)
                withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
                    settings.toggleMode()
                }
            } label: {
                HStack(spacing: 5) {
                    Image(systemName: "recordingtape")
                        .font(.system(size: 12, weight: .semibold))
                    Text("切換 Walkman")
                        .font(.system(size: 12, weight: .semibold))
                }
                .foregroundColor(utilityTextColor)
                .padding(.horizontal, 11)
                .padding(.vertical, 6)
                .background(utilityPillBackground)
                .clipShape(Capsule())
            }

            Spacer()

            Button {
                onOpenPermissions()
            } label: {
                HStack(spacing: 5) {
                    Circle()
                        .fill(musicManager.isDemoMode ? Color.orange : Color.green)
                        .frame(width: 7, height: 7)
                    Text(musicManager.isDemoMode ? "連接音樂庫" : "Apple Music")
                        .font(.system(size: 11.5, weight: .semibold))
                }
                .foregroundColor(utilityTextColor)
                .padding(.horizontal, 11)
                .padding(.vertical, 6)
                .background(utilityPillBackground)
                .clipShape(Capsule())
            }
        }
    }

    // MARK: - Menu Rows Generation

    private var currentRows: [IPodMenuRow] {
        switch currentPage {
        case .root:
            return [
                IPodMenuRow(id: "music", title: "音樂"),
                IPodMenuRow(id: "playlists", title: "播放列表", badge: "\(musicManager.playlists.count)"),
                IPodMenuRow(id: "shuffle", title: "隨機播放歌曲", hasDisclosure: false),
                IPodMenuRow(id: "walkman", title: "切換至 Walkman 模式", hasDisclosure: false),
                IPodMenuRow(id: "settings", title: "設定"),
                IPodMenuRow(id: "nowPlaying", title: "正在播放")
            ]
        case .music:
            return [
                IPodMenuRow(id: "m_playlists", title: "播放列表", badge: "\(musicManager.playlists.count)"),
                IPodMenuRow(id: "m_artists", title: "藝人", badge: "\(musicManager.artists.count)"),
                IPodMenuRow(id: "m_albums", title: "專輯", badge: "\(musicManager.albums.count)"),
                IPodMenuRow(id: "m_songs", title: "歌曲", badge: "\(musicManager.songs.count)")
            ]
        case .playlists:
            return musicManager.playlists.map {
                IPodMenuRow(id: $0.id, title: $0.name, badge: "\($0.tracks.count)")
            }
        case .playlistTracks(let playlist):
            return playlist.tracks.map {
                IPodMenuRow(id: $0.id, title: $0.title, subtitle: $0.artist, hasDisclosure: false)
            }
        case .artists:
            return musicManager.artists.map {
                IPodMenuRow(id: $0.id, title: $0.name, badge: "\($0.tracks.count)")
            }
        case .artistTracks(let artist):
            return artist.tracks.map {
                IPodMenuRow(id: $0.id, title: $0.title, subtitle: $0.album, hasDisclosure: false)
            }
        case .albums:
            return musicManager.albums.map {
                IPodMenuRow(id: $0.id, title: $0.title, subtitle: $0.artist, badge: "\($0.tracks.count)")
            }
        case .albumTracks(let album):
            return album.tracks.map {
                IPodMenuRow(id: $0.id, title: $0.title, subtitle: $0.duration.formattedMMSS, hasDisclosure: false)
            }
        case .songs:
            return musicManager.songs.map {
                IPodMenuRow(id: $0.id, title: $0.title, subtitle: $0.artist, hasDisclosure: false)
            }
        case .settings:
            return [
                IPodMenuRow(id: "s_chassis", title: "機身配色", hasDisclosure: false, badge: settings.ipodChassis.rawValue),
                IPodMenuRow(id: "s_shuffle", title: "隨機播放", hasDisclosure: false, badge: musicManager.shuffleOption.rawValue),
                IPodMenuRow(id: "s_repeat", title: "循環模式", hasDisclosure: false, badge: musicManager.repeatOption.rawValue),
                IPodMenuRow(id: "s_haptics", title: "轉盤震動回饋", hasDisclosure: false, badge: settings.hapticsEnabled ? "開啟" : "關閉"),
                IPodMenuRow(id: "s_click", title: "經典轉盤音效", hasDisclosure: false, badge: settings.clickSoundEnabled ? "開啟" : "關閉"),
                IPodMenuRow(id: "s_sleep", title: "睡眠定時器", hasDisclosure: false, badge: musicManager.sleepTimerMinutes.map { "\($0) 分" } ?? "關閉"),
                IPodMenuRow(id: "s_sync", title: "重新同步 Apple Music", hasDisclosure: false)
            ]
        case .nowPlaying:
            return []
        }
    }

    private var clampedSelection: Int {
        guard !currentRows.isEmpty else { return 0 }
        return max(0, min(currentSelection, currentRows.count - 1))
    }

    // MARK: - Navigation & Wheel Logic

    private func setCurrentSelection(_ newIndex: Int) {
        if selectionStack.isEmpty {
            selectionStack = [newIndex]
        } else {
            selectionStack[selectionStack.count - 1] = newIndex
        }
    }

    private func pushPage(_ page: IPodMenuPage) {
        isScrubbing = false
        pageStack.append(page)
        selectionStack.append(0)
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
    }

    private func handleWheelScroll(_ step: Int) {
        if currentPage == .nowPlaying {
            if isScrubbing {
                musicManager.seekBy(delta: Double(step) * 5.0)
            }
            return
        }

        let count = currentRows.count
        guard count > 0 else { return }
        let next = max(0, min(count - 1, clampedSelection + step))
        setCurrentSelection(next)
    }

    private func handleCenterAction() {
        if currentPage == .nowPlaying {
            isScrubbing.toggle()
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
                settings.playerMode = .walkman
            case 4: pushPage(.settings)
            case 5: pushPage(.nowPlaying)
            default: break
            }

        case .music:
            switch idx {
            case 0: pushPage(.playlists)
            case 1: pushPage(.artists)
            case 2: pushPage(.albums)
            case 3: pushPage(.songs)
            default: break
            }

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
            case 6: onOpenPermissions()
            default: break
            }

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
