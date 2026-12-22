import SwiftUI

struct WalkmanLibrarySheet: View {
    @ObservedObject var musicManager: AppleMusicManager
    @Environment(\.dismiss) private var dismiss

    enum Tab: String, CaseIterable, Identifiable {
        case playlists = "歌單"
        case albums = "專輯"
        case artists = "藝人"
        case songs = "歌曲"
        var id: String { rawValue }
    }

    @State private var selectedTab: Tab = .playlists
    @State private var searchText: String = ""

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Picker("分類", selection: $selectedTab) {
                    ForEach(Tab.allCases) { tab in
                        Text(tab.rawValue).tag(tab)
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
                                        Text("\(playlist.tracks.count) 首歌曲")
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
                                        Text("\(album.artist) · \(album.tracks.count) 首")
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
                                        Text("\(artist.tracks.count) 首歌曲")
                                            .font(.caption)
                                            .foregroundColor(.secondary)
                                    }
                                }
                            }
                        }

                    case .songs:
                        ForEach(Array(filteredSongs.enumerated()), id: \.element.id) { index, track in
                            Button {
                                musicManager.play(tracks: filteredSongs, startingAt: index)
                                dismiss()
                            } label: {
                                HStack {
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
            .navigationTitle("選擇卡帶曲目")
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: $searchText, prompt: "搜尋歌曲、專輯、藝人或歌單")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("關閉") { dismiss() }
                }
            }
        }
    }

    private func trackListView(title: String, tracks: [PodTrack]) -> some View {
        List {
            ForEach(Array(tracks.enumerated()), id: \.element.id) { index, track in
                Button {
                    musicManager.play(tracks: tracks, startingAt: index)
                    dismiss()
                } label: {
                    HStack {
                        Text("\(index + 1)")
                            .font(.caption.monospacedDigit())
                            .foregroundColor(.secondary)
                            .frame(width: 24)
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
