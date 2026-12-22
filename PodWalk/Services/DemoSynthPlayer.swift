import AVFoundation
import Foundation

/// Lightweight real-time Lo-Fi retro electric piano synthesizer for Demo Mode,
/// so users immediately hear warm audio when testing playback controls without needing bundled MP3s.
final class DemoSynthPlayer {
    private var engine: AVAudioEngine?
    private var sourceNode: AVAudioSourceNode?

    // Shared render state (accessed on audio render thread & main thread)
    private let stateLock = NSLock()
    private var isRendering: Bool = false
    private var trackSeed: Int = 0
    private var sampleCursor: Double = 0
    private var sampleRate: Double = 44100

    // 8 distinct nostalgic chord progressions (frequencies in Hz, 4 chords per track, 3-note chords)
    private static let progressions: [[[Double]]] = [
        // 0: Midnight Drive 1984 (Fmaj7 - Em7 - Dm7 - Cmaj7)
        [[174.61, 220.00, 261.63, 329.63], [164.81, 196.00, 246.94, 293.66], [146.83, 174.61, 220.00, 261.63], [130.81, 164.81, 196.00, 246.94]],
        // 1: Plastic Breeze (City Pop Am7 - Dm7 - G7 - Cmaj7)
        [[220.00, 261.63, 329.63, 392.00], [146.83, 220.00, 261.63, 349.23], [196.00, 246.94, 293.66, 349.23], [130.81, 196.00, 246.94, 329.63]],
        // 2: Click Wheel Memories (Warm Acoustic C - G - Am - F)
        [[130.81, 196.00, 261.63, 329.63], [196.00, 246.94, 293.66, 392.00], [220.00, 261.63, 329.63, 440.00], [174.61, 220.00, 261.63, 349.23]],
        // 3: Chrome Tape Type II (Dreamy Ebmaj7 - Cm7 - Fm7 - Bb7)
        [[155.56, 196.00, 233.08, 293.66], [130.81, 155.56, 196.00, 233.08], [174.61, 207.65, 261.63, 311.13], [116.54, 146.83, 174.61, 207.65]],
        // 4: Rain on Shibuya Crossing (Lo-Fi Dmaj7 - Bm7 - Em7 - A7)
        [[146.83, 185.00, 220.00, 277.18], [123.47, 146.83, 185.00, 220.00], [164.81, 196.00, 246.94, 293.66], [110.00, 138.59, 164.81, 196.00]],
        // 5: Sunday Morning Walkman (Bright Gmaj7 - Em7 - Cmaj7 - D6)
        [[196.00, 246.94, 293.66, 369.99], [164.81, 196.00, 246.94, 329.63], [130.81, 164.81, 196.00, 246.94], [146.83, 185.00, 220.00, 246.94]],
        // 6: Pocket Symphony (Nostalgic Bbmaj7 - Gm7 - Cm7 - F7)
        [[116.54, 146.83, 174.61, 220.00], [196.00, 233.08, 293.66, 349.23], [130.81, 155.56, 196.00, 233.08], [174.61, 220.00, 261.63, 311.13]],
        // 7: Auto-Reverse Side B (Synthwave Cm - Ab - Eb - Bb)
        [[130.81, 155.56, 196.00, 261.63], [207.65, 261.63, 311.13, 415.30], [155.56, 196.00, 233.08, 311.13], [116.54, 146.83, 174.61, 233.08]]
    ]

    private static let tempos: [Double] = [84, 96, 90, 78, 80, 92, 86, 102]

    deinit {
        stop()
    }

    func play(trackIndex: Int, atTime: TimeInterval) {
        ensureAudioSessionActive()
        setupEngineIfNeeded()

        stateLock.lock()
        trackSeed = abs(trackIndex) % Self.progressions.count
        sampleCursor = max(0, atTime) * sampleRate
        isRendering = true
        stateLock.unlock()

        if let engine, !engine.isRunning {
            do {
                try engine.start()
            } catch {
                // Retry once after audio session reactivation
                ensureAudioSessionActive()
                try? engine.start()
            }
        }
    }

    func pause() {
        stateLock.lock()
        isRendering = false
        stateLock.unlock()
    }

    func stop() {
        stateLock.lock()
        isRendering = false
        sampleCursor = 0
        stateLock.unlock()

        if let engine, engine.isRunning {
            engine.stop()
        }
    }

    func seek(to time: TimeInterval) {
        stateLock.lock()
        sampleCursor = max(0, time) * sampleRate
        stateLock.unlock()
    }

    private func ensureAudioSessionActive() {
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .default, options: [])
            try session.setActive(true)
        } catch {
            // Non-fatal
        }
    }

    private func setupEngineIfNeeded() {
        guard engine == nil else { return }

        let newEngine = AVAudioEngine()
        let outputFormat = newEngine.outputNode.inputFormat(forBus: 0)
        let sr = outputFormat.sampleRate > 0 ? outputFormat.sampleRate : 44100.0
        sampleRate = sr

        guard let format = AVAudioFormat(standardFormatWithSampleRate: sr, channels: 2) else { return }

        let node = AVAudioSourceNode(format: format) { [weak self] _, _, frameCount, audioBufferList -> OSStatus in
            guard let self else { return noErr }
            let ablPointer = UnsafeMutableAudioBufferListPointer(audioBufferList)

            self.stateLock.lock()
            let active = self.isRendering
            let seed = self.trackSeed
            var cursor = self.sampleCursor
            let currentSR = self.sampleRate
            if active {
                self.sampleCursor += Double(frameCount)
            }
            self.stateLock.unlock()

            guard active else {
                for buffer in ablPointer {
                    if let data = buffer.mData {
                        memset(data, 0, Int(buffer.mDataByteSize))
                    }
                }
                return noErr
            }

            let chords = Self.progressions[seed]
            let bpm = Self.tempos[seed]
            let beatDuration = 60.0 / bpm
            let barDuration = beatDuration * 4.0

            let leftPtr = ablPointer.count > 0 ? ablPointer[0].mData?.assumingMemoryBound(to: Float.self) : nil
            let rightPtr = ablPointer.count > 1 ? ablPointer[1].mData?.assumingMemoryBound(to: Float.self) : nil

            for frame in 0..<Int(frameCount) {
                let t = (cursor + Double(frame)) / currentSR

                let barIndex = Int(t / barDuration) % chords.count
                let timeInBar = t.truncatingRemainder(dividingBy: barDuration)
                let beatInBar = Int(timeInBar / beatDuration)
                let timeInBeat = timeInBar.truncatingRemainder(dividingBy: beatDuration)

                let chord = chords[barIndex]

                // Gentle electric piano chord envelope per bar
                let attack = min(1.0, timeInBar / 0.03)
                let decay = exp(-timeInBar * 0.85)
                let chordEnv = attack * (0.35 + 0.65 * decay)

                // Subtle Rhodes chorus/vibrato
                let vib = 1.0 + 0.0022 * sin(2.0 * .pi * 4.8 * t)

                var sampleL = 0.0
                var sampleR = 0.0

                for (idx, freq) in chord.enumerated() {
                    let f = freq * vib
                    // Fundamental + soft 2nd harmonic for warm electric piano tone
                    let tone = sin(2.0 * .pi * f * t) + 0.22 * sin(2.0 * .pi * f * 2.0 * t) * exp(-timeInBar * 1.8)
                    let pan = (idx % 2 == 0) ? 0.56 : 0.44
                    sampleL += tone * pan
                    sampleR += tone * (1.0 - pan)
                }

                // Soft arpeggio pluck on each beat so the groove feels alive
                let arpFreq = chord[beatInBar % chord.count] * 2.0
                let arpEnv = min(1.0, timeInBeat / 0.012) * exp(-timeInBeat * 4.2)
                let arpTone = sin(2.0 * .pi * arpFreq * t) * arpEnv * 0.42

                // Warm sub-bass on root note
                let bassFreq = chord[0] * 0.5
                let bassEnv = min(1.0, timeInBar / 0.04) * exp(-timeInBar * 0.6)
                let bassTone = sin(2.0 * .pi * bassFreq * t) * bassEnv * 0.55

                let masterGain = 0.14
                let outL = Float((sampleL * chordEnv + arpTone + bassTone) * masterGain)
                let outR = Float((sampleR * chordEnv + arpTone * 0.9 + bassTone) * masterGain)

                leftPtr?[frame] = max(-0.85, min(0.85, outL))
                rightPtr?[frame] = max(-0.85, min(0.85, outR))
            }

            return noErr
        }

        newEngine.attach(node)
        newEngine.connect(node, to: newEngine.mainMixerNode, format: format)
        self.engine = newEngine
        self.sourceNode = node
    }
}
