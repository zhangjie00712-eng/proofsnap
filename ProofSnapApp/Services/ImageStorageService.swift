import Foundation
import UIKit

final class ImageStorageService {
    let mediaDirectory: URL
    private let fileManager: FileManager

    init(fileManager: FileManager = .default) {
        self.fileManager = fileManager
        let appSupport = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSTemporaryDirectory())
        self.mediaDirectory = appSupport
            .appendingPathComponent("ProofSnap", isDirectory: true)
            .appendingPathComponent("Media", isDirectory: true)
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
        return filename
    }

    func loadImage(filename: String?) -> UIImage? {
        guard let filename = filename, !filename.isEmpty else { return nil }
        let fileURL = url(for: filename)
        guard let data = try? Data(contentsOf: fileURL) else { return nil }
        return UIImage(data: data)
    }

    func deleteMedia(filename: String?) {
        guard let filename = filename, !filename.isEmpty else { return }
        let fileURL = url(for: filename)
        try? fileManager.removeItem(at: fileURL)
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
