import AVFoundation
import AudioToolbox
import UIKit

@MainActor
final class HapticManager {
    static let shared = HapticManager()

    private let selectionGenerator = UISelectionFeedbackGenerator()
    private let lightImpact = UIImpactFeedbackGenerator(style: .light)
    private let mediumImpact = UIImpactFeedbackGenerator(style: .medium)
    private let rigidImpact = UIImpactFeedbackGenerator(style: .rigid)
    private let heavyImpact = UIImpactFeedbackGenerator(style: .heavy)
    private let notificationGenerator = UINotificationFeedbackGenerator()
    private var cassetteFlipPlayer: AVAudioPlayer?

    private init() {
        prepareAll()
        prepareCassetteFlipAudio()
    }

    func prepareAll() {
        selectionGenerator.prepare()
        lightImpact.prepare()
        mediumImpact.prepare()
        rigidImpact.prepare()
        heavyImpact.prepare()
        notificationGenerator.prepare()
    }

    /// Classic iPod Click Wheel tick: crisp Taptic click + optional subtle acoustic click
    func wheelTick(haptics: Bool, sound: Bool) {
        if haptics {
            selectionGenerator.selectionChanged()
            selectionGenerator.prepare()
        }
        if sound {
            // System keyboard/picker subtle mechanical tick (1104)
            AudioServicesPlaySystemSound(1104)
        }
    }

    /// Center / Menu / Next / Prev button tap on iPod
    func ipodButtonPress(haptics: Bool, sound: Bool) {
        if haptics {
            lightImpact.impactOccurred(intensity: 0.85)
            lightImpact.prepare()
        }
        if sound {
            AudioServicesPlaySystemSound(1105)
        }
    }

    /// Walkman mechanical transport button (PLAY / STOP / REW / FF) with heavier tactile clunk
    func walkmanMechanicalClick(haptics: Bool, sound: Bool) {
        if haptics {
            rigidImpact.impactOccurred(intensity: 1.0)
            rigidImpact.prepare()
        }
        if sound {
            AudioServicesPlaySystemSound(1103)
        }
    }

    /// Authentic 2-stage metallic cassette flip "KA-CLACK!" mechanical sound + double haptic
    /// Synthesized in-memory as PCM WAV and mixed cleanly with Apple Music playback.
    func cassetteFlipMetallicClack(haptics: Bool, sound: Bool) {
        if haptics {
            rigidImpact.impactOccurred(intensity: 0.95)
            rigidImpact.prepare()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.16) { [weak self] in
                guard let self else { return }
                self.heavyImpact.impactOccurred(intensity: 1.0)
                self.heavyImpact.prepare()
            }
        }
        if sound {
            if cassetteFlipPlayer == nil {
                prepareCassetteFlipAudio()
            }
            if let player = cassetteFlipPlayer {
                player.currentTime = 0
                player.play()
            } else {
                AudioServicesPlaySystemSound(1103)
            }
        }
    }

    /// Mode switch / confirmation feedback
    func modeSwitch(haptics: Bool) {
        guard haptics else { return }
        mediumImpact.impactOccurred()
        mediumImpact.prepare()
    }

    /// Subtle warning feedback when mode switching or HOLD is locked
    func lockedBump(haptics: Bool) {
        guard haptics else { return }
        notificationGenerator.notificationOccurred(.warning)
        notificationGenerator.prepare()
    }

    // MARK: - Metallic Cassette Auto-Reverse "KA-CLACK!" Synthesizer

    private func prepareCassetteFlipAudio() {
        let wavData = Self.synthesizeMetallicFlipWAV()
        do {
            let player = try AVAudioPlayer(data: wavData)
            player.volume = 0.92
            player.prepareToPlay()
            cassetteFlipPlayer = player
        } catch {
            cassetteFlipPlayer = nil
        }
    }

    private static func synthesizeMetallicFlipWAV() -> Data {
        let sampleRate = 44_100
        let duration: Double = 0.30
        let numSamples = Int(Double(sampleRate) * duration)
        var pcm = [Int16](repeating: 0, count: numSamples)

        // Deterministic PRNG for crisp metallic friction & transient bursts
        var seed: UInt64 = 0x5EED_CAFE_1979
        @inline(__always) func nextNoise() -> Double {
            seed = seed &* 6364136223846793005 &+ 1442695040888963407
            let val = Double(Int64(bitPattern: seed) >> 33) / Double(Int32.max)
            return val
        }

        var prevNoise: Double = 0

        for i in 0..<numSamples {
            let t = Double(i) / Double(sampleRate)
            let rawN = nextNoise()
            // High-pass filtered noise for metallic ping / latch bite
            let hpNoise = rawN - 0.85 * prevNoise
            prevNoise = rawN

            var sample: Double = 0

            // Stage 1 (0ms..45ms): Metallic latch release "KA-"
            if t < 0.048 {
                let envClick = exp(-t / 0.0045)
                let envRing = exp(-t / 0.016)
                let ring = sin(2 * .pi * 2680 * t) * 0.42
                    + sin(2 * .pi * 4260 * t) * 0.30
                    + sin(2 * .pi * 6350 * t) * 0.18
                let thump = sin(2 * .pi * 240 * t) * exp(-t / 0.011) * 0.40
                sample += (hpNoise * envClick * 0.85 + ring * envRing * 0.55 + thump) * 0.78
            }

            // Stage 2 (50ms..145ms): Crisp mechanical gear slide / spring tension
            if t >= 0.048 && t < 0.148 {
                let lt = t - 0.048
                let gate = sin(.pi * (lt / 0.10))
                let teeth = 0.5 + 0.5 * sin(2 * .pi * 95 * lt)
                sample += (hpNoise * 0.14 * teeth + sin(2 * .pi * 1320 * lt) * 0.05) * gate
            }

            // Stage 3 (155ms..295ms): Heavy steel cassette lock-in "-CLACK!"
            if t >= 0.155 {
                let lt = t - 0.155
                let envSnap = exp(-lt / 0.0055)
                let envMetal = exp(-lt / 0.026)
                let envBody = exp(-lt / 0.020)

                let bodyThud = (sin(2 * .pi * 145 * lt) * 0.65 + sin(2 * .pi * 310 * lt) * 0.35) * envBody
                let steelClink = (
                    sin(2 * .pi * 1890 * lt) * 0.42
                    + sin(2 * .pi * 3420 * lt) * 0.34
                    + sin(2 * .pi * 5180 * lt) * 0.24
                ) * envMetal

                // Tiny secondary latch micro-bounce at +18ms
                var bounce: Double = 0
                if lt >= 0.018 {
                    let bt = lt - 0.018
                    bounce = (hpNoise * 0.35 + sin(2 * .pi * 3950 * bt) * 0.30) * exp(-bt / 0.009)
                }

                sample += (hpNoise * envSnap * 0.95 + bodyThud * 0.80 + steelClink * 0.70 + bounce * 0.45)
            }

            // Soft saturation limiter so transients stay punchy without digital clipping
            let limited = tanh(sample * 1.15)
            pcm[i] = Int16(max(-32767, min(32767, Int(limited * 32767.0))))
        }

        // Pack into standard 16-bit mono PCM WAV
        let dataBytes = numSamples * 2
        let riffSize = UInt32(36 + dataBytes)
        var wav = Data(capacity: 44 + dataBytes)

        func appendUInt32LE(_ v: UInt32) {
            var le = v.littleEndian
            wav.append(Data(bytes: &le, count: 4))
        }
        func appendUInt16LE(_ v: UInt16) {
            var le = v.littleEndian
            wav.append(Data(bytes: &le, count: 2))
        }

        wav.append(contentsOf: [0x52, 0x49, 0x46, 0x46]) // "RIFF"
        appendUInt32LE(riffSize)
        wav.append(contentsOf: [0x57, 0x41, 0x56, 0x45]) // "WAVE"
        wav.append(contentsOf: [0x66, 0x6D, 0x74, 0x20]) // "fmt "
        appendUInt32LE(16)                                // PCM chunk size
        appendUInt16LE(1)                                 // PCM format
        appendUInt16LE(1)                                 // Mono
        appendUInt32LE(UInt32(sampleRate))
        appendUInt32LE(UInt32(sampleRate * 2))            // Byte rate
        appendUInt16LE(2)                                 // Block align
        appendUInt16LE(16)                                // Bits per sample
        wav.append(contentsOf: [0x64, 0x61, 0x74, 0x61]) // "data"
        appendUInt32LE(UInt32(dataBytes))

        pcm.withUnsafeBufferPointer { buf in
            wav.append(UnsafeBufferPointer(start: UnsafeRawPointer(buf.baseAddress!).assumingMemoryBound(to: UInt8.self), count: dataBytes))
        }
        return wav
    }
}
