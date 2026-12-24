import Foundation

enum MyMoodTimeSlot: String, CaseIterable {
    case morning
    case daytime
    case evening
    case night
    case midnight

    static func current(date: Date = Date()) -> MyMoodTimeSlot {
        let hour = Calendar.current.component(.hour, from: date)
        switch hour {
        case 5..<10: return .morning      // 05:00 - 09:59
        case 10..<16: return .daytime     // 10:00 - 15:59
        case 16..<19: return .evening     // 16:00 - 18:59
        case 19..<24: return .night       // 19:00 - 23:59
        default: return .midnight         // 00:00 - 04:59
        }
    }

    var l10nKey: L10nKey {
        switch self {
        case .morning: return .moodMorning
        case .daytime: return .moodDaytime
        case .evening: return .moodEvening
        case .night: return .moodNight
        case .midnight: return .moodMidnight
        }
    }
}

/// Exact 10-channel order matching the classic NWZ-E453 10-dot channel rail
enum MyMoodChannelKind: Int, CaseIterable, Identifiable {
    case timeOfDay = 0
    case allShuffle = 1
    case energetic = 2
    case relax = 3
    case upbeat = 4
    case mellow = 5
    case lounge = 6
    case emotional = 7
    case dance = 8
    case extreme = 9

    var id: Int { rawValue }

    func localizedTitle(_ lang: AppLanguage, timeSlot: MyMoodTimeSlot = .current()) -> String {
        switch self {
        case .timeOfDay: return L10n.t(timeSlot.l10nKey, lang)
        case .allShuffle: return L10n.t(.moodAllShuffle, lang)
        case .energetic: return L10n.t(.moodEnergetic, lang)
        case .relax: return L10n.t(.moodRelax, lang)
        case .upbeat: return L10n.t(.moodUpbeat, lang)
        case .mellow: return L10n.t(.moodMellow, lang)
        case .lounge: return L10n.t(.moodLounge, lang)
        case .emotional: return L10n.t(.moodEmotional, lang)
        case .dance: return L10n.t(.moodDance, lang)
        case .extreme: return L10n.t(.moodExtreme, lang)
        }
    }
}

struct MyMoodChannel: Identifiable {
    let kind: MyMoodChannelKind
    let timeSlot: MyMoodTimeSlot
    let tracks: [PodTrack]

    var id: Int { kind.rawValue }

    func title(_ lang: AppLanguage) -> String {
        kind.localizedTitle(lang, timeSlot: timeSlot)
    }
}

/// Metadata-based mood & time-of-day music channel analyzer for Apple Music & Demo libraries.
enum MyMoodEngine {
    private struct PreparedTrack {
        let track: PodTrack
        let genre: String
        let text: String
        let hash: UInt64
    }

    static func analyze(songs: [PodTrack], now: Date = Date()) -> [MyMoodChannel] {
        let slot = MyMoodTimeSlot.current(date: now)
        guard !songs.isEmpty else {
            return MyMoodChannelKind.allCases.map { MyMoodChannel(kind: $0, timeSlot: slot, tracks: []) }
        }

        let prepared = prepareTracks(songs)
        return MyMoodChannelKind.allCases.map { kind in
            buildChannel(kind: kind, timeSlot: slot, songs: songs, prepared: prepared)
        }
    }

    /// Ultra-fast recomputation of ONLY the dynamic time-of-day channel (slot 0) when crossing a time boundary
    /// (e.g. Morning -> Daytime -> Evening -> Night -> Midnight) without re-analyzing the other 9 channels.
    static func buildTimeOfDayChannel(songs: [PodTrack], timeSlot: MyMoodTimeSlot) -> MyMoodChannel {
        guard !songs.isEmpty else {
            return MyMoodChannel(kind: .timeOfDay, timeSlot: timeSlot, tracks: [])
        }
        let prepared = prepareTracks(songs)
        return buildChannel(kind: .timeOfDay, timeSlot: timeSlot, songs: songs, prepared: prepared)
    }

    private static func prepareTracks(_ songs: [PodTrack]) -> [PreparedTrack] {
        songs.map { track in
            let g = track.genre.lowercased()
            let t = "\(track.title) \(track.artist) \(track.album)".lowercased()
            let h = stableHash(track.id)
            return PreparedTrack(track: track, genre: g, text: t, hash: h)
        }
    }

    private static func buildChannel(
        kind: MyMoodChannelKind,
        timeSlot: MyMoodTimeSlot,
        songs: [PodTrack],
        prepared: [PreparedTrack]
    ) -> MyMoodChannel {
        if kind == .allShuffle {
            return MyMoodChannel(kind: .allShuffle, timeSlot: timeSlot, tracks: songs.shuffled())
        }

        let targetMin = min(songs.count, max(12, songs.count / 14))
        let targetMax = min(songs.count, max(35, songs.count / 5))

        var scored: [(track: PodTrack, score: Int, tie: UInt64)] = prepared.map { item in
            let s = scoreTrack(item.track, genre: item.genre, text: item.text, kind: kind, timeSlot: timeSlot, hash: item.hash)
            let tie = item.hash ^ UInt64((kind.rawValue + 1) * 2654435761)
            return (item.track, s, tie)
        }

        scored.sort {
            if $0.score != $1.score { return $0.score > $1.score }
            return $0.tie < $1.tie
        }

        let strongMatches = scored.filter { $0.score >= 3 }
        let picked: [PodTrack]
        if strongMatches.count >= targetMin {
            picked = Array(strongMatches.prefix(targetMax)).map { $0.track }
        } else {
            picked = Array(scored.prefix(targetMin)).map { $0.track }
        }

        return MyMoodChannel(kind: kind, timeSlot: timeSlot, tracks: picked)
    }

    private static func scoreTrack(
        _ track: PodTrack,
        genre: String,
        text: String,
        kind: MyMoodChannelKind,
        timeSlot: MyMoodTimeSlot,
        hash: UInt64
    ) -> Int {
        switch kind {
        case .timeOfDay:
            return scoreForTimeSlot(track, genre: genre, text: text, slot: timeSlot, hash: hash)

        case .allShuffle:
            return 10

        case .energetic:
            var s = 0
            if track.bpm >= 122 { s += 5 }
            if matchesAny(genre, ["rock", "j-pop", "k-pop", "anime", "pop", "punk", "electronic", "indie", "soundtrack", "搖滾", "流行", "動漫"]) { s += 3 }
            if matchesAny(text, ["run", "jump", "go", "fire", "fly", "power", "world", "star", "dream", "live", "mix", "衝", "飛", "光", "熱", "燃", "ハイ", "ワールド", "ダッシュ"]) { s += 3 }
            if track.duration > 150 && track.duration < 255 { s += 1 }
            return s

        case .relax:
            var s = 0
            if track.bpm > 0 && track.bpm <= 96 { s += 4 }
            if matchesAny(genre, ["acoustic", "folk", "easy", "new age", "classical", "instrumental", "ambient", "chill", "singer", "輕音樂", "古典", "民謠", "原聲"]) { s += 5 }
            if matchesAny(text, ["breeze", "morning", "sunday", "sea", "ocean", "sky", "wind", "forest", "sun", "tea", "coffee", "rest", "calm", "風", "海", "晴", "空", "森", "微風", "悠閒", "治癒", "癒", "そら", "風"]) { s += 3 }
            if track.duration >= 210 { s += 1 }
            return s

        case .upbeat:
            var s = 0
            if track.bpm >= 110 && track.bpm <= 135 { s += 4 }
            if matchesAny(genre, ["pop", "j-pop", "k-pop", "anime", "disco", "funk", "mandopop", "cantopop", "流行", "華語", "國語"]) { s += 3 }
            if matchesAny(text, ["happy", "smile", "summer", "love", "sweet", "fun", "party", "sunny", "kiss", "lucky", "喜歡", "愛", "笑", "夏", "甜", "快樂", "晴天", "好き", "ハッピー", "恋"]) { s += 4 }
            return s

        case .mellow:
            var s = 0
            if track.bpm > 0 && track.bpm <= 92 { s += 5 }
            if matchesAny(genre, ["r&b", "soul", "indie", "acoustic", "singer", "ballad", "chill", "folk", "抒情", "藍調", "靈魂"]) { s += 4 }
            if matchesAny(text, ["soft", "slow", "rain", "moon", "dream", "sleep", "quiet", "night", "winter", "snow", "雨", "月", "夢", "輕", "柔", "靜", "雪", "微", "モノクロ", "フリージア", "星"]) { s += 4 }
            if track.duration >= 230 { s += 1 }
            return s

        case .lounge:
            var s = 0
            if track.bpm >= 82 && track.bpm <= 112 { s += 3 }
            if matchesAny(genre, ["jazz", "lounge", "bossa", "soul", "blues", "chill", "soundtrack", "electronic", "instrumental", "city", "爵士", "輕音樂", "沙發"]) { s += 6 }
            if matchesAny(text, ["midnight", "city", "tokyo", "drive", "cafe", "bar", "neon", "night", "blue", "velvet", "groove", "smooth", "夜", "都會", "咖啡", "爵士", "霓虹", "東京"]) { s += 4 }
            return s

        case .emotional:
            var s = 0
            if track.bpm > 0 && track.bpm <= 98 { s += 3 }
            if matchesAny(genre, ["ballad", "mandopop", "cantopop", "c-pop", "soundtrack", "singer", "國語", "華語", "粵語", "抒情", "原聲帶"]) { s += 4 }
            if matchesAny(text, ["love", "heart", "tear", "cry", "goodbye", "miss", "memory", "forever", "alone", "pain", "ost", "theme", "情", "愛", "傷", "痛", "淚", "想念", "一個人", "別", "忘", "主題曲", "插曲", "片尾", "劇集", "童話", "心", "遺憾", "寂寞", "切ない", "涙"]) { s += 5 }
            if track.duration >= 235 { s += 1 }
            return s

        case .dance:
            var s = 0
            if track.bpm >= 116 && track.bpm <= 140 { s += 5 }
            if matchesAny(genre, ["dance", "electronic", "edm", "house", "hip-hop", "hip hop", "rap", "r&b", "club", "techno", "trance", "synth", "舞曲", "電子", "嘻哈", "饒舌"]) { s += 6 }
            if matchesAny(text, ["dance", "club", "beat", "remix", "dj", "boom", "disco", "groove", "party", "funk", "bass", "night", "舞", "電音", "節奏", "派對", "ダンス", "ビート"]) { s += 4 }
            return s

        case .extreme:
            var s = 0
            if track.bpm >= 136 { s += 6 }
            if matchesAny(genre, ["metal", "hard rock", "rock", "punk", "alternative", "industrial", "dubstep", "重金屬", "搖滾", "另類"]) { s += 5 }
            if matchesAny(text, ["fire", "burn", "storm", "thunder", "rage", "kill", "war", "wild", "crazy", "rock", "loud", "break", "edge", "絶体絶命", "狂", "怒", "燃", "戰", "爆", "烈", "轟", "レッド", "パージ", "ブラック"]) { s += 4 }
            return s
        }
    }

    private static func scoreForTimeSlot(
        _ track: PodTrack,
        genre: String,
        text: String,
        slot: MyMoodTimeSlot,
        hash: UInt64
    ) -> Int {
        switch slot {
        case .morning:
            return (scoreTrack(track, genre: genre, text: text, kind: .relax, timeSlot: slot, hash: hash)
                + scoreTrack(track, genre: genre, text: text, kind: .upbeat, timeSlot: slot, hash: hash)) / 2
                + (matchesAny(text, ["morning", "sun", "wake", "dawn", "早", "晨", "朝", "光"]) ? 4 : 0)
        case .daytime:
            return (scoreTrack(track, genre: genre, text: text, kind: .upbeat, timeSlot: slot, hash: hash)
                + scoreTrack(track, genre: genre, text: text, kind: .energetic, timeSlot: slot, hash: hash)) / 2
        case .evening:
            return (scoreTrack(track, genre: genre, text: text, kind: .lounge, timeSlot: slot, hash: hash)
                + scoreTrack(track, genre: genre, text: text, kind: .mellow, timeSlot: slot, hash: hash)) / 2
                + (matchesAny(text, ["sunset", "evening", "twilight", "黃昏", "夕", "暮"]) ? 4 : 0)
        case .night:
            return (scoreTrack(track, genre: genre, text: text, kind: .emotional, timeSlot: slot, hash: hash)
                + scoreTrack(track, genre: genre, text: text, kind: .lounge, timeSlot: slot, hash: hash)) / 2
                + (matchesAny(text, ["night", "moon", "star", "夜", "星", "月", "晚"]) ? 4 : 0)
        case .midnight:
            return (scoreTrack(track, genre: genre, text: text, kind: .mellow, timeSlot: slot, hash: hash)
                + scoreTrack(track, genre: genre, text: text, kind: .relax, timeSlot: slot, hash: hash)) / 2
                + (matchesAny(text, ["midnight", "sleep", "dream", "alone", "午夜", "深夜", "夢", "靜"]) ? 4 : 0)
        }
    }

    private static func matchesAny(_ haystack: String, _ keywords: [String]) -> Bool {
        for kw in keywords where haystack.contains(kw) {
            return true
        }
        return false
    }

    private static func stableHash(_ string: String) -> UInt64 {
        var h: UInt64 = 1469598103934665603
        for byte in string.utf8 {
            h ^= UInt64(byte)
            h = h &* 1099511628211
        }
        return h
    }
}
