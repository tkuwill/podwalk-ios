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

            VStack(spacing: 14) {
                // Top Utility Bar
                topUtilityBar
                    .padding(.horizontal, 18)
                    .padding(.top, 6)

                // Metallic Walkman Brand Plate
                HStack {
                    VStack(alignment: .leading, spacing: 1) {
                        Text("PODWALK")
                            .font(.system(size: 11, weight: .black, design: .monospaced))
                            .tracking(3)
                            .foregroundColor(.white.opacity(0.65))
                        Text("WALKMAN  STEREO CASSETTE")
                            .font(.system(size: 16, weight: .heavy, design: .rounded))
                            .tracking(1.1)
                            .foregroundColor(.white)
                    }
                    Spacer()
                    Button {
                        HapticManager.shared.walkmanMechanicalClick(haptics: settings.hapticsEnabled, sound: settings.clickSoundEnabled)
                        settings.cycleWalkmanStyle()
                    } label: {
                        Text(settings.walkmanStyle.rawValue)
                            .font(.system(size: 10.5, weight: .bold))
                            .foregroundColor(.white.opacity(0.9))
                            .padding(.horizontal, 9)
                            .padding(.vertical, 4)
                            .background(Color.white.opacity(0.14))
                            .clipShape(Capsule())
                    }
                }
                .padding(.horizontal, 22)

                // Backlit LCD Display Panel
                lcdPanel
                    .padding(.horizontal, 18)

                // Realistic Animated Cassette Deck
                CassetteView(
                    track: musicManager.currentTrack,
                    isPlaying: musicManager.isPlaying,
                    progress: progressRatio,
                    style: settings.walkmanStyle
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

                    HStack(spacing: 14) {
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
                .padding(.horizontal, 22)

                Spacer(minLength: 4)

                // Mechanical Transport Deck Buttons (REW / PLAY / FF / STOP / EJECT)
                mechanicalButtonsRow
                    .padding(.horizontal, 16)
                    .padding(.bottom, 14)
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
                .foregroundColor(.white.opacity(0.92))
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(Color.white.opacity(0.14))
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
                .foregroundColor(.white.opacity(0.92))
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(Color.white.opacity(0.14))
                .clipShape(Capsule())
            }
        }
    }

    // MARK: - Backlit LCD Panel

    private var lcdPanel: some View {
        VStack(alignment: .leading, spacing: 6) {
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
        .padding(.vertical, 12)
        .background(lcdBackground)
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(Color.black.opacity(0.7), lineWidth: 2.5)
        )
        .shadow(color: lcdGlowColor.opacity(0.35), radius: 8, x: 0, y: 0)
    }

    // MARK: - Mechanical Transport Buttons

    private var mechanicalButtonsRow: some View {
        HStack(spacing: 8) {
            WalkmanMechanicalButton(
                icon: "backward.fill",
                label: "REW",
                isPrimary: false,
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
                haptics: settings.hapticsEnabled,
                sound: settings.clickSoundEnabled
            ) {
                musicManager.togglePlayPause()
            }

            WalkmanMechanicalButton(
                icon: "forward.fill",
                label: "FF",
                isPrimary: false,
                haptics: settings.hapticsEnabled,
                sound: settings.clickSoundEnabled
            ) {
                musicManager.nextTrack()
            }

            WalkmanMechanicalButton(
                icon: "stop.fill",
                label: "STOP",
                isPrimary: false,
                haptics: settings.hapticsEnabled,
                sound: settings.clickSoundEnabled
            ) {
                musicManager.stop()
            }

            WalkmanMechanicalButton(
                icon: "eject.fill",
                label: "選歌",
                isPrimary: false,
                haptics: settings.hapticsEnabled,
                sound: settings.clickSoundEnabled
            ) {
                showLibrarySheet = true
            }
        }
        .padding(10)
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
    let haptics: Bool
    let sound: Bool
    let action: () -> Void

    @State private var isPressed: Bool = false

    var body: some View {
        VStack(spacing: 5) {
            Image(systemName: icon)
                .font(.system(size: isPrimary ? 20 : 15, weight: .bold))
            Text(label)
                .font(.system(size: 9, weight: .heavy, design: .monospaced))
        }
        .foregroundColor(isPrimary ? Color.black : Color.white)
        .frame(maxWidth: .infinity)
        .frame(height: 62)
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
