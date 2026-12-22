import SwiftUI

struct ClickWheelView: View {
    let chassis: IPodChassisStyle
    let hapticsEnabled: Bool
    let clickSoundEnabled: Bool
    let sensitivity: Double
    var wheelDiameter: CGFloat = 264

    let onScroll: (Int) -> Void
    let onMenuTap: () -> Void
    let onCenterTap: () -> Void
    let onPlayPauseTap: () -> Void
    let onNextTap: () -> Void
    let onPrevTap: () -> Void

    @State private var lastAngle: Double? = nil
    @State private var accumulatedRadians: Double = 0
    @State private var didScrollInGesture: Bool = false
    @State private var dragStartPoint: CGPoint? = nil
    @State private var isCenterPressed: Bool = false
    @State private var lastTickTime: Date? = nil
    @State private var rapidSpinStreak: Int = 0

    private var centerDiameter: CGFloat {
        round(wheelDiameter * 0.356)
    }

    var body: some View {
        let labelInset = max(14, wheelDiameter * 0.075)
        ZStack {
            // Outer recessed ring
            Circle()
                .fill(wheelOuterColor)
                .frame(width: wheelDiameter, height: wheelDiameter)
                .overlay(
                    Circle()
                        .stroke(wheelBorderColor, lineWidth: 1.5)
                )
                .shadow(color: .black.opacity(0.22), radius: 6, x: 0, y: 3)

            // Subtle tactile concentric groove
            Circle()
                .stroke(Color.white.opacity(chassis == .silver ? 0.4 : 0.08), lineWidth: 1)
                .frame(width: wheelDiameter - 8, height: wheelDiameter - 8)

            // Cardinal labels (MENU / NEXT / PREV / PLAY-PAUSE)
            VStack {
                Text("MENU")
                    .font(.system(size: max(11, wheelDiameter * 0.049), weight: .bold, design: .rounded))
                    .tracking(1.2)
                    .foregroundColor(labelColor)
                    .padding(.top, labelInset)
                Spacer()
                HStack(spacing: 3) {
                    Image(systemName: "play.fill")
                    Image(systemName: "pause.fill")
                }
                .font(.system(size: max(10, wheelDiameter * 0.045), weight: .bold))
                .foregroundColor(labelColor)
                .padding(.bottom, labelInset)
            }
            .frame(width: wheelDiameter, height: wheelDiameter)
            .allowsHitTesting(false)

            HStack {
                Image(systemName: "backward.end.alt.fill")
                    .font(.system(size: max(11, wheelDiameter * 0.049), weight: .bold))
                    .foregroundColor(labelColor)
                    .padding(.leading, labelInset)
                Spacer()
                Image(systemName: "forward.end.alt.fill")
                    .font(.system(size: max(11, wheelDiameter * 0.049), weight: .bold))
                    .foregroundColor(labelColor)
                    .padding(.trailing, labelInset)
            }
            .frame(width: wheelDiameter, height: wheelDiameter)
            .allowsHitTesting(false)

            // Invisible gesture surface for the outer ring
            Circle()
                .fill(Color.clear)
                .contentShape(Circle())
                .frame(width: wheelDiameter, height: wheelDiameter)
                .gesture(ringGesture)

            // Center Select Button
            Circle()
                .fill(centerButtonGradient)
                .frame(width: centerDiameter, height: centerDiameter)
                .overlay(
                    Circle()
                        .stroke(centerBorderColor, lineWidth: 1.2)
                )
                .shadow(color: .black.opacity(isCenterPressed ? 0.1 : 0.25), radius: isCenterPressed ? 1 : 3, x: 0, y: isCenterPressed ? 0 : 1.5)
                .scaleEffect(isCenterPressed ? 0.96 : 1.0)
                .animation(.easeOut(duration: 0.08), value: isCenterPressed)
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { _ in
                            if !isCenterPressed {
                                isCenterPressed = true
                            }
                        }
                        .onEnded { value in
                            isCenterPressed = false
                            let dist = hypot(value.location.x - centerDiameter / 2, value.location.y - centerDiameter / 2)
                            if dist <= centerDiameter * 0.65 {
                                HapticManager.shared.ipodButtonPress(haptics: hapticsEnabled, sound: clickSoundEnabled)
                                onCenterTap()
                            }
                        }
                )
        }
        .frame(width: wheelDiameter, height: wheelDiameter)
    }

    // MARK: - Polar Coordinate Ring Gesture

    private var ringGesture: some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { value in
                let center = CGPoint(x: wheelDiameter / 2, y: wheelDiameter / 2)
                let dx = value.location.x - center.x
                let dy = value.location.y - center.y
                let radius = hypot(dx, dy)

                guard radius >= (centerDiameter / 2) - 2 else { return }

                if dragStartPoint == nil {
                    dragStartPoint = value.location
                }

                let currentAngle = atan2(dy, dx)

                if let prev = lastAngle {
                    var delta = currentAngle - prev
                    if delta > .pi { delta -= 2 * .pi }
                    if delta < -.pi { delta += 2 * .pi }

                    let moveDist = dragStartPoint.map { hypot(value.location.x - $0.x, value.location.y - $0.y) } ?? 0
                    if didScrollInGesture || moveDist > 12 {
                        didScrollInGesture = true
                        accumulatedRadians += delta

                        let stepThreshold = 0.27 / max(0.5, min(2.0, sensitivity))
                        while accumulatedRadians >= stepThreshold {
                            accumulatedRadians -= stepThreshold
                            let stride = nextSpinStride()
                            HapticManager.shared.wheelTick(haptics: hapticsEnabled, sound: clickSoundEnabled)
                            onScroll(stride)
                        }
                        while accumulatedRadians <= -stepThreshold {
                            accumulatedRadians += stepThreshold
                            let stride = nextSpinStride()
                            HapticManager.shared.wheelTick(haptics: hapticsEnabled, sound: clickSoundEnabled)
                            onScroll(-stride)
                        }
                    }
                }

                lastAngle = currentAngle
            }
            .onEnded { value in
                defer {
                    lastAngle = nil
                    accumulatedRadians = 0
                    dragStartPoint = nil
                    didScrollInGesture = false
                    lastTickTime = nil
                    rapidSpinStreak = 0
                }

                guard !didScrollInGesture else { return }

                let center = CGPoint(x: wheelDiameter / 2, y: wheelDiameter / 2)
                let dx = value.location.x - center.x
                let dy = value.location.y - center.y
                let radius = hypot(dx, dy)

                guard radius >= (centerDiameter / 2) && radius <= (wheelDiameter / 2) + 12 else { return }

                let angleDeg = atan2(dy, dx) * 180 / .pi
                HapticManager.shared.ipodButtonPress(haptics: hapticsEnabled, sound: clickSoundEnabled)

                if angleDeg >= -135 && angleDeg < -45 {
                    onMenuTap()
                } else if angleDeg >= -45 && angleDeg < 45 {
                    onNextTap()
                } else if angleDeg >= 45 && angleDeg < 135 {
                    onPlayPauseTap()
                } else {
                    onPrevTap()
                }
            }
    }

    private func nextSpinStride() -> Int {
        let now = Date()
        if let prev = lastTickTime, now.timeIntervalSince(prev) < 0.14 {
            rapidSpinStreak += 1
        } else {
            rapidSpinStreak = 0
        }
        lastTickTime = now

        switch rapidSpinStreak {
        case 0..<8: return 1
        case 8..<18: return 2
        case 18..<32: return 4
        default: return 8
        }
    }

    // MARK: - Chassis Styling

    private var wheelOuterColor: Color {
        switch chassis {
        case .silver: return Color(hex: 0xF5F6F8)
        case .black: return Color(hex: 0x24262A)
        case .u2Red: return Color(hex: 0xC81D25)
        }
    }

    private var wheelBorderColor: Color {
        switch chassis {
        case .silver: return Color(hex: 0xC5C8CE)
        case .black: return Color(hex: 0x3D4047)
        case .u2Red: return Color(hex: 0x8F1117)
        }
    }

    private var labelColor: Color {
        switch chassis {
        case .silver: return Color(hex: 0x7A7E86)
        case .black: return Color(hex: 0xD1D5DB)
        case .u2Red: return Color.white.opacity(0.92)
        }
    }

    private var centerButtonGradient: LinearGradient {
        switch chassis {
        case .silver:
            return LinearGradient(
                colors: [Color(hex: 0xE5E7EB), Color(hex: 0xCFD3DA)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        case .black:
            return LinearGradient(
                colors: [Color(hex: 0x2F3238), Color(hex: 0x181A1E)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        case .u2Red:
            return LinearGradient(
                colors: [Color(hex: 0x25272C), Color(hex: 0x111215)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
    }

    private var centerBorderColor: Color {
        switch chassis {
        case .silver: return Color(hex: 0xB8BDC6)
        case .black: return Color(hex: 0x454952)
        case .u2Red: return Color(hex: 0x781016)
        }
    }
}
