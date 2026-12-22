import SwiftUI
import UIKit

/// In-memory artwork image cache so fast waterfall cover scrolling stays 60fps across large libraries.
private final class ArtworkImageCache {
    static let shared = ArtworkImageCache()
    private let cache: NSCache<NSString, UIImage> = {
        let c = NSCache<NSString, UIImage>()
        c.countLimit = 180
        return c
    }()

    func image(for track: PodTrack, size: CGFloat) -> UIImage? {
        let bucket = Int((size / 16).rounded(.up) * 16)
        let key = "\(track.id)-\(bucket)" as NSString
        if let cached = cache.object(forKey: key) {
            return cached
        }
        guard let loaded = track.loadArtwork(size: CGSize(width: CGFloat(bucket) * 2, height: CGFloat(bucket) * 2)) else {
            return nil
        }
        cache.setObject(loaded, forKey: key)
        return loaded
    }
}

struct ArtworkView: View {
    let track: PodTrack?
    let size: CGFloat
    var cornerRadius: CGFloat = 4

    var body: some View {
        Group {
            if let track, let image = ArtworkImageCache.shared.image(for: track, size: size) {
                Image(uiImage: image)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
            } else {
                placeholderView
            }
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
    }

    private var placeholderView: some View {
        let accent = Color(hex: track?.accentHex ?? 0x3A86FF)
        return ZStack {
            LinearGradient(
                colors: [accent.opacity(0.95), accent.opacity(0.55), Color.black.opacity(0.85)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            VStack(spacing: 4) {
                Image(systemName: "music.note")
                    .font(.system(size: max(18, size * 0.34), weight: .semibold))
                    .foregroundColor(.white.opacity(0.9))
                if let album = track?.album, size >= 70 {
                    Text(album)
                        .font(.system(size: max(8, size * 0.085), weight: .medium))
                        .foregroundColor(.white.opacity(0.75))
                        .lineLimit(1)
                        .padding(.horizontal, 6)
                }
            }
        }
    }
}

extension Color {
    init(hex: UInt32, alpha: Double = 1.0) {
        let r = Double((hex >> 16) & 0xFF) / 255.0
        let g = Double((hex >> 8) & 0xFF) / 255.0
        let b = Double(hex & 0xFF) / 255.0
        self.init(.sRGB, red: r, green: g, blue: b, opacity: alpha)
    }
}
