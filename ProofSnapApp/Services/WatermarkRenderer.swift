import UIKit

enum WatermarkRenderer {
    static func render(
        baseImage: UIImage,
        side: PhotoSide,
        meta: CapturedPhotoMeta,
        config: WatermarkConfig,
        locale: Locale = .current
    ) -> UIImage {
        let image = baseImage.normalizedUp()
        let size = image.size
        let scale = max(size.width, size.height) / 1000.0

        let format = UIGraphicsImageRendererFormat()
        format.scale = 1.0
        let renderer = UIGraphicsImageRenderer(size: size, format: format)

        return renderer.image { context in
            let cg = context.cgContext
            image.draw(in: CGRect(origin: .zero, size: size))

            // Draw user annotations (circle / arrow)
            drawAnnotations(meta.annotations, in: size, context: cg, scaleFactor: scale)

            // Draw BEFORE / AFTER pill badge
            if config.showBeforeAfterBadge {
                let label = side == .before ? L10n.tr("badge.before") : L10n.tr("badge.after")
                let badgeColor = side == .before
                    ? UIColor(hexString: "#0F172A").withAlphaComponent(0.86)
                    : UIColor(hexString: "#16A34A").withAlphaComponent(0.92)
                let font = UIFont.systemFont(ofSize: max(18, 28 * scale), weight: .heavy)
                let attrs: [NSAttributedString.Key: Any] = [
                    .font: font,
                    .foregroundColor: UIColor.white
                ]
                let textSize = (label as NSString).size(withAttributes: attrs)
                let padH = 18 * scale
                let padV = 10 * scale
                let origin = CGPoint(x: 24 * scale, y: 24 * scale)
                let pillRect = CGRect(
                    x: origin.x,
                    y: origin.y,
                    width: textSize.width + padH * 2,
                    height: textSize.height + padV * 2
                )
                let pill = UIBezierPath(roundedRect: pillRect, cornerRadius: pillRect.height / 2)
                badgeColor.setFill()
                pill.fill()
                (label as NSString).draw(at: CGPoint(x: origin.x + padH, y: origin.y + padV), withAttributes: attrs)
            }

            // Bottom timestamp & GPS bar
            var infoLines: [String] = []
            if config.showTimestamp {
                infoLines.append(config.formattedTimestamp(for: meta.capturedAt, locale: locale))
            }
            if config.showLocation {
                if let label = meta.addressLabel, !label.isEmpty {
                    infoLines.append(label)
                } else if let lat = meta.latitude, let lon = meta.longitude {
                    infoLines.append(ExportFormatting.formatCoordinates(lat: lat, lon: lon))
                }
            }

            if !infoLines.isEmpty {
                let text = infoLines.joined(separator: "  •  ")
                let font = UIFont.monospacedDigitSystemFont(ofSize: max(14, 21 * scale), weight: .semibold)
                let attrs: [NSAttributedString.Key: Any] = [
                    .font: font,
                    .foregroundColor: UIColor.white
                ]
                let maxTextWidth = size.width - 72 * scale
                let measured = (text as NSString).boundingRect(
                    with: CGSize(width: maxTextWidth, height: 120 * scale),
                    options: [.usesLineFragmentOrigin, .usesFontLeading],
                    attributes: attrs,
                    context: nil
                )
                let padH = 16 * scale
                let padV = 10 * scale
                let barRect = CGRect(
                    x: 20 * scale,
                    y: size.height - measured.height - padV * 2 - 20 * scale,
                    width: min(measured.width + padH * 2, size.width - 40 * scale),
                    height: measured.height + padV * 2
                )
                let bg = UIBezierPath(roundedRect: barRect, cornerRadius: 12 * scale)
                UIColor.black.withAlphaComponent(0.62).setFill()
                bg.fill()
                (text as NSString).draw(
                    in: barRect.insetBy(dx: padH, dy: padV),
                    withAttributes: attrs
                )
            }
        }
    }

    private static func drawAnnotations(
        _ annotations: [PhotoAnnotation],
        in size: CGSize,
        context cg: CGContext,
        scaleFactor: CGFloat
    ) {
        let lineWidth = max(3, 6 * scaleFactor)
        for item in annotations {
            let color = UIColor(hexString: item.colorHex)
            let start = CGPoint(x: item.start.x * size.width, y: item.start.y * size.height)
            let end = CGPoint(x: item.end.x * size.width, y: item.end.y * size.height)

            cg.saveGState()
            cg.setStrokeColor(color.cgColor)
            cg.setFillColor(color.cgColor)
            cg.setLineWidth(lineWidth)
            cg.setLineCap(.round)
            cg.setLineJoin(.round)

            switch item.shape {
            case .circle:
                let rect = CGRect(
                    x: min(start.x, end.x),
                    y: min(start.y, end.y),
                    width: abs(end.x - start.x),
                    height: abs(end.y - start.y)
                )
                cg.strokeEllipse(in: rect)

            case .arrow:
                cg.move(to: start)
                cg.addLine(to: end)
                cg.strokePath()

                let angle = atan2(end.y - start.y, end.x - start.x)
                let headLen = max(18, 28 * scaleFactor)
                let p1 = CGPoint(
                    x: end.x - headLen * cos(angle - .pi / 6),
                    y: end.y - headLen * sin(angle - .pi / 6)
                )
                let p2 = CGPoint(
                    x: end.x - headLen * cos(angle + .pi / 6),
                    y: end.y - headLen * sin(angle + .pi / 6)
                )
                cg.move(to: end)
                cg.addLine(to: p1)
                cg.move(to: end)
                cg.addLine(to: p2)
                cg.strokePath()
            }
            cg.restoreGState()
        }
    }
}
