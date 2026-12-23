import Foundation

enum AppLanguage: String, CaseIterable, Identifiable {
    case zhHant = "zh-Hant"
    case en = "en"
    case ja = "ja"
    case ko = "ko"
    case fr = "fr"
    case de = "de"
    case ru = "ru"
    case es = "es"

    var id: String { rawValue }

    /// Native display name shown in language menus regardless of current UI language
    var nativeName: String {
        switch self {
        case .zhHant: return "繁體中文"
        case .en: return "English"
        case .ja: return "日本語"
        case .ko: return "한국어"
        case .fr: return "Français"
        case .de: return "Deutsch"
        case .ru: return "Русский"
        case .es: return "Español"
        }
    }

    var shortCode: String {
        switch self {
        case .zhHant: return "中文"
        case .en: return "EN"
        case .ja: return "日本語"
        case .ko: return "한국어"
        case .fr: return "FR"
        case .de: return "DE"
        case .ru: return "RU"
        case .es: return "ES"
        }
    }

    static var systemDefault: AppLanguage {
        let preferred = Locale.preferredLanguages.first?.lowercased() ?? "en"
        if preferred.hasPrefix("zh") { return .zhHant }
        if preferred.hasPrefix("ja") { return .ja }
        if preferred.hasPrefix("ko") { return .ko }
        if preferred.hasPrefix("fr") { return .fr }
        if preferred.hasPrefix("de") { return .de }
        if preferred.hasPrefix("ru") { return .ru }
        if preferred.hasPrefix("es") { return .es }
        return .en
    }
}

enum L10nKey: String {
    // Mode Switcher & Top Bar
    case modeWheel
    case modeCassette
    case modePW463
    case libraryPillDemo
    case libraryPillMusic

    // Common Music & Navigation
    case music
    case playlists
    case artists
    case albums
    case songs
    case allSongs
    case shuffleSongs
    case switchPlayerMode
    case settings
    case nowPlaying
    case coverScroll
    case emptyItems
    case emptyTracks
    case emptyCoverTracks
    case notPlaying
    case selectSongHint
    case unknownSong
    case tracksCountSuffix
    case minutesSuffix
    case on
    case off
    case close
    case done

    // iPod / Classic Wheel specific
    case ipodChassis
    case ipodShuffle
    case ipodRepeat
    case ipodHaptics
    case ipodClickSound
    case ipodSleepTimer
    case ipodLanguage
    case ipodSyncMusic
    case ipodScrubbingHint
    case ipodPressCenterScrubHint

    // Chassis / Style Names
    case chassisSilver
    case chassisBlack
    case chassisRedBlack
    case walkmanBlueSilver
    case walkmanGunmetal
    case walkmanAmber
    case e463Blue
    case e463Black
    case e463Red

    // Shuffle & Repeat
    case shuffleOff
    case shuffleOn
    case repeatOff
    case repeatAll
    case repeatOne

    // Cassette Deck
    case cassetteNoTape
    case cassetteTapEjectHint
    case cassettePressEjectLoad
    case cassetteReady
    case cassetteEjectLabel
    case cassetteLibraryTitle
    case cassetteSearchPrompt
    case tabPlaylists
    case tabAlbums
    case tabArtists
    case tabSongs

    // PW-463 Home Grid & Screen
    case e463HomeMyMood
    case e463HomeEQ
    case e463HomeColor
    case e463HomeSleep
    case e463HintNowPlaying
    case e463FastRew
    case e463FastFF
    case e463CoverPressPlay
    case e463CoverHint
    case e463HomeFooterDefault
    case e463HomeFooterEQ
    case e463HomeFooterColor
    case e463HomeFooterSleep
    case e463ArtistDefaultHint

    // MyMood Channels (10 channels + time-of-day variants + update)
    case myMoodTitle
    case myMoodUpdateChannels
    case myMoodAnalyzing
    case myMoodUpdated
    case moodMorning
    case moodDaytime
    case moodEvening
    case moodNight
    case moodMidnight
    case moodAllShuffle
    case moodEnergetic
    case moodRelax
    case moodUpbeat
    case moodMellow
    case moodLounge
    case moodEmotional
    case moodDance
    case moodExtreme
    case myMoodModeSwitchLocked

    // PW-463 OPTION Hierarchical Menu
    case optionTitle
    case optionEQ
    case optionColor
    case optionCoverSettings
    case optionCoverUnit
    case optionCoverStyle
    case optionCoverShowText
    case coverUnitSongs
    case coverUnitAlbums
    case coverStyleConveyor
    case coverStyleCascade
    case optionShuffle
    case optionRepeat
    case optionSleep
    case optionLanguage
    case optionFeedback
    case optionSyncMusic
    case optionNavHint
    case feedbackHaptics
    case feedbackClickSound
    case optionScreensaver
    case screensaverOff
    case screensaverClock
    case screensaverWave
    case screensaverWakeHint
    case optionLyrics
    case lyricsTitle
    case lyricsUnavailable
    case lyricsUnavailableDetail
    case lyricsScrollHint
    case ipodCoverFlow
    case ipodCoverFlowHint
    case ipodHoldLocked
    case cassetteShellTypeI
    case cassetteShellTypeII
    case cassetteShellTypeIV
    case cassetteShellClear
    case cassetteFontClean
    case cassetteFontHandwritten
    case cassetteFlipSide

    // Permissions / Settings Sheet
    case permNavTitle
    case permHeading
    case permBody
    case permAllowButton
    case permOpenSettingsButton
    case permResyncButton
    case permDemoButton
    case permTip
    case permLanguageLabel
    case permStatusAuthorizedDemo
    case permStatusAuthorizedCount
    case permStatusNotDetermined
    case permStatusDenied
    case permStatusRestricted
}

enum L10n {
    static func t(_ key: L10nKey, _ lang: AppLanguage) -> String {
        if let map = table[key], let value = map[lang] {
            return value
        }
        return table[key]?[.en] ?? key.rawValue
    }

    static func tracksCount(_ count: Int, _ lang: AppLanguage) -> String {
        switch lang {
        case .zhHant: return "\(count) 首"
        case .en: return "\(count) \(count == 1 ? "song" : "songs")"
        case .ja: return "\(count) 曲"
        case .ko: return "\(count)곡"
        case .fr: return "\(count) titres"
        case .de: return "\(count) Titel"
        case .ru: return "\(count) трек."
        case .es: return "\(count) canciones"
        }
    }

    static func minutes(_ mins: Int, _ lang: AppLanguage) -> String {
        switch lang {
        case .zhHant: return "\(mins) 分"
        case .en: return "\(mins) min"
        case .ja: return "\(mins) 分"
        case .ko: return "\(mins)분"
        case .fr: return "\(mins) min"
        case .de: return "\(mins) Min."
        case .ru: return "\(mins) мин"
        case .es: return "\(mins) min"
        }
    }

    static func authorizedCount(_ count: Int, _ lang: AppLanguage) -> String {
        switch lang {
        case .zhHant: return "已連接 Apple Music（\(count) 首歌）"
        case .en: return "Apple Music Connected (\(count) songs)"
        case .ja: return "Apple Music 接続済み（\(count) 曲）"
        case .ko: return "Apple Music 연결됨 (\(count)곡)"
        case .fr: return "Apple Music connecté (\(count) titres)"
        case .de: return "Apple Music verbunden (\(count) Titel)"
        case .ru: return "Apple Music подключён (\(count) трек.)"
        case .es: return "Apple Music conectado (\(count) canciones)"
        }
    }

    static func moodRefreshResult(added: Int, total: Int, lang: AppLanguage) -> String {
        if added > 0 {
            switch lang {
            case .zhHant: return "已加入 \(added) 首新歌並更新頻道（共 \(total) 首）"
            case .en: return "Added \(added) new songs & updated (\(total) total)"
            case .ja: return "\(added) 曲を追加して更新しました（計 \(total) 曲）"
            case .ko: return "새 곡 \(added)곡 추가 및 업데이트 (총 \(total)곡)"
            case .fr: return "\(added) nouveaux titres ajoutés (\(total) au total)"
            case .de: return "\(added) neue Titel hinzugefügt (gesamt \(total))"
            case .ru: return "Добавлено \(added) треков (всего \(total))"
            case .es: return "\(added) canciones nuevas añadidas (\(total) en total)"
            }
        } else {
            switch lang {
            case .zhHant: return "曲庫已是最新，無新增歌曲（共 \(total) 首）"
            case .en: return "Library up to date — no new songs (\(total) total)"
            case .ja: return "ライブラリは最新です（計 \(total) 曲）"
            case .ko: return "보관함이 최신 상태입니다 (총 \(total)곡)"
            case .fr: return "Bibliothèque à jour (\(total) titres)"
            case .de: return "Mediathek aktuell (\(total) Titel)"
            case .ru: return "Медиатека актуальна (всего \(total))"
            case .es: return "Biblioteca actualizada (\(total) canciones)"
            }
        }
    }

    static func moodUnanalyzedReminder(count: Int, lang: AppLanguage) -> String {
        switch lang {
        case .zhHant: return "偵測到 \(count) 首尚未分析的新歌，請按 OPTION 更新頻道"
        case .en: return "\(count) unanalyzed \(count == 1 ? "song" : "songs") found — press OPTION to update"
        case .ja: return "未解析の曲が \(count) 曲あります（OPTION でチャンネル更新）"
        case .ko: return "미분석 곡 \(count)곡 발견 — OPTION으로 채널 업데이트"
        case .fr: return "\(count) titres non analysés — OPTION pour mettre à jour"
        case .de: return "\(count) neue Titel — OPTION zum Aktualisieren drücken"
        case .ru: return "Найдено \(count) новых треков — нажмите OPTION"
        case .es: return "\(count) canciones sin analizar — pulsa OPTION"
        }
    }

    private static let table: [L10nKey: [AppLanguage: String]] = [
        .modeWheel: [
            .zhHant: "轉盤機", .en: "Wheel", .ja: "ホイール", .ko: "휠",
            .fr: "Molette", .de: "Wheel", .ru: "Колесо", .es: "Rueda"
        ],
        .modeCassette: [
            .zhHant: "卡帶機", .en: "Tape", .ja: "カセット", .ko: "카세트",
            .fr: "Cassette", .de: "Kassette", .ru: "Кассета", .es: "Casete"
        ],
        .modePW463: [
            .zhHant: "PW-463", .en: "PW-463", .ja: "PW-463", .ko: "PW-463",
            .fr: "PW-463", .de: "PW-463", .ru: "PW-463", .es: "PW-463"
        ],
        .libraryPillDemo: [
            .zhHant: "音樂庫", .en: "Library", .ja: "ライブラリ", .ko: "보관함",
            .fr: "Biblio", .de: "Mediathek", .ru: "Медиа", .es: "Biblio"
        ],
        .libraryPillMusic: [
            .zhHant: "Music", .en: "Music", .ja: "Music", .ko: "Music",
            .fr: "Music", .de: "Music", .ru: "Music", .es: "Music"
        ],
        .music: [
            .zhHant: "音樂", .en: "Music", .ja: "ミュージック", .ko: "음악",
            .fr: "Musique", .de: "Musik", .ru: "Музыка", .es: "Música"
        ],
        .playlists: [
            .zhHant: "播放列表", .en: "Playlists", .ja: "プレイリスト", .ko: "플레이리스트",
            .fr: "Playlists", .de: "Playlists", .ru: "Плейлисты", .es: "Playlists"
        ],
        .artists: [
            .zhHant: "藝人", .en: "Artists", .ja: "アーティスト", .ko: "아티스트",
            .fr: "Artistes", .de: "Künstler", .ru: "Исполнители", .es: "Artistas"
        ],
        .albums: [
            .zhHant: "專輯", .en: "Albums", .ja: "アルバム", .ko: "앨범",
            .fr: "Albums", .de: "Alben", .ru: "Альбомы", .es: "Álbumes"
        ],
        .songs: [
            .zhHant: "歌曲", .en: "Songs", .ja: "曲", .ko: "노래",
            .fr: "Morceaux", .de: "Titel", .ru: "Песни", .es: "Canciones"
        ],
        .allSongs: [
            .zhHant: "全部歌曲", .en: "All Songs", .ja: "すべての曲", .ko: "모든 노래",
            .fr: "Tous les titres", .de: "Alle Titel", .ru: "Все песни", .es: "Todas"
        ],
        .shuffleSongs: [
            .zhHant: "隨機播放歌曲", .en: "Shuffle Songs", .ja: "曲をシャッフル", .ko: "노래 임의 재생",
            .fr: "Lecture aléatoire", .de: "Zufallswiedergabe", .ru: "Перемешать", .es: "Aleatorio"
        ],
        .switchPlayerMode: [
            .zhHant: "切換播放器模式", .en: "Switch Player Mode", .ja: "プレーヤー切替", .ko: "플레이어 전환",
            .fr: "Changer de mode", .de: "Modus wechseln", .ru: "Сменить режим", .es: "Cambiar modo"
        ],
        .settings: [
            .zhHant: "設定", .en: "Settings", .ja: "設定", .ko: "설정",
            .fr: "Réglages", .de: "Einstellungen", .ru: "Настройки", .es: "Ajustes"
        ],
        .nowPlaying: [
            .zhHant: "正在播放", .en: "Now Playing", .ja: "再生中", .ko: "지금 재생 중",
            .fr: "À l'écoute", .de: "Aktueller Titel", .ru: "Сейчас играет", .es: "Reproduciendo"
        ],
        .coverScroll: [
            .zhHant: "專輯瀏覽", .en: "Cover Scroll", .ja: "ジャケット検索", .ko: "앨범 탐색",
            .fr: "Pochettes", .de: "Cover-Suche", .ru: "Обложки", .es: "Carátulas"
        ],
        .emptyItems: [
            .zhHant: "目前沒有項目", .en: "No Items", .ja: "項目がありません", .ko: "항목 없음",
            .fr: "Aucun élément", .de: "Keine Einträge", .ru: "Нет элементов", .es: "Sin elementos"
        ],
        .emptyTracks: [
            .zhHant: "目前沒有曲目", .en: "No Tracks", .ja: "曲がありません", .ko: "트랙 없음",
            .fr: "Aucun titre", .de: "Keine Titel", .ru: "Нет треков", .es: "Sin canciones"
        ],
        .emptyCoverTracks: [
            .zhHant: "目前沒有可瀏覽的專輯曲目", .en: "No Album Covers", .ja: "表示できるジャケットがありません", .ko: "표시할 앨범이 없습니다",
            .fr: "Aucune pochette", .de: "Keine Cover verfügbar", .ru: "Нет обложек", .es: "Sin carátulas"
        ],
        .notPlaying: [
            .zhHant: "未在播放", .en: "Not Playing", .ja: "停止中", .ko: "재생 중 아님",
            .fr: "En pause", .de: "Keine Wiedergabe", .ru: "Не воспроизводится", .es: "Sin reproducción"
        ],
        .selectSongHint: [
            .zhHant: "請選擇歌曲", .en: "Select a song", .ja: "曲を選択してください", .ko: "노래를 선택하세요",
            .fr: "Choisissez un titre", .de: "Titel auswählen", .ru: "Выберите песню", .es: "Elige una canción"
        ],
        .unknownSong: [
            .zhHant: "未知歌曲", .en: "Unknown Track", .ja: "不明な曲", .ko: "알 수 없는 노래",
            .fr: "Titre inconnu", .de: "Unbekannter Titel", .ru: "Неизвестный трек", .es: "Canción desconocida"
        ],
        .tracksCountSuffix: [
            .zhHant: "首", .en: "tracks", .ja: "曲", .ko: "곡",
            .fr: "titres", .de: "Titel", .ru: "трек.", .es: "pistas"
        ],
        .minutesSuffix: [
            .zhHant: "分", .en: "min", .ja: "分", .ko: "분",
            .fr: "min", .de: "Min.", .ru: "мин", .es: "min"
        ],
        .on: [
            .zhHant: "開啟", .en: "On", .ja: "オン", .ko: "켜짐",
            .fr: "Activé", .de: "Ein", .ru: "Вкл.", .es: "Sí"
        ],
        .off: [
            .zhHant: "關閉", .en: "Off", .ja: "オフ", .ko: "꺼짐",
            .fr: "Désactivé", .de: "Aus", .ru: "Выкл.", .es: "No"
        ],
        .close: [
            .zhHant: "關閉", .en: "Close", .ja: "閉じる", .ko: "닫기",
            .fr: "Fermer", .de: "Schließen", .ru: "Закрыть", .es: "Cerrar"
        ],
        .done: [
            .zhHant: "完成", .en: "Done", .ja: "完了", .ko: "완료",
            .fr: "Terminé", .de: "Fertig", .ru: "Готово", .es: "Listo"
        ],

        // iPod Settings
        .ipodChassis: [
            .zhHant: "機身配色", .en: "Chassis", .ja: "本体カラー", .ko: "바디 색상",
            .fr: "Boîtier", .de: "Gehäuse", .ru: "Корпус", .es: "Carcasa"
        ],
        .ipodShuffle: [
            .zhHant: "隨機播放", .en: "Shuffle", .ja: "シャッフル", .ko: "임의 재생",
            .fr: "Aléatoire", .de: "Zufall", .ru: "Перемешать", .es: "Aleatorio"
        ],
        .ipodRepeat: [
            .zhHant: "循環模式", .en: "Repeat", .ja: "リピート", .ko: "반복",
            .fr: "Répéter", .de: "Wiederholen", .ru: "Повтор", .es: "Repetir"
        ],
        .ipodHaptics: [
            .zhHant: "轉盤震動回饋", .en: "Wheel Haptics", .ja: "触覚フィードバック", .ko: "휠 햅틱",
            .fr: "Vibrations", .de: "Haptik", .ru: "Виброотклик", .es: "Vibración"
        ],
        .ipodClickSound: [
            .zhHant: "經典轉盤音效", .en: "Click Sound", .ja: "クリック音", .ko: "클릭음",
            .fr: "Son de clic", .de: "Klickton", .ru: "Звук клика", .es: "Sonido clic"
        ],
        .ipodSleepTimer: [
            .zhHant: "睡眠定時器", .en: "Sleep Timer", .ja: "スリープタイマー", .ko: "취침 타이머",
            .fr: "Minuteur", .de: "Sleep-Timer", .ru: "Таймер сна", .es: "Temporizador"
        ],
        .ipodLanguage: [
            .zhHant: "語言 / Language", .en: "Language", .ja: "言語 / Language", .ko: "언어 / Language",
            .fr: "Langue", .de: "Sprache", .ru: "Язык", .es: "Idioma"
        ],
        .ipodSyncMusic: [
            .zhHant: "重新同步 Apple Music", .en: "Sync Apple Music", .ja: "Apple Music 同期", .ko: "Apple Music 동기화",
            .fr: "Synchro Apple Music", .de: "Apple Music synchr.", .ru: "Синхр. Apple Music", .es: "Sincr. Apple Music"
        ],
        .ipodScrubbingHint: [
            .zhHant: "轉動轉盤調整進度", .en: "Spin wheel to scrub", .ja: "ホイールで早送り/巻戻し", .ko: "휠을 돌려 구간 이동",
            .fr: "Tournez pour avancer", .de: "Rad drehen zum Spulen", .ru: "Крутите для перемотки", .es: "Gira para avanzar"
        ],
        .ipodPressCenterScrubHint: [
            .zhHant: "按中間鍵可拉動進度", .en: "Press center to scrub", .ja: "中央ボタンでシーク", .ko: "중앙 버튼으로 탐색",
            .fr: "Centre pour avancer", .de: "Mitte drücken zum Spulen", .ru: "Центр для перемотки", .es: "Pulsa centro para buscar"
        ],

        // Styles & Colors
        .chassisSilver: [
            .zhHant: "經典銀", .en: "Silver", .ja: "シルバー", .ko: "실버",
            .fr: "Argent", .de: "Silber", .ru: "Серебро", .es: "Plata"
        ],
        .chassisBlack: [
            .zhHant: "曜石黑", .en: "Obsidian", .ja: "ブラック", .ko: "블랙",
            .fr: "Noir", .de: "Schwarz", .ru: "Чёрный", .es: "Negro"
        ],
        .chassisRedBlack: [
            .zhHant: "黑紅特別版", .en: "Red Edition", .ja: "ブラック/レッド", .ko: "레드 에디션",
            .fr: "Noir & Rouge", .de: "Schwarz-Rot", .ru: "Чёрно-красный", .es: "Negro y Rojo"
        ],
        .walkmanBlueSilver: [
            .zhHant: "1979 經典藍銀", .en: "1979 Blue", .ja: "1979 ブルー", .ko: "1979 블루",
            .fr: "Bleu 1979", .de: "1979 Blau", .ru: "Синий 1979", .es: "Azul 1979"
        ],
        .walkmanGunmetal: [
            .zhHant: "鈦灰金屬", .en: "Gunmetal", .ja: "ガンメタル", .ko: "건메탈",
            .fr: "Titane", .de: "Titan", .ru: "Титан", .es: "Titanio"
        ],
        .walkmanAmber: [
            .zhHant: "黑金夜光", .en: "Amber Glow", .ja: "アンバー", .ko: "앰버",
            .fr: "Ambre", .de: "Bernstein", .ru: "Янтарь", .es: "Ámbar"
        ],
        .e463Blue: [
            .zhHant: "PW-463 寶藍", .en: "Deep Blue", .ja: "ディープブルー", .ko: "딥 블루",
            .fr: "Bleu profond", .de: "Tiefblau", .ru: "Синий", .es: "Azul profundo"
        ],
        .e463Black: [
            .zhHant: "PW-463 曜石黑", .en: "Obsidian Black", .ja: "オブシディアン", .ko: "옵시디언 블랙",
            .fr: "Noir obsidienne", .de: "Obsidianschwarz", .ru: "Чёрный", .es: "Negro obsidiana"
        ],
        .e463Red: [
            .zhHant: "PW-463 魅惑紅", .en: "Crimson Red", .ja: "クリムゾンレッド", .ko: "크림슨 레드",
            .fr: "Rouge carmin", .de: "Karmesinrot", .ru: "Алый", .es: "Rojo carmesí"
        ],

        // Shuffle / Repeat
        .shuffleOff: [
            .zhHant: "關閉", .en: "Off", .ja: "オフ", .ko: "끄기",
            .fr: "Désactivé", .de: "Aus", .ru: "Выкл.", .es: "Desactivado"
        ],
        .shuffleOn: [
            .zhHant: "隨機歌曲", .en: "Songs", .ja: "曲シャッフル", .ko: "노래 임의 재생",
            .fr: "Titres", .de: "Titel", .ru: "Песни", .es: "Canciones"
        ],
        .repeatOff: [
            .zhHant: "關閉", .en: "Off", .ja: "オフ", .ko: "끄기",
            .fr: "Désactivé", .de: "Aus", .ru: "Выкл.", .es: "Desactivado"
        ],
        .repeatAll: [
            .zhHant: "全部循環", .en: "All", .ja: "全曲リピート", .ko: "전체 반복",
            .fr: "Tout", .de: "Alle", .ru: "Все", .es: "Todo"
        ],
        .repeatOne: [
            .zhHant: "單曲循環", .en: "One", .ja: "1曲リピート", .ko: "한 곡 반복",
            .fr: "Un titre", .de: "Ein Titel", .ru: "Один трек", .es: "Una canción"
        ],

        // Cassette Deck
        .cassetteNoTape: [
            .zhHant: "NO TAPE LOADED", .en: "NO TAPE LOADED", .ja: "テープ未挿入", .ko: "테이프 없음",
            .fr: "AUCUNE CASSETTE", .de: "KEINE KASSETTE", .ru: "НЕТ КАССЕТЫ", .es: "SIN CASETE"
        ],
        .cassetteTapEjectHint: [
            .zhHant: "點擊下方「選歌」載入音樂", .en: "Tap EJECT below to load music", .ja: "下の「選曲」から曲を読み込み", .ko: "아래 '선곡'을 눌러 음악 로드",
            .fr: "Touchez EJECT pour charger", .de: "Unten auf AUSWURF tippen", .ru: "Нажмите выбор для загрузки", .es: "Pulsa ELEGIR para cargar"
        ],
        .cassettePressEjectLoad: [
            .zhHant: "PRESS EJECT TO LOAD MUSIC", .en: "PRESS EJECT TO LOAD MUSIC", .ja: "選曲ボタンで音楽を再生", .ko: "선곡을 눌러 음악을 불러오세요",
            .fr: "APPUYEZ POUR CHARGER", .de: "ZUM LADEN TIPPEN", .ru: "НАЖМИТЕ ДЛЯ ЗАГРУЗКИ", .es: "PULSA PARA CARGAR"
        ],
        .cassetteReady: [
            .zhHant: "Apple Music Ready", .en: "Apple Music Ready", .ja: "Apple Music 準備完了", .ko: "Apple Music 준비됨",
            .fr: "Apple Music prêt", .de: "Apple Music bereit", .ru: "Apple Music готов", .es: "Apple Music listo"
        ],
        .cassetteEjectLabel: [
            .zhHant: "選歌", .en: "TAPE", .ja: "選曲", .ko: "선곡",
            .fr: "CHOIX", .de: "WAHL", .ru: "ТРЕКИ", .es: "ELEGIR"
        ],
        .cassetteLibraryTitle: [
            .zhHant: "選擇卡帶曲目", .en: "Select Tape Tracks", .ja: "テープの曲を選択", .ko: "카세트 곡 선택",
            .fr: "Choisir des titres", .de: "Titel wählen", .ru: "Выбрать треки", .es: "Elegir canciones"
        ],
        .cassetteSearchPrompt: [
            .zhHant: "搜尋歌曲、專輯、藝人或歌單", .en: "Search songs, albums, artists...", .ja: "曲・アルバム・アーティスト検索", .ko: "노래, 앨범, 아티스트 검색",
            .fr: "Rechercher titres, albums...", .de: "Titel, Alben, Künstler suchen", .ru: "Поиск песен, альбомов...", .es: "Buscar canciones, álbumes..."
        ],
        .tabPlaylists: [
            .zhHant: "歌單", .en: "Playlists", .ja: "プレイリスト", .ko: "플레이리스트",
            .fr: "Playlists", .de: "Playlists", .ru: "Плейлисты", .es: "Playlists"
        ],
        .tabAlbums: [
            .zhHant: "專輯", .en: "Albums", .ja: "アルバム", .ko: "앨범",
            .fr: "Albums", .de: "Alben", .ru: "Альбомы", .es: "Álbumes"
        ],
        .tabArtists: [
            .zhHant: "藝人", .en: "Artists", .ja: "アーティスト", .ko: "아티스트",
            .fr: "Artistes", .de: "Künstler", .ru: "Артисты", .es: "Artistas"
        ],
        .tabSongs: [
            .zhHant: "歌曲", .en: "Songs", .ja: "曲", .ko: "노래",
            .fr: "Titres", .de: "Titel", .ru: "Песни", .es: "Canciones"
        ],

        // PW-463
        .e463HomeMyMood: [
            .zhHant: "我的心情", .en: "MyMood", .ja: "MyMood", .ko: "MyMood",
            .fr: "MyMood", .de: "MyMood", .ru: "MyMood", .es: "MyMood"
        ],
        .e463HomeEQ: [
            .zhHant: "等化器 EQ", .en: "Equalizer", .ja: "イコライザー", .ko: "이퀄라이저",
            .fr: "Égaliseur", .de: "Equalizer", .ru: "Эквалайзер", .es: "Ecualizador"
        ],
        .e463HomeColor: [
            .zhHant: "機身配色", .en: "Body Color", .ja: "カラー", .ko: "색상",
            .fr: "Couleur", .de: "Farbe", .ru: "Цвет", .es: "Color"
        ],
        .e463HomeSleep: [
            .zhHant: "睡眠定時", .en: "Sleep Timer", .ja: "スリープ", .ko: "취침 예약",
            .fr: "Minuteur", .de: "Timer", .ru: "Таймер", .es: "Temporiz."
        ],
        .e463HintNowPlaying: [
            .zhHant: "▲▼ 瀏覽封面 · 長按 ◀▶ 快轉", .en: "▲▼ Covers · Hold ◀▶ Seek", .ja: "▲▼ ジャケット · 長押し◀▶ 早送り", .ko: "▲▼ 앨범 · 길게◀▶ 탐색",
            .fr: "▲▼ Pochettes · Maint. ◀▶ Av.", .de: "▲▼ Cover · Halten ◀▶ Spulen", .ru: "▲▼ Обложки · Удерж. ◀▶", .es: "▲▼ Carátulas · Mant. ◀▶"
        ],
        .e463FastRew: [
            .zhHant: "◀◀ 快退中", .en: "◀◀ REW", .ja: "◀◀ 巻戻し", .ko: "◀◀ 되감기",
            .fr: "◀◀ RETOUR", .de: "◀◀ ZURÜCK", .ru: "◀◀ НАЗАД", .es: "◀◀ REBOB."
        ],
        .e463FastFF: [
            .zhHant: "快轉中 ▶▶", .en: "FF ▶▶", .ja: "早送り ▶▶", .ko: "빨리감기 ▶▶",
            .fr: "AVANCE ▶▶", .de: "VOR ▶▶", .ru: "ВПЕРЁД ▶▶", .es: "AVANCE ▶▶"
        ],
        .e463CoverPressPlay: [
            .zhHant: "按中間 ▶ 立即播放", .en: "Press ▶ to play", .ja: "中央 ▶ で再生", .ko: "중앙 ▶ 눌러 재생",
            .fr: "Appuyez ▶ pour lire", .de: "▶ drücken zum Abspielen", .ru: "Нажмите ▶ для воспроизв.", .es: "Pulsa ▶ para reproducir"
        ],
        .e463CoverHint: [
            .zhHant: "單按 ▲▼ 直向 · 長按瀑布", .en: "Tap ▲▼ step · Hold cascade", .ja: "単押し▲▼ · 長押し滝スクロール", .ko: "짧게▲▼ · 길게 폭포 스크롤",
            .fr: "Appui ▲▼ · Maint. cascade", .de: "Tippen ▲▼ · Halten Kaskade", .ru: "Клик ▲▼ · Удерж. каскад", .es: "Toque ▲▼ · Mant. cascada"
        ],
        .e463HomeFooterDefault: [
            .zhHant: "使用五向圓盤瀏覽 · 中間鍵確認", .en: "Use 5-way pad · Center to select", .ja: "方向キーで選択 · 中央で決定", .ko: "방향키로 이동 · 중앙 버튼 확인",
            .fr: "Flèches pour naviguer · Centre OK", .de: "Steuerkreuz nutzen · Mitte OK", .ru: "Стрелки — выбор · Центр — ОК", .es: "Usa flechas · Centro para elegir"
        ],
        .e463HomeFooterEQ: [
            .zhHant: "EQ", .en: "EQ", .ja: "EQ", .ko: "EQ",
            .fr: "EQ", .de: "EQ", .ru: "EQ", .es: "EQ"
        ],
        .e463HomeFooterColor: [
            .zhHant: "配色", .en: "Color", .ja: "カラー", .ko: "색상",
            .fr: "Couleur", .de: "Farbe", .ru: "Цвет", .es: "Color"
        ],
        .e463HomeFooterSleep: [
            .zhHant: "睡眠", .en: "Sleep", .ja: "スリープ", .ko: "취침",
            .fr: "Minuteur", .de: "Timer", .ru: "Таймер", .es: "Temporiz."
        ],
        .e463ArtistDefaultHint: [
            .zhHant: "按 BACK 開啟九宮格選單", .en: "Press BACK for Home Grid", .ja: "BACKでホームメニュー", .ko: "BACK으로 홈 메뉴 열기",
            .fr: "BACK pour le menu principal", .de: "BACK für Hauptmenü", .ru: "BACK — главное меню", .es: "Pulsa BACK para el menú"
        ],

        // MyMood Channels
        .myMoodTitle: [
            .zhHant: "我的心情", .en: "MyMood Channels", .ja: "MyMood チャンネル", .ko: "MyMood 채널",
            .fr: "Chaînes MyMood", .de: "MyMood-Kanäle", .ru: "Каналы MyMood", .es: "Canales MyMood"
        ],
        .myMoodUpdateChannels: [
            .zhHant: "更新頻道", .en: "Update Channels", .ja: "チャンネルを更新", .ko: "채널 업데이트",
            .fr: "Mettre à jour", .de: "Kanäle aktualisieren", .ru: "Обновить каналы", .es: "Actualizar canales"
        ],
        .myMoodAnalyzing: [
            .zhHant: "正在分析曲庫並更新頻道...", .en: "Analyzing library & updating channels...", .ja: "ライブラリを解析して更新中...", .ko: "보관함 분석 및 채널 업데이트 중...",
            .fr: "Analyse et mise à jour des chaînes...", .de: "Mediathek wird analysiert...", .ru: "Анализ и обновление каналов...", .es: "Analizando y actualizando canales..."
        ],
        .myMoodUpdated: [
            .zhHant: "頻道已更新", .en: "Channels Updated", .ja: "チャンネルを更新しました", .ko: "채널 업데이트 완료",
            .fr: "Chaînes mises à jour", .de: "Kanäle aktualisiert", .ru: "Каналы обновлены", .es: "Canales actualizados"
        ],
        .moodMorning: [
            .zhHant: "上午", .en: "Morning", .ja: "モーニング", .ko: "아침",
            .fr: "Matin", .de: "Morgen", .ru: "Утро", .es: "Mañana"
        ],
        .moodDaytime: [
            .zhHant: "白天", .en: "Daytime", .ja: "デイタイム", .ko: "낮",
            .fr: "Journée", .de: "Tag", .ru: "День", .es: "Día"
        ],
        .moodEvening: [
            .zhHant: "傍晚", .en: "Evening", .ja: "イブニング", .ko: "저녁",
            .fr: "Soirée", .de: "Abend", .ru: "Вечер", .es: "Atardecer"
        ],
        .moodNight: [
            .zhHant: "夜晚", .en: "Night", .ja: "ナイト", .ko: "밤",
            .fr: "Nuit", .de: "Nacht", .ru: "Ночь", .es: "Noche"
        ],
        .moodMidnight: [
            .zhHant: "午夜", .en: "Midnight", .ja: "ミッドナイト", .ko: "심야",
            .fr: "Minuit", .de: "Mitternacht", .ru: "Полночь", .es: "Medianoche"
        ],
        .moodAllShuffle: [
            .zhHant: "所有歌曲隨機播放", .en: "All Songs Shuffle", .ja: "全曲シャッフル", .ko: "모든 노래 셔플",
            .fr: "Tous les titres aléatoires", .de: "Alle Titel zufällig", .ru: "Все песни вперемешку", .es: "Todas en aleatorio"
        ],
        .moodEnergetic: [
            .zhHant: "活力", .en: "Energetic", .ja: "エナジェティック", .ko: "활기찬",
            .fr: "Énergique", .de: "Energisch", .ru: "Энергичный", .es: "Energético"
        ],
        .moodRelax: [
            .zhHant: "休閒", .en: "Relax", .ja: "リラックス", .ko: "휴식",
            .fr: "Détente", .de: "Entspannt", .ru: "Отдых", .es: "Relax"
        ],
        .moodUpbeat: [
            .zhHant: "歡樂", .en: "Upbeat", .ja: "アップビート", .ko: "경쾌한",
            .fr: "Joyeux", .de: "Fröhlich", .ru: "Бодрый", .es: "Alegre"
        ],
        .moodMellow: [
            .zhHant: "輕柔", .en: "Mellow", .ja: "メロウ", .ko: "부드러운",
            .fr: "Doux", .de: "Sanft", .ru: "Мягкий", .es: "Suave"
        ],
        .moodLounge: [
            .zhHant: "沙發音樂", .en: "Lounge", .ja: "ラウンジ", .ko: "라운지",
            .fr: "Lounge", .de: "Lounge", .ru: "Лаунж", .es: "Lounge"
        ],
        .moodEmotional: [
            .zhHant: "抒情", .en: "Emotional", .ja: "エモーショナル", .ko: "감성적인",
            .fr: "Émotionnel", .de: "Gefühlvoll", .ru: "Лиричный", .es: "Emotivo"
        ],
        .moodDance: [
            .zhHant: "舞曲", .en: "Dance", .ja: "ダンス", .ko: "댄스",
            .fr: "Dance", .de: "Dance", .ru: "Танцевальный", .es: "Dance"
        ],
        .moodExtreme: [
            .zhHant: "強烈", .en: "Extreme", .ja: "エクストリーム", .ko: "강렬한",
            .fr: "Intense", .de: "Extrem", .ru: "Драйв", .es: "Intenso"
        ],

        // PW-463 OPTION Hierarchical Menu
        .optionTitle: [
            .zhHant: "OPTION 選單", .en: "OPTION Menu", .ja: "OPTION メニュー", .ko: "OPTION 메뉴",
            .fr: "Menu OPTION", .de: "OPTION-Menü", .ru: "Меню OPTION", .es: "Menú OPTION"
        ],
        .optionEQ: [
            .zhHant: "等化器 (EQ)", .en: "Equalizer (EQ)", .ja: "イコライザー (EQ)", .ko: "이퀄라이저 (EQ)",
            .fr: "Égaliseur (EQ)", .de: "Equalizer (EQ)", .ru: "Эквалайзер (EQ)", .es: "Ecualizador (EQ)"
        ],
        .optionColor: [
            .zhHant: "機身配色", .en: "Chassis Color", .ja: "本体カラー", .ko: "바디 색상",
            .fr: "Couleur du boîtier", .de: "Gehäusefarbe", .ru: "Цвет корпуса", .es: "Color de carcasa"
        ],
        .optionCoverSettings: [
            .zhHant: "封面瀏覽設定", .en: "Cover Scroll", .ja: "ジャケット検索設定", .ko: "앨범 탐색 설정",
            .fr: "Pochettes", .de: "Cover-Ansicht", .ru: "Настройки обложек", .es: "Vista de carátulas"
        ],
        .optionCoverUnit: [
            .zhHant: "瀏覽單位", .en: "Browse By", .ja: "表示単位", .ko: "탐색 기준",
            .fr: "Parcourir par", .de: "Durchsuchen nach", .ru: "Режим списка", .es: "Explorar por"
        ],
        .optionCoverStyle: [
            .zhHant: "瀑布視覺樣式", .en: "Scroll Style", .ja: "スクロール演出", .ko: "스크롤 스타일",
            .fr: "Style défilement", .de: "Scroll-Stil", .ru: "Стиль прокрутки", .es: "Estilo visual"
        ],
        .optionCoverShowText: [
            .zhHant: "顯示曲目文字", .en: "Show Track Info", .ja: "曲情報を表示", .ko: "곡 정보 표시",
            .fr: "Afficher infos", .de: "Titelinfos zeigen", .ru: "Показывать текст", .es: "Mostrar texto"
        ],
        .coverUnitSongs: [
            .zhHant: "逐首歌曲", .en: "Songs", .ja: "曲ごと", .ko: "곡 단위",
            .fr: "Par titre", .de: "Einzelne Titel", .ru: "По песням", .es: "Por canción"
        ],
        .coverUnitAlbums: [
            .zhHant: "逐張專輯", .en: "Albums", .ja: "アルバムごと", .ko: "앨범 단위",
            .fr: "Par album", .de: "Alben (eindeutig)", .ru: "По альбомам", .es: "Por álbum"
        ],
        .coverStyleConveyor: [
            .zhHant: "實機輸送帶", .en: "Walkman Belt", .ja: "実機ベルト風", .ko: "워크맨 벨트",
            .fr: "Ruban Walkman", .de: "Walkman-Band", .ru: "Лента Walkman", .es: "Cinta Walkman"
        ],
        .coverStyleCascade: [
            .zhHant: "卡片側疊", .en: "Card Cascade", .ja: "カード重なり", .ko: "카드 캐스케이드",
            .fr: "Cascade cartes", .de: "Karten-Kaskade", .ru: "Каскад карт", .es: "Cascada cartas"
        ],
        .optionShuffle: [
            .zhHant: "隨機播放", .en: "Shuffle Mode", .ja: "シャッフル再生", .ko: "임의 재생",
            .fr: "Lecture aléatoire", .de: "Zufallswiedergabe", .ru: "Перемешивание", .es: "Modo aleatorio"
        ],
        .optionRepeat: [
            .zhHant: "循環模式", .en: "Repeat Mode", .ja: "リピート再生", .ko: "반복 모드",
            .fr: "Mode répétition", .de: "Wiederholung", .ru: "Режим повтора", .es: "Modo repetición"
        ],
        .optionSleep: [
            .zhHant: "睡眠定時器", .en: "Sleep Timer", .ja: "スリープタイマー", .ko: "취침 타이머",
            .fr: "Minuteur de veille", .de: "Sleep-Timer", .ru: "Таймер сна", .es: "Temporizador"
        ],
        .optionLanguage: [
            .zhHant: "語言設定 (Language)", .en: "Language", .ja: "言語設定 (Language)", .ko: "언어 설정 (Language)",
            .fr: "Langue (Language)", .de: "Sprache (Language)", .ru: "Язык (Language)", .es: "Idioma (Language)"
        ],
        .optionFeedback: [
            .zhHant: "按鍵震動與音效", .en: "Haptics & Sound", .ja: "触覚・クリック音", .ko: "진동 및 효과음",
            .fr: "Vibrations & Sons", .de: "Haptik & Ton", .ru: "Вибро и звук", .es: "Vibración y sonido"
        ],
        .optionSyncMusic: [
            .zhHant: "同步 Apple Music", .en: "Sync Apple Music", .ja: "Apple Music を同期", .ko: "Apple Music 동기화",
            .fr: "Synchro Apple Music", .de: "Apple Music synchr.", .ru: "Синхр. Apple Music", .es: "Sincr. Apple Music"
        ],
        .optionNavHint: [
            .zhHant: "▲▼ 移動 · 中間鍵進入/選擇 · BACK 返回", .en: "▲▼ Move · Center Select · BACK Return", .ja: "▲▼ 移動 · 中央 決定 · BACK 戻る", .ko: "▲▼ 이동 · 중앙 선택 · BACK 뒤로",
            .fr: "▲▼ Nav. · Centre OK · BACK Retour", .de: "▲▼ Wählen · Mitte OK · BACK Zurück", .ru: "▲▼ Выбор · Центр ОК · BACK Назад", .es: "▲▼ Mover · Centro OK · BACK Atrás"
        ],
        .feedbackHaptics: [
            .zhHant: "按鍵震動回饋", .en: "Button Haptics", .ja: "触覚フィードバック", .ko: "버튼 햅틱",
            .fr: "Retour haptique", .de: "Tastenhaptik", .ru: "Виброотклик", .es: "Vibración botones"
        ],
        .feedbackClickSound: [
            .zhHant: "經典按鍵音效", .en: "Mechanical Click", .ja: "クリック音", .ko: "기계식 클릭음",
            .fr: "Son mécanique", .de: "Klickgeräusch", .ru: "Звук нажатия", .es: "Sonido de clic"
        ],

        // Permissions Sheet
        .permNavTitle: [
            .zhHant: "資料庫與語言設定", .en: "Library & Language", .ja: "ライブラリ・言語設定", .ko: "보관함 및 언어 설정",
            .fr: "Biblio & Langue", .de: "Mediathek & Sprache", .ru: "Медиа и язык", .es: "Biblioteca e idioma"
        ],
        .permHeading: [
            .zhHant: "連接 Apple Music 資料庫", .en: "Connect Apple Music Library", .ja: "Apple Music ライブラリに接続", .ko: "Apple Music 보관함 연결",
            .fr: "Connecter Apple Music", .de: "Apple Music verbinden", .ru: "Подключить Apple Music", .es: "Conectar Apple Music"
        ],
        .permBody: [
            .zhHant: "PodWalk 使用 iOS 原生媒體庫引擎，直接讀取您加入 Apple Music 資料庫的歌曲、專輯與歌單，並支援背景播放與無損音質。",
            .en: "PodWalk uses iOS's native MediaPlayer engine to read songs, albums, and playlists in your Apple Music library with background playback and Lossless audio.",
            .ja: "PodWalk は iOS 標準の MediaPlayer を使用し、Apple Music ライブラリの曲・アルバム・プレイリストをバックグラウンド再生やロスレス音質で楽しめます。",
            .ko: "PodWalk은 iOS 기본 MediaPlayer 엔진을 사용하여 Apple Music 보관함의 노래, 앨범, 플레이리스트를 백그라운드 및 무손실 음질로 재생합니다.",
            .fr: "PodWalk utilise le moteur natif iOS MediaPlayer pour lire vos titres, albums et playlists Apple Music en arrière-plan et en qualité Lossless.",
            .de: "PodWalk nutzt die native iOS-MediaPlayer-Engine für deine Apple Music Mediathek inklusive Hintergrundwiedergabe und Lossless-Audio.",
            .ru: "PodWalk использует встроенный движок iOS MediaPlayer для воспроизведения вашей медиатеки Apple Music в фоне и в качестве Lossless.",
            .es: "PodWalk usa el motor nativo iOS MediaPlayer para reproducir tus canciones, álbumes y playlists de Apple Music en segundo plano y calidad Lossless."
        ],
        .permAllowButton: [
            .zhHant: "允許存取 Apple Music 資料庫", .en: "Allow Apple Music Access", .ja: "Apple Music へのアクセスを許可", .ko: "Apple Music 접근 허용",
            .fr: "Autoriser Apple Music", .de: "Apple Music erlauben", .ru: "Разрешить доступ к Apple Music", .es: "Permitir acceso a Apple Music"
        ],
        .permOpenSettingsButton: [
            .zhHant: "前往 iOS 設定開啟「媒體與 Apple Music」", .en: "Open iOS Settings → Media & Apple Music", .ja: "iOS 設定で「メディアと Apple Music」をオン", .ko: "iOS 설정에서 '미디어 및 Apple Music' 켜기",
            .fr: "Ouvrir Réglages iOS → Médias", .de: "iOS-Einstellungen → Medien öffnen", .ru: "Открыть Настройки iOS → Медиа", .es: "Abrir Ajustes iOS → Contenido"
        ],
        .permResyncButton: [
            .zhHant: "重新同步 Apple Music 資料庫", .en: "Re-Sync Apple Music Library", .ja: "Apple Music を再同期", .ko: "Apple Music 다시 동기화",
            .fr: "Resynchroniser Apple Music", .de: "Apple Music neu synchronisieren", .ru: "Синхронизировать снова", .es: "Resincronizar Apple Music"
        ],
        .permDemoButton: [
            .zhHant: "使用內建 Lo-Fi 展示模式（Demo Mode）試聽", .en: "Try Built-In Lo-Fi Demo Mode", .ja: "内蔵 Lo-Fi デモモードで試聴", .ko: "내장 Lo-Fi 데모 모드 체험",
            .fr: "Essayer le mode démo Lo-Fi", .de: "Integrierten Lo-Fi Demo-Modus testen", .ru: "Попробовать демо-режим Lo-Fi", .es: "Probar modo demo Lo-Fi"
        ],
        .permTip: [
            .zhHant: "提示：免費 Apple ID 側載版可完整讀取並播放您 Apple Music「資料庫」內的音樂。若歌曲清單為空，請確認 iPhone 設定 → App → 音樂 中的「同步資料庫」已開啟。",
            .en: "Tip: Sideloaded builds read and play tracks added to your Apple Music Library. If empty, enable Sync Library in iPhone Settings → Apps → Music.",
            .ja: "ヒント：無料 Apple ID でのサイドロード版でも Apple Music ライブラリ内の曲を再生できます。曲が表示されない場合は「設定 → アプリ → ミュージック → ライブラリを同期」をオンにしてください。",
            .ko: "팁: 무료 Apple ID 사이드로드 버전도 Apple Music 보관함의 곡을 재생할 수 있습니다. 목록이 비어 있으면 설정 → 앱 → 음악에서 '보관함 동기화'를 켜세요.",
            .fr: "Astuce : Les versions sideloadées lisent votre bibliothèque Apple Music. Si la liste est vide, activez Synchroniser la bibliothèque dans Réglages → Apps → Musique.",
            .de: "Tipp: Sideloaded-Builds spielen deine Apple Music Mediathek ab. Falls leer, aktiviere „Mediathek synchronisieren“ unter Einstellungen → Apps → Musik.",
            .ru: "Совет: Приложение воспроизводит треки из вашей медиатеки Apple Music. Если список пуст, включите «Синхронизация медиатеки» в Настройках → Приложения → Музыка.",
            .es: "Consejo: Esta app reproduce tu biblioteca de Apple Music. Si está vacía, activa Sincronizar biblioteca en Ajustes → Apps → Música."
        ],
        .permLanguageLabel: [
            .zhHant: "介面語言 (Language)", .en: "App Language", .ja: "アプリ言語 (Language)", .ko: "앱 언어 (Language)",
            .fr: "Langue de l'app", .de: "App-Sprache", .ru: "Язык интерфейса", .es: "Idioma de la app"
        ],
        .permStatusAuthorizedDemo: [
            .zhHant: "已授權（目前為展示模式）", .en: "Authorized (Demo Mode Active)", .ja: "許可済み（デモモード）", .ko: "권한 허용됨 (데모 모드)",
            .fr: "Autorisé (Mode démo)", .de: "Autorisiert (Demo-Modus)", .ru: "Разрешено (Демо-режим)", .es: "Autorizado (Modo demo)"
        ],
        .permStatusNotDetermined: [
            .zhHant: "尚未授權存取媒體資料庫", .en: "Media Library Permission Needed", .ja: "メディアライブラリ未許可", .ko: "미디어 보관함 권한 필요",
            .fr: "Autorisation requise", .de: "Mediathek-Zugriff erforderlich", .ru: "Требуется доступ к медиатеке", .es: "Permiso de biblioteca requerido"
        ],
        .permStatusDenied: [
            .zhHant: "媒體資料庫權限已關閉", .en: "Media Library Permission Denied", .ja: "メディアライブラリ権限がオフ", .ko: "미디어 보관함 권한 거부됨",
            .fr: "Accès refusé", .de: "Zugriff verweigert", .ru: "Доступ запрещён", .es: "Permiso denegado"
        ],
        .permStatusRestricted: [
            .zhHant: "此裝置限制存取媒體資料庫", .en: "Media Library Access Restricted", .ja: "アクセスが制限されています", .ko: "미디어 보관함 접근 제한됨",
            .fr: "Accès restreint", .de: "Zugriff eingeschränkt", .ru: "Доступ ограничен", .es: "Acceso restringido"
        ],
        .myMoodModeSwitchLocked: [
            .zhHant: "請先按 BACK 退出「我的心情」再切換模式",
            .en: "Press BACK to exit MyMood before switching modes",
            .ja: "モード切替には BACK でマイムードを終了してください",
            .ko: "모드를 전환하려면 BACK으로 마이 무드를 종료하세요",
            .fr: "Appuyez sur BACK pour quitter MyMood avant de changer",
            .de: "Drücke BACK, um MyMood vor dem Wechsel zu verlassen",
            .ru: "Нажмите BACK для выхода из MyMood перед сменой режима",
            .es: "Pulsa BACK para salir de MyMood antes de cambiar de modo"
        ],
        .optionScreensaver: [
            .zhHant: "螢幕保護", .en: "Screensaver", .ja: "スクリーンセーバー", .ko: "화면 보호기",
            .fr: "Écran de veille", .de: "Bildschirmschoner", .ru: "Заставка", .es: "Salvapantallas"
        ],
        .screensaverOff: [
            .zhHant: "關閉", .en: "Off", .ja: "オフ", .ko: "끔",
            .fr: "Désactivé", .de: "Aus", .ru: "Выкл.", .es: "Desactivado"
        ],
        .screensaverClock: [
            .zhHant: "復古時鐘", .en: "Retro Clock", .ja: "レトロ時計", .ko: "레트로 시계",
            .fr: "Horloge rétro", .de: "Retro-Uhr", .ru: "Ретро-часы", .es: "Reloj retro"
        ],
        .screensaverWave: [
            .zhHant: "經典波紋", .en: "Classic Wave", .ja: "クラシックウェーブ", .ko: "클래식 웨이브",
            .fr: "Vague classique", .de: "Klassische Welle", .ru: "Классическая волна", .es: "Onda clásica"
        ],
        .screensaverWakeHint: [
            .zhHant: "按任意按鍵喚醒", .en: "Press any button to wake", .ja: "いずれかのキーで復帰", .ko: "아무 버튼이나 눌러 깨우기",
            .fr: "Appuyez sur une touche", .de: "Beliebige Taste drücken", .ru: "Нажмите любую кнопку", .es: "Pulsa cualquier botón"
        ],
        .optionLyrics: [
            .zhHant: "顯示歌詞", .en: "View Lyrics", .ja: "歌詞を表示", .ko: "가사 보기",
            .fr: "Afficher les paroles", .de: "Liedtext anzeigen", .ru: "Показать текст", .es: "Ver letra"
        ],
        .lyricsTitle: [
            .zhHant: "歌詞", .en: "Lyrics", .ja: "歌詞", .ko: "가사",
            .fr: "Paroles", .de: "Liedtext", .ru: "Текст песни", .es: "Letra"
        ],
        .lyricsUnavailable: [
            .zhHant: "此歌曲無內嵌歌詞", .en: "No Embedded Lyrics", .ja: "歌詞データがありません", .ko: "내장된 가사가 없습니다",
            .fr: "Aucune parole intégrée", .de: "Kein eingebetteter Text", .ru: "Нет встроенного текста", .es: "Sin letra integrada"
        ],
        .lyricsUnavailableDetail: [
            .zhHant: "iOS 僅開放讀取本機／同步至資料庫且含內嵌歌詞的曲目",
            .en: "iOS only exposes locally synced tracks with embedded lyrics",
            .ja: "iOSは歌詞が埋め込まれたライブラリ曲のみ読み取れます",
            .ko: "iOS는 가사가 포함된 보관함 트랙만 읽을 수 있습니다",
            .fr: "iOS n'expose que les pistes contenant des paroles intégrées",
            .de: "iOS liest nur Titel mit eingebettetem Liedtext",
            .ru: "iOS читает только треки со встроенным текстом",
            .es: "iOS solo muestra letras integradas en tu biblioteca"
        ],
        .lyricsScrollHint: [
            .zhHant: "▲▼ 捲動歌詞 · BACK 返回", .en: "▲▼ Scroll · BACK Return", .ja: "▲▼ スクロール · BACK 戻る", .ko: "▲▼ 스크롤 · BACK 돌아가기",
            .fr: "▲▼ Défiler · BACK Retour", .de: "▲▼ Scrollen · BACK Zurück", .ru: "▲▼ Прокрутка · BACK Назад", .es: "▲▼ Desplazar · BACK Volver"
        ],
        .ipodCoverFlow: [
            .zhHant: "Cover Flow", .en: "Cover Flow", .ja: "Cover Flow", .ko: "Cover Flow",
            .fr: "Cover Flow", .de: "Cover Flow", .ru: "Cover Flow", .es: "Cover Flow"
        ],
        .ipodCoverFlowHint: [
            .zhHant: "轉動轉盤翻唱片 · 中間鍵看曲目", .en: "Spin wheel to flip · Center for tracks", .ja: "ホイールで選択 · 中央で曲一覧", .ko: "휠로 넘기기 · 중앙으로 트랙 보기",
            .fr: "Tournez la molette · Centre pour titres", .de: "Rad drehen · Mitte für Titel", .ru: "Крутите колесо · Центр для треков", .es: "Gira la rueda · Centro para canciones"
        ],
        .ipodHoldLocked: [
            .zhHant: "HOLD 已鎖定", .en: "HOLD LOCKED", .ja: "HOLD ロック中", .ko: "HOLD 잠금",
            .fr: "HOLD VERROUILLÉ", .de: "HOLD GESPERRT", .ru: "HOLD БЛОК.", .es: "HOLD BLOQUEADO"
        ],
        .cassetteShellTypeI: [
            .zhHant: "Type I 鐵帶", .en: "Type I Normal", .ja: "Type I ノーマル", .ko: "Type I 노멀",
            .fr: "Type I Normal", .de: "Type I Normal", .ru: "Type I Normal", .es: "Type I Normal"
        ],
        .cassetteShellTypeII: [
            .zhHant: "Type II 鉻帶", .en: "Type II Chrome", .ja: "Type II ハイポジ", .ko: "Type II 크롬",
            .fr: "Type II Chrome", .de: "Type II Chrom", .ru: "Type II Хром", .es: "Type II Cromo"
        ],
        .cassetteShellTypeIV: [
            .zhHant: "Type IV 金屬帶", .en: "Type IV Metal", .ja: "Type IV メタル", .ko: "Type IV 메탈",
            .fr: "Type IV Métal", .de: "Type IV Metall", .ru: "Type IV Металл", .es: "Type IV Metal"
        ],
        .cassetteShellClear: [
            .zhHant: "透明冰晶殼", .en: "Crystal Clear", .ja: "クリアシェル", .ko: "투명 쉘",
            .fr: "Cristal clair", .de: "Transparent", .ru: "Прозрачная", .es: "Cristal claro"
        ],
        .cassetteFontClean: [
            .zhHant: "標準字", .en: "Clean", .ja: "標準", .ko: "기본",
            .fr: "Standard", .de: "Standard", .ru: "Обычный", .es: "Estándar"
        ],
        .cassetteFontHandwritten: [
            .zhHant: "手寫貼", .en: "Handwritten", .ja: "手書き", .ko: "손글씨",
            .fr: "Manuscrit", .de: "Handschrift", .ru: "Рукописный", .es: "Manuscrito"
        ],
        .cassetteFlipSide: [
            .zhHant: "翻面", .en: "FLIP A/B", .ja: "A/B反転", .ko: "A/B 반전",
            .fr: "FACE A/B", .de: "SEITE A/B", .ru: "СТОРОНА", .es: "CARA A/B"
        ]
    ]
}

// MARK: - Localized Enum Helpers

extension PlayerMode {
    func localizedShortLabel(_ lang: AppLanguage) -> String {
        switch self {
        case .ipod: return L10n.t(.modeWheel, lang)
        case .walkman: return L10n.t(.modeCassette, lang)
        case .walkmanDigital: return L10n.t(.modePW463, lang)
        }
    }
}

extension IPodChassisStyle {
    func localizedName(_ lang: AppLanguage) -> String {
        switch self {
        case .silver: return L10n.t(.chassisSilver, lang)
        case .black: return L10n.t(.chassisBlack, lang)
        case .u2Red: return L10n.t(.chassisRedBlack, lang)
        }
    }
}

extension WalkmanStyle {
    func localizedName(_ lang: AppLanguage) -> String {
        switch self {
        case .tpsL2Blue: return L10n.t(.walkmanBlueSilver, lang)
        case .wmGunmetal: return L10n.t(.walkmanGunmetal, lang)
        case .wmAmber: return L10n.t(.walkmanAmber, lang)
        }
    }
}

extension WalkmanE463Color {
    func localizedName(_ lang: AppLanguage) -> String {
        switch self {
        case .deepBlue: return L10n.t(.e463Blue, lang)
        case .obsidianBlack: return L10n.t(.e463Black, lang)
        case .crimsonRed: return L10n.t(.e463Red, lang)
        }
    }
}

extension ShuffleOption {
    func localizedName(_ lang: AppLanguage) -> String {
        switch self {
        case .off: return L10n.t(.shuffleOff, lang)
        case .songs: return L10n.t(.shuffleOn, lang)
        }
    }
}

extension RepeatOption {
    func localizedName(_ lang: AppLanguage) -> String {
        switch self {
        case .none: return L10n.t(.repeatOff, lang)
        case .all: return L10n.t(.repeatAll, lang)
        case .one: return L10n.t(.repeatOne, lang)
        }
    }
}

extension WalkmanCoverBrowseUnit {
    func localizedName(_ lang: AppLanguage) -> String {
        switch self {
        case .songs: return L10n.t(.coverUnitSongs, lang)
        case .albums: return L10n.t(.coverUnitAlbums, lang)
        }
    }
}

extension WalkmanCoverScrollStyle {
    func localizedName(_ lang: AppLanguage) -> String {
        switch self {
        case .walkmanConveyor: return L10n.t(.coverStyleConveyor, lang)
        case .cardCascade: return L10n.t(.coverStyleCascade, lang)
        }
    }
}

extension WalkmanScreensaverStyle {
    func localizedName(_ lang: AppLanguage) -> String {
        switch self {
        case .off: return L10n.t(.screensaverOff, lang)
        case .digitalClock: return L10n.t(.screensaverClock, lang)
        case .retroWave: return L10n.t(.screensaverWave, lang)
        }
    }
}

extension CassetteShellStyle {
    func localizedName(_ lang: AppLanguage) -> String {
        switch self {
        case .typeI: return L10n.t(.cassetteShellTypeI, lang)
        case .typeII: return L10n.t(.cassetteShellTypeII, lang)
        case .typeIV: return L10n.t(.cassetteShellTypeIV, lang)
        case .clearCrystal: return L10n.t(.cassetteShellClear, lang)
        }
    }
}

extension CassetteLabelFont {
    func localizedName(_ lang: AppLanguage) -> String {
        switch self {
        case .clean: return L10n.t(.cassetteFontClean, lang)
        case .handwritten: return L10n.t(.cassetteFontHandwritten, lang)
        }
    }
}
