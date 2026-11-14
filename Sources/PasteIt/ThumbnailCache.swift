import AppKit
import ImageIO

enum ThumbnailCache {
    private static let cache: NSCache<NSString, NSImage> = {
        let cache = NSCache<NSString, NSImage>()
        cache.countLimit = 300
        return cache
    }()

    static func cachedThumbnail(for path: String) -> NSImage? {
        cache.object(forKey: path as NSString)
    }

    static func thumbnail(for path: String) async -> NSImage? {
        if let image = cachedThumbnail(for: path) { return image }
        guard let image = await downsample(path: path, maxPixelSize: 160) else { return nil }
        cache.setObject(image, forKey: path as NSString)
        return image
    }

    static func preview(for path: String) async -> NSImage? {
        await downsample(path: path, maxPixelSize: 800)
    }

    // decodes off the main thread at display size instead of full resolution
    private static func downsample(path: String, maxPixelSize: Int) async -> NSImage? {
        let cgImage = await Task.detached(priority: .userInitiated) { () -> CGImage? in
            let url = URL(fileURLWithPath: path) as CFURL
            guard let source = CGImageSourceCreateWithURL(url, nil) else { return nil }
            let options: [CFString: Any] = [
                kCGImageSourceCreateThumbnailFromImageAlways: true,
                kCGImageSourceCreateThumbnailWithTransform: true,
                kCGImageSourceShouldCacheImmediately: true,
                kCGImageSourceThumbnailMaxPixelSize: maxPixelSize
            ]
            return CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
        }.value
        return cgImage.map { NSImage(cgImage: $0, size: NSSize(width: $0.width, height: $0.height)) }
    }
}
