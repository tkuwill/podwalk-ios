import SwiftUI

struct IPodNowPlayingView: View {
    @ObservedObject var musicManager: AppleMusicManager
    let language: AppLanguage
    let isScrubbing: Bool

    var body: some View {
        GeometryReader { geo in
            let isCompact = geo.size.height < 210
            let artSize = min(132, max(86, min(geo.size.height * 0.48, geo.size.width * 0.34)))

            VStack(spacing: isCompact ? 6 : 10) {
                // Top metadata row (track index + shuffle/repeat badges)
                HStack {
                    if musicManager.currentQueueCount > 0 {
                        Text("\(musicManager.currentQueueIndex + 1) / \(musicManager.currentQueueCount)")
                            .font(.system(size: 11, weight: .semibold, design: .rounded))
                            .foregroundColor(.secondary)
                    }
                    Spacer()
                    HStack(spacing: 6) {
                        if musicManager.shuffleOption == .songs {
                            Image(systemName: "shuffle")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundColor(Color(hex: 0x2B7DE9))
                        }
                        if musicManager.repeatOption != .none {
                            Image(systemName: musicManager.repeatOption == .one ? "repeat.1" : "repeat")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundColor(Color(hex: 0x2B7DE9))
                        }
                        if let mins = musicManager.sleepTimerMinutes {
                            Text("⏱\(mins)m")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundColor(.orange)
                        }
                    }
                }
                .padding(.horizontal, 12)
                .padding(.top, isCompact ? 4 : 6)

                // Artwork + Song Details (classic iPod Classic 6th/7th Gen side-by-side layout)
                HStack(spacing: isCompact ? 10 : 14) {
                    ArtworkView(track: musicManager.currentTrack, size: artSize, cornerRadius: 4)
                        .shadow(color: .black.opacity(0.28), radius: 5, x: 0, y: 4)
                        .rotation3DEffect(.degrees(8), axis: (x: 0, y: 1, z: 0))

                    VStack(alignment: .leading, spacing: isCompact ? 3 : 5) {
                        Text(musicManager.currentTrack?.title ?? L10n.t(.notPlaying, language))
                            .font(.system(size: isCompact ? 14.5 : 16, weight: .bold))
                            .foregroundColor(.black)
                            .lineLimit(2)

                        Text(musicManager.currentTrack?.artist ?? L10n.t(.selectSongHint, language))
                            .font(.system(size: isCompact ? 12 : 13, weight: .semibold))
                            .foregroundColor(Color(hex: 0x4A4F57))
                            .lineLimit(1)

                        Text(musicManager.currentTrack?.album ?? "")
                            .font(.system(size: isCompact ? 11 : 12, weight: .regular))
                            .foregroundColor(Color(hex: 0x6B7280))
                            .lineLimit(1)

                        Spacer(minLength: 2)

                        if isScrubbing {
                            Text(L10n.t(.ipodScrubbingHint, language))
                                .font(.system(size: 10, weight: .bold))
                                .foregroundColor(.white)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Color(hex: 0x2B7DE9))
                                .clipShape(Capsule())
                        } else {
                            Text(L10n.t(.ipodPressCenterScrubHint, language))
                                .font(.system(size: 10, weight: .medium))
                                .foregroundColor(Color(hex: 0x8C939D))
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(.horizontal, 12)

                Spacer(minLength: 2)

                // Classic glossy blue progress bar
                VStack(spacing: 4) {
                    GeometryReader { barGeo in
                        let progress = musicManager.duration > 0
                            ? max(0, min(1, musicManager.currentTime / musicManager.duration))
                            : 0
                        ZStack(alignment: .leading) {
                            RoundedRectangle(cornerRadius: 2)
                                .fill(
                                    LinearGradient(
                                        colors: [Color(hex: 0xD2D6DC), Color(hex: 0xECEFF3)],
                                        startPoint: .top,
                                        endPoint: .bottom
                                    )
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 2)
                                        .stroke(Color(hex: 0xAEB5BF), lineWidth: 0.75)
                                )

                            RoundedRectangle(cornerRadius: 2)
                                .fill(
                                    LinearGradient(
                                        colors: [Color(hex: 0x62B0FF), Color(hex: 0x1D6CE0)],
                                        startPoint: .top,
                                        endPoint: .bottom
                                    )
                                )
                                .frame(width: max(2, barGeo.size.width * progress))

                            if isScrubbing {
                                Rectangle()
                                    .fill(Color(hex: 0x1D6CE0))
                                    .frame(width: 10, height: 10)
                                    .rotationEffect(.degrees(45))
                                    .offset(x: max(0, min(barGeo.size.width - 10, barGeo.size.width * progress - 5)))
                                    .shadow(color: .black.opacity(0.25), radius: 1, x: 0, y: 1)
                            }
                        }
                    }
                    .frame(height: 11)

                    HStack {
                        Text(musicManager.currentTime.formattedMMSS)
                            .font(.system(size: 11, weight: .semibold, design: .monospaced))
                            .foregroundColor(.black)
                        Spacer()
                        let remaining = max(0, musicManager.duration - musicManager.currentTime)
                        Text("-\(remaining.formattedMMSS)")
                            .font(.system(size: 11, weight: .semibold, design: .monospaced))
                            .foregroundColor(.black)
                    }
                }
                .padding(.horizontal, 14)
                .padding(.bottom, isCompact ? 6 : 10)
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .background(Color.white)
        }
    }
}
