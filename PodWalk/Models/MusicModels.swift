import Foundation
import MediaPlayer
import UIKit

enum PlayerMode: String, CaseIterable, Identifiable {
    case ipod = "Classic Wheel"
    case walkman = "Cassette Deck"
    case walkmanDigital = "Digital PW-463"

    var id: String { rawValue }

    var shortLabel: String {
        switch self {
        case .ipod: return "轉盤機"
        case .walkman: return "卡帶機"
        case .walkmanDigital: return "PW-463"
        }
    }

    var systemIcon: String {
        switch self {
        case .ipod: return "record.circle.fill"
        case .walkman: return "recordingtape"
        case .walkmanDigital: return "hifispeaker.fill"
        }
    }
}

enum IPodChassisStyle: String, CaseIterable, Identifiable {
    case silver = "經典銀"
    case black = "曜石黑"
    case u2Red = "黑紅特別版"

    var id: String { rawValue }
}

enum WalkmanStyle: String, CaseIterable, Identifiable {
    case tpsL2Blue = "1979 經典藍銀"
    case wmGunmetal = "鈦灰金屬"
    case wmAmber = "黑金夜光"

    var id: String { rawValue }
}

enum WalkmanE463Color: String, CaseIterable, Identifiable {
    case deepBlue = "PW-463 寶藍"
    case obsidianBlack = "PW-463 曜石黑"
    case crimsonRed = "PW-463 魅惑紅"

    var id: String { rawValue }
}

enum WalkmanEQPreset: String, CaseIterable, Identifiable {
    case clearBass = "DEEP BASS"
    case heavy = "HEAVY"
    case pop = "POP"
    case jazz = "JAZZ"
    case unique = "UNIQUE"
    case off = "EQ OFF"

    var id: String { rawValue }
}

enum WalkmanCoverBrowseUnit: String, CaseIterable, Identifiable {
    case songs = "songs"
    case albums = "albums"

    var id: String { rawValue }
}

enum WalkmanCoverScrollStyle: String, CaseIterable, Identifiable {
    case walkmanConveyor = "walkmanConveyor"
    case cardCascade = "cardCascade"

    var id: String { rawValue }
}

enum WalkmanScreensaverStyle: String, CaseIterable, Identifiable {
    case off = "off"
    case digitalClock = "digitalClock"
    case retroWave = "retroWave"

    var id: String { rawValue }
}

enum CassetteShellStyle: String, CaseIterable, Identifiable {
    case typeII = "typeII"
    case typeI = "typeI"
    case typeIV = "typeIV"
    case clearCrystal = "clearCrystal"

    var id: String { rawValue }
}

enum CassetteLabelFont: String, CaseIterable, Identifiable {
    case clean = "clean"
    case handwritten = "handwritten"

    var id: String { rawValue }
}

enum ShuffleOption: String, CaseIterable {
    case off = "關閉"
    case songs = "隨機歌曲"

    var mpMode: MPMusicShuffleMode {
        switch self {
        case .off: return .off
        case .songs: return .songs
        }
    }
}

enum RepeatOption: String, CaseIterable {
    case none = "關閉"
    case all = "全部循環"
    case one = "單曲循環"

    var mpMode: MPMusicRepeatMode {
        switch self {
        case .none: return .none
        case .all: return .all
        case .one: return .one
        }
    }
}

struct PodTrack: Identifiable, Hashable {
    let id: String
    let title: String
    let artist: String
    let album: String
    let genre: String
    let bpm: Int
    let duration: TimeInterval
    let artworkImage: UIImage?
    let mediaItem: MPMediaItem?
    let accentHex: UInt32

    static func == (lhs: PodTrack, rhs: PodTrack) -> Bool {
        lhs.id == rhs.id
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }

    init(
        id: String,
        title: String,
        artist: String,
        album: String,
        genre: String = "",
        bpm: Int = 0,
        duration: TimeInterval,
        artworkImage: UIImage? = nil,
        mediaItem: MPMediaItem? = nil,
        accentHex: UInt32 = 0x3A86FF
    ) {
        self.id = id
        self.title = title
        self.artist = artist
        self.album = album
        self.genre = genre
        self.bpm = bpm
        self.duration = duration
        self.artworkImage = artworkImage
        self.mediaItem = mediaItem
        self.accentHex = accentHex
    }

    init(mediaItem: MPMediaItem) {
        self.id = String(mediaItem.persistentID)
        self.title = mediaItem.title ?? "未知曲目"
        self.artist = mediaItem.artist ?? "未知藝人"
        self.album = mediaItem.albumTitle ?? "未知專輯"
        self.genre = mediaItem.genre ?? ""
        self.bpm = mediaItem.beatsPerMinute
        self.duration = mediaItem.playbackDuration
        self.artworkImage = nil
        self.mediaItem = mediaItem
        self.accentHex = 0x3A86FF
    }

    func loadArtwork(size: CGSize = CGSize(width: 320, height: 320)) -> UIImage? {
        if let artworkImage {
            return artworkImage
        }
        return mediaItem?.artwork?.image(at: size)
    }

    /// Reads locally embedded lyrics from Apple Music library (`MPMediaItem.lyrics`), or demo lyrics in Demo Mode.
    var embeddedLyrics: String? {
        if let raw = mediaItem?.lyrics?.trimmingCharacters(in: .whitespacesAndNewlines), !raw.isEmpty {
            return raw
        }
        if id.hasPrefix("demo-") {
            return """
            [PodWalk Lo-Fi Demo Lyrics]
            \(title) — \(artist)

            Late night neon through the train window
            Chrome tape spinning soft and slow
            Click wheel turning memories back to gold
            Every track feels warm and never old

            Hold the button, watch the reels unwind
            Leave the noisy modern world behind
            Press play again on Side A or Side B
            Just you, the headphones, and pure melody
            """
        }
        return nil
    }
}

struct PodAlbum: Identifiable, Hashable {
    let id: String
    let title: String
    let artist: String
    let tracks: [PodTrack]

    var representativeTrack: PodTrack? { tracks.first }

    static func == (lhs: PodAlbum, rhs: PodAlbum) -> Bool { lhs.id == rhs.id }
    func hash(into hasher: inout Hasher) { hasher.combine(id) }
}

struct PodArtist: Identifiable, Hashable {
    let id: String
    let name: String
    let tracks: [PodTrack]

    static func == (lhs: PodArtist, rhs: PodArtist) -> Bool { lhs.id == rhs.id }
    func hash(into hasher: inout Hasher) { hasher.combine(id) }
}

struct PodPlaylist: Identifiable, Hashable {
    let id: String
    let name: String
    let tracks: [PodTrack]

    static func == (lhs: PodPlaylist, rhs: PodPlaylist) -> Bool { lhs.id == rhs.id }
    func hash(into hasher: inout Hasher) { hasher.combine(id) }
}

enum DemoCatalog {
    static let tracks: [PodTrack] = [
        PodTrack(id: "demo-1", title: "Midnight Drive 1984", artist: "Tokyo Cassette Club", album: "Neon Expressway", genre: "Lounge", bpm: 94, duration: 238, accentHex: 0x2B59C3),
        PodTrack(id: "demo-2", title: "Plastic Breeze", artist: "Haruka Sato", album: "Summer Side A", genre: "Pop", bpm: 118, duration: 254, accentHex: 0xE63946),
        PodTrack(id: "demo-3", title: "Spin Wheel Memories", artist: "Cupertino Acoustic", album: "1000 Songs", genre: "Acoustic", bpm: 84, duration: 196, accentHex: 0x457B9D),
        PodTrack(id: "demo-4", title: "Chrome Tape Type II", artist: "Analog FM", album: "Magnetic Dreams", genre: "Chill", bpm: 88, duration: 271, accentHex: 0xF4A261),
        PodTrack(id: "demo-5", title: "Rain on Shibuya Crossing", artist: "Tokyo Cassette Club", album: "Neon Expressway", genre: "Ballad", bpm: 78, duration: 215, accentHex: 0x2A9D8F),
        PodTrack(id: "demo-6", title: "Sunday Morning Tape", artist: "Haruka Sato", album: "Summer Side A", genre: "Easy Listening", bpm: 102, duration: 203, accentHex: 0x6D597A),
        PodTrack(id: "demo-7", title: "Pocket Symphony", artist: "Cupertino Acoustic", album: "1000 Songs", genre: "Rock", bpm: 136, duration: 249, accentHex: 0x1D3557),
        PodTrack(id: "demo-8", title: "Auto-Reverse Side B", artist: "Analog FM", album: "Magnetic Dreams", genre: "Dance", bpm: 126, duration: 227, accentHex: 0xE76F51)
    ]
}

extension TimeInterval {
    var formattedMMSS: String {
        guard isFinite && !isNaN && self >= 0 else { return "0:00" }
        let total = Int(self)
        let mins = total / 60
        let secs = total % 60
        return String(format: "%d:%02d", mins, secs)
    }
}
