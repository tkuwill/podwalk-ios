import SwiftUI

/// Authentic Sony Walkman NWZ-E463 lower control deck:
/// Flanking BACK/HOME and OPTION keys + metallic 5-way circular directional ring + raised silver center PLAY/OK button.
/// Supports distinct short-tap vs. press-and-hold (long press) on all 4 directional buttons.
struct WalkmanE463PadView: View {
    let color: WalkmanE463Color
    let haptics: Bool
    let sound: Bool
    var padDiameter: CGFloat = 216

    let onBackHome: () -> Void
    let onOption: () -> Void
    let onUp: () -> Void
    let onDown: () -> Void
    let onLeft: () -> Void
    let onRight: () -> Void
    let onCenter: () -> Void

    var onUpLongPressStart: (() -> Void)? = nil
    var onUpLongPressEnd: (() -> Void)? = nil
    var onDownLongPressStart: (() -> Void)? = nil
    var onDownLongPressEnd: (() -> Void)? = nil
    var onLeftLongPressStart: (() -> Void)? = nil
    var onLeftLongPressEnd: (() -> Void)? = nil
    var onRightLongPressStart: (() -> Void)? = nil
    var onRightLongPressEnd: (() -> Void)? = nil

    @State private var activeDirection: String? = nil
    @State private var longPressTriggered: Bool = false
    @State private var holdTimer: Timer? = nil

    private var centerSize: CGFloat {
        round(padDiameter * 0.40)
    }

    var body: some View {
        VStack(spacing: 10) {
            // Iconic flanking BACK/HOME & OPTION pill buttons
            HStack {
                hardwareSideButton(title: "BACK", subtitle: "HOME", alignment: .leading) {
                    HapticManager.shared.ipodButtonPress(haptics: haptics, sound: sound)
                    onBackHome()
                }
                Spacer(minLength: 48)
                hardwareSideButton(title: "OPTION", subtitle: "EQ / MENU", alignment: .trailing) {
                    HapticManager.shared.ipodButtonPress(haptics: haptics, sound: sound)
                    onOption()
                }
            }
            .padding(.horizontal, 26)

            // Signature 5-way metallic ring + raised brushed-silver PLAY/OK center
            ZStack {
                // Recessed metallic bezel shadow
                Circle()
                    .fill(Color.black.opacity(0.45))
                    .frame(width: padDiameter + 10, height: padDiameter + 10)

                // Outer metallic 5-way directional ring
                Circle()
                    .fill(ringGradient)
                    .frame(width: padDiameter, height: padDiameter)
                    .overlay(
                        Circle()
                            .stroke(Color.white.opacity(0.28), lineWidth: 1.4)
                    )
                    .shadow(color: .black.opacity(0.4), radius: 6, x: 0, y: 3)

                // Subtle hairline diagonal dividers (classic Sony E463 ring detail)
                Group {
                    Rectangle().fill(Color.black.opacity(0.18)).frame(width: padDiameter - 20, height: 0.8).rotationEffect(.degrees(45))
                    Rectangle().fill(Color.black.opacity(0.18)).frame(width: padDiameter - 20, height: 0.8).rotationEffect(.degrees(-45))
                }
                .allowsHitTesting(false)

                // Directional tap + long-press zones
                VStack {
                    directionButton(
                        id: "up",
                        icon: "chevron.up",
                        onTap: onUp,
                        onLongStart: onUpLongPressStart,
                        onLongEnd: onUpLongPressEnd
                    )
                    Spacer()
                    directionButton(
                        id: "down",
                        icon: "chevron.down",
                        onTap: onDown,
                        onLongStart: onDownLongPressStart,
                        onLongEnd: onDownLongPressEnd
                    )
                }
                .frame(width: padDiameter * 0.48, height: padDiameter - 8)

                HStack {
                    directionButton(
                        id: "left",
                        icon: "backward.fill",
                        onTap: onLeft,
                        onLongStart: onLeftLongPressStart,
                        onLongEnd: onLeftLongPressEnd
                    )
                    Spacer()
                    directionButton(
                        id: "right",
                        icon: "forward.fill",
                        onTap: onRight,
                        onLongStart: onRightLongPressStart,
                        onLongEnd: onRightLongPressEnd
                    )
                }
                .frame(width: padDiameter - 8, height: padDiameter * 0.48)

                // Raised brushed-silver circular PLAY / PAUSE / OK center button
                Button {
                    HapticManager.shared.walkmanMechanicalClick(haptics: haptics, sound: sound)
                    onCenter()
                } label: {
                    ZStack {
                        Circle()
                            .fill(
                                LinearGradient(
                                    colors: [Color(hex: 0xF3F5F8), Color(hex: 0xC8CDD6), Color(hex: 0x9BA3B0)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .frame(width: centerSize, height: centerSize)
                            .overlay(
                                Circle()
                                    .stroke(Color.white.opacity(0.75), lineWidth: 1.5)
                            )
                            .shadow(color: .black.opacity(0.45), radius: 5, x: 0, y: 3)

                        VStack(spacing: 2) {
                            HStack(spacing: 2) {
                                Image(systemName: "play.fill")
                                Image(systemName: "pause.fill")
                            }
                            .font(.system(size: max(12, centerSize * 0.17), weight: .bold))
                            .foregroundColor(Color(hex: 0x262A32))

                            // Tactile Sony braille-style center nub
                            Circle()
                                .fill(Color(hex: 0x6B7280).opacity(0.65))
                                .frame(width: 4.5, height: 4.5)
                                .padding(.top, 2)
                        }
                    }
                }
                .buttonStyle(.plain)
            }
            .frame(width: padDiameter + 10, height: padDiameter + 10)
        }
        .onDisappear {
            cancelActiveHold()
        }
    }

    private func directionButton(
        id: String,
        icon: String,
        onTap: @escaping () -> Void,
        onLongStart: (() -> Void)?,
        onLongEnd: (() -> Void)?
    ) -> some View {
        let isActive = (activeDirection == id)
        return Image(systemName: icon)
            .font(.system(size: 13.5, weight: .bold))
            .foregroundColor(.white.opacity(isActive ? 1.0 : 0.88))
            .frame(width: 56, height: 50)
            .background(
                Circle()
                    .fill(Color.white.opacity(isActive ? 0.16 : 0.0))
                    .frame(width: 44, height: 44)
            )
            .contentShape(Rectangle())
            .scaleEffect(isActive ? 0.90 : 1.0)
            .animation(.easeOut(duration: 0.08), value: isActive)
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { _ in
                        guard activeDirection != id else { return }
                        // Begin press
                        holdTimer?.invalidate()
                        activeDirection = id
                        longPressTriggered = false

                        if let onLongStart {
                            holdTimer = Timer.scheduledTimer(withTimeInterval: 0.30, repeats: false) { _ in
                                Task { @MainActor in
                                    guard activeDirection == id else { return }
                                    longPressTriggered = true
                                    HapticManager.shared.ipodButtonPress(haptics: haptics, sound: sound)
                                    onLongStart()
                                }
                            }
                        }
                    }
                    .onEnded { _ in
                        holdTimer?.invalidate()
                        holdTimer = nil
                        let wasLong = longPressTriggered
                        activeDirection = nil
                        longPressTriggered = false

                        if wasLong {
                            onLongEnd?()
                        } else {
                            HapticManager.shared.ipodButtonPress(haptics: haptics, sound: sound)
                            onTap()
                        }
                    }
            )
    }

    private func cancelActiveHold() {
        holdTimer?.invalidate()
        holdTimer = nil
        if longPressTriggered {
            switch activeDirection {
            case "up": onUpLongPressEnd?()
            case "down": onDownLongPressEnd?()
            case "left": onLeftLongPressEnd?()
            case "right": onRightLongPressEnd?()
            default: break
            }
        }
        activeDirection = nil
        longPressTriggered = false
    }

    private func hardwareSideButton(title: String, subtitle: String, alignment: HorizontalAlignment, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(alignment: alignment, spacing: 2) {
                Text(title)
                    .font(.system(size: 11, weight: .heavy, design: .rounded))
                    .tracking(0.8)
                    .foregroundColor(.white)
                Text(subtitle)
                    .font(.system(size: 8.5, weight: .semibold, design: .monospaced))
                    .foregroundColor(.white.opacity(0.65))
            }
            .frame(minWidth: 78)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(
                LinearGradient(
                    colors: [Color.white.opacity(0.22), Color.black.opacity(0.28)],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            .clipShape(Capsule())
            .overlay(
                Capsule()
                    .stroke(Color.white.opacity(0.25), lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.32), radius: 3, x: 0, y: 2)
        }
        .buttonStyle(.plain)
    }

    private var ringGradient: LinearGradient {
        switch color {
        case .deepBlue:
            return LinearGradient(
                colors: [Color(hex: 0x2663B8), Color(hex: 0x123873), Color(hex: 0x0B234A)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        case .obsidianBlack:
            return LinearGradient(
                colors: [Color(hex: 0x3A3E46), Color(hex: 0x202329), Color(hex: 0x111317)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        case .crimsonRed:
            return LinearGradient(
                colors: [Color(hex: 0xC82838), Color(hex: 0x8A1522), Color(hex: 0x5A0B14)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
    }
}
