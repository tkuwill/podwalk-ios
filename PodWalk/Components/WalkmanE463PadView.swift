import SwiftUI

/// Authentic Sony Walkman NWZ-E463 lower control deck:
/// Flanking BACK/HOME and OPTION keys + metallic 5-way circular directional ring + raised silver center PLAY/OK button.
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

    @State private var activeDirection: String? = nil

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

                // Directional tap zones
                VStack {
                    directionButton(id: "up", icon: "chevron.up", action: onUp)
                    Spacer()
                    directionButton(id: "down", icon: "chevron.down", action: onDown)
                }
                .frame(width: padDiameter * 0.44, height: padDiameter - 12)

                HStack {
                    directionButton(id: "left", icon: "backward.fill", action: onLeft)
                    Spacer()
                    directionButton(id: "right", icon: "forward.fill", action: onRight)
                }
                .frame(width: padDiameter - 12, height: padDiameter * 0.44)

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
    }

    private func directionButton(id: String, icon: String, action: @escaping () -> Void) -> some View {
        let isActive = (activeDirection == id)
        return Button {
            HapticManager.shared.ipodButtonPress(haptics: haptics, sound: sound)
            action()
        } label: {
            Image(systemName: icon)
                .font(.system(size: 13, weight: .bold))
                .foregroundColor(.white.opacity(isActive ? 1.0 : 0.88))
                .frame(width: 48, height: 42)
                .contentShape(Rectangle())
                .scaleEffect(isActive ? 0.9 : 1.0)
        }
        .buttonStyle(.plain)
        .simultaneousGesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in activeDirection = id }
                .onEnded { _ in activeDirection = nil }
        )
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
