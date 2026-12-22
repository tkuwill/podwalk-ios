import SwiftUI

struct ModeSwitcherPill: View {
    @ObservedObject var settings: AppSettings
    var isLightSurface: Bool = false
    var isLocked: Bool = false
    var onLockedTap: (() -> Void)? = nil

    var body: some View {
        HStack(spacing: 3) {
            ForEach(PlayerMode.allCases) { mode in
                let isSelected = (settings.playerMode == mode)
                let isDisabledLook = isLocked && !isSelected
                Button {
                    guard !isSelected else { return }
                    if isLocked {
                        onLockedTap?()
                        return
                    }
                    HapticManager.shared.modeSwitch(haptics: settings.hapticsEnabled)
                    withAnimation(.spring(response: 0.32, dampingFraction: 0.85)) {
                        settings.playerMode = mode
                    }
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: mode.systemIcon)
                            .font(.system(size: 10.5, weight: .semibold))
                        Text(mode.localizedShortLabel(settings.language))
                            .font(.system(size: 11, weight: .bold))
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                        if isLocked && isSelected {
                            Image(systemName: "lock.fill")
                                .font(.system(size: 8.5, weight: .bold))
                                .foregroundColor(isLightSurface ? Color.white.opacity(0.85) : Color.black.opacity(0.65))
                        }
                    }
                    .foregroundColor(
                        isSelected
                            ? (isLightSurface ? Color.white : Color.black)
                            : (isLightSurface ? Color(hex: 0x2D3138) : Color.white.opacity(0.85))
                    )
                    .opacity(isDisabledLook ? 0.36 : 1.0)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 5)
                    .background(
                        isSelected
                            ? (isLightSurface ? Color(hex: 0x2D3138) : Color.white.opacity(0.92))
                            : Color.clear
                    )
                    .clipShape(Capsule())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(3)
        .background(isLightSurface ? Color.black.opacity(0.08) : Color.white.opacity(0.14))
        .clipShape(Capsule())
        .animation(.easeInOut(duration: 0.2), value: isLocked)
    }
}
