import SwiftUI

struct CassetteView: View {
    let track: PodTrack?
    let isPlaying: Bool
    let progress: Double // 0.0 ... 1.0
    let style: WalkmanStyle
    var shellStyle: CassetteShellStyle = .typeII
    var labelFont: CassetteLabelFont = .handwritten
    var isSideB: Bool = false
    var flipAngle: Double = 0
    var language: AppLanguage = .zhHant
    var deckHeight: CGFloat = 216

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: !isPlaying)) { context in
            let rawAngle = isPlaying ? (context.date.timeIntervalSinceReferenceDate * 110).truncatingRemainder(dividingBy: 360) : 0
            cassetteBody(reelAngle: isSideB ? rawAngle : -rawAngle)
        }
        .rotation3DEffect(
            .degrees(flipAngle),
            axis: (x: 0, y: 1, z: 0),
            perspective: 0.48
        )
    }

    private func cassetteBody(reelAngle: Double) -> some View {
        let clampedProgress = max(0.0, min(1.0, progress))
        let effectiveProgress = isSideB ? (1.0 - clampedProgress) : clampedProgress
        let spoolScale = min(1.08, max(0.78, deckHeight / 212))
        // Keep maximum tape diameter safely inside circular spool frame so it NEVER clips to a square
        let leftTapeRadius: CGFloat = (19 + CGFloat(1.0 - effectiveProgress) * 14) * spoolScale
        let rightTapeRadius: CGFloat = (19 + CGFloat(effectiveProgress) * 14) * spoolScale
        let spoolBox: CGFloat = 72 * spoolScale

        return ZStack {
            // Outer cassette shell (4 distinct retro editions)
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(shellFill)
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(shellBorderColor, lineWidth: shellStyle == .typeIV ? 1.6 : 1.2)
                )
                .shadow(color: .black.opacity(0.45), radius: 8, x: 0, y: 4)

            // Internal translucent structural ribs for 90s Crystal Clear shell
            if shellStyle == .clearCrystal {
                ZStack {
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .stroke(Color.white.opacity(0.14), lineWidth: 1)
                        .padding(6)
                    HStack {
                        Circle()
                            .stroke(Color.white.opacity(0.18), lineWidth: 1.2)
                            .frame(width: 14, height: 14)
                        Spacer()
                        Circle()
                            .stroke(Color.white.opacity(0.18), lineWidth: 1.2)
                            .frame(width: 14, height: 14)
                    }
                    .padding(.horizontal, 18)
                    .offset(y: deckHeight * 0.28)
                }
            }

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
                // Top paper label (with optional ruled mixtape lines + handwritten font)
                ZStack {
                    labelBackground

                    if labelFont == .handwritten {
                        VStack(spacing: 12) {
                            Spacer(minLength: 16)
                            Rectangle().fill(Color(hex: 0x3B82F6).opacity(0.18)).frame(height: 0.7)
                            Rectangle().fill(Color(hex: 0x3B82F6).opacity(0.18)).frame(height: 0.7)
                            Spacer(minLength: 4)
                        }
                        .padding(.horizontal, 10)
                    }

                    // Retro top accent stripe for Type I Normal Bias or Type IV Metal
                    if shellStyle == .typeI {
                        VStack {
                            Rectangle()
                                .fill(Color(hex: 0xDC2626))
                                .frame(height: 3.5)
                            Spacer()
                        }
                    } else if shellStyle == .typeIV {
                        VStack {
                            Rectangle()
                                .fill(
                                    LinearGradient(
                                        colors: [Color(hex: 0xFDE047), Color(hex: 0xB45309)],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )
                                )
                                .frame(height: 3.0)
                            Spacer()
                        }
                    }

                    HStack(alignment: .center, spacing: 10) {
                        ArtworkView(track: track, size: 40, cornerRadius: 4)
                            .overlay(
                                RoundedRectangle(cornerRadius: 4)
                                    .stroke(Color.black.opacity(0.25), lineWidth: 0.8)
                            )

                        VStack(alignment: .leading, spacing: 2) {
                            HStack(spacing: 6) {
                                Text(isSideB ? "SIDE B" : "SIDE A")
                                    .font(.system(size: 8.5, weight: .black, design: .monospaced))
                                    .padding(.horizontal, 4)
                                    .padding(.vertical, 1)
                                    .background(isSideB ? Color(hex: 0xEA580C) : (shellStyle == .typeIV ? Color(hex: 0xD4AF37) : Color.black))
                                    .foregroundColor(shellStyle == .typeIV && !isSideB ? Color.black : Color.white)
                                    .cornerRadius(2)

                                Text(tapeSpecBadge)
                                    .font(.system(size: 8.2, weight: .bold, design: .monospaced))
                                    .foregroundColor(labelSecondaryTextColor)
                                    .lineLimit(1)

                                Spacer(minLength: 0)
                            }

                            Text(track?.title ?? L10n.t(.cassetteNoTape, language))
                                .font(titleFont)
                                .italic(labelFont == .handwritten)
                                .foregroundColor(labelPrimaryTextColor)
                                .lineLimit(1)

                            Text(track?.artist ?? L10n.t(.cassetteTapEjectHint, language))
                                .font(artistFont)
                                .italic(labelFont == .handwritten)
                                .foregroundColor(labelSecondaryTextColor)
                                .lineLimit(1)
                        }
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                }
                .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .stroke(shellStyle == .typeIV ? Color(hex: 0xD4AF37).opacity(0.6) : Color.black.opacity(0.14), lineWidth: 0.8)
                )
                .padding(.horizontal, 16)
                .padding(.top, 12)

                // Transparent tape window with circular dual rotating reels
                ZStack {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(shellStyle == .clearCrystal ? Color(hex: 0x090C12).opacity(0.72) : Color(hex: 0x0B0D10))
                        .overlay(
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .stroke(shellStyle == .typeIV ? Color(hex: 0xD4AF37).opacity(0.35) : Color.white.opacity(0.14), lineWidth: 1)
                        )

                    // Magnetic tape bridge between spools
                    Rectangle()
                        .fill(tapeBridgeColor)
                        .frame(width: 144, height: 12)
                        .opacity(0.68)

                    HStack(spacing: 48 * spoolScale) {
                        tapeSpool(tapeRadius: leftTapeRadius, angle: reelAngle, boxSize: spoolBox, scale: spoolScale)
                        tapeSpool(tapeRadius: rightTapeRadius, angle: reelAngle, boxSize: spoolBox, scale: spoolScale)
                    }

                    // Center measurement scale ticks
                    VStack(spacing: 2) {
                        Text(isSideB ? "0  50  100" : "100  50  0")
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
                .background(bottomDeckWellColor)
                .clipShape(RoundedRectangle(cornerRadius: 5))
                .padding(.bottom, 10)
            }
        }
        .frame(height: deckHeight)
    }

    private func tapeSpool(tapeRadius: CGFloat, angle: Double, boxSize: CGFloat, scale: CGFloat) -> some View {
        let hubColor: Color = (shellStyle == .typeIV) ? Color(hex: 0xEAB308) : Color(hex: 0xECEFF3)
        return ZStack {
            // Magnetic tape roll (always a crisp circle)
            Circle()
                .fill(
                    RadialGradient(
                        colors: tapeRollColors,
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

            // Hub ring
            Circle()
                .fill(hubColor)
                .frame(width: 28 * scale, height: 28 * scale)

            // Inner cutout
            Circle()
                .fill(Color(hex: 0x111317))
                .frame(width: 15 * scale, height: 15 * scale)

            // 6 gear teeth rotating
            ForEach(0..<6, id: \.self) { i in
                Rectangle()
                    .fill(hubColor)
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
            .fill(shellStyle == .typeIV ? Color(hex: 0xCA8A04) : (shellStyle == .typeI ? Color(hex: 0x6B7280) : Color(hex: 0x4B5563)))
            .frame(width: 6, height: 6)
            .overlay(
                Rectangle()
                    .fill(Color.black.opacity(0.6))
                    .frame(width: 4, height: 1)
            )
    }

    // MARK: - Shell Style Palettes

    private var shellFill: LinearGradient {
        switch shellStyle {
        case .typeI:
            return LinearGradient(
                colors: [Color(hex: 0xEDE5D8), Color(hex: 0xD3C8B6)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        case .typeII:
            return LinearGradient(
                colors: [Color(hex: 0x262930), Color(hex: 0x17191E)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        case .typeIV:
            return LinearGradient(
                colors: [Color(hex: 0x1C1917), Color(hex: 0x0C0A09)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        case .clearCrystal:
            return LinearGradient(
                colors: [Color.white.opacity(0.24), Color(hex: 0x94A3B8).opacity(0.16), Color(hex: 0x1E293B).opacity(0.45)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
    }

    private var shellBorderColor: Color {
        switch shellStyle {
        case .typeI: return Color.black.opacity(0.22)
        case .typeII: return Color.white.opacity(0.16)
        case .typeIV: return Color(hex: 0xD4AF37).opacity(0.65)
        case .clearCrystal: return Color.white.opacity(0.42)
        }
    }

    private var bottomDeckWellColor: Color {
        switch shellStyle {
        case .typeI: return Color(hex: 0xBFB4A2)
        case .typeII: return Color(hex: 0x1D2026)
        case .typeIV: return Color(hex: 0x292524)
        case .clearCrystal: return Color.black.opacity(0.35)
        }
    }

    private var tapeSpecBadge: String {
        switch shellStyle {
        case .typeI: return "NORMAL TYPE I · 60"
        case .typeII: return "CrO₂ TYPE II · 90"
        case .typeIV: return "METAL TYPE IV · 90"
        case .clearCrystal: return "CLEAR EDITION · C90"
        }
    }

    private var tapeBridgeColor: Color {
        switch shellStyle {
        case .typeI: return Color(hex: 0x6B3E26)
        case .typeII: return Color(hex: 0x3D2B24)
        case .typeIV: return Color(hex: 0x27272A)
        case .clearCrystal: return Color(hex: 0x475569)
        }
    }

    private var tapeRollColors: [Color] {
        switch shellStyle {
        case .typeI: return [Color(hex: 0x452315), Color(hex: 0x783C22), Color(hex: 0x361A0E)]
        case .typeII: return [Color(hex: 0x2E1F1A), Color(hex: 0x52382E), Color(hex: 0x241713)]
        case .typeIV: return [Color(hex: 0x18181B), Color(hex: 0x3F3F46), Color(hex: 0x09090B)]
        case .clearCrystal: return [Color(hex: 0x1E293B), Color(hex: 0x475569), Color(hex: 0x0F172A)]
        }
    }

    private var labelPrimaryTextColor: Color {
        shellStyle == .typeIV ? Color(hex: 0xFEF9C3) : Color.black
    }

    private var labelSecondaryTextColor: Color {
        shellStyle == .typeIV ? Color(hex: 0xD4AF37).opacity(0.85) : Color(hex: 0x4B5563)
    }

    private var titleFont: Font {
        switch labelFont {
        case .clean:
            return .system(size: 13, weight: .bold)
        case .handwritten:
            return .custom("MarkerFelt-Wide", size: 13.5)
        }
    }

    private var artistFont: Font {
        switch labelFont {
        case .clean:
            return .system(size: 10.5, weight: .medium)
        case .handwritten:
            return .custom("MarkerFelt-Thin", size: 11.5)
        }
    }

    private var labelBackground: LinearGradient {
        switch shellStyle {
        case .typeIV:
            return LinearGradient(
                colors: [Color(hex: 0x292524), Color(hex: 0x1C1917)],
                startPoint: .top,
                endPoint: .bottom
            )
        case .clearCrystal:
            return LinearGradient(
                colors: [Color.white.opacity(0.88), Color(hex: 0xE2E8F0).opacity(0.82)],
                startPoint: .top,
                endPoint: .bottom
            )
        case .typeI:
            return LinearGradient(
                colors: [Color(hex: 0xFFFBEB), Color(hex: 0xFEF3C7)],
                startPoint: .top,
                endPoint: .bottom
            )
        case .typeII:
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
}
