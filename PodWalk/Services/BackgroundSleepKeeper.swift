import AVFoundation
import Foundation

/// Lightweight silent-PCM background keep-alive used strictly while a Sleep Timer is active.
/// Keeps PodWalk awake behind the Lock Screen or other apps without interrupting Apple Music,
/// and shuts itself down immediately once the timer expires or is cancelled.
final class BackgroundSleepKeeper {
    private var silentPlayer: AVAudioPlayer?
    private(set) var isActive: Bool = false

    func start() {
        guard !isActive else {
            ensurePlayingIfNeeded()
            return
        }

        configureMixingAudioSession()

        do {
            let wavData = Self.makeSilentWAVData(durationSeconds: 2, sampleRate: 8000)
            let player = try AVAudioPlayer(data: wavData, fileTypeHint: AVFileType.wav.rawValue)
            player.numberOfLoops = -1
            // Non-zero gain on all-zero PCM samples keeps iOS background audio active while outputting 100% digital silence.
            player.volume = 0.05
            player.prepareToPlay()
            if player.play() {
                silentPlayer = player
                isActive = true
            }
        } catch {
            isActive = false
        }
    }

    func ensurePlayingIfNeeded() {
        guard isActive else { return }
        configureMixingAudioSession()
        if let player = silentPlayer, !player.isPlaying {
            player.play()
        }
    }

    func stop() {
        isActive = false
        silentPlayer?.stop()
        silentPlayer = nil
    }

    /// Brief exclusive audio session assertion used only as a fallback if the system music daemon
    /// ignores `player.pause()` while the app is running in the background.
    func interruptSystemAudioAndRelease() {
        stop()
        let session = AVAudioSession.sharedInstance()
        do {
            try session.setCategory(.playback, mode: .default, options: [])
            try session.setActive(true)
            // Deactivate WITHOUT .notifyOthersOnDeactivation so Apple Music stays paused.
            try session.setActive(false)
        } catch {
            // Non-fatal fallback
        }
    }

    private func configureMixingAudioSession() {
        let session = AVAudioSession.sharedInstance()
        do {
            try session.setCategory(.playback, mode: .default, options: [.mixWithOthers])
            try session.setActive(true)
        } catch {
            // Non-fatal
        }
    }

    /// Generates an in-memory mono 16-bit PCM WAV buffer containing pure digital silence (all zero samples).
    private static func makeSilentWAVData(durationSeconds: Int, sampleRate: UInt32) -> Data {
        let numChannels: UInt16 = 1
        let bitsPerSample: UInt16 = 16
        let byteRate: UInt32 = sampleRate * UInt32(numChannels) * UInt32(bitsPerSample / 8)
        let blockAlign: UInt16 = numChannels * (bitsPerSample / 8)
        let dataSize: UInt32 = byteRate * UInt32(max(1, durationSeconds))
        let chunkSize: UInt32 = 36 + dataSize

        var data = Data(capacity: Int(44 + dataSize))
        data.append(contentsOf: [0x52, 0x49, 0x46, 0x46]) // "RIFF"
        appendLE(&data, chunkSize)
        data.append(contentsOf: [0x57, 0x41, 0x56, 0x45]) // "WAVE"
        data.append(contentsOf: [0x66, 0x6D, 0x74, 0x20]) // "fmt "
        appendLE(&data, UInt32(16))                       // Subchunk1Size (PCM)
        appendLE(&data, UInt16(1))                        // AudioFormat = 1 (PCM)
        appendLE(&data, numChannels)
        appendLE(&data, sampleRate)
        appendLE(&data, byteRate)
        appendLE(&data, blockAlign)
        appendLE(&data, bitsPerSample)
        data.append(contentsOf: [0x64, 0x61, 0x74, 0x61]) // "data"
        appendLE(&data, dataSize)
        data.append(Data(count: Int(dataSize)))           // Pure silence
        return data
    }

    private static func appendLE<T: FixedWidthInteger>(_ data: inout Data, _ value: T) {
        var le = value.littleEndian
        withUnsafeBytes(of: &le) { data.append(contentsOf: $0) }
    }
}
