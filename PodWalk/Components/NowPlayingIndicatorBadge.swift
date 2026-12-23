import SwiftUI

/// Authentic Sony Walkman NWZ-E453/E463 style green rounded-square play indicator
/// shown on the left side of the currently playing song across all song lists.
struct NowPlayingIndicatorBadge: View {
    var size: CGFloat = 15

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.24, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [Color(hex: 0xA3E635), Color(hex: 0x65A30D), Color(hex: 0x4D7C0F)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .overlay(
                    RoundedRectangle(cornerRadius: size * 0.24, style: .continuous)
                        .stroke(Color(hex: 0xD9F99D).opacity(0.65), lineWidth: 0.6)
                )
                .shadow(color: Color(hex: 0x84CC16).opacity(0.45), radius: 2, x: 0, y: 0)

            Image(systemName: "play.fill")
                .font(.system(size: size * 0.50, weight: .black))
                .foregroundColor(Color(hex: 0x0B1A02))
                .offset(x: size * 0.04)
        }
        .frame(width: size, height: size)
    }
}
