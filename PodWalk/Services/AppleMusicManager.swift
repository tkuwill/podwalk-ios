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
    @Published var moodChannels: [MyMoodChannel] = []
    @Published var isAnalyzingMoodChannels: Bool = false
    @Published var moodRefreshResultMessage: String? = nil
    @Published var unanalyzedMoodSongCount: Int = 0
    @Published var activeMoodChannelKind: MyMoodChannelKind? = nil
    @Published var moodPreviewTracks: [MyMoodChannelKind: PodTrack] = [:]

    @Published var currentTrack: PodTrack?
    @Published var isPlaying: Bool = false
    @Published var currentTime: TimeInterval = 0
    @Published var duration: TimeInterval = 0
    @Published var shuffleOption: ShuffleOption = .off
    @Published var repeatOption: RepeatOption = .none
    @Published var currentQueueCount: Int = 0
    @Published var currentQueueIndex: Int = 0
    @Published var currentQueue: [PodTrack] = []

    // Sleep timer (live remaining minutes & selected preset, nil = off)
    static let sleepTimerPresets: [Int?] = [nil, 5, 15, 30, 45, 60]
    @Published var sleepTimerMinutes: Int? = nil
    @Published var sleepTimerPresetMinutes: Int? = nil

    private let player = MPMusicPlayerController.systemMusicPlayer
    private let demoSynth = DemoSynthPlayer()
    private let backgroundSleepKeeper = BackgroundSleepKeeper()
    private var progressTimer: Timer?
    private var sleepCheckTimer: DispatchSourceTimer?
    private var sleepTimerEndDate: Date? = nil
    private var demoQueue: [PodTrack] = DemoCatalog.tracks
    private var demoIndex: Int = 0
    private var shouldRestartFromBeginning: Bool = false
    private var isFastSeeking: Bool = false
    private var playbackGeneration: Int = 0
    private var isTransitioningPlayback: Bool = false
    private var pendingSeekTime: TimeInterval? = nil
    private var pendingSeekTrackID: String? = nil
    private var pendingSeekDeadline: Date? = nil
    private var wasPlayingBeforeInterruption: Bool = false
    private var interruptionBeganDate: Date? = nil
    private var sawAudioBusyDuringInterruption: Bool = false
    private var clearAudioTicksDuringInterruption: Int = 0
    private var lastPlayingTimestamp: Date? = nil
    private var userExplicitlyPaused: Bool = false
    private var pendingInterruptionResumeWorkItem: DispatchWorkItem? = nil
    private var pendingKeeperStopWorkItem: DispatchWorkItem? = nil
    private var interruptionResumeBgTask: UIBackgroundTaskIdentifier = .invalid
    private var lastObservedSystemPlaybackState: MPMusicPlaybackState = .stopped
    private var lastTimeSlotCheckDate: Date = .distantPast
    private var cancellables = Set<AnyCancellable>()

    private struct PreMoodPlaybackSnapshot {
        let queue: [PodTrack]
        let index: Int
        let time: TimeInterval
    }
    private var preMoodSnapshot: PreMoodPlaybackSnapshot? = nil
    private var pendingRestorePreMoodOnNowPlaying: Bool = false
    private var moodRecentTrackIDs: [MyMoodChannelKind: Set<String>] = [:]
    private var analyzedMoodSongIDs: Set<String> = []
    private static let analyzedMoodIDsDefaultsKey = "pw_analyzedMoodSongIDs"
    private var pendingMoodPlayWorkItem: DispatchWorkItem? = nil
    private var isRefillingMoodQueue: Bool = false

    init() {
        if let savedIDs = UserDefaults.standard.stringArray(forKey: Self.analyzedMoodIDsDefaultsKey) {
            self.analyzedMoodSongIDs = Set(savedIDs)
        }
        configureAudioSession()
        refreshAuthorizationStatus()
        setupNotifications()
        startProgressTimer()
    }

    deinit {
        player.endGeneratingPlaybackNotifications()
        progressTimer?.invalidate()
        sleepCheckTimer?.cancel()
        backgroundSleepKeeper.stop()
    }

    private func configureAudioSession() {
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .default, options: [.mixWithOthers])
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

        // Pause 0.5s UI progress polling in background to minimize battery & IPC wakeups while keeping
        // lightweight event-driven background notifications (MyMood 30-track auto-refill & alarms) alive.
        NotificationCenter.default.publisher(for: UIApplication.didEnterBackgroundNotification)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                guard let self else { return }
                if !self.isDemoMode {
                    self.stopProgressTimer()
                }
            }
            .store(in: &cancellables)

        // Automatically re-check permission, overdue sleep timer, live playback state & MyMood time slot when returning to foreground
        NotificationCenter.default.publisher(for: UIApplication.willEnterForegroundNotification)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                self?.startProgressTimer()
                self?.syncAllFromSystem()
                self?.refreshAuthorizationStatus()
                self?.evaluateSleepTimer()
                self?.refreshMoodTimeSlotIfNeeded()
            }
            .store(in: &cancellables)

        // Fallback recovery when alarm banner/lock-screen dismisses and app becomes active again
        NotificationCenter.default.publisher(for: UIApplication.didBecomeActiveNotification)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                if self?.progressTimer == nil {
                    self?.startProgressTimer()
                }
                self?.refreshMoodTimeSlotIfNeeded()
                self?.handleAppDidBecomeActiveAfterInterruption()
            }
            .store(in: &cancellables)

        // Refresh MyMood time-of-day channel on midnight rollover, manual clock change, or timezone change
        NotificationCenter.default.publisher(for: UIApplication.significantTimeChangeNotification)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                self?.refreshMoodTimeSlotIfNeeded()
            }
            .store(in: &cancellables)

        NotificationCenter.default.publisher(for: .NSSystemTimeZoneDidChange)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                self?.refreshMoodTimeSlotIfNeeded()
            }
            .store(in: &cancellables)

        // Handle system audio interruptions (Clock Alarms, calls, Siri) across iOS 16–26
        NotificationCenter.default.publisher(for: AVAudioSession.interruptionNotification)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] notification in
                self?.handleAudioSessionInterruption(notification)
            }
            .store(in: &cancellables)

        // Apps using `.mixWithOthers` receive silenceSecondaryAudioHintNotification when system alarms/timers start & end
        NotificationCenter.default.publisher(for: AVAudioSession.silenceSecondaryAudioHintNotification)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] notification in
                self?.handleSecondaryAudioHint(notification)
            }
            .store(in: &cancellables)

        // Never auto-resume onto speaker if headphones/Bluetooth were unplugged
        NotificationCenter.default.publisher(for: AVAudioSession.routeChangeNotification)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] notification in
                guard let self,
                      let info = notification.userInfo,
                      let rawReason = info[AVAudioSessionRouteChangeReasonKey] as? UInt,
                      let reason = AVAudioSession.RouteChangeReason(rawValue: rawReason),
                      reason == .oldDeviceUnavailable else { return }
                self.userExplicitlyPaused = true
                self.clearPendingInterruptionResume()
                self.endInterruptionResumeBackgroundTask()
                self.stopBackgroundKeeperImmediatelyIfNoSleepTimer()
            }
            .store(in: &cancellables)
    }

    private func keepAudioSessionAliveWhilePlaying() {
        pendingKeeperStopWorkItem?.cancel()
        pendingKeeperStopWorkItem = nil
        if !isDemoMode {
            backgroundSleepKeeper.start()
        }
    }

    private func scheduleBackgroundKeeperStopIfIdle(delay: TimeInterval = 3.0) {
        pendingKeeperStopWorkItem?.cancel()
        let work = DispatchWorkItem { [weak self] in
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.pendingKeeperStopWorkItem = nil
                guard !self.isPlaying,
                      !self.wasPlayingBeforeInterruption,
                      self.sleepTimerEndDate == nil else { return }
                self.backgroundSleepKeeper.stop()
            }
        }
        pendingKeeperStopWorkItem = work
        DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: work)
    }

    private func stopBackgroundKeeperImmediatelyIfNoSleepTimer() {
        pendingKeeperStopWorkItem?.cancel()
        pendingKeeperStopWorkItem = nil
        if sleepTimerEndDate == nil {
            backgroundSleepKeeper.stop()
        }
    }

    private func beginInterruptionResumeBackgroundTask() {
        endInterruptionResumeBackgroundTask()
        interruptionResumeBgTask = UIApplication.shared.beginBackgroundTask(withName: "PodWalkAlarmResume") { [weak self] in
            Task { @MainActor [weak self] in
                self?.endInterruptionResumeBackgroundTask()
            }
        }
    }

    private func endInterruptionResumeBackgroundTask() {
        guard interruptionResumeBgTask != .invalid else { return }
        let taskID = interruptionResumeBgTask
        interruptionResumeBgTask = .invalid
        UIApplication.shared.endBackgroundTask(taskID)
    }

    private var wasRecentlyPlayingBeforeSystemPause: Bool {
        if isPlaying || (!isDemoMode && player.playbackState == .playing) {
            return true
        }
        guard !userExplicitlyPaused, let lastPlay = lastPlayingTimestamp else {
            return false
        }
        return Date().timeIntervalSince(lastPlay) < 2.5
    }

    private func clearPendingInterruptionResume() {
        pendingInterruptionResumeWorkItem?.cancel()
        pendingInterruptionResumeWorkItem = nil
        wasPlayingBeforeInterruption = false
        interruptionBeganDate = nil
        sawAudioBusyDuringInterruption = false
        clearAudioTicksDuringInterruption = 0
    }

    private func markAudioInterruptedIfNeeded() {
        guard wasRecentlyPlayingBeforeSystemPause else { return }
        pendingKeeperStopWorkItem?.cancel()
        pendingKeeperStopWorkItem = nil
        wasPlayingBeforeInterruption = true
        interruptionBeganDate = Date()
        let session = AVAudioSession.sharedInstance()
        sawAudioBusyDuringInterruption = session.isOtherAudioPlaying || session.secondaryAudioShouldBeSilencedHint
        clearAudioTicksDuringInterruption = 0
        if isDemoMode {
            demoSynth.pause()
            isPlaying = false
        }
    }

    private func handleSecondaryAudioHint(_ notification: Notification) {
        guard let info = notification.userInfo,
              let rawType = info[AVAudioSessionSilenceSecondaryAudioHintTypeKey] as? UInt,
              let type = AVAudioSession.SilenceSecondaryAudioHintType(rawValue: rawType) else { return }

        switch type {
        case .begin:
            markAudioInterruptedIfNeeded()
        case .end:
            configureAudioSession()
            if wasPlayingBeforeInterruption {
                beginInterruptionResumeBackgroundTask()
                if !isDemoMode {
                    backgroundSleepKeeper.ensurePlayingIfNeeded()
                }
                scheduleResumeAfterInterruption(delay: 0.35, remainingRechecks: 3)
            }
        @unknown default:
            break
        }
    }

    private func handleAudioSessionInterruption(_ notification: Notification) {
        guard let info = notification.userInfo,
              let rawType = info[AVAudioSessionInterruptionTypeKey] as? UInt,
              let type = AVAudioSession.InterruptionType(rawValue: rawType) else { return }

        switch type {
        case .began:
            if let rawReason = info[AVAudioSessionInterruptionReasonKey] as? UInt {
                // Ignore app suspension (1), built-in mic muted (2), and route disconnect / headphone unplug (4, iOS 17+)
                if rawReason == 1 || rawReason == 2 || rawReason == 4 {
                    return
                }
            }
            markAudioInterruptedIfNeeded()

        case .ended:
            configureAudioSession()
            if sleepTimerEndDate != nil {
                backgroundSleepKeeper.ensurePlayingIfNeeded()
                evaluateSleepTimer()
            }
            guard wasPlayingBeforeInterruption else { return }
            // Keep app process awake synchronously inside `.ended` so iOS does not re-suspend
            // on the Lock Screen before the delayed resume & retries fire.
            beginInterruptionResumeBackgroundTask()
            if !isDemoMode {
                backgroundSleepKeeper.ensurePlayingIfNeeded()
            }
            // On iOS 26, Clock Alarms often omit `.shouldResume` and may briefly report `isOtherAudioPlaying == true`
            // during audio fade-out. Wait 0.35s and allow up to 3 deferred rechecks before giving up.
            scheduleResumeAfterInterruption(delay: 0.35, remainingRechecks: 3)

        @unknown default:
            break
        }
    }

    private func handleAppDidBecomeActiveAfterInterruption() {
        guard wasPlayingBeforeInterruption else { return }
        if let began = interruptionBeganDate, Date().timeIntervalSince(began) > 600 {
            clearPendingInterruptionResume()
            endInterruptionResumeBackgroundTask()
            return
        }
        let needsResume = isDemoMode ? !isPlaying : (player.playbackState != .playing)
        if needsResume {
            // Do NOT bail out early if `isOtherAudioPlaying` is still true at the exact moment
            // the alarm overlay dismisses; defer into `performResumeAfterInterruption` with rechecks
            // so alarm fade-out completes cleanly without requiring a second app switch.
            scheduleResumeAfterInterruption(delay: 0.35, remainingRechecks: 4)
        } else {
            clearPendingInterruptionResume()
            endInterruptionResumeBackgroundTask()
        }
    }

    private func scheduleResumeAfterInterruption(delay: TimeInterval, remainingRechecks: Int = 0) {
        pendingInterruptionResumeWorkItem?.cancel()
        let work = DispatchWorkItem { [weak self] in
            Task { @MainActor [weak self] in
                self?.performResumeAfterInterruption(remainingRechecks: remainingRechecks)
            }
        }
        pendingInterruptionResumeWorkItem = work
        DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: work)
    }

    private func performResumeAfterInterruption(remainingRechecks: Int = 0) {
        pendingInterruptionResumeWorkItem = nil
        guard wasPlayingBeforeInterruption else {
            endInterruptionResumeBackgroundTask()
            return
        }
        if let began = interruptionBeganDate, Date().timeIntervalSince(began) > 600 {
            clearPendingInterruptionResume()
            endInterruptionResumeBackgroundTask()
            return
        }
        // Respect other active media apps (e.g. YouTube/Spotify) or another ringing alarm.
        // If iOS 26 alarm audio is still finishing fade-out, re-check up to 3 times before giving up.
        if AVAudioSession.sharedInstance().isOtherAudioPlaying {
            if remainingRechecks > 0 {
                scheduleResumeAfterInterruption(delay: 0.65, remainingRechecks: remainingRechecks - 1)
            } else {
                clearPendingInterruptionResume()
                endInterruptionResumeBackgroundTask()
                scheduleBackgroundKeeperStopIfIdle(delay: 1.5)
            }
            return
        }

        clearPendingInterruptionResume()
        configureAudioSession()
        userExplicitlyPaused = false
        lastPlayingTimestamp = Date()

        if isDemoMode {
            guard let track = currentTrack else {
                endInterruptionResumeBackgroundTask()
                return
            }
            demoSynth.play(trackIndex: demoSeed(for: track, fallback: demoIndex), atTime: currentTime)
            isPlaying = true
            endInterruptionResumeBackgroundTask()
            return
        }

        keepAudioSessionAliveWhilePlaying()

        if player.playbackState == .playing {
            isPlaying = true
            endInterruptionResumeBackgroundTask()
            return
        }

        playbackGeneration += 1
        let expectedGen = playbackGeneration
        isTransitioningPlayback = true
        isPlaying = true
        player.play()

        // iOS 26 alarm teardown can finish slightly after `.ended`; retry gently if still paused.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) { [weak self] in
            guard let self,
                  self.playbackGeneration == expectedGen,
                  !self.isDemoMode,
                  !AVAudioSession.sharedInstance().isOtherAudioPlaying else { return }
            if self.player.playbackState != .playing {
                self.configureAudioSession()
                self.player.play()
            } else {
                self.isTransitioningPlayback = false
                self.isPlaying = true
                self.endInterruptionResumeBackgroundTask()
            }
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 1.00) { [weak self] in
            guard let self,
                  self.playbackGeneration == expectedGen,
                  !self.isDemoMode,
                  !AVAudioSession.sharedInstance().isOtherAudioPlaying else { return }
            if self.player.playbackState != .playing {
                self.configureAudioSession()
                self.player.play()
            } else {
                self.isTransitioningPlayback = false
                self.isPlaying = true
                self.endInterruptionResumeBackgroundTask()
            }
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 1.75) { [weak self] in
            guard let self,
                  self.playbackGeneration == expectedGen,
                  !self.isDemoMode,
                  !AVAudioSession.sharedInstance().isOtherAudioPlaying else { return }
            if self.player.playbackState != .playing {
                self.configureAudioSession()
                self.player.play()
            }
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 2.30) { [weak self] in
            guard let self, self.playbackGeneration == expectedGen, !self.isDemoMode else { return }
            self.isTransitioningPlayback = false
            self.syncPlaybackStateFromSystem()
            self.endInterruptionResumeBackgroundTask()
        }
    }

    private func startProgressTimer() {
        progressTimer?.invalidate()
        progressTimer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.tickProgress()
            }
        }
    }

    private func stopProgressTimer() {
        progressTimer?.invalidate()
        progressTimer = nil
    }

    private func tickProgress() {
        let now = Date()
        if now.timeIntervalSince(lastTimeSlotCheckDate) >= 30.0 {
            lastTimeSlotCheckDate = now
            refreshMoodTimeSlotIfNeeded(now: now)
        }

        // Foreground fallback for iOS 26 banner/Dynamic Island alarms that omit `.ended`:
        // watch `isOtherAudioPlaying` / `secondaryAudioShouldBeSilencedHint` return to false for ~1s.
        if wasPlayingBeforeInterruption,
           pendingInterruptionResumeWorkItem == nil,
           UIApplication.shared.applicationState == .active {
            if let began = interruptionBeganDate, now.timeIntervalSince(began) > 600 {
                clearPendingInterruptionResume()
                endInterruptionResumeBackgroundTask()
            } else {
                let session = AVAudioSession.sharedInstance()
                let audioBusy = session.isOtherAudioPlaying || session.secondaryAudioShouldBeSilencedHint
                if audioBusy {
                    sawAudioBusyDuringInterruption = true
                    clearAudioTicksDuringInterruption = 0
                } else if sawAudioBusyDuringInterruption {
                    clearAudioTicksDuringInterruption += 1
                    if clearAudioTicksDuringInterruption >= 2 {
                        let needsResume = isDemoMode ? !isPlaying : (player.playbackState != .playing)
                        if needsResume {
                            scheduleResumeAfterInterruption(delay: 0.25, remainingRechecks: 3)
                        } else {
                            clearPendingInterruptionResume()
                            endInterruptionResumeBackgroundTask()
                        }
                    }
                }
            }
        }

        if isFastSeeking { return }

        if isDemoMode {
            guard isPlaying, let track = currentTrack else { return }
            currentTime += 0.5
            if currentTime >= track.duration {
                if repeatOption == .one {
                    currentTime = 0
                    demoSynth.seek(to: 0)
                } else {
                    nextTrack()
                }
            }
            return
        }

        // Do not overwrite staged channel metadata while waiting for animation-first debounce
        if pendingMoodPlayWorkItem != nil { return }

        if player.playbackState == .playing {
            lastPlayingTimestamp = now
            userExplicitlyPaused = false
            if isTransitioningPlayback {
                isTransitioningPlayback = false
                isPlaying = true
            }
            if pendingSeekTime != nil {
                applyPendingSeekIfNeeded()
                return
            }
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
            if (songs.isEmpty || isDemoMode) && !isLoadingLibrary {
                loadLibraryAsync()
            } else if !isDemoMode {
                syncAllFromSystem()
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
        libraryStatusMessage = "正在向 iOS 請求媒體資料庫權限..."
        MPMediaLibrary.requestAuthorization { [weak self] status in
            Task { @MainActor [weak self] in
                guard let self else { return }
                switch status {
                case .authorized:
                    self.authState = .authorized
                    self.demoSynth.stop()
                    self.isDemoMode = false
                    self.loadLibraryAsync()
                case .denied:
                    self.authState = .denied
                    self.libraryStatusMessage = "權限已被拒絕，請點擊上方前往 iOS 設定開啟「媒體與 Apple Music」"
                    self.enableDemoModeFallback(silent: true)
                case .restricted:
                    self.authState = .restricted
                    self.libraryStatusMessage = "此裝置受螢幕使用時間或描述檔限制，無法存取媒體庫"
                    self.enableDemoModeFallback(silent: true)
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
        currentQueue = demo
        currentQueueCount = demo.count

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
        moodChannels = MyMoodEngine.analyze(songs: demo)

        if currentTrack == nil || currentTrack?.mediaItem != nil {
            currentTrack = demo.first
            duration = demo.first?.duration ?? 0
            currentTime = 0
            demoIndex = 0
            currentQueueIndex = 0
            isPlaying = false
            demoSynth.stop()
        }

        if !silent {
            libraryStatusMessage = "已啟用內建 Lo-Fi 展示模式，按 PLAY 即可試聽"
        }
    }

    func loadLibraryAsync() {
        guard authState == .authorized else {
            enableDemoModeFallback()
            return
        }

        isLoadingLibrary = true
        libraryStatusMessage = "正在背景同步 Apple Music 資料庫..."
        let savedAnalyzedIDs = analyzedMoodSongIDs
        let existingMoodEmpty = moodChannels.isEmpty

        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            let songsQuery = MPMediaQuery.songs()
            let rawItems = songsQuery.items ?? []
            let loadedSongs = rawItems.map { PodTrack(mediaItem: $0) }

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

            let loadedIDs = Set(loadedSongs.map { $0.id })

            let shouldSeedInitialAnalysis = savedAnalyzedIDs.isEmpty
            let songsForMood: [PodTrack]
            let effectiveAnalyzedIDs: Set<String>
            let unanalyzedCount: Int

            if shouldSeedInitialAnalysis {
                songsForMood = loadedSongs
                effectiveAnalyzedIDs = loadedIDs
                unanalyzedCount = 0
            } else {
                // Keep MyMood channels strictly on already-analyzed songs until user explicitly taps "Update Channels"
                let alreadyAnalyzedSongs = loadedSongs.filter { savedAnalyzedIDs.contains($0.id) }
                songsForMood = alreadyAnalyzedSongs.isEmpty ? loadedSongs : alreadyAnalyzedSongs
                effectiveAnalyzedIDs = savedAnalyzedIDs.intersection(loadedIDs)
                unanalyzedCount = loadedIDs.subtracting(savedAnalyzedIDs).count
            }

            let analyzedMoods: [MyMoodChannel]? = (existingMoodEmpty || shouldSeedInitialAnalysis)
                ? MyMoodEngine.analyze(songs: songsForMood)
                : nil

            DispatchQueue.main.async {
                guard let self else { return }
                self.isLoadingLibrary = false

                if loadedSongs.isEmpty {
                    self.libraryStatusMessage = "已授權，但資料庫目前無歌曲（請在內建「音樂」App 開啟「同步資料庫」並加入歌曲），暫時使用展示模式"
                    self.enableDemoModeFallback(silent: true)
                } else {
                    self.demoSynth.stop()
                    self.isDemoMode = false
                    self.songs = loadedSongs
                    self.albums = loadedAlbums
                    self.artists = loadedArtists
                    self.playlists = loadedPlaylists
                    if shouldSeedInitialAnalysis {
                        self.analyzedMoodSongIDs = effectiveAnalyzedIDs
                        UserDefaults.standard.set(Array(effectiveAnalyzedIDs), forKey: Self.analyzedMoodIDsDefaultsKey)
                    }
                    self.unanalyzedMoodSongCount = unanalyzedCount
                    if let analyzedMoods {
                        self.moodChannels = analyzedMoods
                    }
                    if self.currentQueue.isEmpty {
                        self.currentQueue = loadedSongs
                        self.currentQueueCount = loadedSongs.count
                    }
                    self.libraryStatusMessage = "已同步 \(loadedSongs.count) 首歌曲、\(loadedPlaylists.count) 個歌單"
                    self.syncAllFromSystem()
                }
            }
        }
    }

    // MARK: - MyMood Channels Refresh, State Snapshot & Playback

    func ensureMoodChannelsReady() {
        if moodChannels.isEmpty {
            let source = songs.isEmpty ? DemoCatalog.tracks : songs
            moodChannels = MyMoodEngine.analyze(songs: source)
            lastTimeSlotCheckDate = Date()
        } else {
            refreshMoodTimeSlotIfNeeded()
        }
    }

    /// Automatically refreshes ONLY the dynamic time-of-day MyMood channel (slot 0) whenever the local clock
    /// crosses into a new time slot (Morning / Daytime / Evening / Night / Midnight), without needing to relaunch the app
    /// and without interrupting currently playing music.
    func refreshMoodTimeSlotIfNeeded(now: Date = Date()) {
        lastTimeSlotCheckDate = now
        let currentSlot = MyMoodTimeSlot.current(date: now)
        guard !moodChannels.isEmpty, moodChannels[0].timeSlot != currentSlot else { return }

        let allAvailable = songs.isEmpty ? DemoCatalog.tracks : songs
        let pool: [PodTrack]
        if !analyzedMoodSongIDs.isEmpty {
            let analyzedOnly = allAvailable.filter { analyzedMoodSongIDs.contains($0.id) }
            pool = analyzedOnly.isEmpty ? allAvailable : analyzedOnly
        } else {
            pool = allAvailable
        }

        let updatedTimeChannel = MyMoodEngine.buildTimeOfDayChannel(songs: pool, timeSlot: currentSlot)
        var updatedChannels = moodChannels
        updatedChannels[0] = updatedTimeChannel
        moodChannels = updatedChannels

        // Preserve any currently playing time-of-day track seamlessly without interrupting playback;
        // reset preview/recent pool when not actively playing slot 0 so switching into it plays fresh tracks for the new slot.
        if activeMoodChannelKind != .timeOfDay {
            moodRecentTrackIDs[.timeOfDay] = nil
            moodPreviewTracks[.timeOfDay] = updatedTimeChannel.tracks.first
        } else {
            moodRecentTrackIDs[.timeOfDay] = currentTrack.map { Set([$0.id]) }
        }
    }

    func savePreMoodPlaybackSnapshot() {
        // If re-entering MyMood straight from HOME without resuming normal playback, keep the original pre-MyMood track!
        if pendingRestorePreMoodOnNowPlaying && preMoodSnapshot != nil {
            pendingRestorePreMoodOnNowPlaying = false
            return
        }
        if let track = currentTrack {
            let queue = currentQueue.isEmpty ? (songs.isEmpty ? [track] : songs) : currentQueue
            let matchedIdx = queue.firstIndex(where: { $0.id == track.id })
                ?? max(0, min(currentQueueIndex, max(0, queue.count - 1)))
            let liveTime: TimeInterval = {
                if !isDemoMode {
                    let t = player.currentPlaybackTime
                    if t.isFinite && t > 0 { return t }
                }
                return currentTime
            }()
            preMoodSnapshot = PreMoodPlaybackSnapshot(queue: queue, index: matchedIdx, time: liveTime)
        } else {
            preMoodSnapshot = nil
        }
        pendingRestorePreMoodOnNowPlaying = false
    }

    func exitMoodChannelsToHome() {
        pendingMoodPlayWorkItem?.cancel()
        pendingMoodPlayWorkItem = nil
        if isPlaying {
            pausePlayback()
        }
        activeMoodChannelKind = nil
        if preMoodSnapshot != nil {
            pendingRestorePreMoodOnNowPlaying = true
        }
    }

    func restorePreMoodTrackAndPlayIfNeeded() {
        guard pendingRestorePreMoodOnNowPlaying, let snap = preMoodSnapshot else { return }
        pendingRestorePreMoodOnNowPlaying = false
        preMoodSnapshot = nil
        guard !snap.queue.isEmpty else { return }

        let safeIdx = max(0, min(snap.index, snap.queue.count - 1))
        let dur = snap.queue[safeIdx].duration
        let resumeTime = (snap.time > 1.0 && snap.time < max(0, dur - 2.0)) ? snap.time : 0
        play(tracks: snap.queue, startingAt: safeIdx, initialTime: resumeTime)
    }

    func pausePlayback() {
        let hadPendingMoodSwitch = (pendingMoodPlayWorkItem != nil)
        pendingMoodPlayWorkItem?.cancel()
        pendingMoodPlayWorkItem = nil
        clearPendingSeek()
        userExplicitlyPaused = true
        clearPendingInterruptionResume()
        endInterruptionResumeBackgroundTask()
        stopBackgroundKeeperImmediatelyIfNoSleepTimer()
        playbackGeneration += 1
        isTransitioningPlayback = false
        if hadPendingMoodSwitch {
            activeMoodChannelKind = nil
        }
        if isDemoMode {
            isPlaying = false
            demoSynth.pause()
            return
        }
        player.pause()
        isPlaying = false
    }

    /// Lightweight check when entering MyMood Channels to detect any newly added Apple Music tracks
    /// that haven't been analyzed into MyMood channels yet (without auto-updating the channels).
    func checkUnanalyzedMoodSongs() {
        guard !isDemoMode, authState == .authorized else { return }
        let knownAnalyzed = analyzedMoodSongIDs
        guard !knownAnalyzed.isEmpty else { return }

        DispatchQueue.global(qos: .utility).async { [weak self] in
            let currentIDs = Set((MPMediaQuery.songs().items ?? []).map { String($0.persistentID) })
            let unanalyzed = currentIDs.subtracting(knownAnalyzed).count
            DispatchQueue.main.async {
                guard let self else { return }
                self.unanalyzedMoodSongCount = unanalyzed
            }
        }
    }

    func refreshAndAnalyzeMoodChannels(language: AppLanguage = .zhHant) {
        guard !isAnalyzingMoodChannels else { return }
        isAnalyzingMoodChannels = true
        moodRefreshResultMessage = nil
        let startTime = Date()
        let previousAnalyzedIDs = analyzedMoodSongIDs.isEmpty ? Set(songs.map { $0.id }) : analyzedMoodSongIDs

        if isDemoMode || authState != .authorized {
            let sourceSongs = songs.isEmpty ? DemoCatalog.tracks : songs
            DispatchQueue.global(qos: .userInitiated).async { [weak self] in
                let analyzed = MyMoodEngine.analyze(songs: sourceSongs)
                let delay = max(0, 0.75 - Date().timeIntervalSince(startTime))
                DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
                    guard let self else { return }
                    self.moodChannels = analyzed
                    self.unanalyzedMoodSongCount = 0
                    self.isAnalyzingMoodChannels = false
                    self.showMoodRefreshResult(L10n.moodRefreshResult(added: 0, total: sourceSongs.count, lang: language))
                }
            }
            return
        }

        // Re-query Apple Music library (songs, albums, artists, playlists) to pick up any newly added/downloaded tracks
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            let songsQuery = MPMediaQuery.songs()
            let loadedSongs = (songsQuery.items ?? []).map { PodTrack(mediaItem: $0) }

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

            let analyzed = MyMoodEngine.analyze(songs: loadedSongs.isEmpty ? DemoCatalog.tracks : loadedSongs)
            let newSongIDs = Set(loadedSongs.map { $0.id })
            let addedCount = newSongIDs.subtracting(previousAnalyzedIDs).count
            let delay = max(0, 0.85 - Date().timeIntervalSince(startTime))

            DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
                guard let self else { return }
                if !loadedSongs.isEmpty {
                    self.songs = loadedSongs
                    self.albums = loadedAlbums
                    self.artists = loadedArtists
                    self.playlists = loadedPlaylists
                    self.analyzedMoodSongIDs = newSongIDs
                    UserDefaults.standard.set(Array(newSongIDs), forKey: Self.analyzedMoodIDsDefaultsKey)
                    self.libraryStatusMessage = "已同步 \(loadedSongs.count) 首歌曲、\(loadedPlaylists.count) 個歌單"
                }
                self.moodChannels = analyzed
                self.unanalyzedMoodSongCount = 0
                self.isAnalyzingMoodChannels = false
                self.showMoodRefreshResult(L10n.moodRefreshResult(added: addedCount, total: loadedSongs.count, lang: language))
            }
        }
    }

    private func showMoodRefreshResult(_ message: String) {
        moodRefreshResultMessage = message
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.6) { [weak self] in
            guard let self, self.moodRefreshResultMessage == message else { return }
            self.moodRefreshResultMessage = nil
        }
    }

    /// Auto-Reverse Cassette Side A / Side B flip: jumps to the opposite half of the active queue.
    func flipCassetteSide() {
        let queue = currentQueue.isEmpty ? songs : currentQueue
        guard !queue.isEmpty else { return }
        if queue.count == 1 {
            seek(to: 0)
            return
        }
        let halfStep = max(1, queue.count / 2)
        let targetIndex = (currentQueueIndex + halfStep) % queue.count
        play(tracks: queue, startingAt: targetIndex)
    }

    /// Picks a fresh random song from the channel (avoiding recently played/previewed songs in that channel)
    /// and updates `moodPreviewTracks` so both playing and paused channel switches feel spontaneous like real Walkman.
    @discardableResult
    func rollFreshTrack(for channel: MyMoodChannel) -> [PodTrack] {
        guard !channel.tracks.isEmpty else { return [] }

        var recent = moodRecentTrackIDs[channel.kind] ?? []
        var candidates = channel.tracks.filter { !recent.contains($0.id) }
        if candidates.isEmpty {
            recent.removeAll()
            // Still avoid repeating the exact currently shown track if channel has >1 song
            if let lastShown = moodPreviewTracks[channel.kind], channel.tracks.count > 1 {
                candidates = channel.tracks.filter { $0.id != lastShown.id }
            } else {
                candidates = channel.tracks
            }
        }

        let picked = candidates.randomElement() ?? channel.tracks[0]
        recent.insert(picked.id)
        moodRecentTrackIDs[channel.kind] = recent
        moodPreviewTracks[channel.kind] = picked

        // Build a lightweight shuffled batch (max 30 tracks ≈ ~2 hours) so system Music IPC stays instant
        // even for a 1,299-song library, while the channel UI still displays the full channel track count.
        var remaining = channel.tracks.filter { $0.id != picked.id }
        remaining.shuffle()
        return [picked] + Array(remaining.prefix(29))
    }

    /// Plays a mood channel with an optional animation-first debounce so SwiftUI channel slide runs at locked 60fps.
    func playMoodChannel(_ channel: MyMoodChannel, useExistingPreview: Bool = false, delaySeconds: TimeInterval = 0) {
        guard !channel.tracks.isEmpty else {
            pendingMoodPlayWorkItem?.cancel()
            pendingMoodPlayWorkItem = nil
            activeMoodChannelKind = nil
            if isPlaying {
                pausePlayback()
            }
            return
        }
        pendingMoodPlayWorkItem?.cancel()
        pendingMoodPlayWorkItem = nil
        clearPendingInterruptionResume()
        pendingRestorePreMoodOnNowPlaying = false
        activeMoodChannelKind = channel.kind

        let queue: [PodTrack]
        if useExistingPreview, let preview = moodPreviewTracks[channel.kind] {
            var remaining = channel.tracks.filter { $0.id != preview.id }
            remaining.shuffle()
            queue = [preview] + Array(remaining.prefix(29))
        } else {
            queue = rollFreshTrack(for: channel)
        }

        guard let lead = queue.first else { return }
        // Update displayed metadata immediately so the footer & progress bar stay in sync during the slide
        currentTrack = lead
        duration = lead.duration
        currentTime = 0
        isPlaying = true

        if delaySeconds <= 0 {
            play(tracks: queue, startingAt: 0, overrideShuffle: .off, isMoodChannel: true)
        } else {
            let work = DispatchWorkItem { [weak self] in
                guard let self else { return }
                self.pendingMoodPlayWorkItem = nil
                self.play(tracks: queue, startingAt: 0, overrideShuffle: .off, isMoodChannel: true)
            }
            pendingMoodPlayWorkItem = work
            DispatchQueue.main.asyncAfter(deadline: .now() + delaySeconds, execute: work)
        }
    }

    func stagePausedMoodChannel(_ channel: MyMoodChannel) {
        pendingMoodPlayWorkItem?.cancel()
        pendingMoodPlayWorkItem = nil
        activeMoodChannelKind = nil
        _ = rollFreshTrack(for: channel)
    }

    /// Seamlessly appends the next batch of 30 fresh unseen tracks to the active MyMood channel queue
    /// when playback reaches the last 3 songs, without interrupting the currently playing track.
    private func refillMoodChannelQueueIfNeeded() {
        guard let activeKind = activeMoodChannelKind,
              !isRefillingMoodQueue,
              currentQueueCount > 0,
              currentQueueIndex >= max(0, currentQueueCount - 3),
              let channel = moodChannels.first(where: { $0.kind == activeKind }),
              channel.tracks.count > 1 else {
            return
        }

        isRefillingMoodQueue = true
        let expectedGen = playbackGeneration

        var seen = moodRecentTrackIDs[activeKind] ?? []
        for t in currentQueue {
            seen.insert(t.id)
        }

        var unseen = channel.tracks.filter { !seen.contains($0.id) }
        if unseen.isEmpty {
            // Full channel cycled! Start a fresh round excluding only the currently playing track
            seen.removeAll()
            if let curId = currentTrack?.id {
                seen.insert(curId)
                unseen = channel.tracks.filter { $0.id != curId }
            } else {
                unseen = channel.tracks
            }
        }

        unseen.shuffle()
        let nextBatch = Array(unseen.prefix(30))
        guard !nextBatch.isEmpty else {
            isRefillingMoodQueue = false
            return
        }

        for t in nextBatch {
            seen.insert(t.id)
        }
        moodRecentTrackIDs[activeKind] = seen

        currentQueue.append(contentsOf: nextBatch)
        currentQueueCount = currentQueue.count

        if isDemoMode {
            demoQueue.append(contentsOf: nextBatch)
            isRefillingMoodQueue = false
            return
        }

        let mediaItems = nextBatch.compactMap { $0.mediaItem }
        guard !mediaItems.isEmpty else {
            isRefillingMoodQueue = false
            return
        }

        // MediaPlayer queue mutations must execute on the main thread
        let descriptor = MPMusicPlayerMediaItemQueueDescriptor(itemCollection: MPMediaItemCollection(items: mediaItems))
        player.append(descriptor)
        if playbackGeneration == expectedGen {
            isRefillingMoodQueue = false
        }
    }

    // MARK: - Playback Controls

    private func clearPendingSeek() {
        pendingSeekTime = nil
        pendingSeekTrackID = nil
        pendingSeekDeadline = nil
    }

    private func applyPendingSeekIfNeeded() {
        guard let target = pendingSeekTime else { return }
        if let deadline = pendingSeekDeadline, Date() > deadline {
            clearPendingSeek()
            return
        }
        guard !isDemoMode, player.playbackState == .playing else { return }
        if let expectedID = pendingSeekTrackID,
           let nowItem = player.nowPlayingItem,
           String(nowItem.persistentID) != expectedID {
            return
        }

        let actual = player.currentPlaybackTime
        if actual.isFinite && abs(actual - target) <= 2.5 {
            currentTime = actual
            clearPendingSeek()
        } else {
            player.currentPlaybackTime = target
            currentTime = target
        }
    }

    func play(
        tracks: [PodTrack],
        startingAt index: Int = 0,
        initialTime: TimeInterval = 0,
        overrideShuffle: MPMusicShuffleMode? = nil,
        isMoodChannel: Bool = false
    ) {
        guard !tracks.isEmpty else { return }
        let safeIndex = max(0, min(index, tracks.count - 1))
        pendingMoodPlayWorkItem?.cancel()
        pendingMoodPlayWorkItem = nil
        clearPendingInterruptionResume()
        pendingRestorePreMoodOnNowPlaying = false
        if !isMoodChannel {
            activeMoodChannelKind = nil
            preMoodSnapshot = nil
        }
        shouldRestartFromBeginning = false
        isFastSeeking = false
        isRefillingMoodQueue = false

        let clampedStart = max(0, min(initialTime, max(0, tracks[safeIndex].duration - 1)))

        if isDemoMode || tracks[safeIndex].mediaItem == nil {
            isDemoMode = true
            isTransitioningPlayback = false
            clearPendingSeek()
            demoQueue = tracks
            demoIndex = safeIndex
            currentQueue = tracks
            currentTrack = tracks[safeIndex]
            duration = tracks[safeIndex].duration
            currentTime = clampedStart
            isPlaying = true
            currentQueueCount = tracks.count
            currentQueueIndex = safeIndex
            demoSynth.play(trackIndex: demoSeed(for: tracks[safeIndex], fallback: safeIndex), atTime: clampedStart)
            return
        }

        demoSynth.stop()
        let mediaItems = tracks.compactMap { $0.mediaItem }
        guard !mediaItems.isEmpty else { return }

        playbackGeneration += 1
        let expectedGen = playbackGeneration
        isTransitioningPlayback = true

        if clampedStart > 0.5 {
            pendingSeekTime = clampedStart
            pendingSeekTrackID = tracks[safeIndex].id
            pendingSeekDeadline = Date().addingTimeInterval(4.5)
        } else {
            clearPendingSeek()
        }

        currentQueue = tracks
        currentTrack = tracks[safeIndex]
        duration = tracks[safeIndex].duration
        currentTime = clampedStart
        isPlaying = true
        userExplicitlyPaused = false
        lastPlayingTimestamp = Date()
        keepAudioSessionAliveWhilePlaying()
        currentQueueCount = mediaItems.count
        currentQueueIndex = safeIndex

        // Strictly run all MPMusicPlayerController queue/play calls on @MainActor (main thread).
        // Avoid synchronous blocking prepareToPlay() AND avoid iOS 17/18 prepareToPlay(completionHandler:) stalls.
        let collection = MPMediaItemCollection(items: mediaItems)
        let descriptor = MPMusicPlayerMediaItemQueueDescriptor(itemCollection: collection)
        if let targetItem = tracks[safeIndex].mediaItem {
            descriptor.startItem = targetItem
        } else if safeIndex < mediaItems.count {
            descriptor.startItem = mediaItems[safeIndex]
        }
        player.shuffleMode = overrideShuffle ?? shuffleOption.mpMode
        player.repeatMode = repeatOption.mpMode
        player.setQueue(with: descriptor)
        player.play()
        if clampedStart > 0.5 {
            player.currentPlaybackTime = clampedStart
        }

        // Non-blocking main-thread watchdog: nudges play() if mediaplaybackd was still loading the queue,
        // and enforces pendingSeekTime once playbackState enters .playing.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.30) { [weak self] in
            guard let self, self.playbackGeneration == expectedGen, !self.isDemoMode else { return }
            if self.player.playbackState != .playing {
                self.player.play()
            } else {
                self.isTransitioningPlayback = false
                self.applyPendingSeekIfNeeded()
            }
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.75) { [weak self] in
            guard let self, self.playbackGeneration == expectedGen, !self.isDemoMode else { return }
            if self.player.playbackState != .playing {
                self.player.play()
            } else {
                self.isTransitioningPlayback = false
                self.applyPendingSeekIfNeeded()
            }
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 1.25) { [weak self] in
            guard let self, self.playbackGeneration == expectedGen, !self.isDemoMode else { return }
            if self.player.playbackState == .playing {
                self.applyPendingSeekIfNeeded()
            }
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 1.80) { [weak self] in
            guard let self, self.playbackGeneration == expectedGen, !self.isDemoMode else { return }
            self.isTransitioningPlayback = false
            self.syncPlaybackStateFromSystem()
            self.applyPendingSeekIfNeeded()
        }
    }

    func togglePlayPause() {
        if isDemoMode {
            if currentTrack == nil, let first = demoQueue.first {
                currentTrack = first
                duration = first.duration
                demoIndex = 0
            }
            isPlaying.toggle()
            if isPlaying, let track = currentTrack {
                if shouldRestartFromBeginning {
                    shouldRestartFromBeginning = false
                    currentTime = 0
                }
                demoSynth.play(trackIndex: demoSeed(for: track, fallback: demoIndex), atTime: currentTime)
            } else {
                demoSynth.pause()
            }
            return
        }

        if player.nowPlayingItem == nil, !songs.isEmpty {
            play(tracks: songs, startingAt: 0)
            return
        }

        if player.playbackState == .playing || isPlaying {
            pausePlayback()
        } else {
            playbackGeneration += 1
            isTransitioningPlayback = false
            userExplicitlyPaused = false
            lastPlayingTimestamp = Date()
            if shouldRestartFromBeginning {
                shouldRestartFromBeginning = false
                currentTime = 0
                player.currentPlaybackTime = 0
                player.play()
                player.currentPlaybackTime = 0
                isPlaying = true
                keepAudioSessionAliveWhilePlaying()
                // Guard against Apple Music daemon restoring a stale timestamp right after play() starts
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.14) { [weak self] in
                    guard let self, self.isPlaying, !self.isDemoMode else { return }
                    if self.player.currentPlaybackTime > 1.2 {
                        self.player.currentPlaybackTime = 0
                        self.currentTime = 0
                    }
                }
            } else {
                player.play()
                isPlaying = true
                keepAudioSessionAliveWhilePlaying()
            }
        }
    }

    func stop() {
        pendingMoodPlayWorkItem?.cancel()
        pendingMoodPlayWorkItem = nil
        clearPendingSeek()
        userExplicitlyPaused = true
        clearPendingInterruptionResume()
        endInterruptionResumeBackgroundTask()
        stopBackgroundKeeperImmediatelyIfNoSleepTimer()
        playbackGeneration += 1
        isTransitioningPlayback = false
        shouldRestartFromBeginning = true
        isFastSeeking = false
        if isDemoMode {
            isPlaying = false
            currentTime = 0
            demoSynth.stop()
            return
        }
        // Pause + reset playhead to 0 while keeping current queue/item intact
        player.pause()
        player.currentPlaybackTime = 0
        isPlaying = false
        currentTime = 0
    }

    func nextTrack() {
        clearPendingSeek()
        shouldRestartFromBeginning = false
        isFastSeeking = false
        if isDemoMode {
            guard !demoQueue.isEmpty else { return }
            if shuffleOption == .songs && demoQueue.count > 1 {
                demoIndex = Int.random(in: 0..<demoQueue.count)
            } else {
                demoIndex = (demoIndex + 1) % demoQueue.count
            }
            let next = demoQueue[demoIndex]
            currentTrack = next
            duration = next.duration
            currentTime = 0
            currentQueueIndex = demoIndex
            if isPlaying {
                demoSynth.play(trackIndex: demoSeed(for: next, fallback: demoIndex), atTime: 0)
            }
            return
        }

        player.skipToNextItem()
        syncNowPlayingFromSystem()
    }

    func previousTrack() {
        clearPendingSeek()
        shouldRestartFromBeginning = false
        isFastSeeking = false
        if isDemoMode {
            guard !demoQueue.isEmpty else { return }
            if currentTime > 3.0 {
                currentTime = 0
                if isPlaying {
                    demoSynth.seek(to: 0)
                }
            } else {
                demoIndex = (demoIndex - 1 + demoQueue.count) % demoQueue.count
                let prev = demoQueue[demoIndex]
                currentTrack = prev
                duration = prev.duration
                currentTime = 0
                currentQueueIndex = demoIndex
                if isPlaying {
                    demoSynth.play(trackIndex: demoSeed(for: prev, fallback: demoIndex), atTime: 0)
                }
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

    func beginFastSeek() {
        clearPendingSeek()
        isFastSeeking = true
    }

    func stepFastSeek(delta: TimeInterval) {
        shouldRestartFromBeginning = false
        let clamped = max(0, min(currentTime + delta, max(duration, 1)))
        currentTime = clamped
        if isDemoMode {
            demoSynth.seek(to: clamped)
        } else {
            player.currentPlaybackTime = clamped
        }
    }

    func endFastSeek() {
        guard isFastSeeking else { return }
        isFastSeeking = false
        let target = currentTime
        if isDemoMode {
            demoSynth.seek(to: target)
        } else {
            player.currentPlaybackTime = target
        }
    }

    func seek(to time: TimeInterval) {
        clearPendingSeek()
        shouldRestartFromBeginning = false
        let clamped = max(0, min(time, max(duration, 1)))
        currentTime = clamped
        if isDemoMode {
            demoSynth.seek(to: clamped)
        } else {
            player.currentPlaybackTime = clamped
        }
    }

    func seekBy(delta: TimeInterval) {
        seek(to: currentTime + delta)
    }

    func setShuffle(_ option: ShuffleOption) {
        shuffleOption = option
        if !isDemoMode {
            player.shuffleMode = option.mpMode
        }
    }

    func cycleShuffle() {
        setShuffle(shuffleOption == .off ? .songs : .off)
    }

    func setRepeat(_ option: RepeatOption) {
        repeatOption = option
        if !isDemoMode {
            player.repeatMode = option.mpMode
        }
    }

    func cycleRepeat() {
        let all = RepeatOption.allCases
        if let idx = all.firstIndex(of: repeatOption) {
            setRepeat(all[(idx + 1) % all.count])
        }
    }

    func cycleSleepTimer() {
        let presets = Self.sleepTimerPresets
        let currentIdx = presets.firstIndex(of: sleepTimerPresetMinutes) ?? 0
        let next = presets[(currentIdx + 1) % presets.count]
        setSleepTimer(minutes: next)
    }

    func setSleepTimer(minutes: Int?) {
        sleepCheckTimer?.cancel()
        sleepCheckTimer = nil
        sleepTimerEndDate = nil
        sleepTimerPresetMinutes = minutes
        sleepTimerMinutes = minutes

        guard let minutes, minutes > 0 else {
            if !isPlaying && !wasPlayingBeforeInterruption {
                backgroundSleepKeeper.stop()
            }
            return
        }

        let endDate = Date().addingTimeInterval(TimeInterval(minutes * 60))
        sleepTimerEndDate = endDate

        // Keep app process awake in background / on Lock Screen while countdown is active
        backgroundSleepKeeper.start()

        let timer = DispatchSource.makeTimerSource(queue: .main)
        timer.schedule(deadline: .now() + 1.0, repeating: 1.0, leeway: .milliseconds(250))
        timer.setEventHandler { [weak self] in
            Task { @MainActor [weak self] in
                self?.evaluateSleepTimer()
            }
        }
        sleepCheckTimer = timer
        timer.resume()
    }

    private func evaluateSleepTimer() {
        guard let endDate = sleepTimerEndDate else { return }
        let remaining = endDate.timeIntervalSinceNow

        if remaining <= 0 {
            triggerSleepTimerExpiration()
        } else {
            let minsLeft = max(1, Int(ceil(remaining / 60.0)))
            if sleepTimerMinutes != minsLeft {
                sleepTimerMinutes = minsLeft
            }
            // Keep background audio keep-alive healthy during long countdowns
            backgroundSleepKeeper.ensurePlayingIfNeeded()
        }
    }

    private func triggerSleepTimerExpiration() {
        userExplicitlyPaused = true
        clearPendingInterruptionResume()
        endInterruptionResumeBackgroundTask()
        pendingKeeperStopWorkItem?.cancel()
        pendingKeeperStopWorkItem = nil
        sleepCheckTimer?.cancel()
        sleepCheckTimer = nil
        sleepTimerEndDate = nil
        sleepTimerMinutes = nil
        sleepTimerPresetMinutes = nil

        if isDemoMode {
            demoSynth.pause()
            isPlaying = false
            backgroundSleepKeeper.stop()
            return
        }

        // Pause Apple Music playback cleanly from background or lock screen
        player.pause()
        isPlaying = false
        backgroundSleepKeeper.stop()

        // Fail-safe: verify 0.25s later that system Music daemon actually paused;
        // if still playing, briefly assert exclusive audio session to force a clean pause.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) { [weak self] in
            guard let self, !self.isDemoMode, self.sleepTimerEndDate == nil else { return }
            if self.player.playbackState == .playing {
                self.player.pause()
                self.backgroundSleepKeeper.interruptSystemAudioAndRelease()
                self.isPlaying = false
            }
        }
    }

    // MARK: - Helpers

    private func demoSeed(for track: PodTrack, fallback: Int) -> Int {
        if let idx = DemoCatalog.tracks.firstIndex(where: { $0.id == track.id }) {
            return idx
        }
        return fallback
    }

    private func syncAllFromSystem() {
        guard !isDemoMode else { return }
        syncModesFromSystem()
        syncNowPlayingFromSystem()
        syncPlaybackStateFromSystem()
    }

    private func syncModesFromSystem() {
        switch player.shuffleMode {
        case .songs, .albums:
            shuffleOption = .songs
        default:
            shuffleOption = .off
        }

        switch player.repeatMode {
        case .one:
            repeatOption = .one
        case .all:
            repeatOption = .all
        default:
            repeatOption = .none
        }
    }

    private func syncNowPlayingFromSystem() {
        guard !isDemoMode, !isTransitioningPlayback, pendingMoodPlayWorkItem == nil else { return }
        guard let item = player.nowPlayingItem else { return }
        let track = PodTrack(mediaItem: item)
        currentTrack = track
        duration = item.playbackDuration
        if pendingSeekTime != nil {
            applyPendingSeekIfNeeded()
        } else if !shouldRestartFromBeginning && !isFastSeeking {
            let t = player.currentPlaybackTime
            currentTime = (t.isFinite && t >= 0) ? t : 0
        }
        let idx = player.indexOfNowPlayingItem
        if idx != NSNotFound {
            currentQueueIndex = idx
        } else if let foundIdx = currentQueue.firstIndex(where: { $0.id == track.id }) {
            currentQueueIndex = foundIdx
        } else {
            currentQueueIndex = 0
        }
        refillMoodChannelQueueIfNeeded()
        refreshMoodTimeSlotIfNeeded()
    }

    private func syncPlaybackStateFromSystem() {
        guard !isDemoMode else { return }
        let previousState = lastObservedSystemPlaybackState
        let state = player.playbackState
        lastObservedSystemPlaybackState = state

        if state == .playing {
            isTransitioningPlayback = false
            isPlaying = true
            userExplicitlyPaused = false
            lastPlayingTimestamp = Date()
            clearPendingInterruptionResume()
            endInterruptionResumeBackgroundTask()
            keepAudioSessionAliveWhilePlaying()
            applyPendingSeekIfNeeded()
            return
        }

        // Stamp exact moment playback leaves `.playing` so `.paused` -> `.began` race protection
        // stays 100% accurate in background even with `progressTimer` paused for battery savings.
        if (previousState == .playing || isPlaying) && !userExplicitlyPaused {
            lastPlayingTimestamp = Date()
        }

        if state == .interrupted {
            markAudioInterruptedIfNeeded()
            isPlaying = false
            return
        }

        if previousState == .interrupted && wasPlayingBeforeInterruption {
            beginInterruptionResumeBackgroundTask()
            backgroundSleepKeeper.ensurePlayingIfNeeded()
            scheduleResumeAfterInterruption(delay: 0.40, remainingRechecks: 3)
        }

        guard !isTransitioningPlayback && pendingMoodPlayWorkItem == nil else { return }
        isPlaying = false
        if !wasPlayingBeforeInterruption {
            scheduleBackgroundKeeperStopIfIdle(delay: 3.0)
        }
    }
}
