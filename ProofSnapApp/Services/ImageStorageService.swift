import Foundation
import ImageIO
import UIKit

final class ImageStorageService {
    let mediaDirectory: URL
    private let fileManager: FileManager
    private let imageCache = NSCache<NSString, UIImage>()
    private let cacheLock = NSLock()
    private var cachedKeysByFilename: [String: Set<NSString>] = [:]

    init(fileManager: FileManager = .default) {
        self.fileManager = fileManager
        let appSupport = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSTemporaryDirectory())
        self.mediaDirectory = appSupport
            .appendingPathComponent("ProofSnap", isDirectory: true)
            .appendingPathComponent("Media", isDirectory: true)
        imageCache.countLimit = 80
        imageCache.totalCostLimit = 64 * 1024 * 1024
        ensureDirectory()
    }

    private func ensureDirectory() {
        if !fileManager.fileExists(atPath: mediaDirectory.path) {
            try? fileManager.createDirectory(at: mediaDirectory, withIntermediateDirectories: true)
        }
    }

    func url(for filename: String) -> URL {
        mediaDirectory.appendingPathComponent(filename)
    }

    func saveJPEG(_ image: UIImage, maxDimension: CGFloat = 1800, quality: CGFloat = 0.84) throws -> String {
        ensureDirectory()
        let normalized = image.normalizedUp().resized(maxDimension: maxDimension)
        guard let data = normalized.jpegData(compressionQuality: quality) else {
            throw NSError(domain: "ProofSnap.ImageStorage", code: 1, userInfo: [NSLocalizedDescriptionKey: "Failed to encode JPEG image."])
        }
        let filename = "\(UUID().uuidString).jpg"
        try data.write(to: url(for: filename), options: [.atomic])
        evictCache(for: filename)
        return filename
    }

    func savePNG(_ image: UIImage) throws -> String {
        ensureDirectory()
        let normalized = image.normalizedUp()
        guard let data = normalized.pngData() else {
            throw NSError(domain: "ProofSnap.ImageStorage", code: 2, userInfo: [NSLocalizedDescriptionKey: "Failed to encode PNG image."])
        }
        let filename = "\(UUID().uuidString).png"
        try data.write(to: url(for: filename), options: [.atomic])
        evictCache(for: filename)
        return filename
    }

    func loadImage(filename: String?) -> UIImage? {
        guard let filename = filename, !filename.isEmpty else { return nil }
        let key = "full:\(filename)" as NSString
        if let cached = imageCache.object(forKey: key) {
            return cached
        }
        let fileURL = url(for: filename)
        guard let data = try? Data(contentsOf: fileURL),
              let image = UIImage(data: data) else {
            return nil
        }
        storeInCache(image, key: key, filename: filename)
        return image
    }

    /// Downsamples directly from disk via ImageIO so scrolling lists never decode 1800px bitmaps into RAM.
    func loadThumbnail(filename: String?, maxPixelSize: CGFloat) -> UIImage? {
        guard let filename = filename, !filename.isEmpty else { return nil }
        let bucket = max(64, Int(ceil(maxPixelSize)))
        let key = "thumb:\(bucket):\(filename)" as NSString
        if let cached = imageCache.object(forKey: key) {
            return cached
        }
        let fileURL = url(for: filename)
        let sourceOptions = [kCGImageSourceShouldCache: false] as CFDictionary
        guard let source = CGImageSourceCreateWithURL(fileURL as CFURL, sourceOptions) else {
            return loadImage(filename: filename)
        }
        let thumbOptions: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceThumbnailMaxPixelSize: bucket
        ]
        guard let cgImage = CGImageSourceCreateThumbnailAtIndex(source, 0, thumbOptions as CFDictionary) else {
            return loadImage(filename: filename)
        }
        let image = UIImage(cgImage: cgImage)
        storeInCache(image, key: key, filename: filename)
        return image
    }

    func deleteMedia(filename: String?) {
        guard let filename = filename, !filename.isEmpty else { return }
        evictCache(for: filename)
        let fileURL = url(for: filename)
        try? fileManager.removeItem(at: fileURL)
    }

    private func storeInCache(_ image: UIImage, key: NSString, filename: String) {
        let pixelCost: Int
        if let cg = image.cgImage {
            pixelCost = cg.bytesPerRow * cg.height
        } else {
            pixelCost = Int(image.size.width * image.size.height * 4)
        }
        imageCache.setObject(image, forKey: key, cost: max(1, pixelCost))
        cacheLock.lock()
        cachedKeysByFilename[filename, default: []].insert(key)
        cacheLock.unlock()
    }

    private func evictCache(for filename: String) {
        cacheLock.lock()
        let keys = cachedKeysByFilename.removeValue(forKey: filename) ?? []
        cacheLock.unlock()
        for key in keys {
            imageCache.removeObject(forKey: key)
        }
    }
}

extension UIImage {
    func normalizedUp() -> UIImage {
        if imageOrientation == .up { return self }
        let format = UIGraphicsImageRendererFormat()
        format.scale = scale
        let renderer = UIGraphicsImageRenderer(size: size, format: format)
        return renderer.image { _ in
            draw(in: CGRect(origin: .zero, size: size))
        }
    }

    func resized(maxDimension: CGFloat) -> UIImage {
        let longest = max(size.width, size.height)
        guard longest > maxDimension else { return self }
        let ratio = maxDimension / longest
        let target = CGSize(width: floor(size.width * ratio), height: floor(size.height * ratio))
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1.0
        let renderer = UIGraphicsImageRenderer(size: target, format: format)
        return renderer.image { _ in
            draw(in: CGRect(origin: .zero, size: target))
        }
    }

    func aspectFilled(into targetSize: CGSize) -> UIImage {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1.0
        let renderer = UIGraphicsImageRenderer(size: targetSize, format: format)
        return renderer.image { _ in
            let imageRatio = size.width / max(size.height, 1)
            let targetRatio = targetSize.width / max(targetSize.height, 1)
            var drawRect: CGRect
            if imageRatio > targetRatio {
                let width = targetSize.height * imageRatio
                drawRect = CGRect(x: (targetSize.width - width) / 2, y: 0, width: width, height: targetSize.height)
            } else {
                let height = targetSize.width / imageRatio
                drawRect = CGRect(x: 0, y: (targetSize.height - height) / 2, width: targetSize.width, height: height)
            }
            draw(in: drawRect)
        }
    }
}
