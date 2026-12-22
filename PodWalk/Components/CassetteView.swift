import SwiftUI

struct CassetteView: View {
    let track: PodTrack?
    let isPlaying: Bool
    let progress: Double // 0.0 ... 1.0
    let style: WalkmanStyle
    var language: AppLanguage = .zhHant
    var deckHeight: CGFloat = 216

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: !isPlaying)) { context in
            let angle = isPlaying ? (context.date.timeIntervalSinceReferenceDate * 110).truncatingRemainder(dividingBy: 360) : 0
            cassetteBody(reelAngle: angle)
        }
    }

    private func cassetteBody(reelAngle: Double) -> some View {
        let clampedProgress = max(0.0, min(1.0, progress))
        let spoolScale = min(1.08, max(0.78, deckHeight / 212))
        // Keep maximum tape diameter safely inside circular spool frame so it NEVER clips to a square
        let leftTapeRadius: CGFloat = (19 + CGFloat(1.0 - clampedProgress) * 14) * spoolScale
        let rightTapeRadius: CGFloat = (19 + CGFloat(clampedProgress) * 14) * spoolScale
        let spoolBox: CGFloat = 72 * spoolScale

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

            VStack(spacing: 8) {
                // Top paper label
                HStack(alignment: .center, spacing: 10) {
                    ArtworkView(track: track, size: 40, cornerRadius: 4)
                        .overlay(
                            RoundedRectangle(cornerRadius: 4)
                                .stroke(Color.black.opacity(0.25), lineWidth: 0.8)
                        )

                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 6) {
                            Text("SIDE A")
                                .font(.system(size: 8.5, weight: .black, design: .monospaced))
                                .padding(.horizontal, 4)
                                .padding(.vertical, 1)
                                .background(Color.black)
                                .foregroundColor(.white)
                                .cornerRadius(2)

                            Text("CrO₂ TYPE II · 90")
                                .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                                .foregroundColor(Color(hex: 0x374151))
                                .lineLimit(1)

                            Spacer(minLength: 0)
                        }

                        Text(track?.title ?? L10n.t(.cassetteNoTape, language))
                            .font(.system(size: 13, weight: .bold))
                            .foregroundColor(.black)
                            .lineLimit(1)

                        Text(track?.artist ?? L10n.t(.cassetteTapEjectHint, language))
                            .font(.system(size: 10.5, weight: .medium))
                            .foregroundColor(Color(hex: 0x4B5563))
                            .lineLimit(1)
                    }
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(labelBackground)
                .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                .padding(.horizontal, 16)
                .padding(.top, 12)

                // Transparent tape window with circular dual rotating reels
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
                        .frame(width: 144, height: 12)
                        .opacity(0.65)

                    HStack(spacing: 48 * spoolScale) {
                        tapeSpool(tapeRadius: leftTapeRadius, angle: -reelAngle, boxSize: spoolBox, scale: spoolScale)
                        tapeSpool(tapeRadius: rightTapeRadius, angle: -reelAngle, boxSize: spoolBox, scale: spoolScale)
                    }

                    // Center measurement scale ticks
                    VStack(spacing: 2) {
                        Text("100  50  0")
                            .font(.system(size: 7.5, weight: .bold, design: .monospaced))
                            .foregroundColor(.white.opacity(0.45))
                        Rectangle()
                            .fill(Color.white.opacity(0.18))
                            .frame(width: 52, height: 1)
                    }
                }
                .frame(maxHeight: .infinity)
                .padding(.horizontal, 22)

                // Bottom capstan cutout
                HStack(spacing: 34) {
                    Circle().fill(Color.black.opacity(0.75)).frame(width: 9, height: 9)
                    RoundedRectangle(cornerRadius: 2)
                        .fill(Color.black.opacity(0.75))
                        .frame(width: 42, height: 7)
                    Circle().fill(Color.black.opacity(0.75)).frame(width: 9, height: 9)
                }
                .padding(.horizontal, 24)
                .padding(.vertical, 6)
                .background(Color(hex: 0x1D2026))
                .clipShape(RoundedRectangle(cornerRadius: 5))
                .padding(.bottom, 10)
            }
        }
        .frame(height: deckHeight)
    }

    private func tapeSpool(tapeRadius: CGFloat, angle: Double, boxSize: CGFloat, scale: CGFloat) -> some View {
        ZStack {
            // Magnetic tape roll (always a crisp circle)
            Circle()
                .fill(
                    RadialGradient(
                        colors: [Color(hex: 0x2E1F1A), Color(hex: 0x52382E), Color(hex: 0x241713)],
                        center: .center,
                        startRadius: 11 * scale,
                        endRadius: tapeRadius
                    )
                )
                .frame(width: tapeRadius * 2, height: tapeRadius * 2)
                .overlay(
                    Circle()
                        .stroke(Color.black.opacity(0.45), lineWidth: 0.8)
                )

            // White hub ring
            Circle()
                .fill(Color(hex: 0xECEFF3))
                .frame(width: 28 * scale, height: 28 * scale)

            // Inner cutout
            Circle()
                .fill(Color(hex: 0x111317))
                .frame(width: 15 * scale, height: 15 * scale)

            // 6 gear teeth rotating
            ForEach(0..<6, id: \.self) { i in
                Rectangle()
                    .fill(Color(hex: 0xECEFF3))
                    .frame(width: 2.4 * scale, height: 4.5 * scale)
                    .offset(y: -7.5 * scale)
                    .rotationEffect(.degrees(Double(i) * 60))
            }
            .rotationEffect(.degrees(angle))
        }
        .frame(width: boxSize, height: boxSize)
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
