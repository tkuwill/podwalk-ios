import SwiftUI

/// Authentic NWZ-E453 inspired MyMood Channels screen:
/// Smooth continuous vertical sliding channel strip (GPU-accelerated) + golden triangles
/// + exact right-edge 10-dot indicator + song count / lime-green progress bar + compact footer.
struct MyMoodChannelsView: View {
    @ObservedObject var musicManager: AppleMusicManager
    let language: AppLanguage
    let scrollPosition: Int
    let isCompact: Bool

    private var channels: [MyMoodChannel] {
        if !musicManager.moodChannels.isEmpty {
            return musicManager.moodChannels
        }
        return MyMoodEngine.analyze(songs: musicManager.songs)
    }

    private func wrappedIndex(_ pos: Int, count: Int) -> Int {
        guard count > 0 else { return 0 }
        return ((pos % count) + count) % count
    }

    var body: some View {
        let list = channels
        let count = list.count
        let safeIdx = wrappedIndex(scrollPosition, count: count)
        let activeChannel = count > 0 ? list[safeIdx] : nil

        return ZStack {
            Color(hex: 0x050608)

            VStack(spacing: 0) {
                // Isolated carousel subview: does NOT re-render on 0.5s progress ticks!
                MyMoodCarouselStrip(
                    channels: list,
                    language: language,
                    scrollPosition: scrollPosition,
                    isCompact: isCompact
                )
                .equatable()
                .frame(maxHeight: .infinity)

                // Lightweight footer subview that observes live playback progress
                MyMoodPlaybackFooter(
                    musicManager: musicManager,
                    activeChannel: activeChannel,
                    language: language,
                    isCompact: isCompact
                )
            }

            // MARK: Analyzing / Updating Channels Overlay
            if musicManager.isAnalyzingMoodChannels {
                ZStack {
                    Color.black.opacity(0.76)
                    VStack(spacing: 10) {
                        ProgressView()
                            .tint(Color(hex: 0xFACC15))
                            .scaleEffect(1.1)
                        Text(L10n.t(.myMoodAnalyzing, language))
                            .font(.system(size: 11.5, weight: .bold))
                            .foregroundColor(.white)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 16)
                    }
                    .padding(18)
                    .background(Color(hex: 0x121621).opacity(0.95))
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .stroke(Color(hex: 0xFACC15).opacity(0.55), lineWidth: 1)
                    )
                }
                .transition(.opacity)
            } else if let resultMessage = musicManager.moodRefreshResultMessage {
                VStack {
                    HStack(spacing: 6) {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundColor(Color(hex: 0x84CC16))
                        Text(resultMessage)
                            .font(.system(size: 10.5, weight: .semibold))
                            .foregroundColor(.white)
                            .lineLimit(2)
                            .multilineTextAlignment(.center)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .background(Color(hex: 0x10131A).opacity(0.94))
                    .clipShape(Capsule())
                    .overlay(
                        Capsule()
                            .stroke(Color(hex: 0x84CC16).opacity(0.6), lineWidth: 1)
                    )
                    .padding(.top, 10)
                    .padding(.horizontal, 12)
                    Spacer()
                }
                .transition(.opacity)
            } else if musicManager.unanalyzedMoodSongCount > 0 {
                VStack {
                    HStack(spacing: 6) {
                        Image(systemName: "sparkles")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundColor(Color(hex: 0xFACC15))
                        Text(L10n.moodUnanalyzedReminder(count: musicManager.unanalyzedMoodSongCount, lang: language))
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundColor(.white)
                            .lineLimit(2)
                            .multilineTextAlignment(.center)
                    }
                    .padding(.horizontal, 11)
                    .padding(.vertical, 6)
                    .background(Color(hex: 0x10131A).opacity(0.92))
                    .clipShape(Capsule())
                    .overlay(
                        Capsule()
                            .stroke(Color(hex: 0xFACC15).opacity(0.65), lineWidth: 1)
                    )
                    .padding(.top, 8)
                    .padding(.horizontal, 10)
                    Spacer()
                }
                .transition(.opacity)
            }
        }
    }
}

/// Pure value-driven carousel strip — completely isolated from AppleMusicManager's 0.5s timer ticks
private struct MyMoodCarouselStrip: View, Equatable {
    let channels: [MyMoodChannel]
    let language: AppLanguage
    let scrollPosition: Int
    let isCompact: Bool

    static func == (lhs: MyMoodCarouselStrip, rhs: MyMoodCarouselStrip) -> Bool {
        lhs.scrollPosition == rhs.scrollPosition
        && lhs.language == rhs.language
        && lhs.isCompact == rhs.isCompact
        && lhs.channels.count == rhs.channels.count
        && lhs.channels.first?.timeSlot == rhs.channels.first?.timeSlot
    }

    private func wrappedIndex(_ pos: Int, count: Int) -> Int {
        guard count > 0 else { return 0 }
        return ((pos % count) + count) % count
    }

    var body: some View {
        let count = channels.count
        let safeIdx = wrappedIndex(scrollPosition, count: count)

        GeometryReader { geo in
            let totalH = geo.size.height
            let activeH = totalH * 0.53
            let peekH = (totalH - activeH) * 0.5
            let stepH = (activeH + peekH) * 0.5
            let visibleSlots = Array((scrollPosition - 2)...(scrollPosition + 2))

            ZStack(alignment: .trailing) {
                ZStack {
                    Color.black

                    if count > 0 {
                        ForEach(visibleSlots, id: \.self) { slot in
                            let rel = slot - scrollPosition
                            let chIdx = wrappedIndex(slot, count: count)
                            let channel = channels[chIdx]
                            let isCenter = (rel == 0)

                            let isBoundaryBlank = (rel == -1 && safeIdx == 0) || (rel == 1 && safeIdx == count - 1)
                            let rowH = isCenter ? activeH : peekH
                            let yOffset: CGFloat = {
                                if rel == 0 { return 0 }
                                if rel == -1 { return -stepH }
                                if rel == 1 { return stepH }
                                return CGFloat(rel) * stepH
                            }()

                            ZStack {
                                MyMoodChannelBackdrop(kind: channel.kind, timeSlot: channel.timeSlot)
                                    .drawingGroup()
                                    .overlay(
                                        Color.black.opacity(isCenter ? 0.16 : 0.62)
                                    )

                                Text(channel.title(language))
                                    .font(.system(
                                        size: isCenter ? (isCompact ? 15 : 17.5) : (isCompact ? 12.5 : 14),
                                        weight: isCenter ? .heavy : .bold
                                    ))
                                    .foregroundColor(.white.opacity(isCenter ? 1.0 : 0.88))
                                    .shadow(color: .black.opacity(0.95), radius: isCenter ? 3 : 2, x: 0, y: 1)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.75)
                                    .padding(.horizontal, 22)
                            }
                            .frame(maxWidth: .infinity)
                            .frame(height: rowH)
                            .clipped()
                            .offset(y: yOffset)
                            .opacity(isBoundaryBlank ? 0.0 : (abs(rel) >= 2 ? 0.0 : 1.0))
                            .zIndex(isCenter ? 10 : 5)
                        }
                    }

                    // Stationary classic Walkman golden Up & Down border triangles framing the center window
                    VStack {
                        WalkmanTriangle(pointingUp: true)
                            .fill(Color(hex: 0xFACC15))
                            .overlay(
                                WalkmanTriangle(pointingUp: true)
                                    .stroke(Color.black.opacity(0.65), lineWidth: 0.7)
                            )
                            .frame(width: 11, height: 6.5)
                            .shadow(color: .black.opacity(0.75), radius: 1.5, x: 0, y: 1)
                            .offset(y: -2)

                        Spacer()

                        WalkmanTriangle(pointingUp: false)
                            .fill(Color(hex: 0xFACC15))
                            .overlay(
                                WalkmanTriangle(pointingUp: false)
                                    .stroke(Color.black.opacity(0.65), lineWidth: 0.7)
                            )
                            .frame(width: 11, height: 6.5)
                            .shadow(color: .black.opacity(0.75), radius: 1.5, x: 0, y: 1)
                            .offset(y: 2)
                    }
                    .frame(height: activeH)
                    .zIndex(20)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .clipped()
                .animation(.interactiveSpring(response: 0.28, dampingFraction: 0.88), value: scrollPosition)

                // Exact NWZ-E453 Right-Edge 10-Dot Vertical Indicator Rail
                VStack(spacing: 0) {
                    ForEach(0..<count, id: \.self) { idx in
                        let isCurrent = (idx == safeIdx)
                        ZStack {
                            if isCurrent {
                                Circle()
                                    .fill(Color.white)
                                    .frame(width: 6, height: 6)
                                    .overlay(
                                        Circle()
                                            .stroke(Color.black.opacity(0.72), lineWidth: 0.9)
                                    )
                                    .shadow(color: .white.opacity(0.65), radius: 2, x: 0, y: 0)
                            } else {
                                Circle()
                                    .fill(Color.white.opacity(0.85))
                                    .frame(width: 2.4, height: 2.4)
                                    .overlay(
                                        Circle()
                                            .stroke(Color.black.opacity(0.55), lineWidth: 0.5)
                                    )
                            }
                        }
                        .frame(width: 8, height: 8)
                        if idx < count - 1 {
                            Spacer(minLength: 0)
                        }
                    }
                }
                .padding(.vertical, 6)
                .padding(.trailing, 7)
                .animation(.easeOut(duration: 0.16), value: safeIdx)
            }
        }
    }
}

/// Lightweight bottom bar observing live progress without triggering carousel redraws
private struct MyMoodPlaybackFooter: View {
    @ObservedObject var musicManager: AppleMusicManager
    let activeChannel: MyMoodChannel?
    let language: AppLanguage
    let isCompact: Bool

    var body: some View {
        let isPlayingThisChannel = (activeChannel?.kind == musicManager.activeMoodChannelKind)
        let previewTrack: PodTrack? = {
            guard let ch = activeChannel else { return nil }
            if isPlayingThisChannel {
                return musicManager.currentTrack ?? musicManager.moodPreviewTracks[ch.kind] ?? ch.tracks.first
            }
            return musicManager.moodPreviewTracks[ch.kind] ?? ch.tracks.first
        }()
        let shownTime: TimeInterval = isPlayingThisChannel ? musicManager.currentTime : 0
        let shownDuration: TimeInterval = isPlayingThisChannel ? musicManager.duration : (previewTrack?.duration ?? 0)
        let progressRatio: Double = shownDuration > 0 ? max(0, min(1, shownTime / shownDuration)) : 0

        VStack(spacing: 0) {
            VStack(spacing: 3) {
                HStack {
                    Text("\(activeChannel?.tracks.count ?? 0)")
                        .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                        .foregroundColor(.white.opacity(0.82))
                    Spacer()
                    Text("\(shownTime.formattedMMSS)/\(shownDuration.formattedMMSS)")
                        .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                        .foregroundColor(.white.opacity(0.78))
                }
                .padding(.horizontal, 10)

                GeometryReader { barGeo in
                    ZStack(alignment: .leading) {
                        Rectangle()
                            .fill(Color.white.opacity(0.20))
                            .frame(height: 2.2)
                        Rectangle()
                            .fill(Color(hex: 0x84CC16))
                            .frame(width: max(3, barGeo.size.width * progressRatio), height: 2.2)
                    }
                }
                .frame(height: 2.5)
                .padding(.horizontal, 10)
            }
            .padding(.top, 5)
            .padding(.bottom, 5)
            .background(Color(hex: 0x0B0D11))

            HStack(spacing: 10) {
                ArtworkView(track: previewTrack, size: isCompact ? 34 : 40, cornerRadius: 3)
                    .overlay(
                        RoundedRectangle(cornerRadius: 3)
                            .stroke(Color.white.opacity(0.22), lineWidth: 0.8)
                    )

                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 5) {
                        Image(systemName: "music.note")
                            .font(.system(size: 8.5, weight: .bold))
                            .foregroundColor(.white.opacity(0.85))
                            .frame(width: 10)
                        Text(previewTrack?.title ?? L10n.t(.emptyTracks, language))
                            .font(.system(size: isCompact ? 11 : 12, weight: .semibold))
                            .foregroundColor(.white)
                            .lineLimit(1)
                    }

                    HStack(spacing: 5) {
                        Image(systemName: "person.fill")
                            .font(.system(size: 8.5, weight: .semibold))
                            .foregroundColor(.white.opacity(0.65))
                            .frame(width: 10)
                        Text(previewTrack?.artist ?? "—")
                            .font(.system(size: isCompact ? 9.5 : 10.5, weight: .medium))
                            .foregroundColor(.white.opacity(0.80))
                            .lineLimit(1)
                    }

                    HStack(spacing: 5) {
                        Image(systemName: "opticaldisc")
                            .font(.system(size: 8.5, weight: .semibold))
                            .foregroundColor(.white.opacity(0.55))
                            .frame(width: 10)
                        Text(previewTrack?.album ?? "—")
                            .font(.system(size: isCompact ? 9 : 10, weight: .regular))
                            .foregroundColor(.white.opacity(0.62))
                            .lineLimit(1)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, isCompact ? 5 : 7)
            .background(
                LinearGradient(
                    colors: [Color(hex: 0x10131A), Color(hex: 0x07090D)],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
        }
    }
}

/// Crisp upward or downward triangle shape for the active channel frame
private struct WalkmanTriangle: Shape {
    let pointingUp: Bool

    func path(in rect: CGRect) -> Path {
        var path = Path()
        if pointingUp {
            path.move(to: CGPoint(x: rect.midX, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
            path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        } else {
            path.move(to: CGPoint(x: rect.minX, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.midX, y: rect.maxY))
        }
        path.closeSubpath()
        return path
    }
}

/// Original procedural atmospheric banners uniquely crafted for each of the 10 MyMood channels
private struct MyMoodChannelBackdrop: View {
    let kind: MyMoodChannelKind
    let timeSlot: MyMoodTimeSlot

    var body: some View {
        Canvas { context, size in
            let rect = CGRect(origin: .zero, size: size)

            switch kind {
            case .timeOfDay:
                drawTimeOfDay(in: &context, rect: rect)
            case .allShuffle:
                drawBokehPalette(in: &context, rect: rect, base: [Color(hex: 0x1E1028), Color(hex: 0x2B0F1A)], colors: [Color(hex: 0xFACC15), Color(hex: 0xF43F5E), Color(hex: 0x38BDF8), Color(hex: 0xA855F7), Color(hex: 0xFB923C)], count: 22)
            case .energetic:
                drawSkyClouds(in: &context, rect: rect)
            case .relax:
                drawSunlitFoliage(in: &context, rect: rect)
            case .upbeat:
                drawSakuraSparkle(in: &context, rect: rect)
            case .mellow:
                drawMistyForest(in: &context, rect: rect)
            case .lounge:
                drawCityLightTrails(in: &context, rect: rect)
            case .emotional:
                drawBokehPalette(in: &context, rect: rect, base: [Color(hex: 0x1A0C06), Color(hex: 0x2E1408)], colors: [Color(hex: 0xF59E0B), Color(hex: 0xFBBF24), Color(hex: 0xEA580C), Color(hex: 0xFDE68A)], count: 28)
            case .dance:
                drawDiscoMatrix(in: &context, rect: rect)
            case .extreme:
                drawElectricBurst(in: &context, rect: rect)
            }
        }
    }

    private func drawTimeOfDay(in context: inout GraphicsContext, rect: CGRect) {
        switch timeSlot {
        case .morning:
            let bg = Gradient(colors: [Color(hex: 0x38BDF8), Color(hex: 0xFDE68A), Color(hex: 0xFB923C)])
            context.fill(Path(rect), with: .linearGradient(bg, startPoint: .zero, endPoint: CGPoint(x: 0, y: rect.maxY)))
            let sunRect = CGRect(x: rect.midX - 40, y: rect.maxY - 34, width: 80, height: 80)
            context.fill(Path(ellipseIn: sunRect), with: .color(Color.white.opacity(0.65)))
        case .daytime:
            drawSkyClouds(in: &context, rect: rect)
        case .evening:
            let bg = Gradient(colors: [Color(hex: 0x1E1B4B), Color(hex: 0x9D174D), Color(hex: 0xF97316)])
            context.fill(Path(rect), with: .linearGradient(bg, startPoint: .zero, endPoint: CGPoint(x: 0, y: rect.maxY)))
        case .night, .midnight:
            let bg = Gradient(colors: [Color(hex: 0x050B1E), Color(hex: 0x0F2046), Color(hex: 0x1E3A68)])
            context.fill(Path(rect), with: .linearGradient(bg, startPoint: .zero, endPoint: CGPoint(x: rect.maxX, y: rect.maxY)))
            let neb = CGRect(x: rect.width * 0.15, y: rect.height * 0.1, width: rect.width * 0.7, height: rect.height * 0.8)
            context.fill(Path(ellipseIn: neb), with: .color(Color(hex: 0x60A5FA).opacity(0.18)))
            for i in 0..<42 {
                let x = pseudo(i, seed: 11) * rect.width
                let y = pseudo(i, seed: 29) * rect.height
                let r = 0.8 + pseudo(i, seed: 47) * 1.8
                let alpha = 0.35 + pseudo(i, seed: 61) * 0.65
                context.fill(Path(ellipseIn: CGRect(x: x, y: y, width: r, height: r)), with: .color(.white.opacity(alpha)))
            }
        }
    }

    private func drawSkyClouds(in context: inout GraphicsContext, rect: CGRect) {
        let bg = Gradient(colors: [Color(hex: 0x0284C7), Color(hex: 0x38BDF8), Color(hex: 0x7DD3FC)])
        context.fill(Path(rect), with: .linearGradient(bg, startPoint: .zero, endPoint: CGPoint(x: 0, y: rect.maxY)))
        for i in 0..<9 {
            let cx = pseudo(i, seed: 13) * rect.width
            let cy = (0.25 + pseudo(i, seed: 23) * 0.65) * rect.height
            let w = 48 + pseudo(i, seed: 37) * 70
            let h = 22 + pseudo(i, seed: 43) * 24
            context.fill(Path(ellipseIn: CGRect(x: cx - w/2, y: cy - h/2, width: w, height: h)), with: .color(.white.opacity(0.42)))
        }
    }

    private func drawSunlitFoliage(in context: inout GraphicsContext, rect: CGRect) {
        let bg = Gradient(colors: [Color(hex: 0x15803D), Color(hex: 0x4D7C0F), Color(hex: 0x84CC16)])
        context.fill(Path(rect), with: .linearGradient(bg, startPoint: .zero, endPoint: CGPoint(x: rect.maxX, y: rect.maxY)))
        for i in 0..<18 {
            let cx = pseudo(i, seed: 17) * rect.width
            let cy = pseudo(i, seed: 31) * rect.height
            let r = 12 + pseudo(i, seed: 53) * 30
            let col: Color = (i % 3 == 0) ? Color(hex: 0xFEF08A).opacity(0.45) : Color(hex: 0x22C55E).opacity(0.45)
            context.fill(Path(ellipseIn: CGRect(x: cx - r/2, y: cy - r/2, width: r, height: r)), with: .color(col))
        }
    }

    private func drawSakuraSparkle(in context: inout GraphicsContext, rect: CGRect) {
        let bg = Gradient(colors: [Color(hex: 0x2E103B), Color(hex: 0x4C1D57), Color(hex: 0x1F1233)])
        context.fill(Path(rect), with: .linearGradient(bg, startPoint: .zero, endPoint: CGPoint(x: rect.maxX, y: rect.maxY)))
        for i in 0..<36 {
            let cx = pseudo(i, seed: 19) * rect.width
            let cy = pseudo(i, seed: 41) * rect.height
            let r = 3 + pseudo(i, seed: 71) * 9
            let col: Color = (i % 2 == 0) ? Color(hex: 0xF472B6).opacity(0.55) : Color(hex: 0xFBCFE8).opacity(0.48)
            context.fill(Path(ellipseIn: CGRect(x: cx - r/2, y: cy - r/2, width: r, height: r)), with: .color(col))
        }
    }

    private func drawMistyForest(in context: inout GraphicsContext, rect: CGRect) {
        let bg = Gradient(colors: [Color(hex: 0x0F172A), Color(hex: 0x1E3A5F), Color(hex: 0x38BDF8).opacity(0.75)])
        context.fill(Path(rect), with: .linearGradient(bg, startPoint: .zero, endPoint: CGPoint(x: 0, y: rect.maxY)))
        for i in 0..<7 {
            let x = (CGFloat(i) / 6.5) * rect.width + 6
            let w = 6 + pseudo(i, seed: 7) * 10
            context.fill(Path(CGRect(x: x, y: 0, width: w, height: rect.height)), with: .color(Color.black.opacity(0.42)))
        }
        var beam = Path()
        beam.move(to: CGPoint(x: rect.midX - 10, y: 0))
        beam.addLine(to: CGPoint(x: rect.midX + 35, y: 0))
        beam.addLine(to: CGPoint(x: rect.midX + 80, y: rect.maxY))
        beam.addLine(to: CGPoint(x: rect.midX - 45, y: rect.maxY))
        beam.closeSubpath()
        context.fill(beam, with: .color(Color(hex: 0xBAE6FD).opacity(0.28)))
    }

    private func drawCityLightTrails(in context: inout GraphicsContext, rect: CGRect) {
        let bg = Gradient(colors: [Color(hex: 0x090D18), Color(hex: 0x171D2E), Color(hex: 0x140A0B)])
        context.fill(Path(rect), with: .linearGradient(bg, startPoint: .zero, endPoint: CGPoint(x: rect.maxX, y: rect.maxY)))
        for i in 0..<7 {
            var p = Path()
            let startY = rect.height * (0.28 + CGFloat(i) * 0.11)
            let endY = rect.height * (0.15 + CGFloat(i) * 0.12)
            p.move(to: CGPoint(x: 0, y: startY))
            p.addQuadCurve(to: CGPoint(x: rect.maxX, y: endY), control: CGPoint(x: rect.midX, y: rect.height * 0.65))
            let color: Color = (i % 2 == 0) ? Color(hex: 0xF97316).opacity(0.75) : Color(hex: 0xEF4444).opacity(0.65)
            context.stroke(p, with: .color(color), lineWidth: i % 3 == 0 ? 2.4 : 1.3)
        }
    }

    private func drawDiscoMatrix(in context: inout GraphicsContext, rect: CGRect) {
        context.fill(Path(rect), with: .color(Color(hex: 0x0B0C12)))
        let cols = 10
        let rows = 5
        let palette: [Color] = [Color(hex: 0xF43F5E), Color(hex: 0xFACC15), Color(hex: 0x38BDF8), Color(hex: 0x4ADE80), Color(hex: 0xFB923C), Color.white]
        for r in 0..<rows {
            for c in 0..<cols {
                let idx = r * cols + c
                let cx = (CGFloat(c) + 0.5) * (rect.width / CGFloat(cols))
                let cy = (CGFloat(r) + 0.5) * (rect.height / CGFloat(rows))
                let rad: CGFloat = (idx % 3 == 0) ? 7.5 : 4.5
                let col = palette[idx % palette.count].opacity(0.45 + pseudo(idx, seed: 23) * 0.5)
                context.fill(Path(ellipseIn: CGRect(x: cx - rad/2, y: cy - rad/2, width: rad, height: rad)), with: .color(col))
            }
        }
    }

    private func drawElectricBurst(in context: inout GraphicsContext, rect: CGRect) {
        let bg = Gradient(colors: [Color(hex: 0x082F49), Color(hex: 0x0284C7), Color(hex: 0x38BDF8)])
        context.fill(Path(rect), with: .linearGradient(bg, startPoint: CGPoint(x: 0, y: rect.maxY), endPoint: CGPoint(x: rect.maxX, y: 0)))
        let glow = CGRect(x: rect.width * 0.35, y: -rect.height * 0.2, width: rect.width * 0.7, height: rect.height * 1.1)
        context.fill(Path(ellipseIn: glow), with: .color(Color(hex: 0xE0F2FE).opacity(0.45)))
        for i in 0..<8 {
            var p = Path()
            let y = pseudo(i, seed: 83) * rect.height
            p.move(to: CGPoint(x: 0, y: y))
            p.addLine(to: CGPoint(x: rect.width * 0.4, y: y + (pseudo(i, seed: 11) - 0.5) * 26))
            p.addLine(to: CGPoint(x: rect.maxX, y: y + (pseudo(i, seed: 19) - 0.5) * 20))
            context.stroke(p, with: .color(Color.white.opacity(0.32)), lineWidth: 1.2)
        }
    }

    private func drawBokehPalette(in context: inout GraphicsContext, rect: CGRect, base: [Color], colors: [Color], count: Int) {
        context.fill(Path(rect), with: .linearGradient(Gradient(colors: base), startPoint: .zero, endPoint: CGPoint(x: rect.maxX, y: rect.maxY)))
        for i in 0..<count {
            let cx = pseudo(i, seed: 5) * rect.width
            let cy = pseudo(i, seed: 17) * rect.height
            let d = 10 + pseudo(i, seed: 31) * 34
            let col = colors[i % colors.count].opacity(0.32 + pseudo(i, seed: 47) * 0.45)
            context.fill(Path(ellipseIn: CGRect(x: cx - d/2, y: cy - d/2, width: d, height: d)), with: .color(col))
        }
    }

    private func pseudo(_ index: Int, seed: Int) -> CGFloat {
        let val = sin(Double(index * 127 + seed * 311)) * 43758.5453
        return CGFloat(val - floor(val))
    }
}
