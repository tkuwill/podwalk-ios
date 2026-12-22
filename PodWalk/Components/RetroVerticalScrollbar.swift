import SwiftUI

enum RetroScrollbarTheme {
    case classicIPod
    case walkmanDark(accent: Color)
}

/// Crisp, always-visible, draggable vertical scrollbar inspired by iOS Music & classic portable players.
/// Displays exact position in large libraries (e.g., 1,299+ songs) and supports direct finger scrubbing.
struct RetroVerticalScrollbar: View {
    let totalCount: Int
    let currentIndex: Int
    var visibleCount: Int = 7
    let theme: RetroScrollbarTheme
    var hapticsEnabled: Bool = true
    var clickSoundEnabled: Bool = false
    let onScrubIndex: (Int) -> Void

    @State private var isDragging: Bool = false
    @State private var lastHapticBucket: Int = -1

    var body: some View {
        GeometryReader { geo in
            let trackH = max(1, geo.size.height - 12)
            let safeTotal = max(1, totalCount)
            let safeIndex = max(0, min(currentIndex, safeTotal - 1))
            let ratio: CGFloat = safeTotal > 1 ? CGFloat(safeIndex) / CGFloat(safeTotal - 1) : 0

            let proportionalH = trackH * CGFloat(visibleCount) / CGFloat(safeTotal)
            let thumbH = max(26, min(trackH * 0.48, proportionalH))
            let maxTravel = max(0, trackH - thumbH)
            let thumbY = 6 + ratio * maxTravel

            ZStack(alignment: .topTrailing) {
                // Subtle track rail
                Capsule()
                    .fill(trackColor)
                    .frame(width: isDragging ? 5.5 : 3.5, height: trackH)
                    .padding(.top, 6)
                    .padding(.trailing, 3)

                // Draggable thumb pill
                Capsule()
                    .fill(thumbColor)
                    .frame(width: isDragging ? 6.5 : 4.0, height: thumbH)
                    .shadow(color: thumbShadowColor, radius: isDragging ? 3 : 0, x: 0, y: 0)
                    .padding(.trailing, isDragging ? 2.5 : 2.75)
                    .offset(y: thumbY)
                    .animation(.interactiveSpring(response: 0.16, dampingFraction: 0.88), value: thumbY)
                    .animation(.easeOut(duration: 0.12), value: isDragging)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        if !isDragging {
                            isDragging = true
                        }
                        let localY = value.location.y - 6 - thumbH * 0.5
                        let clampedRatio = max(0, min(1, maxTravel > 0 ? localY / maxTravel : 0))
                        let targetIdx = Int(round(clampedRatio * CGFloat(max(0, safeTotal - 1))))

                        if targetIdx != currentIndex {
                            onScrubIndex(targetIdx)
                        }

                        // Subtle haptic feedback every ~18pt of thumb movement
                        let bucket = Int(value.location.y / 18)
                        if bucket != lastHapticBucket {
                            lastHapticBucket = bucket
                            HapticManager.shared.wheelTick(haptics: hapticsEnabled, sound: clickSoundEnabled)
                        }
                    }
                    .onEnded { _ in
                        isDragging = false
                        lastHapticBucket = -1
                    }
            )
        }
        .frame(width: 22)
    }

    private var trackColor: Color {
        switch theme {
        case .classicIPod:
            return Color(hex: 0x9CA3AF).opacity(isDragging ? 0.38 : 0.22)
        case .walkmanDark:
            return Color.white.opacity(isDragging ? 0.22 : 0.12)
        }
    }

    private var thumbColor: Color {
        switch theme {
        case .classicIPod:
            return isDragging ? Color(hex: 0x1D6CE0) : Color(hex: 0x6B7280).opacity(0.82)
        case .walkmanDark(let accent):
            return isDragging ? accent : Color.white.opacity(0.68)
        }
    }

    private var thumbShadowColor: Color {
        switch theme {
        case .classicIPod:
            return Color(hex: 0x1D6CE0).opacity(isDragging ? 0.4 : 0)
        case .walkmanDark(let accent):
            return accent.opacity(isDragging ? 0.65 : 0)
        }
    }
}
