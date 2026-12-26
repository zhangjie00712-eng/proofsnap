import AVFoundation
import CoreVideo
import UIKit

enum SocialExporter {
    static func renderCollage(
        pair: PhotoPair,
        brand: BrandProfile,
        aspect: SocialAspectRatio,
        layout: SocialLayoutStyle,
        imageStore: ImageStorageService,
        isPro: Bool = true
    ) -> UIImage {
        let size = CGSize(width: aspect.pixelWidth, height: aspect.pixelHeight)
        let footerHeight: CGFloat = aspect == .vertical9x16 ? 210 : 170
        let mediaAreaHeight = size.height - footerHeight
        let divider: CGFloat = 8

        let beforeRaw = imageStore.loadImage(filename: pair.before?.filename)
        let afterRaw = imageStore.loadImage(filename: pair.after?.filename)

        let format = UIGraphicsImageRendererFormat()
        format.scale = 1.0
        let renderer = UIGraphicsImageRenderer(size: size, format: format)

        return renderer.image { _ in
            UIColor(hexString: "#0F172A").setFill()
            UIRectFill(CGRect(origin: .zero, size: size))

            let rect1: CGRect
            let rect2: CGRect
            switch layout {
            case .sideBySide:
                let halfW = (size.width - divider) / 2
                rect1 = CGRect(x: 0, y: 0, width: halfW, height: mediaAreaHeight)
                rect2 = CGRect(x: halfW + divider, y: 0, width: halfW, height: mediaAreaHeight)
            case .topBottom:
                let halfH = (mediaAreaHeight - divider) / 2
                rect1 = CGRect(x: 0, y: 0, width: size.width, height: halfH)
                rect2 = CGRect(x: 0, y: halfH + divider, width: size.width, height: halfH)
            }

            drawPanel(image: beforeRaw, rect: rect1, label: L10n.tr("badge.before"), badgeColor: UIColor(hexString: "#0F172A").withAlphaComponent(0.86))
            drawPanel(image: afterRaw, rect: rect2, label: L10n.tr("badge.after"), badgeColor: UIColor(hexString: "#16A34A").withAlphaComponent(0.92))

            drawBrandedFooter(
                rect: CGRect(x: 0, y: mediaAreaHeight, width: size.width, height: footerHeight),
                areaTitle: pair.areaTitle,
                brand: brand,
                imageStore: imageStore,
                isPro: isPro
            )
        }
    }

    static func renderSliderVideo(
        pair: PhotoPair,
        brand: BrandProfile,
        aspect: SocialAspectRatio,
        imageStore: ImageStorageService,
        isPro: Bool = true,
        progressHandler: @escaping (Double) -> Void = { _ in }
    ) async throws -> URL {
        guard let beforeRaw = imageStore.loadImage(filename: pair.before?.filename),
              let afterRaw = imageStore.loadImage(filename: pair.after?.filename) else {
            throw NSError(
                domain: "ProofSnap.SocialExporter",
                code: 1,
                userInfo: [NSLocalizedDescriptionKey: L10n.tr("social.needBothPhotos")]
            )
        }

        let width = aspect.pixelWidth
        let height = aspect.pixelHeight
        let footerHeight = aspect == .vertical9x16 ? 210 : 170
        let mediaHeight = height - footerHeight
        let mediaSize = CGSize(width: width, height: mediaHeight)

        let beforeFilled = beforeRaw.normalizedUp().aspectFilled(into: mediaSize)
        let afterFilled = afterRaw.normalizedUp().aspectFilled(into: mediaSize)

        let outputURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("ProofSnap-\(UUID().uuidString.prefix(8)).mp4")
        try? FileManager.default.removeItem(at: outputURL)

        let writer = try AVAssetWriter(outputURL: outputURL, fileType: .mp4)
        let videoSettings: [String: Any] = [
            AVVideoCodecKey: AVVideoCodecType.h264,
            AVVideoWidthKey: width,
            AVVideoHeightKey: height
        ]
        let input = AVAssetWriterInput(mediaType: .video, outputSettings: videoSettings)
        input.expectsMediaDataInRealTime = false

        let sourceAttrs: [String: Any] = [
            kCVPixelBufferPixelFormatTypeKey as String: Int(kCVPixelFormatType_32ARGB),
            kCVPixelBufferWidthKey as String: width,
            kCVPixelBufferHeightKey as String: height
        ]
        let adaptor = AVAssetWriterInputPixelBufferAdaptor(
            assetWriterInput: input,
            sourcePixelBufferAttributes: sourceAttrs
        )

        guard writer.canAdd(input) else {
            throw NSError(domain: "ProofSnap.SocialExporter", code: 2, userInfo: [NSLocalizedDescriptionKey: "Cannot configure video encoder."])
        }
        writer.add(input)
        writer.startWriting()
        writer.startSession(atSourceTime: .zero)

        let fps: Int32 = 30
        let totalFrames = 150 // 5.0 seconds
        let fullRect = CGRect(x: 0, y: 0, width: width, height: height)
        let footerRect = CGRect(x: 0, y: mediaHeight, width: width, height: footerHeight)
        let mediaRect = CGRect(x: 0, y: 0, width: width, height: mediaHeight)

        for frameIndex in 0..<totalFrames {
            while !input.isReadyForMoreMediaData {
                try await Task.sleep(nanoseconds: 5_000_000)
            }

            let t = Double(frameIndex) / Double(totalFrames - 1)
            let progress = wipePosition(at: t)

            autoreleasepool {
                var pixelBufferOut: CVPixelBuffer?
                guard let pool = adaptor.pixelBufferPool else { return }
                let status = CVPixelBufferPoolCreatePixelBuffer(nil, pool, &pixelBufferOut)
                guard status == kCVReturnSuccess, let buffer = pixelBufferOut else { return }

                CVPixelBufferLockBaseAddress(buffer, [])
                if let baseAddress = CVPixelBufferGetBaseAddress(buffer) {
                    let colorSpace = CGColorSpaceCreateDeviceRGB()
                    if let cg = CGContext(
                        data: baseAddress,
                        width: width,
                        height: height,
                        bitsPerComponent: 8,
                        bytesPerRow: CVPixelBufferGetBytesPerRow(buffer),
                        space: colorSpace,
                        bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue
                    ) {
                        // Flip to UIKit top-left coordinate system
                        cg.translateBy(x: 0, y: CGFloat(height))
                        cg.scaleBy(x: 1, y: -1)
                        UIGraphicsPushContext(cg)

                        UIColor(hexString: "#0F172A").setFill()
                        UIRectFill(fullRect)

                        // Draw AFTER across full canvas
                        afterFilled.draw(in: mediaRect)

                        // Draw BEFORE clipped from 0 ..< splitX
                        let splitX = CGFloat(progress) * CGFloat(width)
                        cg.saveGState()
                        cg.clip(to: CGRect(x: 0, y: 0, width: splitX, height: CGFloat(mediaHeight)))
                        beforeFilled.draw(in: mediaRect)
                        cg.restoreGState()

                        // Badges
                        drawCornerBadge(text: L10n.tr("badge.before"), origin: CGPoint(x: 34, y: 38), color: UIColor(hexString: "#0F172A").withAlphaComponent(0.86))
                        let afterBadge = L10n.tr("badge.after")
                        let afterW = badgeWidth(text: afterBadge)
                        drawCornerBadge(text: afterBadge, origin: CGPoint(x: CGFloat(width) - afterW - 34, y: 38), color: UIColor(hexString: "#16A34A").withAlphaComponent(0.92))

                        // Divider line + handle
                        UIColor.white.setFill()
                        UIRectFill(CGRect(x: splitX - 3, y: 0, width: 6, height: CGFloat(mediaHeight)))
                        let handleRect = CGRect(x: splitX - 28, y: CGFloat(mediaHeight) / 2 - 28, width: 56, height: 56)
                        let handlePath = UIBezierPath(ovalIn: handleRect)
                        UIColor.white.setFill()
                        handlePath.fill()
                        UIColor(hexString: isPro ? brand.brandAccentHex : "#EA580C").setStroke()
                        handlePath.lineWidth = 4
                        handlePath.stroke()

                        drawBrandedFooter(rect: footerRect, areaTitle: pair.areaTitle, brand: brand, imageStore: imageStore, isPro: isPro)
                        UIGraphicsPopContext()
                    }
                }
                CVPixelBufferUnlockBaseAddress(buffer, [])

                let time = CMTime(value: CMTimeValue(frameIndex), timescale: fps)
                adaptor.append(buffer, withPresentationTime: time)
            }

            if frameIndex % 6 == 0 || frameIndex == totalFrames - 1 {
                progressHandler(Double(frameIndex + 1) / Double(totalFrames))
            }
        }

        input.markAsFinished()
        await withCheckedContinuation { (cont: CheckedContinuation<Void, Never>) in
            writer.finishWriting {
                cont.resume()
            }
        }

        if let error = writer.error {
            throw error
        }
        return outputURL
    }

    private static func wipePosition(at t: Double) -> Double {
        // Hold BEFORE briefly, wipe smoothly across to reveal AFTER, hold AFTER, ease back slightly
        if t < 0.14 {
            return 0.92
        } else if t < 0.56 {
            let local = (t - 0.14) / 0.42
            let eased = local * local * (3.0 - 2.0 * local)
            return 0.92 - eased * 0.84
        } else if t < 0.80 {
            return 0.08
        } else {
            let local = (t - 0.80) / 0.20
            let eased = local * local * (3.0 - 2.0 * local)
            return 0.08 + eased * 0.42
        }
    }

    private static func drawPanel(image: UIImage?, rect: CGRect, label: String, badgeColor: UIColor) {
        if let image = image {
            let filled = image.normalizedUp().aspectFilled(into: rect.size)
            filled.draw(in: rect)
        } else {
            UIColor(hexString: "#1E293B").setFill()
            UIRectFill(rect)
        }
        drawCornerBadge(text: label, origin: CGPoint(x: rect.minX + 24, y: rect.minY + 24), color: badgeColor)
    }

    private static func badgeWidth(text: String) -> CGFloat {
        let font = UIFont.systemFont(ofSize: 30, weight: .heavy)
        let size = (text as NSString).size(withAttributes: [.font: font])
        return size.width + 44
    }

    private static func drawCornerBadge(text: String, origin: CGPoint, color: UIColor) {
        let font = UIFont.systemFont(ofSize: 30, weight: .heavy)
        let attrs: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: UIColor.white
        ]
        let textSize = (text as NSString).size(withAttributes: attrs)
        let pillRect = CGRect(x: origin.x, y: origin.y, width: textSize.width + 44, height: textSize.height + 20)
        let pill = UIBezierPath(roundedRect: pillRect, cornerRadius: pillRect.height / 2)
        color.setFill()
        pill.fill()
        (text as NSString).draw(at: CGPoint(x: origin.x + 22, y: origin.y + 10), withAttributes: attrs)
    }

    private static func drawBrandedFooter(
        rect: CGRect,
        areaTitle: String,
        brand: BrandProfile,
        imageStore: ImageStorageService,
        isPro: Bool
    ) {
        UIColor(hexString: "#0F172A").setFill()
        UIRectFill(rect)
        UIColor(hexString: isPro ? brand.brandAccentHex : "#EA580C").setFill()
        UIRectFill(CGRect(x: rect.minX, y: rect.minY, width: rect.width, height: 6))

        if !isPro {
            // Subtle peer word-of-mouth credit on FREE social marketing images only (never on PDFs)
            let credit = "ProofSnap"
            let cAttrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 20, weight: .semibold),
                .foregroundColor: UIColor.white.withAlphaComponent(0.55)
            ]
            let cSize = (credit as NSString).size(withAttributes: cAttrs)
            (credit as NSString).draw(
                at: CGPoint(x: rect.maxX - cSize.width - 36, y: rect.maxY - cSize.height - 22),
                withAttributes: cAttrs
            )
        }

        var textX = rect.minX + 44
        if let logo = imageStore.loadImage(filename: brand.logoFilename) {
            let side: CGFloat = 86
            let logoRect = CGRect(x: textX, y: rect.midY - side / 2, width: side, height: side)
            let path = UIBezierPath(roundedRect: logoRect, cornerRadius: 16)
            UIGraphicsGetCurrentContext()?.saveGState()
            path.addClip()
            logo.aspectFilled(into: logoRect.size).draw(in: logoRect)
            UIGraphicsGetCurrentContext()?.restoreGState()
            textX += side + 26
        }

        let headline = brand.companyName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ? areaTitle
            : brand.companyName
        (headline as NSString).draw(
            in: CGRect(x: textX, y: rect.midY - 40, width: rect.width - textX - 40, height: 48),
            withAttributes: [
                .font: UIFont.systemFont(ofSize: 40, weight: .bold),
                .foregroundColor: UIColor.white
            ]
        )

        let contact = [brand.phone, brand.socialHandle]
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
            .joined(separator: "  •  ")
        let subline = contact.isEmpty ? areaTitle : contact
        (subline as NSString).draw(
            in: CGRect(x: textX, y: rect.midY + 12, width: rect.width - textX - 40, height: 34),
            withAttributes: [
                .font: UIFont.systemFont(ofSize: 26, weight: .medium),
                .foregroundColor: UIColor(hexString: "#FDBA74")
            ]
        )
    }
}
