import SwiftUI

struct WalkmanView: View {
    @ObservedObject var musicManager: AppleMusicManager
    @ObservedObject var settings: AppSettings
    let onOpenPermissions: () -> Void

    @State private var showLibrarySheet: Bool = false
    @State private var isDraggingSlider: Bool = false
    @State private var sliderTime: TimeInterval = 0

    private var displayTime: TimeInterval {
        isDraggingSlider ? sliderTime : musicManager.currentTime
    }

    private var progressRatio: Double {
        guard musicManager.duration > 0 else { return 0 }
        return max(0, min(1, displayTime / musicManager.duration))
    }

    var body: some View {
        ZStack {
            chassisBackground
                .ignoresSafeArea()

            GeometryReader { geo in
                let availH = geo.size.height
                let deckH = min(224, max(172, availH * 0.30))
                let btnH = min(64, max(50, availH * 0.086))

                VStack(spacing: availH > 700 ? 14 : 10) {
                    // Top Utility Bar (always pinned safely at top)
                    topUtilityBar
                        .padding(.horizontal, 18)
                        .padding(.top, 8)

                    // Metallic Walkman Brand Plate
                    HStack(spacing: 8) {
                        VStack(alignment: .leading, spacing: 1) {
                            Text("PODWALK")
                                .font(.system(size: 10.5, weight: .black, design: .monospaced))
                                .tracking(2.5)
                                .foregroundColor(.white.opacity(0.65))
                            Text("WALKMAN STEREO CASSETTE")
                                .font(.system(size: 14.5, weight: .heavy, design: .rounded))
                                .tracking(0.6)
                                .foregroundColor(.white)
                                .lineLimit(1)
                                .minimumScaleFactor(0.72)
                        }
                        Spacer(minLength: 6)
                        Button {
                            HapticManager.shared.walkmanMechanicalClick(haptics: settings.hapticsEnabled, sound: settings.clickSoundEnabled)
                            settings.cycleWalkmanStyle()
                        } label: {
                            Text(settings.walkmanStyle.rawValue)
                                .font(.system(size: 10.5, weight: .bold))
                                .foregroundColor(.white.opacity(0.92))
                                .lineLimit(1)
                                .padding(.horizontal, 9)
                                .padding(.vertical, 5)
                                .background(Color.white.opacity(0.14))
                                .clipShape(Capsule())
                        }
                    }
                    .padding(.horizontal, 20)

                    // Backlit LCD Display Panel
                    lcdPanel
                        .padding(.horizontal, 18)

                    // Realistic Animated Cassette Deck
                    CassetteView(
                        track: musicManager.currentTrack,
                        isPlaying: musicManager.isPlaying,
                        progress: progressRatio,
                        style: settings.walkmanStyle,
                        deckHeight: deckH
                    )
                    .padding(.horizontal, 18)

                    // Scrub Slider + Shuffle / Repeat Controls
                    VStack(spacing: 8) {
                        Slider(
                            value: Binding(
                                get: { displayTime },
                                set: { newVal in
                                    sliderTime = newVal
                                    isDraggingSlider = true
                                }
                            ),
                            in: 0...max(musicManager.duration, 1),
                            onEditingChanged: { editing in
                                if !editing {
                                    musicManager.seek(to: sliderTime)
                                    isDraggingSlider = false
                                }
                            }
                        )
                        .tint(accentColor)

                        HStack(spacing: 12) {
                            miniToggleButton(
                                icon: "shuffle",
                                label: "SHUFFLE",
                                active: musicManager.shuffleOption == .songs
                            ) {
                                HapticManager.shared.walkmanMechanicalClick(haptics: settings.hapticsEnabled, sound: settings.clickSoundEnabled)
                                musicManager.cycleShuffle()
                            }

                            miniToggleButton(
                                icon: musicManager.repeatOption == .one ? "repeat.1" : "repeat",
                                label: musicManager.repeatOption == .one ? "REP 1" : "REPEAT",
                                active: musicManager.repeatOption != .none
                            ) {
                                HapticManager.shared.walkmanMechanicalClick(haptics: settings.hapticsEnabled, sound: settings.clickSoundEnabled)
                                musicManager.cycleRepeat()
                            }

                            miniToggleButton(
                                icon: "moon.zzz.fill",
                                label: musicManager.sleepTimerMinutes.map { "\($0)M" } ?? "SLEEP",
                                active: musicManager.sleepTimerMinutes != nil
                            ) {
                                HapticManager.shared.walkmanMechanicalClick(haptics: settings.hapticsEnabled, sound: settings.clickSoundEnabled)
                                musicManager.cycleSleepTimer()
                            }
                        }
                    }
                    .padding(.horizontal, 20)

                    Spacer(minLength: 4)

                    // Mechanical Transport Deck Buttons (REW / PLAY / FF / STOP / 選歌)
                    mechanicalButtonsRow(buttonHeight: btnH)
                        .padding(.horizontal, 16)
                        .padding(.bottom, 12)
                }
                .frame(width: geo.size.width, height: geo.size.height)
            }
        }
        .sheet(isPresented: $showLibrarySheet) {
            WalkmanLibrarySheet(musicManager: musicManager)
        }
    }

    // MARK: - Top Utility Bar

    private var topUtilityBar: some View {
        HStack {
            Button {
                HapticManager.shared.modeSwitch(haptics: settings.hapticsEnabled)
                withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
                    settings.toggleMode()
                }
            } label: {
                HStack(spacing: 5) {
                    Image(systemName: "ipod")
                        .font(.system(size: 12, weight: .semibold))
                    Text("切換 iPod")
                        .font(.system(size: 12, weight: .semibold))
                }
                .foregroundColor(.white.opacity(0.95))
                .padding(.horizontal, 11)
                .padding(.vertical, 6)
                .background(Color.white.opacity(0.16))
                .clipShape(Capsule())
            }

            Spacer()

            Button {
                onOpenPermissions()
            } label: {
                HStack(spacing: 5) {
                    Circle()
                        .fill(musicManager.isDemoMode ? Color.orange : Color.green)
                        .frame(width: 7, height: 7)
                    Text(musicManager.isDemoMode ? "連接音樂庫" : "Apple Music")
                        .font(.system(size: 11.5, weight: .semibold))
                }
                .foregroundColor(.white.opacity(0.95))
                .padding(.horizontal, 11)
                .padding(.vertical, 6)
                .background(Color.white.opacity(0.16))
                .clipShape(Capsule())
            }
        }
    }

    // MARK: - Backlit LCD Panel

    private var lcdPanel: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack {
                Text(musicManager.isPlaying ? "► PLAY" : "❚❚ PAUSE")
                    .font(.system(size: 11, weight: .black, design: .monospaced))
                    .foregroundColor(lcdTextColor)

                if musicManager.isDemoMode {
                    Text("[DEMO]")
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .foregroundColor(lcdTextColor.opacity(0.8))
                }

                Spacer()

                Text("\(displayTime.formattedMMSS) / \(musicManager.duration.formattedMMSS)")
                    .font(.system(size: 12, weight: .bold, design: .monospaced))
                    .foregroundColor(lcdTextColor)
            }

            Text(musicManager.currentTrack?.title ?? "PRESS EJECT TO LOAD MUSIC")
                .font(.system(size: 15, weight: .bold, design: .monospaced))
                .foregroundColor(lcdTextColor)
                .lineLimit(1)

            Text(musicManager.currentTrack?.artist ?? "Apple Music Ready")
                .font(.system(size: 11.5, weight: .medium, design: .monospaced))
                .foregroundColor(lcdTextColor.opacity(0.78))
                .lineLimit(1)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(lcdBackground)
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(Color.black.opacity(0.7), lineWidth: 2.5)
        )
        .shadow(color: lcdGlowColor.opacity(0.35), radius: 8, x: 0, y: 0)
    }

    // MARK: - Mechanical Transport Buttons

    private func mechanicalButtonsRow(buttonHeight: CGFloat) -> some View {
        HStack(spacing: 8) {
            WalkmanMechanicalButton(
                icon: "backward.fill",
                label: "REW",
                isPrimary: false,
                height: buttonHeight,
                haptics: settings.hapticsEnabled,
                sound: settings.clickSoundEnabled
            ) {
                musicManager.previousTrack()
            }

            WalkmanMechanicalButton(
                icon: musicManager.isPlaying ? "pause.fill" : "play.fill",
                label: musicManager.isPlaying ? "PAUSE" : "PLAY",
                isPrimary: true,
                accentColor: accentColor,
                height: buttonHeight,
                haptics: settings.hapticsEnabled,
                sound: settings.clickSoundEnabled
            ) {
                musicManager.togglePlayPause()
            }

            WalkmanMechanicalButton(
                icon: "forward.fill",
                label: "FF",
                isPrimary: false,
                height: buttonHeight,
                haptics: settings.hapticsEnabled,
                sound: settings.clickSoundEnabled
            ) {
                musicManager.nextTrack()
            }

            WalkmanMechanicalButton(
                icon: "stop.fill",
                label: "STOP",
                isPrimary: false,
                height: buttonHeight,
                haptics: settings.hapticsEnabled,
                sound: settings.clickSoundEnabled
            ) {
                musicManager.stop()
            }

            WalkmanMechanicalButton(
                icon: "eject.fill",
                label: "選歌",
                isPrimary: false,
                height: buttonHeight,
                haptics: settings.hapticsEnabled,
                sound: settings.clickSoundEnabled
            ) {
                showLibrarySheet = true
            }
        }
        .padding(9)
        .background(Color.black.opacity(0.32))
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(Color.white.opacity(0.1), lineWidth: 1)
        )
    }

    private func miniToggleButton(icon: String, label: String, active: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 10, weight: .bold))
                Text(label)
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .lineLimit(1)
            }
            .foregroundColor(active ? Color.black : Color.white.opacity(0.75))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 6)
            .background(active ? accentColor : Color.white.opacity(0.1))
            .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
        }
    }

    // MARK: - Style Palette

    private var chassisBackground: some View {
        Group {
            switch settings.walkmanStyle {
            case .tpsL2Blue:
                LinearGradient(
                    colors: [Color(hex: 0x1D4E89), Color(hex: 0x16325B), Color(hex: 0x0E1F38)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            case .wmGunmetal:
                LinearGradient(
                    colors: [Color(hex: 0x3A3F47), Color(hex: 0x252930), Color(hex: 0x16191D)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            case .wmAmber:
                LinearGradient(
                    colors: [Color(hex: 0x1F1D1A), Color(hex: 0x141210), Color(hex: 0x0B0A09)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            }
        }
    }

    private var accentColor: Color {
        switch settings.walkmanStyle {
        case .tpsL2Blue: return Color(hex: 0xFF9F1C)
        case .wmGunmetal: return Color(hex: 0x38BDF8)
        case .wmAmber: return Color(hex: 0xF59E0B)
        }
    }

    private var lcdBackground: Color {
        switch settings.walkmanStyle {
        case .tpsL2Blue: return Color(hex: 0x0F2B36)
        case .wmGunmetal: return Color(hex: 0x0E1F2B)
        case .wmAmber: return Color(hex: 0x241708)
        }
    }

    private var lcdTextColor: Color {
        switch settings.walkmanStyle {
        case .tpsL2Blue: return Color(hex: 0x7DF9FF)
        case .wmGunmetal: return Color(hex: 0x93C5FD)
        case .wmAmber: return Color(hex: 0xFBBF24)
        }
    }

    private var lcdGlowColor: Color {
        lcdTextColor
    }
}

private struct WalkmanMechanicalButton: View {
    let icon: String
    let label: String
    let isPrimary: Bool
    var accentColor: Color = Color(hex: 0xFF9F1C)
    var height: CGFloat = 60
    let haptics: Bool
    let sound: Bool
    let action: () -> Void

    @State private var isPressed: Bool = false

    var body: some View {
        VStack(spacing: 4) {
            Image(systemName: icon)
                .font(.system(size: isPrimary ? 19 : 14, weight: .bold))
            Text(label)
                .font(.system(size: 9, weight: .heavy, design: .monospaced))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .foregroundColor(isPrimary ? Color.black : Color.white)
        .frame(maxWidth: .infinity)
        .frame(height: height)
        .background(
            LinearGradient(
                colors: isPrimary
                    ? [accentColor, accentColor.opacity(0.82)]
                    : [Color(hex: 0x4A4F59), Color(hex: 0x2C3038)],
                startPoint: .top,
                endPoint: .bottom
            )
        )
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(Color.white.opacity(0.22), lineWidth: 1)
        )
        .shadow(color: .black.opacity(isPressed ? 0.15 : 0.45), radius: isPressed ? 1 : 4, x: 0, y: isPressed ? 1 : 3)
        .offset(y: isPressed ? 2 : 0)
        .animation(.easeOut(duration: 0.08), value: isPressed)
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in
                    if !isPressed {
                        isPressed = true
                    }
                }
                .onEnded { _ in
                    isPressed = false
                    HapticManager.shared.walkmanMechanicalClick(haptics: haptics, sound: sound)
                    action()
                }
        )
    }
}
