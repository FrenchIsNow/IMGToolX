import AppKit
import Foundation

final class ThumbnailGenerator: @unchecked Sendable {
    static let shared = ThumbnailGenerator()

    private let cache = NSCache<NSURL, NSImage>()
    private let queue = DispatchQueue(label: "thumbnail-generator", attributes: .concurrent)

    init(cacheLimit: Int = 500) {
        cache.countLimit = cacheLimit
    }

    func thumbnail(for url: URL, size: CGSize = CGSize(width: 200, height: 200)) async -> NSImage? {
        // Check cache first
        if let cached = cache.object(forKey: url as NSURL) {
            return cached
        }

        return await withCheckedContinuation { continuation in
            queue.async { [weak self] in
                guard let self else {
                    continuation.resume(returning: nil)
                    return
                }

                // Try loading the image
                guard let image = NSImage(contentsOf: url) else {
                    continuation.resume(returning: nil)
                    return
                }

                // Create thumbnail
                let thumbnail = NSImage(size: size)
                thumbnail.lockFocus()

                let sourceSize = image.size
                let widthRatio = size.width / sourceSize.width
                let heightRatio = size.height / sourceSize.height
                let ratio = max(widthRatio, heightRatio)

                let scaledWidth = sourceSize.width * ratio
                let scaledHeight = sourceSize.height * ratio
                let x = (size.width - scaledWidth) / 2
                let y = (size.height - scaledHeight) / 2

                image.draw(
                    in: NSRect(x: x, y: y, width: scaledWidth, height: scaledHeight),
                    from: .zero,
                    operation: .copy,
                    fraction: 1.0
                )
                thumbnail.unlockFocus()

                self.cache.setObject(thumbnail, forKey: url as NSURL)
                continuation.resume(returning: thumbnail)
            }
        }
    }

    func clearCache() {
        cache.removeAllObjects()
    }
}
