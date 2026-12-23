import SwiftUI

/// Authentic Sony Walkman standby screensaver (Retro Digital Clock & Classic Flowing Wave)
/// Activates after idle timeout on Now Playing; wakes instantly on any hardware button press.
struct WalkmanScreensaverView: View {
    let style: WalkmanScreensaverStyle
    let accent: Color
    let track: PodTrack?
    let isPlaying: Bool
    let isHoldLocked: Bool
    let isHoldBlinkDimmed: Bool
    let language: AppLanguage
    let isCompact: Bool

    private var yellowHoldBadge: some View {
        Text("HOLD")
            .font(.system(size: 8.5, weight: .black, design: .monospaced))
            .tracking(0.4)
            .foregroundColor(Color(hex: 0x111317))
            .padding(.horizontal, 4.5)
            .padding(.vertical, 1.5)
            .background(Color(hex: 0xFACC15))
            .cornerRadius(2)
            .opacity(isHoldBlinkDimmed ? 0.12 : 1.0)
    }

    var body: some View {
        TimelineView(.animation(minimumInterval: style == .retroWave ? (1.0 / 20.0) : 1.0)) { context in
            let now = context.date
            ZStack {
                Color(hex: 0x030508)

                switch style {
                case .digitalClock:
                    digitalClockContent(now: now)
                case .retroWave:
                    retroWaveContent(now: now)
                case .off:
                    EmptyView()
                }
            }
        }
    }

    private func digitalClockContent(now: Date) -> some View {
        let timeStr = Self.timeFormatter.string(from: now)
        let secStr = Self.secondsFormatter.string(from: now)
        let dateStr = Self.dateFormatter.string(from: now)

        return ZStack(alignment: .topLeading) {
            VStack(spacing: isCompact ? 6 : 10) {
                Spacer(minLength: 4)

                Text(dateStr)
                    .font(.system(size: isCompact ? 10 : 11, weight: .semibold, design: .monospaced))
                    .tracking(1.6)
                    .foregroundColor(accent.opacity(0.75))

                HStack(alignment: .lastTextBaseline, spacing: 4) {
                    Text(timeStr)
                        .font(.system(size: isCompact ? 42 : 52, weight: .bold, design: .monospaced))
                        .foregroundColor(.white)
                        .shadow(color: accent.opacity(0.65), radius: 10, x: 0, y: 0)
                    Text(secStr)
                        .font(.system(size: isCompact ? 16 : 20, weight: .semibold, design: .monospaced))
                        .foregroundColor(accent)
                }

                if let track {
                    HStack(spacing: 6) {
                        Image(systemName: isPlaying ? "play.fill" : "pause.fill")
                            .font(.system(size: 8.5, weight: .bold))
                            .foregroundColor(Color(hex: 0x84CC16))
                        Text("\(track.title) — \(track.artist)")
                            .font(.system(size: isCompact ? 10 : 11, weight: .medium))
                            .foregroundColor(.white.opacity(0.76))
                            .lineLimit(1)
                    }
                    .padding(.horizontal, 16)
                }

                Spacer(minLength: 4)

                Text(L10n.t(.screensaverWakeHint, language))
                    .font(.system(size: 9, weight: .medium, design: .monospaced))
                    .foregroundColor(.white.opacity(0.36))
                    .padding(.bottom, 8)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            if isHoldLocked {
                yellowHoldBadge
                    .padding(.leading, 12)
                    .padding(.top, 10)
            }
        }
    }

    private func retroWaveContent(now: Date) -> some View {
        let t = now.timeIntervalSinceReferenceDate
        let timeStr = Self.timeFormatter.string(from: now)

        return ZStack {
            Canvas { ctx, size in
                let w = size.width
                let h = size.height
                let midY = h * 0.52
                let waveConfigs: [(amp: CGFloat, freq: CGFloat, speed: Double, phase: Double, opacity: Double, width: CGFloat)] = [
                    (h * 0.16, 1.8, 0.85, 0.0, 0.55, 2.2),
                    (h * 0.12, 2.4, 1.15, 1.7, 0.35, 1.6),
                    (h * 0.09, 3.1, 0.65, 3.2, 0.25, 1.2)
                ]

                for cfg in waveConfigs {
                    var path = Path()
                    let step: CGFloat = 4
                    var x: CGFloat = 0
                    while x <= w + step {
                        let norm = Double(x / max(1, w))
                        let y = midY + cfg.amp * CGFloat(sin(norm * Double(cfg.freq) * .pi * 2 + t * cfg.speed + cfg.phase))
                        if x == 0 {
                            path.move(to: CGPoint(x: x, y: y))
                        } else {
                            path.addLine(to: CGPoint(x: x, y: y))
                        }
                        x += step
                    }
                    ctx.stroke(path, with: .color(accent.opacity(cfg.opacity)), lineWidth: cfg.width)
                }
            }
            .drawingGroup()

            VStack(spacing: 4) {
                HStack(spacing: 8) {
                    Text(timeStr)
                        .font(.system(size: isCompact ? 13 : 15, weight: .bold, design: .monospaced))
                        .foregroundColor(.white.opacity(0.85))
                    if isHoldLocked {
                        yellowHoldBadge
                    }
                    Spacer()
                    Image(systemName: isPlaying ? "waveform" : "pause.fill")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(accent)
                }
                .padding(.horizontal, 14)
                .padding(.top, 10)

                Spacer()

                if let track {
                    VStack(spacing: 2) {
                        Text(track.title)
                            .font(.system(size: isCompact ? 12 : 13.5, weight: .bold))
                            .foregroundColor(.white.opacity(0.92))
                            .lineLimit(1)
                        Text(track.artist)
                            .font(.system(size: 10, weight: .medium))
                            .foregroundColor(accent.opacity(0.85))
                            .lineLimit(1)
                    }
                    .padding(.horizontal, 16)
                }

                Text(L10n.t(.screensaverWakeHint, language))
                    .font(.system(size: 8.5, weight: .medium, design: .monospaced))
                    .foregroundColor(.white.opacity(0.38))
                    .padding(.top, 4)
                    .padding(.bottom, 8)
            }
        }
    }

    private static let timeFormatter: DateFormatter = {
        let df = DateFormatter()
        df.dateFormat = "HH:mm"
        return df
    }()

    private static let secondsFormatter: DateFormatter = {
        let df = DateFormatter()
        df.dateFormat = ":ss"
        return df
    }()

    private static let dateFormatter: DateFormatter = {
        let df = DateFormatter()
        df.dateFormat = "EEE  yyyy.MM.dd"
        return df
    }()
}
