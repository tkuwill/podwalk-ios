import SwiftUI

enum IPodMenuPage: Hashable {
    case root
    case music
    case coverFlow
    case playlists
    case playlistTracks(PodPlaylist)
    case artists
    case artistTracks(PodArtist)
    case albums
    case albumTracks(PodAlbum)
    case songs
    case settings
    case language
    case nowPlaying

    func title(_ lang: AppLanguage) -> String {
        switch self {
        case .root: return "PodWalk"
        case .music: return L10n.t(.music, lang)
        case .coverFlow: return L10n.t(.ipodCoverFlow, lang)
        case .playlists: return L10n.t(.playlists, lang)
        case .playlistTracks(let p): return p.name
        case .artists: return L10n.t(.artists, lang)
        case .artistTracks(let a): return a.name
        case .albums: return L10n.t(.albums, lang)
        case .albumTracks(let a): return a.title
        case .songs: return L10n.t(.songs, lang)
        case .settings: return L10n.t(.settings, lang)
        case .language: return L10n.t(.ipodLanguage, lang)
        case .nowPlaying: return L10n.t(.nowPlaying, lang)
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
    let trackID: String?

    init(
        id: String,
        title: String,
        subtitle: String? = nil,
        hasDisclosure: Bool = true,
        badge: String? = nil,
        previewTrack: PodTrack? = nil,
        trackID: String? = nil
    ) {
        self.id = id
        self.title = title
        self.subtitle = subtitle
        self.hasDisclosure = hasDisclosure
        self.badge = badge
        self.previewTrack = previewTrack
        self.trackID = trackID
    }
}

struct IPodScreenView: View {
    @ObservedObject var musicManager: AppleMusicManager
    let language: AppLanguage
    let page: IPodMenuPage
    let rows: [IPodMenuRow]
    let selectedIndex: Int
    let windowStart: Int
    let isScrubbing: Bool
    let isHoldLocked: Bool
    let holdPulse: Bool
    let onVisibleRowCountChange: (Int) -> Void

    var body: some View {
        VStack(spacing: 0) {
            statusBar
            Divider()
                .background(Color(hex: 0x9BA3AE))

            if page == .nowPlaying {
                IPodNowPlayingView(musicManager: musicManager, language: language, isScrubbing: isScrubbing)
            } else if page == .coverFlow {
                IPodCoverFlowView(
                    albums: musicManager.albums,
                    selectedIndex: selectedIndex,
                    language: language
                )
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

            Text(page.title(language))
                .font(.system(size: 13, weight: .bold))
                .foregroundColor(.black)
                .lineLimit(1)

            Spacer()

            if isHoldLocked {
                HStack(spacing: 3) {
                    Image(systemName: "lock.fill")
                        .font(.system(size: 10, weight: .black))
                    if holdPulse {
                        Text(L10n.t(.ipodHoldLocked, language))
                            .font(.system(size: 8.5, weight: .heavy, design: .rounded))
                    }
                }
                .foregroundColor(holdPulse ? .white : Color(hex: 0xEA580C))
                .padding(.horizontal, holdPulse ? 5 : 2)
                .padding(.vertical, 1.5)
                .background(holdPulse ? Color(hex: 0xEA580C) : Color.clear)
                .clipShape(Capsule())
                .animation(.easeOut(duration: 0.18), value: holdPulse)
            }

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

    // MARK: - Split-Screen Root Menu (Classic 6th/7th Gen signature)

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
                    Text(L10n.t(.emptyItems, language))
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
        GeometryReader { geo in
            let hasSubtitles = rows.contains { $0.subtitle != nil && !($0.subtitle?.isEmpty ?? true) }
            let targetRowH: CGFloat = hasSubtitles ? 36 : 29
            let visibleCount = max(4, Int(floor(geo.size.height / targetRowH)))
            let showScrollbar = (page != .root && rows.count > visibleCount)
            let safeIdx = rows.isEmpty ? 0 : max(0, min(selectedIndex, rows.count - 1))
            let startIdx = HardwareViewportMath.adjustedWindowStart(
                currentStart: windowStart,
                selectedIndex: safeIdx,
                visibleCount: visibleCount,
                totalCount: rows.count
            )
            let endIdx = min(rows.count, startIdx + visibleCount)
            let exactRowH: CGFloat = rows.count > visibleCount
                ? geo.size.height / CGFloat(visibleCount)
                : targetRowH

            ZStack(alignment: .trailing) {
                VStack(spacing: 0) {
                    ForEach(startIdx..<endIdx, id: \.self) { index in
                        let row = rows[index]
                        let isSelected = (index == safeIdx)
                        let isCurrentlyPlaying = row.trackID != nil
                            && row.trackID == musicManager.currentTrack?.id
                        HStack(spacing: 6) {
                            if isCurrentlyPlaying {
                                NowPlayingIndicatorBadge(size: 14)
                            }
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
                                    .lineLimit(1)
                            }
                            if row.hasDisclosure {
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundColor(isSelected ? .white : Color(hex: 0x9CA3AF))
                            }
                        }
                        .padding(.leading, 10)
                        .padding(.trailing, showScrollbar ? 16 : 10)
                        .frame(maxWidth: .infinity)
                        .frame(height: exactRowH)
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
                    Spacer(minLength: 0)
                }
                .frame(width: geo.size.width, height: geo.size.height, alignment: .top)
                .clipped()

                if showScrollbar {
                    RetroVerticalScrollbar(
                        totalCount: rows.count,
                        currentIndex: safeIdx,
                        visibleCount: visibleCount,
                        theme: .classicIPod,
                        onScrubIndex: { _ in }
                    )
                }
            }
            .onAppear {
                onVisibleRowCountChange(visibleCount)
            }
            .onChange(of: visibleCount) { newVal in
                onVisibleRowCountChange(newVal)
            }
        }
    }
}
