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

/// Exact 10-channel order matching the classic 10-dot channel rail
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

    static let coreMoodKinds: [MyMoodChannelKind] = [
        .energetic, .relax, .upbeat, .mellow, .lounge, .emotional, .dance, .extreme
    ]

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

/// Metadata-based mood & time-of-day music channel analyzer (v2.1.1).
/// Strictly isolates keyword matching to sanitized track titles (excluding artist & album contamination),
/// strips movie/drama promotional brackets while extracting arrangement & OST hints, enforces English
/// word-boundary matching, applies cross-mood conflict & sad/heartbreak penalties, and uses per-channel
/// relative dominance with calibrated waterlevels (zero forced padding for Extreme).
enum MyMoodEngine {
    private struct PreparedTrack {
        let track: PodTrack
        let genre: String
        let genreWords: Set<String>
        let cleanTitle: String
        let titleWords: Set<String>
        let hash: UInt64

        let hasBalladTag: Bool
        let hasSoftArrangementTag: Bool
        let hasInstrumentalTag: Bool
        let hasChillRemixTag: Bool
        let hasClubRemixTag: Bool
        let hasDramaOrMovieTieIn: Bool
        let isSadTitle: Bool
        let isLullabyTitle: Bool
        let isHeavyGenre: Bool
        let isSoftRockGenre: Bool
        let isEnergeticRockGenre: Bool
        let isSkaGenre: Bool
        let isAcousticOrFolkGenre: Bool
        let isAmbientOrNewAgeGenre: Bool
        let isHighEnergyElectronicGenre: Bool
        let isHipHopOrRapGenre: Bool
        let isAnimeGenre: Bool
        let isVocalPopGenre: Bool
        let isCantoOrMandoGenre: Bool
        let isSoundtrackGenre: Bool
    }

    // MARK: - Public Entry Points

    static func analyze(songs: [PodTrack], now: Date = Date()) -> [MyMoodChannel] {
        let slot = MyMoodTimeSlot.current(date: now)
        guard !songs.isEmpty else {
            return MyMoodChannelKind.allCases.map { MyMoodChannel(kind: $0, timeSlot: slot, tracks: []) }
        }

        let prepared = prepareTracks(songs)
        let coreScores = computeCoreMoodScoreMatrix(prepared: prepared)

        return MyMoodChannelKind.allCases.map { kind in
            buildChannel(
                kind: kind,
                timeSlot: slot,
                songs: songs,
                prepared: prepared,
                coreScores: coreScores
            )
        }
    }

    /// Ultra-fast recomputation of ONLY the dynamic time-of-day channel (slot 0) when crossing a time boundary
    /// (e.g. Morning -> Daytime -> Evening -> Night -> Midnight) without re-analyzing the other 9 channels.
    static func buildTimeOfDayChannel(songs: [PodTrack], timeSlot: MyMoodTimeSlot) -> MyMoodChannel {
        guard !songs.isEmpty else {
            return MyMoodChannel(kind: .timeOfDay, timeSlot: timeSlot, tracks: [])
        }
        let prepared = prepareTracks(songs)
        let coreScores = computeCoreMoodScoreMatrix(prepared: prepared)
        return buildChannel(
            kind: .timeOfDay,
            timeSlot: timeSlot,
            songs: songs,
            prepared: prepared,
            coreScores: coreScores
        )
    }

    // MARK: - Title Sanitization & Feature Extraction (P0 Field Isolation)

    private static let bracketRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: #"\([^()]*\)|（[^（）]*）|\[[^\[\]]*\]|【[^【】]*】"#,
        options: []
    )

    private static let quotedWorkRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: #"《[^《》]*》|〈[^〈〉]*〉"#,
        options: []
    )

    private static let promoBracketIndicators: [String] = [
        "主題曲", "主题曲", "宣傳曲", "宣传曲", "插曲", "片尾曲", "片頭曲", "片头曲",
        "電影", "电影", "劇集", "剧集", "電視", "电视", "劇", "剧",
        "ost", "remaster", "feat", "ft.", "tv size", "tv-size", "movie", "drama",
        "version", "ver.", "live", "single", "deluxe", "bonus", "edition", "from ",
        "國", "粵", "国", "粤", "廣東", "國語", "粵語", "日文", "中文", "原聲", "原声"
    ]

    private static let dramaTieInIndicators: [String] = [
        "主題曲", "主题曲", "插曲", "片尾曲", "宣傳曲", "宣传曲",
        "電影", "电影", "劇集", "剧集", "電視劇", "电视剧", "drama", "movie"
    ]

    private static let openingExcludeIndicators: [String] = [
        "片頭曲", "片头曲", "opening", " op"
    ]

    private static let sadCJKKeywords: [String] = [
        "分手", "失戀", "失恋", "悲傷", "悲伤", "心碎", "哭", "淚", "泪", "痛",
        "告別", "告别", "孤單", "孤单", "寂寞", "遺憾", "遗憾", "傷心", "伤心",
        "無奈", "无奈", "絕望", "绝望", "眼淚", "眼泪", "心痛", "後悔", "后悔",
        "放手", "錯過", "错过", "難過", "难过", "背叛", "分離", "分离", "受傷", "受伤",
        "戀無可戀", "恋无可恋", "愛錯", "爱错",
        "悲しみ", "さよなら", "サヨナラ", "別れ", "切ない", "孤独", "泣い", "泣く", "痛い", "壊れ"
    ]

    private static let sadEnglishWords: Set<String> = [
        "sad", "cry", "crying", "tear", "tears", "heartbreak", "heartbroken",
        "goodbye", "alone", "lonely", "pain", "broken", "sorry", "regret",
        "farewell", "hurt", "sorrow", "grief", "tragic", "melancholy"
    ]

    private static func prepareTracks(_ songs: [PodTrack]) -> [PreparedTrack] {
        songs.map { track in
            let rawTitleLower = track.title.lowercased()
            let rawTitleWords = tokenizeASCIIWords(rawTitleLower)
            let genreLower = track.genre.lowercased()
            let genreWords = tokenizeASCIIWords(genreLower)

            // 1. Inspect bracketed segments for arrangement tags & drama/movie tie-in hints BEFORE stripping
            let nsTitle = track.title as NSString
            let fullRange = NSRange(location: 0, length: nsTitle.length)
            let bracketMatches = bracketRegex?.matches(in: track.title, options: [], range: fullRange) ?? []

            var hasDramaOrMovieTieIn = false
            var strippedTitle = track.title

            for match in bracketMatches.reversed() {
                let seg = nsTitle.substring(with: match.range)
                let segLower = seg.lowercased()

                let isOpening = matchesAnySubstring(segLower, openingExcludeIndicators)
                if !isOpening && matchesAnySubstring(segLower, dramaTieInIndicators) {
                    hasDramaOrMovieTieIn = true
                }

                let isPromoOrMeta = matchesAnySubstring(segLower, promoBracketIndicators)
                    || seg.contains("《") || seg.contains("〈")
                if isPromoOrMeta {
                    if let swiftRange = Range(match.range, in: strippedTitle) {
                        strippedTitle.removeSubrange(swiftRange)
                    }
                }
            }

            let nsStripped = strippedTitle as NSString
            let workMatches = quotedWorkRegex?.matches(
                in: strippedTitle,
                options: [],
                range: NSRange(location: 0, length: nsStripped.length)
            ) ?? []
            for match in workMatches.reversed() {
                if let swiftRange = Range(match.range, in: strippedTitle) {
                    strippedTitle.removeSubrange(swiftRange)
                }
            }

            let cleanTitle = strippedTitle
                .trimmingCharacters(in: .whitespacesAndNewlines)
                .lowercased()
            let titleWords = tokenizeASCIIWords(cleanTitle)

            // 2. Whitelisted arrangement tags (checked on full raw title so "-Yui Ballade" & "(Re-echoed...)" are caught)
            let hasBalladTag = !rawTitleWords.isDisjoint(with: ["ballad", "ballade"])
                || matchesAnySubstring(rawTitleLower, ["抒情版", "慢板"])

            let hasSoftArrangementTag = !rawTitleWords.isDisjoint(with: [
                "acoustic", "unplugged", "piano", "strings", "lullaby", "bossa", "orchestra"
            ]) || matchesAnySubstring(rawTitleLower, [
                "不插電", "不插电", "鋼琴", "钢琴", "木吉他", "純鋼琴", "オルゴール", "ピアノ", "アコースティック"
            ])

            let hasInstrumentalTag = !rawTitleWords.isDisjoint(with: ["instrumental", "inst"])
                || matchesAnySubstring(rawTitleLower, ["off vocal", "純音樂", "纯音乐", "配樂", "配乐"])

            let hasChillRemixTag = matchesAnySubstring(rawTitleLower, [
                "re-echoed", "lo-fi", "lofi", "chillout", "chill mix", "downtempo",
                "ambient mix", "bossa mix", "dub mix", "lounge mix", "acoustic mix"
            ])

            let hasClubRemixTag = matchesAnySubstring(rawTitleLower, [
                "club mix", "dance mix", "edm", "eurobeat", "hardcore",
                "trance mix", "house mix", "dj mix", "extended mix", "club remix"
            ]) || (rawTitleWords.contains("remix") && !hasChillRemixTag && !hasSoftArrangementTag && !hasBalladTag)

            // 3. Sad / heartbreak & lullaby detection strictly on cleanTitle
            let isSadTitle = matchesAnySubstring(cleanTitle, sadCJKKeywords)
                || !titleWords.isDisjoint(with: sadEnglishWords)

            let isLullabyTitle = !titleWords.isDisjoint(with: ["twinkle", "lullaby", "berceuse", "slumber"])
                || matchesAnySubstring(cleanTitle, ["搖籃曲", "摇篮曲", "催眠曲", "子守唄", "小星星"])

            // 4. Genre classification flags (strict separation of Soft Rock, Hip-Hop, New Age, and Heavy subgenres)
            let isHeavyGenre = matchesAnySubstring(genreLower, [
                "metal", "hard rock", "punk", "pop-punk", "pop punk", "post-hardcore",
                "nu-metal", "heavy", "industrial", "grunge", "screamo", "hardcore", "dubstep",
                "重金屬", "重金属", "龐克", "朋克", "硬搖滾", "硬摇滚"
            ])

            let isSoftRockGenre = matchesAnySubstring(genreLower, [
                "soft rock", "folk rock", "adult contemporary", "輕搖滾", "轻摇滚"
            ])

            let isEnergeticRockGenre = !isSoftRockGenre && matchesAnySubstring(genreLower, [
                "rock", "punk", "j-rock", "indie rock", "alt-rock", "alternative", "搖滾", "摇滚"
            ])

            let isSkaGenre = genreWords.contains("ska")
                || matchesAnySubstring(genreLower, ["ska-punk", "ska punk", "斯卡"])

            let isAcousticOrFolkGenre = matchesAnySubstring(genreLower, [
                "acoustic", "folk", "easy listening", "singer/songwriter", "singer-songwriter",
                "bossa", "輕音樂", "轻音乐", "民謠", "民谣"
            ])

            let isAmbientOrNewAgeGenre = matchesAnySubstring(genreLower, [
                "new age", "ambient", "meditation", "relaxation", "healing", "classical",
                "chamber", "solo piano", "新世紀", "新世纪", "環境音樂", "古典"
            ])

            let isHipHopOrRapGenre = matchesAnySubstring(genreLower, [
                "hip-hop", "hip hop", "rap", "trap", "gangsta", "嘻哈", "饒舌", "饶舌"
            ])

            // Pure Dance / Electronic / Club genres (Hip-Hop / Rap excluded so pure rap doesn't flood Dance)
            let isHighEnergyElectronicGenre = matchesAnySubstring(genreLower, [
                "dance", "electronic", "edm", "house", "techno", "trance", "club",
                "synthpop", "electropop", "disco", "funk", "舞曲", "電子", "电子"
            ]) && !isHipHopOrRapGenre
                && !matchesAnySubstring(genreLower, ["downtempo", "chill", "ambient", "lounge", "trip-hop"])

            let isAnimeGenre = matchesAnySubstring(genreLower, ["anime", "vocaloid", "動漫", "动漫"])

            let isCantoOrMandoGenre = matchesAnySubstring(genreLower, [
                "mandopop", "cantopop", "c-pop", "chinese", "國語", "国语", "華語", "华语", "粵語", "粤语"
            ])

            let isVocalPopGenre = isCantoOrMandoGenre
                || matchesAnySubstring(genreLower, ["j-pop", "k-pop", "kayokyoku", "流行"])
                || genreWords.contains("pop")

            let isSoundtrackGenre = matchesAnySubstring(genreLower, [
                "soundtrack", "score", "原聲", "原声"
            ])

            return PreparedTrack(
                track: track,
                genre: genreLower,
                genreWords: genreWords,
                cleanTitle: cleanTitle,
                titleWords: titleWords,
                hash: stableHash(track.id),
                hasBalladTag: hasBalladTag,
                hasSoftArrangementTag: hasSoftArrangementTag,
                hasInstrumentalTag: hasInstrumentalTag,
                hasChillRemixTag: hasChillRemixTag,
                hasClubRemixTag: hasClubRemixTag,
                hasDramaOrMovieTieIn: hasDramaOrMovieTieIn,
                isSadTitle: isSadTitle,
                isLullabyTitle: isLullabyTitle,
                isHeavyGenre: isHeavyGenre,
                isSoftRockGenre: isSoftRockGenre,
                isEnergeticRockGenre: isEnergeticRockGenre,
                isSkaGenre: isSkaGenre,
                isAcousticOrFolkGenre: isAcousticOrFolkGenre,
                isAmbientOrNewAgeGenre: isAmbientOrNewAgeGenre,
                isHighEnergyElectronicGenre: isHighEnergyElectronicGenre,
                isHipHopOrRapGenre: isHipHopOrRapGenre,
                isAnimeGenre: isAnimeGenre,
                isVocalPopGenre: isVocalPopGenre,
                isCantoOrMandoGenre: isCantoOrMandoGenre,
                isSoundtrackGenre: isSoundtrackGenre
            )
        }
    }

    // MARK: - Core Matrix & Relative Dominance Selection (P1 Waterlevel Control)

    private static func computeCoreMoodScoreMatrix(
        prepared: [PreparedTrack]
    ) -> [[MyMoodChannelKind: Int]] {
        prepared.map { item in
            var dict: [MyMoodChannelKind: Int] = [:]
            for kind in MyMoodChannelKind.coreMoodKinds {
                dict[kind] = scoreCoreMood(item, kind: kind)
            }
            return dict
        }
    }

    private static func buildChannel(
        kind: MyMoodChannelKind,
        timeSlot: MyMoodTimeSlot,
        songs: [PodTrack],
        prepared: [PreparedTrack],
        coreScores: [[MyMoodChannelKind: Int]]
    ) -> MyMoodChannel {
        if kind == .allShuffle {
            return MyMoodChannel(kind: .allShuffle, timeSlot: timeSlot, tracks: songs.shuffled())
        }

        let total = songs.count
        let isTinyLibrary = (total <= 20)

        // Calibrated waterlevels per channel (quality-first; zero forced padding for Extreme)
        let (minScore, maxRatio, softMinCount, dominanceMargin): (Int, Double, Int, Int) = {
            switch kind {
            case .extreme:
                // Benchmark: ~5.7% of library — strictly quality-first, zero forced padding
                return (5, 0.08, 0, 1)
            case .dance:
                return (4, 0.12, isTinyLibrary ? 1 : 6, 2)
            case .lounge:
                return (4, 0.10, isTinyLibrary ? 1 : 6, 2)
            case .relax:
                return (4, 0.11, isTinyLibrary ? 1 : 6, 2)
            case .mellow:
                // Tighter margin (1) so dramatic belters stay cleanly in Emotional rather than spilling into Mellow
                return (4, 0.12, isTinyLibrary ? 1 : 6, 1)
            case .upbeat:
                return (4, 0.13, isTinyLibrary ? 1 : 8, 2)
            case .energetic:
                return (4, 0.14, isTinyLibrary ? 1 : 8, 2)
            case .emotional:
                return (4, 0.16, isTinyLibrary ? 1 : 10, 2)
            case .timeOfDay:
                return (3, 0.14, isTinyLibrary ? 2 : 10, 99)
            case .allShuffle:
                return (0, 1.0, total, 99)
            }
        }()

        let targetMax = isTinyLibrary ? total : min(total, max(24, Int(Double(total) * maxRatio)))

        var candidates: [(track: PodTrack, score: Int, passesDominance: Bool, tie: UInt64)] = []
        candidates.reserveCapacity(prepared.count)

        for idx in prepared.indices {
            let item = prepared[idx]
            let tie = item.hash ^ UInt64((kind.rawValue + 1) * 2654435761)

            if kind == .timeOfDay {
                let s = scoreTimeOfDay(item, slot: timeSlot, core: coreScores[idx])
                candidates.append((item.track, s, true, tie))
            } else {
                let scores = coreScores[idx]
                let s = scores[kind] ?? 0
                let bestScore = scores.values.max() ?? 0
                let passesDominance = (s >= bestScore - dominanceMargin)
                candidates.append((item.track, s, passesDominance, tie))
            }
        }

        candidates.sort {
            if $0.score != $1.score { return $0.score > $1.score }
            return $0.tie < $1.tie
        }

        let qualified = candidates.filter { $0.score >= minScore && $0.passesDominance }
        let picked: [PodTrack]
        if qualified.count >= softMinCount || softMinCount == 0 {
            picked = Array(qualified.prefix(targetMax)).map { $0.track }
        } else {
            let fallback = candidates.filter { $0.score >= 2 }
            if fallback.count >= softMinCount {
                picked = Array(fallback.prefix(softMinCount)).map { $0.track }
            } else {
                picked = fallback.map { $0.track }
            }
        }

        return MyMoodChannel(kind: kind, timeSlot: timeSlot, tracks: picked)
    }

    // MARK: - Core 8 Mood Scoring Rules (v2.1.1)

    private static func scoreCoreMood(_ item: PreparedTrack, kind: MyMoodChannelKind) -> Int {
        let track = item.track
        let genre = item.genre
        let title = item.cleanTitle
        let words = item.titleWords
        let dur = track.duration

        switch kind {
        case .energetic:
            var s = 0
            if track.bpm >= 124 { s += 5 }
            else if track.bpm > 0 && track.bpm <= 92 { s -= 4 }

            // Specific energetic genres (Soft Rock & generic Pop/Cantopop/Mandopop do NOT auto-qualify)
            if item.isAnimeGenre { s += 3 }
            else if item.isEnergeticRockGenre { s += 3 }
            else if item.isHighEnergyElectronicGenre { s += 2 }
            else if matchesAnySubstring(genre, ["j-pop", "k-pop"]) { s += 1 }

            // Clean energetic title cues (removed bare "star", "活", "飛"; moved "shine" here from Upbeat)
            if !words.isDisjoint(with: [
                "run", "running", "jump", "fire", "flame", "power", "hero", "rise", "spark",
                "rush", "dash", "fly", "flying", "wings", "brave", "shine", "bright", "victory",
                "blaze", "ignition", "overdrive", "limit", "alive", "go", "fight", "sirius"
            ]) || matchesAnySubstring(title, [
                "衝", "冲", "燃", "熱血", "热血", "閃耀", "闪耀", "流星", "疾走", "起飛", "起飞",
                "冒險", "冒险", "勇氣", "勇气", "夢想", "梦想", "未來", "未来", "希望", "奇蹟", "奇迹",
                "ハイ", "ダッシュ", "スタート", "シャイン", "ブレイブ", "ファイト", "駆け"
            ]) {
                s += 3
            }

            // Standard anisong / energetic-rock push bonus ONLY for non-soft Anime/Rock
            if (item.isAnimeGenre || item.isEnergeticRockGenre)
                && dur >= 180 && dur <= 275
                && !item.hasBalladTag && !item.hasSoftArrangementTag {
                s += 1
            }

            // Cross-mood penalties
            if item.isSadTitle { s -= 6 }
            if item.isLullabyTitle { s -= 7 }
            if item.isSoftRockGenre { s -= 4 }
            if item.hasBalladTag || item.hasSoftArrangementTag || item.isAcousticOrFolkGenre || item.isAmbientOrNewAgeGenre { s -= 6 }
            if item.hasDramaOrMovieTieIn && item.isCantoOrMandoGenre { s -= 4 }
            if title.contains("...") || title.contains("…") { s -= 2 }
            return s

        case .relax:
            var s = 0
            if track.bpm > 0 && track.bpm <= 96 { s += 4 }
            else if track.bpm >= 126 { s -= 4 }

            // Daytime breezy/acoustic/folk/easy-listening belongs in Relax;
            // New Age / Solo Piano / Classical routes primarily to Mellow + Midnight instead.
            if item.isAcousticOrFolkGenre { s += 5 }
            else if matchesAnySubstring(genre, ["chill", "indie folk", "surf"]) { s += 4 }
            else if item.isAmbientOrNewAgeGenre { s += 2 }
            else if item.isSoftRockGenre { s += 2 }
            else if item.isSoundtrackGenre && !item.hasDramaOrMovieTieIn && dur >= 145 && dur <= 240 { s += 2 }

            if item.hasSoftArrangementTag { s += 3 }
            if item.hasInstrumentalTag && dur >= 150 && !item.isAmbientOrNewAgeGenre { s += 2 }

            // Clean relaxing title cues (removed bare "海")
            if !words.isDisjoint(with: [
                "breeze", "morning", "sunday", "coffee", "tea", "forest", "meadow", "calm",
                "peace", "peaceful", "rest", "lazy", "gentle", "sunny", "sunshine", "warm",
                "garden", "cloud", "clouds", "hug", "walk", "stroll", "afternoon", "holiday"
            ]) || matchesAnySubstring(title, [
                "微風", "微风", "清風", "清风", "悠閒", "悠闲", "治癒", "治愈", "療癒", "疗愈",
                "森林", "午後", "午后", "陽光", "阳光", "晴朗", "散步", "咖啡", "早安", "田園", "田园",
                "假日", "安靜", "安静", "平靜", "平静", "そら", "風車", "ひだまり", "おだやか", "のんびり"
            ]) {
                s += 3
            }

            // Exclude short sparse/ambient interludes (< 2:15) from cozy Relax
            if (item.isAmbientOrNewAgeGenre || item.hasInstrumentalTag) && dur > 0 && dur < 135 {
                s -= 4
            }

            if item.isSadTitle { s -= 6 }
            if item.isHeavyGenre || item.isHighEnergyElectronicGenre || item.hasClubRemixTag || item.isHipHopOrRapGenre { s -= 6 }
            return s

        case .upbeat:
            var s = 0
            if track.bpm >= 110 && track.bpm <= 136 { s += 4 }
            else if track.bpm > 0 && track.bpm <= 88 { s -= 4 }

            if matchesAnySubstring(genre, ["disco", "funk", "bubblegum", "surf"]) { s += 4 }
            else if item.isSkaGenre && dur > 170 { s += 3 }
            else if item.isAnimeGenre { s += 2 }
            else if matchesAnySubstring(genre, ["k-pop", "j-pop"]) || item.isVocalPopGenre { s += 1 }

            // Joyful, playful, bright cues
            // Removed "好き", "幸福", "shine", "逢えたら", "愛", "愛情", "約會", "樂" to prevent ballad false positives!
            if !words.isDisjoint(with: [
                "happy", "smile", "smiling", "summer", "sweet", "fun", "party", "sunny",
                "kiss", "lucky", "cheer", "joy", "yay", "bounce", "candy", "sugar",
                "world", "mine", "colorful", "magic", "wonder", "hello", "dance"
            ]) || matchesAnySubstring(title, [
                "戀愛", "恋爱", "微笑", "開心", "开心", "快樂", "快乐", "歡樂", "欢乐",
                "夏天", "夏日", "甜蜜", "甜心", "晴天", "好運", "好运", "派對", "派对",
                "頻率", "频率", "可愛", "可爱", "俏皮",
                "ハッピー", "スマイル", "恋愛", "恋する", "カラフル", "シャララ", "ワクワク"
            ]) {
                s += 3
            }

            if matchesAnySubstring(title, ["頻率", "频率", "サーキュレーション", "ステップ"])
                || (words.contains("world") && words.contains("mine")) {
                s += 1
            }

            if item.isSadTitle { s -= 7 }
            if item.isLullabyTitle { s -= 6 }
            if item.hasBalladTag || item.hasSoftArrangementTag || item.isHeavyGenre || item.isAmbientOrNewAgeGenre { s -= 5 }
            if item.hasDramaOrMovieTieIn && item.isCantoOrMandoGenre { s -= 4 }
            return s

        case .mellow:
            var s = 0
            if track.bpm > 0 && track.bpm <= 92 { s += 5 }
            else if track.bpm >= 122 { s -= 5 }

            // Explicit arrangement & lullaby cues (protects 1:34 Ballade & Aimer's Twinkle Twinkle Little Star)
            if item.hasBalladTag { s += 5 }
            if item.hasSoftArrangementTag { s += 4 }
            if item.isLullabyTitle { s += 4 }

            // Soft / intimate / bedtime-piano genres (New Age & Classical route here for calm evening/bedtime vibe;
            // generic Mandopop/Cantopop & long-duration blanket auto-pass REMOVED to eliminate 169-track overflow!)
            if item.isAmbientOrNewAgeGenre {
                s += 4
            } else if matchesAnySubstring(genre, ["ballad", "acoustic", "folk", "singer", "chill", "soul", "r&b", "easy listening", "抒情", "藍調", "蓝调", "靈魂", "灵魂", "民謠", "民谣", "輕音樂", "轻音乐"]) {
                s += 3
            } else if item.isSoftRockGenre {
                s += 2
            } else if matchesAnySubstring(genre, ["j-pop", "indie", "pop"]) && !item.isAnimeGenre {
                s += 1
            }

            // Clean mellow title cues (no bare "夢" or "星")
            if !words.isDisjoint(with: [
                "soft", "softly", "slow", "slowly", "rain", "rainy", "showers", "moon", "moonlight",
                "sleep", "quiet", "winter", "snow", "whisper", "gentle", "autumn", "lullaby",
                "twinkle", "mist", "silver", "twilight", "hush", "still", "hug"
            ]) || matchesAnySubstring(title, [
                "細雨", "细雨", "小雨", "雨天", "下雨", "月光", "月亮", "輕聲", "轻声", "輕柔", "轻柔",
                "輕私語", "轻私语", "夜半", "私語", "私语", "溫柔", "温柔", "安靜", "安静", "靜靜", "静静",
                "微風", "微风", "白雪", "初雪", "飄雪", "飘雪", "雪花", "冬日", "冬季", "秋日",
                "晚安", "搖籃", "摇篮", "清風", "清风", "輕輕", "轻轻", "柔和",
                "モノクロ", "フリージア", "雪", "しずく", "静か", "やさしい"
            ]) {
                s += 3
            }

            // Modest tiebreaker (+1 only) for very long slow songs (>= 5:00) — never enough alone to push belters/anisongs in
            if dur >= 300 && !item.isHeavyGenre && !item.isEnergeticRockGenre && !item.isHighEnergyElectronicGenre && !item.isAnimeGenre {
                s += 1
            }

            // Exclude short sparse ambient interludes (< 2:15) like Kitaro's "無可有" (1:57), while preserving Ballade tags!
            if item.isAmbientOrNewAgeGenre && !item.hasBalladTag && !item.isLullabyTitle && dur > 0 && dur < 135 {
                s -= 4
            }

            // Penalize non-ballad Anime tracks of ANY length (blocks 5:07 fripSide anisongs!)
            if item.isAnimeGenre && !item.hasBalladTag && !item.hasSoftArrangementTag && !item.isLullabyTitle {
                s -= 2
            }

            if item.isHeavyGenre || item.isEnergeticRockGenre || item.isHighEnergyElectronicGenre || item.hasClubRemixTag || item.isHipHopOrRapGenre {
                s -= 6
            }
            return s

        case .lounge:
            var s = 0
            if track.bpm >= 80 && track.bpm <= 112 { s += 3 }
            else if track.bpm >= 126 { s -= 4 }

            if item.hasChillRemixTag { s += 5 }

            // Strictly lounge/jazz/bossa/downtempo genres — generic Electronic excluded
            if matchesAnySubstring(genre, [
                "jazz", "lounge", "bossa", "downtempo", "trip-hop", "chillout", "chill",
                "soul", "blues", "city pop", "neo-soul", "爵士", "沙發", "沙发", "巴薩", "都會"
            ]) {
                s += 5
            } else if (item.isSoundtrackGenre || item.hasInstrumentalTag)
                && !item.hasDramaOrMovieTieIn
                && (item.hasInstrumentalTag || (dur >= 120 && dur <= 210)) {
                // Only instrumental or BGM-length (2:00-3:30) soundtracks enter Lounge;
                // blocks full-length vocal anime songs tagged Soundtrack (e.g. 4:30+ EDs & insert songs)!
                s += 4
            } else if item.isCantoOrMandoGenre && !item.isSadTitle && !item.hasDramaOrMovieTieIn {
                s += 1
            }

            // Clean urban/chill lounge cues (no "東京", "tokyo", bare "夜", bare "night")
            if !words.isDisjoint(with: [
                "midnight", "cafe", "coffee", "bar", "neon", "velvet", "groove", "smooth",
                "lounge", "jazz", "bossa", "cocktail", "champagne", "bourbon", "whisky",
                "silk", "afterglow", "dim", "sofa", "vintage", "vinyl", "echo", "re-echoed"
            ]) || matchesAnySubstring(title, [
                "日夜", "都會", "都会", "咖啡", "爵士", "霓虹", "微醺", "慵懶", "慵懒", "沙發", "沙发",
                "深夜", "午夜", "紅酒", "红酒", "慢舞", "夜色", "微光", "迷離", "迷离", "漫步"
            ]) {
                s += 3
            }

            if item.isHighEnergyElectronicGenre || item.hasClubRemixTag || item.isHipHopOrRapGenre { s -= 5 }
            if item.isHeavyGenre || item.isAnimeGenre { s -= 6 }
            if item.isSadTitle { s -= 5 }
            if item.hasDramaOrMovieTieIn { s -= 5 }
            return s

        case .emotional:
            var s = 0
            if track.bpm > 0 && track.bpm <= 98 { s += 3 }
            else if track.bpm >= 132 { s -= 3 }

            if matchesAnySubstring(genre, ["ballad", "抒情"]) { s += 4 }
            else if item.isCantoOrMandoGenre { s += 2 }
            else if matchesAnySubstring(genre, ["singer", "c-pop", "j-pop", "soundtrack", "原聲帶", "原声带"]) { s += 1 }

            if item.hasDramaOrMovieTieIn && dur >= 195 {
                s += 3
            }

            if item.isSadTitle {
                s += 4
            }

            // Romantic & deep emotional cues ("愛", "愛情", "約會" converged here from Upbeat;
            // playful "戀愛/恋爱" excluded from bare "愛")
            let hasPlayfulLove = matchesAnySubstring(title, ["戀愛", "恋爱", "恋愛"])
            let hasBareLove = !hasPlayfulLove && matchesAnySubstring(title, ["愛", "爱"])
            if !words.isDisjoint(with: [
                "love", "loved", "lover", "heart", "miss", "missing", "memory", "memories",
                "forever", "promise", "destiny", "fate", "dreaming", "forgive", "wish",
                "angel", "devil", "heaven", "soul", "belong", "stay", "wait", "waiting"
            ]) || hasBareLove || matchesAnySubstring(title, [
                "愛情", "爱情", "約會", "约会", "深情", "思念", "想念", "回憶", "回忆",
                "永遠", "永远", "一個人", "一个人", "忘記", "忘记", "童話", "童话", "幸運", "幸运",
                "嫁給", "嫁给", "魔鬼", "天堂", "心事", "真心", "溫柔", "温柔", "曾經", "曾经",
                "眼眸", "承諾", "承诺", "等待", "守候", "依賴", "依赖", "牽手", "牵手", "擁抱", "拥抱",
                "緣分", "缘分", "相愛", "相爱", "恋人", "戀人", "愛した", "会いたい", "想い", "記憶", "永遠",
                "情歌", "喜歡你", "大好き", "好きで", "幸福了", "逢えたら"
            ]) {
                s += 3
            }

            if item.hasBalladTag { s += 2 }
            if dur >= 235 && (item.isCantoOrMandoGenre || item.hasDramaOrMovieTieIn || item.isSadTitle) {
                s += 1
            }

            if item.isHeavyGenre || item.hasClubRemixTag || item.isHipHopOrRapGenre { s -= 4 }
            if item.isAmbientOrNewAgeGenre || item.hasInstrumentalTag || item.isLullabyTitle { s -= 4 }
            return s

        case .dance:
            var s = 0
            // BPM alone (+3) now requires genre or dance cues to cross >= 4 (prevents mid-tempo pop ballads from slipping in)
            if track.bpm >= 116 && track.bpm <= 145 { s += 3 }
            else if track.bpm > 0 && track.bpm <= 96 { s -= 5 }

            // Pure Dance / Electronic / Club genres (Hip-Hop / Rap excluded)
            if item.isHighEnergyElectronicGenre { s += 5 }
            else if matchesAnySubstring(genre, ["r&b", "pop", "k-pop"]) && track.bpm >= 120 { s += 2 }

            if item.hasClubRemixTag { s += 4 }

            if !words.isDisjoint(with: [
                "dance", "dancing", "club", "beat", "beats", "remix", "dj", "boom", "disco",
                "groove", "party", "funk", "funky", "bass", "rhythm", "floor", "electro",
                "electric", "pulse", "move", "shake"
            ]) || matchesAnySubstring(title, [
                "舞曲", "熱舞", "热舞", "電音", "电音", "節奏", "节奏", "派對", "派对", "搖擺", "摇摆",
                "ダンス", "ビート", "パーティー", "リズム", "クラブ"
            ]) {
                s += 3
            }

            if item.isHipHopOrRapGenre { s -= 5 }
            if item.hasBalladTag || item.hasSoftArrangementTag || item.isAcousticOrFolkGenre || item.isAmbientOrNewAgeGenre { s -= 6 }
            if item.hasChillRemixTag { s -= 4 }
            if item.isSadTitle || item.isLullabyTitle { s -= 4 }
            return s

        case .extreme:
            // Quality-first Extreme rules (minScore = 5, zero forced padding, ~5-8% cap):
            // Includes Heavy/Metal/Hard Rock/Punk/Pop-Punk, fast short Ska-Punk (<= 2:50),
            // and energetic Rock paired with high BPM or intense title cues — while keeping Soft Rock & sad tracks out.
            var s = 0
            if track.bpm >= 145 { s += 4 }
            else if track.bpm >= 134 && (item.isHeavyGenre || item.isEnergeticRockGenre) { s += 4 }
            else if track.bpm > 0 && track.bpm < 110 { s -= 5 }

            if item.isHeavyGenre {
                s += 5
            } else if item.isSkaGenre && dur > 0 && dur <= 170 {
                // Fast short Ska-Punk tracks (e.g. ~2 min Ska-Punk)
                s += 5
            } else if item.isEnergeticRockGenre {
                // Generic Rock/Alternative stays at +1 alone (keeps calm guitar rock like Spring Thief out),
                // but qualifies (1 + 4 = 5) when combined with intense title cues or fast BPM!
                s += 1
            }

            if !words.isDisjoint(with: [
                "burn", "burning", "storm", "thunder", "rage", "kill", "killer", "war",
                "wild", "crazy", "loud", "scream", "screaming", "chaos", "fury", "riot",
                "inferno", "destroy", "destruction", "savage", "brutal", "monster", "beast",
                "hell", "doom", "blood", "metal", "punk", "crash", "smash", "overload", "slave"
            ]) || matchesAnySubstring(title, [
                "絶体絶命", "狂亂", "狂乱", "暴走", "憤怒", "愤怒", "燃燒", "燃烧", "轟鳴", "轰鸣",
                "爆裂", "激戰", "激战", "破滅", "破灭", "咆哮", "宣戰", "宣战", "毀滅", "毁灭",
                "レッド", "パージ", "ブラッド", "カオス", "デス"
            ]) {
                s += 4
            }

            if item.isSadTitle || item.isLullabyTitle { s -= 6 }
            if item.isSoftRockGenre { s -= 5 }
            if item.hasBalladTag || item.hasSoftArrangementTag || item.isAcousticOrFolkGenre || item.isAmbientOrNewAgeGenre { s -= 8 }
            if item.hasDramaOrMovieTieIn && item.isCantoOrMandoGenre { s -= 5 }
            return s

        case .timeOfDay, .allShuffle:
            return 0
        }
    }

    // MARK: - Time-of-Day Channel Scoring

    private static func scoreTimeOfDay(
        _ item: PreparedTrack,
        slot: MyMoodTimeSlot,
        core: [MyMoodChannelKind: Int]
    ) -> Int {
        let title = item.cleanTitle
        let words = item.titleWords
        let relax = max(0, core[.relax] ?? 0)
        let upbeat = max(0, core[.upbeat] ?? 0)
        let energetic = max(0, core[.energetic] ?? 0)
        let lounge = max(0, core[.lounge] ?? 0)
        let mellow = max(0, core[.mellow] ?? 0)
        let emotional = max(0, core[.emotional] ?? 0)

        switch slot {
        case .morning:
            var s = (relax + upbeat) / 2
            if !words.isDisjoint(with: ["morning", "sunrise", "wake", "dawn", "sunshine", "coffee"])
                || matchesAnySubstring(title, ["早安", "早晨", "清晨", "晨光", "朝陽", "朝阳", "曙光", "朝"]) {
                s += 3
            }
            if item.isSadTitle || item.isHeavyGenre { s -= 5 }
            return s

        case .daytime:
            var s = (upbeat + energetic) / 2
            if !words.isDisjoint(with: ["day", "daytime", "sunny", "summer", "sky", "blue"])
                || matchesAnySubstring(title, ["白天", "晴天", "陽光", "阳光", "藍天", "蓝天", "夏日"]) {
                s += 2
            }
            if item.isSadTitle { s -= 4 }
            return s

        case .evening:
            var s = (lounge + mellow) / 2
            if !words.isDisjoint(with: ["sunset", "evening", "twilight", "dusk", "amber"])
                || matchesAnySubstring(title, ["黃昏", "黄昏", "傍晚", "夕陽", "夕阳", "日落", "暮色"]) {
                s += 3
            }
            if item.isHeavyGenre { s -= 4 }
            return s

        case .night:
            var s = (emotional + lounge) / 2
            if !words.isDisjoint(with: ["night", "moon", "moonlight", "starlight", "evening"])
                || matchesAnySubstring(title, ["夜晚", "夜色", "月光", "星空", "星夜", "今夜", "晚風", "晚风"]) {
                s += 3
            }
            return s

        case .midnight:
            var s = (mellow + relax) / 2
            if item.isAmbientOrNewAgeGenre && item.track.duration >= 135 {
                s += 2
            }
            if !words.isDisjoint(with: ["midnight", "sleep", "lullaby", "quiet", "silence", "whisper"])
                || matchesAnySubstring(title, ["午夜", "深夜", "半夜", "夜半", "失眠", "入睡", "晚安", "靜夜", "静夜"]) {
                s += 3
            }
            if item.isHeavyGenre || item.isHighEnergyElectronicGenre { s -= 5 }
            return s
        }
    }

    // MARK: - String & Hashing Helpers

    private static func tokenizeASCIIWords(_ text: String) -> Set<String> {
        var words = Set<String>()
        var current = ""
        for scalar in text.unicodeScalars {
            if (scalar.value >= 97 && scalar.value <= 122) || (scalar.value >= 48 && scalar.value <= 57) {
                current.unicodeScalars.append(scalar)
            } else if scalar.value == 45 && !current.isEmpty {
                words.insert(current)
                current.unicodeScalars.append(scalar)
            } else {
                if !current.isEmpty {
                    words.insert(current)
                    current.removeAll(keepingCapacity: true)
                }
            }
        }
        if !current.isEmpty {
            words.insert(current)
        }
        return words
    }

    private static func matchesAnySubstring(_ haystack: String, _ keywords: [String]) -> Bool {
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
