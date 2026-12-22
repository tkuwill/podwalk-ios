import AVFoundation
import Combine
import Foundation
import MediaPlayer
import UIKit

enum LibraryAuthState: Equatable {
    case notDetermined
    case authorized
    case denied
    case restricted
}

@MainActor
final class AppleMusicManager: ObservableObject {
    @Published var authState: LibraryAuthState = .notDetermined
    @Published var isLoadingLibrary: Bool = false
    @Published var libraryStatusMessage: String = ""
    @Published var isDemoMode: Bool = false

    @Published var songs: [PodTrack] = []
    @Published var albums: [PodAlbum] = []
    @Published var artists: [PodArtist] = []
    @Published var playlists: [PodPlaylist] = []

    @Published var currentTrack: PodTrack?
    @Published var isPlaying: Bool = false
    @Published var currentTime: TimeInterval = 0
    @Published var duration: TimeInterval = 0
    @Published var shuffleOption: ShuffleOption = .off
    @Published var repeatOption: RepeatOption = .none
    @Published var currentQueueCount: Int = 0
    @Published var currentQueueIndex: Int = 0

    // Sleep timer (minutes remaining, nil = off)
    @Published var sleepTimerMinutes: Int? = nil

    private let player = MPMusicPlayerController.applicationMusicPlayer
    private var progressTimer: Timer?
    private var sleepTimer: Timer?
    private var demoQueue: [PodTrack] = DemoCatalog.tracks
    private var demoIndex: Int = 0
    private var cancellables = Set<AnyCancellable>()

    init() {
        configureAudioSession()
        refreshAuthorizationStatus()
        setupNotifications()
        startProgressTimer()
    }

    deinit {
        player.endGeneratingPlaybackNotifications()
        progressTimer?.invalidate()
        sleepTimer?.invalidate()
    }

    private func configureAudioSession() {
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .default, options: [])
            try session.setActive(true)
        } catch {
            // Non-fatal: system audio session may activate upon playback
        }
    }

    private func setupNotifications() {
        player.beginGeneratingPlaybackNotifications()

        NotificationCenter.default.publisher(for: .MPMusicPlayerControllerNowPlayingItemDidChange, object: player)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                self?.syncNowPlayingFromSystem()
            }
            .store(in: &cancellables)

        NotificationCenter.default.publisher(for: .MPMusicPlayerControllerPlaybackStateDidChange, object: player)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                self?.syncPlaybackStateFromSystem()
            }
            .store(in: &cancellables)
    }

    private func startProgressTimer() {
        progressTimer?.invalidate()
        progressTimer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.tickProgress()
            }
        }
    }

    private func tickProgress() {
        if isDemoMode {
            guard isPlaying, let track = currentTrack else { return }
            currentTime += 0.5
            if currentTime >= track.duration {
                if repeatOption == .one {
                    currentTime = 0
                } else {
                    nextTrack()
                }
            }
            return
        }

        if player.playbackState == .playing {
            let t = player.currentPlaybackTime
            if t.isFinite && t >= 0 {
                currentTime = t
            }
            if let item = player.nowPlayingItem {
                duration = item.playbackDuration
            }
        }
    }

    // MARK: - Authorization & Library Loading

    func refreshAuthorizationStatus() {
        let status = MPMediaLibrary.authorizationStatus()
        switch status {
        case .authorized:
            authState = .authorized
            if songs.isEmpty && !isLoadingLibrary {
                loadLibraryAsync()
            }
        case .notDetermined:
            authState = .notDetermined
            enableDemoModeFallback(silent: true)
        case .denied:
            authState = .denied
            enableDemoModeFallback(silent: true)
        case .restricted:
            authState = .restricted
            enableDemoModeFallback(silent: true)
        @unknown default:
            authState = .denied
            enableDemoModeFallback(silent: true)
        }
    }

    func requestAuthorization() {
        MPMediaLibrary.requestAuthorization { [weak self] status in
            Task { @MainActor [weak self] in
                guard let self else { return }
                switch status {
                case .authorized:
                    self.authState = .authorized
                    self.isDemoMode = false
                    self.loadLibraryAsync()
                case .denied:
                    self.authState = .denied
                    self.enableDemoModeFallback(silent: false)
                case .restricted:
                    self.authState = .restricted
                    self.enableDemoModeFallback(silent: false)
                case .notDetermined:
                    self.authState = .notDetermined
                @unknown default:
                    self.authState = .denied
                }
            }
        }
    }

    func enableDemoModeFallback(silent: Bool = false) {
        isDemoMode = true
        let demo = DemoCatalog.tracks
        songs = demo
        demoQueue = demo
        currentQueueCount = demo.count

        // Group demo tracks into albums, artists, playlists
        let albumGroups = Dictionary(grouping: demo, by: { $0.album })
        albums = albumGroups.map { title, items in
            PodAlbum(id: "demo-alb-\(title)", title: title, artist: items.first?.artist ?? "", tracks: items)
        }.sorted { $0.title < $1.title }

        let artistGroups = Dictionary(grouping: demo, by: { $0.artist })
        artists = artistGroups.map { name, items in
            PodArtist(id: "demo-art-\(name)", name: name, tracks: items)
        }.sorted { $0.name < $1.name }

        playlists = [
            PodPlaylist(id: "demo-pl-1", name: "深夜兜風精選 (Demo)", tracks: Array(demo.prefix(4))),
            PodPlaylist(id: "demo-pl-2", name: "經典卡帶合輯 (Demo)", tracks: Array(demo.suffix(4)))
        ]

        if currentTrack == nil {
            currentTrack = demo.first
            duration = demo.first?.duration ?? 0
            currentTime = 0
            demoIndex = 0
            currentQueueIndex = 0
        }

        if !silent {
            libraryStatusMessage = "已啟用展示模式，可先體驗轉盤與卡帶操作"
        }
    }

    func loadLibraryAsync() {
        guard authState == .authorized else {
            enableDemoModeFallback()
            return
        }

        isLoadingLibrary = true
        libraryStatusMessage = "正在背景同步 Apple Music 資料庫..."

        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            // 1. Songs
            let songsQuery = MPMediaQuery.songs()
            let rawItems = songsQuery.items ?? []
            let loadedSongs = rawItems.map { PodTrack(mediaItem: $0) }

            // 2. Albums
            let albumsQuery = MPMediaQuery.albums()
            let loadedAlbums: [PodAlbum] = (albumsQuery.collections ?? []).compactMap { collection in
                guard let rep = collection.representativeItem else { return nil }
                let tracks = collection.items.map { PodTrack(mediaItem: $0) }
                guard !tracks.isEmpty else { return nil }
                return PodAlbum(
                    id: String(rep.albumPersistentID),
                    title: rep.albumTitle ?? "未知專輯",
                    artist: rep.albumArtist ?? rep.artist ?? "未知藝人",
                    tracks: tracks
                )
            }

            // 3. Artists
            let artistsQuery = MPMediaQuery.artists()
            let loadedArtists: [PodArtist] = (artistsQuery.collections ?? []).compactMap { collection in
                guard let rep = collection.representativeItem else { return nil }
                let tracks = collection.items.map { PodTrack(mediaItem: $0) }
                guard !tracks.isEmpty else { return nil }
                return PodArtist(
                    id: String(rep.artistPersistentID),
                    name: rep.artist ?? "未知藝人",
                    tracks: tracks
                )
            }

            // 4. Playlists
            let playlistsQuery = MPMediaQuery.playlists()
            let loadedPlaylists: [PodPlaylist] = (playlistsQuery.collections ?? []).compactMap { collection in
                guard let playlist = collection as? MPMediaPlaylist else { return nil }
                let tracks = playlist.items.map { PodTrack(mediaItem: $0) }
                guard !tracks.isEmpty else { return nil }
                return PodPlaylist(
                    id: String(playlist.persistentID),
                    name: playlist.name ?? "未命名歌單",
                    tracks: tracks
                )
            }

            DispatchQueue.main.async {
                guard let self else { return }
                self.isLoadingLibrary = false

                if loadedSongs.isEmpty {
                    self.libraryStatusMessage = "資料庫目前沒有歌曲（請先在 Apple Music 加入歌曲），已切換至展示模式"
                    self.enableDemoModeFallback(silent: true)
                } else {
                    self.isDemoMode = false
                    self.songs = loadedSongs
                    self.albums = loadedAlbums
                    self.artists = loadedArtists
                    self.playlists = loadedPlaylists
                    self.libraryStatusMessage = "已同步 \(loadedSongs.count) 首歌曲"
                    self.syncNowPlayingFromSystem()
                    self.syncPlaybackStateFromSystem()
                }
            }
        }
    }

    // MARK: - Playback Controls

    func play(tracks: [PodTrack], startingAt index: Int = 0) {
        guard !tracks.isEmpty else { return }
        let safeIndex = max(0, min(index, tracks.count - 1))

        if isDemoMode || tracks[safeIndex].mediaItem == nil {
            isDemoMode = true
            demoQueue = tracks
            demoIndex = safeIndex
            currentTrack = tracks[safeIndex]
            duration = tracks[safeIndex].duration
            currentTime = 0
            isPlaying = true
            currentQueueCount = tracks.count
            currentQueueIndex = safeIndex
            return
        }

        let mediaItems = tracks.compactMap { $0.mediaItem }
        guard !mediaItems.isEmpty else { return }

        let collection = MPMediaItemCollection(items: mediaItems)
        player.setQueue(with: collection)
        if safeIndex < mediaItems.count {
            player.nowPlayingItem = mediaItems[safeIndex]
        }
        player.shuffleMode = shuffleOption.mpMode
        player.repeatMode = repeatOption.mpMode
        player.prepareToPlay()
        player.play()

        currentTrack = tracks[safeIndex]
        duration = tracks[safeIndex].duration
        currentTime = 0
        isPlaying = true
        currentQueueCount = mediaItems.count
        currentQueueIndex = safeIndex
    }

    func togglePlayPause() {
        if isDemoMode {
            if currentTrack == nil, let first = demoQueue.first {
                currentTrack = first
                duration = first.duration
            }
            isPlaying.toggle()
            return
        }

        if player.nowPlayingItem == nil, !songs.isEmpty {
            play(tracks: songs, startingAt: 0)
            return
        }

        if player.playbackState == .playing {
            player.pause()
            isPlaying = false
        } else {
            player.play()
            isPlaying = true
        }
    }

    func stop() {
        if isDemoMode {
            isPlaying = false
            currentTime = 0
            return
        }
        player.stop()
        isPlaying = false
        currentTime = 0
    }

    func nextTrack() {
        if isDemoMode {
            guard !demoQueue.isEmpty else { return }
            if shuffleOption == .songs && demoQueue.count > 1 {
                demoIndex = Int.random(in: 0..<demoQueue.count)
            } else {
                demoIndex = (demoIndex + 1) % demoQueue.count
            }
            currentTrack = demoQueue[demoIndex]
            duration = demoQueue[demoIndex].duration
            currentTime = 0
            currentQueueIndex = demoIndex
            return
        }

        player.skipToNextItem()
        syncNowPlayingFromSystem()
    }

    func previousTrack() {
        if isDemoMode {
            guard !demoQueue.isEmpty else { return }
            if currentTime > 3.0 {
                currentTime = 0
            } else {
                demoIndex = (demoIndex - 1 + demoQueue.count) % demoQueue.count
                currentTrack = demoQueue[demoIndex]
                duration = demoQueue[demoIndex].duration
                currentTime = 0
                currentQueueIndex = demoIndex
            }
            return
        }

        if currentTime > 3.0 {
            player.skipToBeginning()
            currentTime = 0
        } else {
            player.skipToPreviousItem()
            syncNowPlayingFromSystem()
        }
    }

    func seek(to time: TimeInterval) {
        let clamped = max(0, min(time, max(duration, 1)))
        currentTime = clamped
        if !isDemoMode {
            player.currentPlaybackTime = clamped
        }
    }

    func seekBy(delta: TimeInterval) {
        seek(to: currentTime + delta)
    }

    func cycleShuffle() {
        shuffleOption = (shuffleOption == .off) ? .songs : .off
        if !isDemoMode {
            player.shuffleMode = shuffleOption.mpMode
        }
    }

    func cycleRepeat() {
        let all = RepeatOption.allCases
        if let idx = all.firstIndex(of: repeatOption) {
            repeatOption = all[(idx + 1) % all.count]
        }
        if !isDemoMode {
            player.repeatMode = repeatOption.mpMode
        }
    }

    func cycleSleepTimer() {
        let presets: [Int?] = [nil, 15, 30, 45, 60]
        let currentIdx = presets.firstIndex(of: sleepTimerMinutes) ?? 0
        let next = presets[(currentIdx + 1) % presets.count]
        setSleepTimer(minutes: next)
    }

    func setSleepTimer(minutes: Int?) {
        sleepTimer?.invalidate()
        sleepTimerMinutes = minutes
        guard let minutes else { return }

        sleepTimer = Timer.scheduledTimer(withTimeInterval: TimeInterval(minutes * 60), repeats: false) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.sleepTimerMinutes = nil
                if self?.isPlaying == true {
                    self?.togglePlayPause()
                }
            }
        }
    }

    // MARK: - System Sync

    private func syncNowPlayingFromSystem() {
        guard !isDemoMode else { return }
        guard let item = player.nowPlayingItem else { return }
        currentTrack = PodTrack(mediaItem: item)
        duration = item.playbackDuration
        let t = player.currentPlaybackTime
        currentTime = (t.isFinite && t >= 0) ? t : 0
        let idx = player.indexOfNowPlayingItem
        currentQueueIndex = (idx == NSNotFound) ? 0 : idx
    }

    private func syncPlaybackStateFromSystem() {
        guard !isDemoMode else { return }
        isPlaying = (player.playbackState == .playing)
    }
}
