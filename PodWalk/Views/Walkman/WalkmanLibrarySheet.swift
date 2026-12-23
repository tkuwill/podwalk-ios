import SwiftUI

struct WalkmanLibrarySheet: View {
    @ObservedObject var musicManager: AppleMusicManager
    var language: AppLanguage = .zhHant
    @Environment(\.dismiss) private var dismiss

    enum Tab: String, CaseIterable, Identifiable {
        case playlists
        case albums
        case artists
        case songs
        var id: String { rawValue }

        func label(_ lang: AppLanguage) -> String {
            switch self {
            case .playlists: return L10n.t(.tabPlaylists, lang)
            case .albums: return L10n.t(.tabAlbums, lang)
            case .artists: return L10n.t(.tabArtists, lang)
            case .songs: return L10n.t(.tabSongs, lang)
            }
        }
    }

    @State private var selectedTab: Tab = .playlists
    @State private var searchText: String = ""

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Picker("", selection: $selectedTab) {
                    ForEach(Tab.allCases) { tab in
                        Text(tab.label(language)).tag(tab)
                    }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal, 16)
                .padding(.vertical, 10)

                List {
                    switch selectedTab {
                    case .playlists:
                        ForEach(filteredPlaylists) { playlist in
                            NavigationLink {
                                trackListView(title: playlist.name, tracks: playlist.tracks)
                            } label: {
                                HStack {
                                    ArtworkView(track: playlist.tracks.first, size: 42, cornerRadius: 6)
                                    VStack(alignment: .leading) {
                                        Text(playlist.name).font(.headline)
                                        Text(L10n.tracksCount(playlist.tracks.count, language))
                                            .font(.caption)
                                            .foregroundColor(.secondary)
                                    }
                                }
                            }
                        }

                    case .albums:
                        ForEach(filteredAlbums) { album in
                            NavigationLink {
                                trackListView(title: album.title, tracks: album.tracks)
                            } label: {
                                HStack {
                                    ArtworkView(track: album.representativeTrack, size: 42, cornerRadius: 6)
                                    VStack(alignment: .leading) {
                                        Text(album.title).font(.headline)
                                        Text("\(album.artist) · \(L10n.tracksCount(album.tracks.count, language))")
                                            .font(.caption)
                                            .foregroundColor(.secondary)
                                    }
                                }
                            }
                        }

                    case .artists:
                        ForEach(filteredArtists) { artist in
                            NavigationLink {
                                trackListView(title: artist.name, tracks: artist.tracks)
                            } label: {
                                HStack {
                                    Image(systemName: "person.circle.fill")
                                        .font(.system(size: 32))
                                        .foregroundColor(.accentColor)
                                    VStack(alignment: .leading) {
                                        Text(artist.name).font(.headline)
                                        Text(L10n.tracksCount(artist.tracks.count, language))
                                            .font(.caption)
                                            .foregroundColor(.secondary)
                                    }
                                }
                            }
                        }

                    case .songs:
                        ForEach(Array(filteredSongs.enumerated()), id: \.element.id) { index, track in
                            let isCurrentlyPlaying = musicManager.isPlaying && musicManager.currentTrack?.id == track.id
                            Button {
                                musicManager.play(tracks: filteredSongs, startingAt: index)
                                dismiss()
                            } label: {
                                HStack(spacing: 8) {
                                    if isCurrentlyPlaying {
                                        NowPlayingIndicatorBadge(size: 16)
                                    }
                                    ArtworkView(track: track, size: 40, cornerRadius: 5)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(track.title)
                                            .font(.subheadline.weight(.semibold))
                                            .foregroundColor(.primary)
                                            .lineLimit(1)
                                        Text("\(track.artist) · \(track.album)")
                                            .font(.caption)
                                            .foregroundColor(.secondary)
                                            .lineLimit(1)
                                    }
                                    Spacer()
                                    Text(track.duration.formattedMMSS)
                                        .font(.caption.monospacedDigit())
                                        .foregroundColor(.secondary)
                                }
                            }
                        }
                    }
                }
                .listStyle(.plain)
            }
            .navigationTitle(L10n.t(.cassetteLibraryTitle, language))
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: $searchText, prompt: L10n.t(.cassetteSearchPrompt, language))
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(L10n.t(.close, language)) { dismiss() }
                }
            }
        }
    }

    private func trackListView(title: String, tracks: [PodTrack]) -> some View {
        List {
            ForEach(Array(tracks.enumerated()), id: \.element.id) { index, track in
                let isCurrentlyPlaying = musicManager.isPlaying && musicManager.currentTrack?.id == track.id
                Button {
                    musicManager.play(tracks: tracks, startingAt: index)
                    dismiss()
                } label: {
                    HStack {
                        if isCurrentlyPlaying {
                            NowPlayingIndicatorBadge(size: 16)
                                .frame(width: 24)
                        } else {
                            Text("\(index + 1)")
                                .font(.caption.monospacedDigit())
                                .foregroundColor(.secondary)
                                .frame(width: 24)
                        }
                        VStack(alignment: .leading, spacing: 2) {
                            Text(track.title)
                                .font(.subheadline.weight(.semibold))
                                .foregroundColor(.primary)
                                .lineLimit(1)
                            Text(track.artist)
                                .font(.caption)
                                .foregroundColor(.secondary)
                                .lineLimit(1)
                        }
                        Spacer()
                        Text(track.duration.formattedMMSS)
                            .font(.caption.monospacedDigit())
                            .foregroundColor(.secondary)
                    }
                }
            }
        }
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
    }

    private var filteredPlaylists: [PodPlaylist] {
        guard !searchText.isEmpty else { return musicManager.playlists }
        return musicManager.playlists.filter { $0.name.localizedCaseInsensitiveContains(searchText) }
    }

    private var filteredAlbums: [PodAlbum] {
        guard !searchText.isEmpty else { return musicManager.albums }
        return musicManager.albums.filter {
            $0.title.localizedCaseInsensitiveContains(searchText) || $0.artist.localizedCaseInsensitiveContains(searchText)
        }
    }

    private var filteredArtists: [PodArtist] {
        guard !searchText.isEmpty else { return musicManager.artists }
        return musicManager.artists.filter { $0.name.localizedCaseInsensitiveContains(searchText) }
    }

    private var filteredSongs: [PodTrack] {
        guard !searchText.isEmpty else { return musicManager.songs }
        return musicManager.songs.filter {
            $0.title.localizedCaseInsensitiveContains(searchText)
            || $0.artist.localizedCaseInsensitiveContains(searchText)
            || $0.album.localizedCaseInsensitiveContains(searchText)
        }
    }
}
