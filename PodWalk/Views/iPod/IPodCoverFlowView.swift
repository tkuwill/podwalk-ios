import SwiftUI

/// Iconic iPod Classic 3D horizontal Cover Flow album browser (100% Click Wheel driven)
struct IPodCoverFlowView: View {
    let albums: [PodAlbum]
    let selectedIndex: Int
    let language: AppLanguage

    var body: some View {
        GeometryReader { geo in
            let count = albums.count
            let isCompact = geo.size.height < 210
            let artSize = min(136, max(82, min(geo.size.height * 0.50, geo.size.width * 0.36)))

            ZStack {
                // Iconic iPod Cover Flow black glossy stage + subtle horizon reflection floor
                LinearGradient(
                    colors: [Color(hex: 0x050608), Color(hex: 0x11141C), Color(hex: 0x050608)],
                    startPoint: .top,
                    endPoint: .bottom
                )

                if count == 0 {
                    VStack(spacing: 8) {
                        Image(systemName: "square.stack.fill")
                            .font(.system(size: 26))
                            .foregroundColor(.white.opacity(0.45))
                        Text(L10n.t(.emptyItems, language))
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(.white.opacity(0.7))
                    }
                } else {
                    let safeIdx = max(0, min(selectedIndex, count - 1))
                    let currentAlbum = albums[safeIdx]
                    let lower = max(0, safeIdx - 4)
                    let upper = min(count - 1, safeIdx + 4)
                    let visibleIndices = Array(lower...upper)

                    VStack(spacing: 0) {
                        // Top counter
                        HStack {
                            Spacer()
                            Text("\(safeIdx + 1) / \(count)")
                                .font(.system(size: 10, weight: .bold, design: .monospaced))
                                .foregroundColor(.white.opacity(0.55))
                        }
                        .padding(.horizontal, 12)
                        .padding(.top, 5)

                        // 3D Cover Flow Carousel Stage
                        ZStack {
                            ForEach(visibleIndices, id: \.self) { idx in
                                let offset = idx - safeIdx
                                let absOffset = abs(offset)
                                let isCenter = (offset == 0)

                                let xOffset: CGFloat = {
                                    if isCenter { return 0 }
                                    let sign: CGFloat = offset > 0 ? 1 : -1
                                    return sign * (artSize * 0.72 + CGFloat(absOffset - 1) * (artSize * 0.28))
                                }()

                                let yTilt: Double = {
                                    if isCenter { return 0 }
                                    return offset > 0 ? -62.0 : 62.0
                                }()

                                let scale: CGFloat = isCenter ? 1.0 : max(0.68, 0.84 - CGFloat(absOffset - 1) * 0.04)
                                let opacity: Double = isCenter ? 1.0 : max(0.24, 0.88 - Double(absOffset - 1) * 0.18)

                                VStack(spacing: 0) {
                                    ArtworkView(track: albums[idx].representativeTrack, size: artSize, cornerRadius: 3)
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 3)
                                                .stroke(isCenter ? Color.white.opacity(0.55) : Color.white.opacity(0.18), lineWidth: isCenter ? 1.2 : 0.6)
                                        )
                                        .shadow(color: .black.opacity(0.75), radius: isCenter ? 10 : 4, x: 0, y: 4)

                                    // Classic Cover Flow vertical reflection on glossy stage floor
                                    ArtworkView(track: albums[idx].representativeTrack, size: artSize, cornerRadius: 3)
                                        .scaleEffect(x: 1, y: -1)
                                        .frame(width: artSize, height: artSize * 0.28, alignment: .top)
                                        .clipped()
                                        .opacity(isCenter ? 0.28 : 0.14)
                                        .mask(
                                            LinearGradient(
                                                colors: [.white, .clear],
                                                startPoint: .top,
                                                endPoint: .bottom
                                            )
                                        )
                                }
                                .scaleEffect(scale)
                                .rotation3DEffect(
                                    .degrees(yTilt),
                                    axis: (x: 0, y: 1, z: 0),
                                    perspective: 0.55
                                )
                                .offset(x: xOffset)
                                .opacity(opacity)
                                .zIndex(100.0 - Double(absOffset))
                            }
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .clipped()
                        .animation(.interactiveSpring(response: 0.24, dampingFraction: 0.84), value: safeIdx)

                        // Album Title & Artist Caption
                        VStack(spacing: 2) {
                            Text(currentAlbum.title)
                                .font(.system(size: isCompact ? 12.5 : 13.5, weight: .bold))
                                .foregroundColor(.white)
                                .lineLimit(1)
                            Text(currentAlbum.artist)
                                .font(.system(size: isCompact ? 10.5 : 11.5, weight: .medium))
                                .foregroundColor(.white.opacity(0.72))
                                .lineLimit(1)
                            Text(L10n.t(.ipodCoverFlowHint, language))
                                .font(.system(size: 8.5, weight: .medium, design: .monospaced))
                                .foregroundColor(.white.opacity(0.42))
                                .lineLimit(1)
                                .padding(.top, 1)
                        }
                        .padding(.horizontal, 14)
                        .padding(.bottom, isCompact ? 5 : 8)
                    }
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
    }
}
