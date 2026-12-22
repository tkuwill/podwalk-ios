import SwiftUI

enum IPodMenuPage: Equatable {
    case root
    case music
    case playlists
    case playlistTracks(PodPlaylist)
    case artists
    case artistTracks(PodArtist)
    case albums
    case albumTracks(PodAlbum)
    case songs
    case settings
    case nowPlaying

    var title: String {
        switch self {
        case .root: return "PodWalk"
        case .music: return "音樂"
        case .playlists: return "播放列表"
        case .playlistTracks(let p): return p.name
        case .artists: return "藝人"
        case .artistTracks(let a): return a.name
        case .albums: return "專輯"
        case .albumTracks(let a): return a.title
        case .songs: return "歌曲"
        case .settings: return "設定"
        case .nowPlaying: return "正在播放"
        }
    }
}

struct IPodMenuRow: Identifiable {
    let id: String
    let title: String
    let subtitle: String?
    let hasDisclosure: Bool
    let badge: String?
    let previewTrack: PodTrack?

    init(
        id: String,
        title: String,
        subtitle: String? = nil,
        hasDisclosure: Bool = true,
        badge: String? = nil,
        previewTrack: PodTrack? = nil
    ) {
        self.id = id
        self.title = title
        self.subtitle = subtitle
        self.hasDisclosure = hasDisclosure
        self.badge = badge
        self.previewTrack = previewTrack
    }
}

struct IPodScreenView: View {
    @ObservedObject var musicManager: AppleMusicManager
    let page: IPodMenuPage
    let rows: [IPodMenuRow]
    let selectedIndex: Int
    let isScrubbing: Bool
    var hapticsEnabled: Bool = true
    var clickSoundEnabled: Bool = false
    let onRowTap: (Int) -> Void
    var onScrubIndex: ((Int) -> Void)? = nil

    @State private var isDraggingScrollbar: Bool = false

    var body: some View {
        VStack(spacing: 0) {
            statusBar
            Divider()
                .background(Color(hex: 0x9BA3AE))

            if page == .nowPlaying {
                IPodNowPlayingView(musicManager: musicManager, isScrubbing: isScrubbing)
            } else if page == .root {
                splitRootContent
            } else {
                fullListContent
            }
        }
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(Color.black.opacity(0.85), lineWidth: 3)
        )
        .shadow(color: .black.opacity(0.35), radius: 4, x: 0, y: 2)
    }

    // MARK: - Classic Top Status Bar

    private var statusBar: some View {
        HStack(spacing: 6) {
            if musicManager.isPlaying {
                Image(systemName: "play.fill")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(Color(hex: 0x1D6CE0))
            } else if musicManager.currentTrack != nil {
                Image(systemName: "pause.fill")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(Color(hex: 0x4A4F57))
            }

            Text(page.title)
                .font(.system(size: 13, weight: .bold))
                .foregroundColor(.black)
                .lineLimit(1)

            Spacer()

            if musicManager.isDemoMode {
                Text("DEMO")
                    .font(.system(size: 9, weight: .heavy, design: .rounded))
                    .foregroundColor(.white)
                    .padding(.horizontal, 5)
                    .padding(.vertical, 1.5)
                    .background(Color.orange)
                    .clipShape(Capsule())
            }

            if musicManager.isLoadingLibrary {
                ProgressView()
                    .scaleEffect(0.6)
            }

            batteryIcon
        }
        .padding(.horizontal, 10)
        .frame(height: 26)
        .background(
            LinearGradient(
                colors: [Color(hex: 0xF7F9FB), Color(hex: 0xD8DFE8)],
                startPoint: .top,
                endPoint: .bottom
            )
        )
    }

    private var batteryIcon: some View {
        HStack(spacing: 1) {
            ZStack(alignment: .leading) {
                RoundedRectangle(cornerRadius: 2)
                    .stroke(Color(hex: 0x4B5563), lineWidth: 1)
                    .frame(width: 20, height: 10)
                RoundedRectangle(cornerRadius: 1)
                    .fill(
                        LinearGradient(
                            colors: [Color(hex: 0x6BD968), Color(hex: 0x30A14E)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .frame(width: 15, height: 7)
                    .padding(.leading, 1.5)
            }
            Rectangle()
                .fill(Color(hex: 0x4B5563))
                .frame(width: 2, height: 5)
        }
    }

    // MARK: - Split-Screen Root Menu (iPod Classic 6th/7th Gen signature)

    private var splitRootContent: some View {
        GeometryReader { geo in
            let rightWidth = min(168, max(118, geo.size.width * 0.42))
            let artSize = min(124, max(84, min(rightWidth - 28, geo.size.height * 0.48)))

            HStack(spacing: 0) {
                listScrollView
                    .frame(maxWidth: .infinity)

                Rectangle()
                    .fill(Color(hex: 0xD0D5DD))
                    .frame(width: 1)

                // Right side artwork showcase
                VStack(spacing: 6) {
                    Spacer(minLength: 4)
                    let preview = musicManager.currentTrack ?? musicManager.songs.first
                    ArtworkView(track: preview, size: artSize, cornerRadius: 5)
                        .shadow(color: .black.opacity(0.28), radius: 6, x: 0, y: 4)
                        .rotation3DEffect(.degrees(-10), axis: (x: 0, y: 1, z: 0))

                    if let track = preview {
                        Text(track.title)
                            .font(.system(size: 11, weight: .bold))
                            .foregroundColor(.black)
                            .lineLimit(1)
                        Text(track.artist)
                            .font(.system(size: 10))
                            .foregroundColor(.secondary)
                            .lineLimit(1)
                    }
                    Spacer(minLength: 4)
                }
                .padding(.horizontal, 10)
                .frame(width: rightWidth)
                .background(
                    LinearGradient(
                        colors: [Color(hex: 0xF3F5F8), Color(hex: 0xE2E7EE)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
            }
        }
    }

    private var fullListContent: some View {
        Group {
            if rows.isEmpty {
                VStack(spacing: 8) {
                    Spacer()
                    Image(systemName: "music.note.list")
                        .font(.system(size: 28))
                        .foregroundColor(.secondary)
                    Text("目前沒有項目")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(.secondary)
                    Spacer()
                }
                .frame(maxWidth: .infinity)
            } else {
                listScrollView
            }
        }
    }

    private var listScrollView: some View {
        let showScrollbar = (page != .root && rows.count > 6)
        return ZStack(alignment: .trailing) {
            ScrollViewReader { proxy in
                ScrollView(.vertical, showsIndicators: false) {
                    LazyVStack(spacing: 0) {
                        ForEach(Array(rows.enumerated()), id: \.element.id) { index, row in
                            let isSelected = (index == selectedIndex)
                            Button {
                                onRowTap(index)
                            } label: {
                                HStack(spacing: 6) {
                                    VStack(alignment: .leading, spacing: 1) {
                                        Text(row.title)
                                            .font(.system(size: 14, weight: isSelected ? .bold : .medium))
                                            .foregroundColor(isSelected ? .white : .black)
                                            .lineLimit(1)
                                        if let sub = row.subtitle, !sub.isEmpty {
                                            Text(sub)
                                                .font(.system(size: 10.5))
                                                .foregroundColor(isSelected ? .white.opacity(0.85) : Color(hex: 0x6B7280))
                                                .lineLimit(1)
                                        }
                                    }
                                    Spacer(minLength: 4)
                                    if let badge = row.badge {
                                        Text(badge)
                                            .font(.system(size: 11, weight: .semibold))
                                            .foregroundColor(isSelected ? .white.opacity(0.95) : Color(hex: 0x6B7280))
                                    }
                                    if row.hasDisclosure {
                                        Image(systemName: "chevron.right")
                                            .font(.system(size: 11, weight: .bold))
                                            .foregroundColor(isSelected ? .white : Color(hex: 0x9CA3AF))
                                    }
                                }
                                .padding(.leading, 10)
                                .padding(.trailing, showScrollbar ? 18 : 10)
                                .padding(.vertical, row.subtitle == nil ? 7 : 5)
                                .background(
                                    Group {
                                        if isSelected {
                                            LinearGradient(
                                                colors: [Color(hex: 0x4EA1FF), Color(hex: 0x1C68D8)],
                                                startPoint: .top,
                                                endPoint: .bottom
                                            )
                                        } else {
                                            Color.clear
                                        }
                                    }
                                )
                            }
                            .buttonStyle(.plain)
                            .id(index)
                        }
                    }
                }
                .onChange(of: selectedIndex) { newValue in
                    if isDraggingScrollbar {
                        proxy.scrollTo(newValue, anchor: .center)
                    } else {
                        withAnimation(.easeOut(duration: 0.12)) {
                            proxy.scrollTo(newValue, anchor: .center)
                        }
                    }
                }
            }

            if showScrollbar {
                RetroVerticalScrollbar(
                    totalCount: rows.count,
                    currentIndex: selectedIndex,
                    visibleCount: 8,
                    theme: .classicIPod,
                    hapticsEnabled: hapticsEnabled,
                    clickSoundEnabled: clickSoundEnabled
                ) { scrubbedIdx in
                    isDraggingScrollbar = true
                    onScrubIndex?(scrubbedIdx)
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                        isDraggingScrollbar = false
                    }
                }
            }
        }
    }
}
