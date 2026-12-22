import SwiftUI

struct CassetteView: View {
    let track: PodTrack?
    let isPlaying: Bool
    let progress: Double // 0.0 ... 1.0
    let style: WalkmanStyle

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: !isPlaying)) { context in
            let angle = isPlaying ? (context.date.timeIntervalSinceReferenceDate * 110).truncatingRemainder(dividingBy: 360) : 0
            cassetteBody(reelAngle: angle)
        }
    }

    private func cassetteBody(reelAngle: Double) -> some View {
        let clampedProgress = max(0.0, min(1.0, progress))
        // Left spool shrinks as playback progresses; right spool grows
        let leftTapeRadius: CGFloat = 24 + CGFloat(1.0 - clampedProgress) * 18
        let rightTapeRadius: CGFloat = 24 + CGFloat(clampedProgress) * 18

        return ZStack {
            // Outer cassette plastic shell
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [Color(hex: 0x262930), Color(hex: 0x17191E)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(Color.white.opacity(0.16), lineWidth: 1.2)
                )
                .shadow(color: .black.opacity(0.45), radius: 8, x: 0, y: 4)

            // Corner screws
            VStack {
                HStack {
                    screwDot
                    Spacer()
                    screwDot
                }
                Spacer()
                HStack {
                    screwDot
                    Spacer()
                    screwDot
                }
            }
            .padding(10)

            // Top paper label
            VStack(spacing: 8) {
                HStack(alignment: .top, spacing: 10) {
                    ArtworkView(track: track, size: 42, cornerRadius: 4)
                        .overlay(
                            RoundedRectangle(cornerRadius: 4)
                                .stroke(Color.black.opacity(0.25), lineWidth: 0.8)
                        )

                    VStack(alignment: .leading, spacing: 2) {
                        HStack {
                            Text("SIDE A")
                                .font(.system(size: 9, weight: .black, design: .monospaced))
                                .padding(.horizontal, 4)
                                .padding(.vertical, 1)
                                .background(Color.black)
                                .foregroundColor(.white)
                                .cornerRadius(2)

                            Text("CrO₂ TYPE II · 90")
                                .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                                .foregroundColor(Color(hex: 0x374151))

                            Spacer()
                        }

                        Text(track?.title ?? "NO TAPE LOADED")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundColor(.black)
                            .lineLimit(1)

                        Text(track?.artist ?? "點擊下方 EJECT 選擇音樂")
                            .font(.system(size: 10.5, weight: .medium))
                            .foregroundColor(Color(hex: 0x4B5563))
                            .lineLimit(1)
                    }
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(labelBackground)
                .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                .padding(.horizontal, 16)
                .padding(.top, 14)

                // Transparent tape window with dual rotating reels
                ZStack {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(Color(hex: 0x0B0D10))
                        .overlay(
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .stroke(Color.white.opacity(0.14), lineWidth: 1)
                        )

                    // Magnetic tape bridge between spools
                    Rectangle()
                        .fill(Color(hex: 0x3D2B24))
                        .frame(width: 150, height: 14)
                        .opacity(0.6)

                    HStack(spacing: 56) {
                        tapeSpool(tapeRadius: leftTapeRadius, angle: -reelAngle)
                        tapeSpool(tapeRadius: rightTapeRadius, angle: -reelAngle)
                    }

                    // Center measurement scale ticks
                    VStack(spacing: 2) {
                        Text("100   50   0")
                            .font(.system(size: 7.5, weight: .bold, design: .monospaced))
                            .foregroundColor(.white.opacity(0.45))
                        Rectangle()
                            .fill(Color.white.opacity(0.18))
                            .frame(width: 58, height: 1)
                    }
                }
                .frame(height: 82)
                .padding(.horizontal, 24)

                // Bottom trapezoid capstan cutout
                HStack(spacing: 36) {
                    Circle().fill(Color.black.opacity(0.75)).frame(width: 10, height: 10)
                    RoundedRectangle(cornerRadius: 2)
                        .fill(Color.black.opacity(0.75))
                        .frame(width: 44, height: 8)
                    Circle().fill(Color.black.opacity(0.75)).frame(width: 10, height: 10)
                }
                .padding(.horizontal, 26)
                .padding(.vertical, 7)
                .background(Color(hex: 0x1D2026))
                .clipShape(RoundedRectangle(cornerRadius: 5))
                .padding(.bottom, 10)
            }
        }
        .frame(height: 212)
    }

    private func tapeSpool(tapeRadius: CGFloat, angle: Double) -> some View {
        ZStack {
            // Magnetic tape roll
            Circle()
                .fill(
                    RadialGradient(
                        colors: [Color(hex: 0x2E1F1A), Color(hex: 0x4A3229), Color(hex: 0x241713)],
                        center: .center,
                        startRadius: 12,
                        endRadius: tapeRadius
                    )
                )
                .frame(width: tapeRadius * 2, height: tapeRadius * 2)

            // White hub ring
            Circle()
                .fill(Color(hex: 0xECEFF3))
                .frame(width: 30, height: 30)

            // Inner cutout
            Circle()
                .fill(Color(hex: 0x111317))
                .frame(width: 16, height: 16)

            // 6 gear teeth rotating
            ForEach(0..<6, id: \.self) { i in
                Rectangle()
                    .fill(Color(hex: 0xECEFF3))
                    .frame(width: 2.5, height: 5)
                    .offset(y: -8)
                    .rotationEffect(.degrees(Double(i) * 60))
            }
            .rotationEffect(.degrees(angle))
        }
        .frame(width: 64, height: 64)
        .clipped()
    }

    private var screwDot: some View {
        Circle()
            .fill(Color(hex: 0x4B5563))
            .frame(width: 6, height: 6)
            .overlay(
                Rectangle()
                    .fill(Color.black.opacity(0.6))
                    .frame(width: 4, height: 1)
            )
    }

    private var labelBackground: LinearGradient {
        switch style {
        case .tpsL2Blue:
            return LinearGradient(
                colors: [Color(hex: 0xF9F5EB), Color(hex: 0xEFE7D4)],
                startPoint: .top,
                endPoint: .bottom
            )
        case .wmGunmetal:
            return LinearGradient(
                colors: [Color(hex: 0xE5E7EB), Color(hex: 0xD1D5DB)],
                startPoint: .top,
                endPoint: .bottom
            )
        case .wmAmber:
            return LinearGradient(
                colors: [Color(hex: 0xFEF3C7), Color(hex: 0xFDE68A)],
                startPoint: .top,
                endPoint: .bottom
            )
        }
    }
}
