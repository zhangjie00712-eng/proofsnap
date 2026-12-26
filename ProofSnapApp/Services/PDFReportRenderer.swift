import UIKit

enum PDFReportRenderer {
    static func renderReport(
        job: Job,
        brand: BrandProfile,
        watermarkConfig: WatermarkConfig,
        includeInvoice: Bool,
        isPro: Bool,
        imageStore: ImageStorageService,
        locale: Locale = .current
    ) throws -> URL {
        let isLetter = ExportFormatting.prefersLetterPaper(locale: locale)
        let pageSize = isLetter ? CGSize(width: 612, height: 792) : CGSize(width: 595.2, height: 841.8)
        let margin: CGFloat = 36
        let contentWidth = pageSize.width - margin * 2
        let pageBounds = CGRect(origin: .zero, size: pageSize)

        let outputURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("\(job.reportNumber).pdf")

        let renderer = UIGraphicsPDFRenderer(bounds: pageBounds)
        let data = renderer.pdfData { ctx in
            var pageIndex = 0
            var y: CGFloat = margin

            func startNewPage() {
                ctx.beginPage()
                pageIndex += 1
                y = margin
                drawFooter(pageIndex: pageIndex, pageSize: pageSize, margin: margin, job: job, brand: brand)
            }

            func ensureSpace(_ needed: CGFloat) {
                if y + needed > pageSize.height - margin - 26 {
                    startNewPage()
                }
            }

            startNewPage()

            // Header Banner
            let accentHex = isPro ? brand.brandAccentHex : "#EA580C"
            let accentColor = UIColor(hexString: accentHex)
            let inkColor = UIColor(hexString: "#0F172A")
            let mutedColor = UIColor(hexString: "#475569")

            var headerX = margin
            if isPro, let logo = imageStore.loadImage(filename: brand.logoFilename) {
                let logoSize: CGFloat = 52
                logo.aspectFilled(into: CGSize(width: logoSize, height: logoSize))
                    .draw(in: CGRect(x: headerX, y: y, width: logoSize, height: logoSize))
                headerX += logoSize + 12
            }

            let companyTitle = brand.companyName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                ? L10n.tr("pdf.defaultTitle")
                : brand.companyName
            (companyTitle as NSString).draw(
                in: CGRect(x: headerX, y: y, width: contentWidth * 0.6, height: 28),
                withAttributes: [
                    .font: UIFont.systemFont(ofSize: 21, weight: .bold),
                    .foregroundColor: inkColor
                ]
            )

            let contactLine = [brand.phone, brand.email]
                .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                .filter { !$0.isEmpty }
                .joined(separator: "  •  ")
            if !contactLine.isEmpty {
                (contactLine as NSString).draw(
                    in: CGRect(x: headerX, y: y + 27, width: contentWidth * 0.65, height: 18),
                    withAttributes: [
                        .font: UIFont.systemFont(ofSize: 10.5, weight: .regular),
                        .foregroundColor: mutedColor
                    ]
                )
            }

            // Right-aligned Report # and Date
            let rightBlockWidth: CGFloat = 175
            let rightX = pageSize.width - margin - rightBlockWidth
            let reportPara = NSMutableParagraphStyle()
            reportPara.alignment = .right
            (job.reportNumber as NSString).draw(
                in: CGRect(x: rightX, y: y + 2, width: rightBlockWidth, height: 20),
                withAttributes: [
                    .font: UIFont.monospacedDigitSystemFont(ofSize: 12, weight: .bold),
                    .foregroundColor: accentColor,
                    .paragraphStyle: reportPara
                ]
            )
            let dateString = watermarkConfig.formattedTimestamp(for: job.createdAt, locale: locale)
            (dateString as NSString).draw(
                in: CGRect(x: rightX, y: y + 20, width: rightBlockWidth, height: 16),
                withAttributes: [
                    .font: UIFont.monospacedDigitSystemFont(ofSize: 10, weight: .regular),
                    .foregroundColor: mutedColor,
                    .paragraphStyle: reportPara
                ]
            )

            y += 58
            accentColor.setFill()
            UIRectFill(CGRect(x: margin, y: y, width: contentWidth, height: 3))
            y += 14

            // Client & Job Summary Card (dynamic height for long multi-line notes)
            let notesAttrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 9.5, weight: .regular),
                .foregroundColor: inkColor
            ]
            let measuredNotesHeight: CGFloat
            if job.notes.isEmpty {
                measuredNotesHeight = 0
            } else {
                let rect = (job.notes as NSString).boundingRect(
                    with: CGSize(width: contentWidth - 28, height: 220),
                    options: [.usesLineFragmentOrigin, .usesFontLeading],
                    attributes: notesAttrs,
                    context: nil
                )
                measuredNotesHeight = ceil(rect.height) + 10
            }
            let cardHeight: CGFloat = job.notes.isEmpty ? 64 : max(92, 62 + measuredNotesHeight)
            let cardRect = CGRect(x: margin, y: y, width: contentWidth, height: cardHeight)
            let cardPath = UIBezierPath(roundedRect: cardRect, cornerRadius: 10)
            UIColor(hexString: "#F8FAFC").setFill()
            cardPath.fill()
            UIColor(hexString: "#E2E8F0").setStroke()
            cardPath.lineWidth = 1
            cardPath.stroke()

            let clientHeader = L10n.tr("pdf.client").uppercased()
            (clientHeader as NSString).draw(
                in: CGRect(x: margin + 14, y: y + 10, width: 200, height: 12),
                withAttributes: [
                    .font: UIFont.systemFont(ofSize: 8.5, weight: .bold),
                    .foregroundColor: mutedColor
                ]
            )
            (job.clientName as NSString).draw(
                in: CGRect(x: margin + 14, y: y + 23, width: contentWidth - 150, height: 18),
                withAttributes: [
                    .font: UIFont.systemFont(ofSize: 13.5, weight: .semibold),
                    .foregroundColor: inkColor
                ]
            )
            let subInfo = [job.clientAddress, job.clientPhone]
                .filter { !$0.isEmpty }
                .joined(separator: "  •  ")
            if !subInfo.isEmpty {
                (subInfo as NSString).draw(
                    in: CGRect(x: margin + 14, y: y + 41, width: contentWidth - 28, height: 15),
                    withAttributes: [
                        .font: UIFont.systemFont(ofSize: 10, weight: .regular),
                        .foregroundColor: mutedColor
                    ]
                )
            }
            if !job.notes.isEmpty {
                (job.notes as NSString).draw(
                    in: CGRect(x: margin + 14, y: y + 58, width: contentWidth - 28, height: measuredNotesHeight),
                    withAttributes: notesAttrs
                )
            }

            let tradeLabel = L10n.tr(job.trade.localizationKey)
            (tradeLabel as NSString).draw(
                in: CGRect(x: pageSize.width - margin - 134, y: y + 12, width: 120, height: 16),
                withAttributes: [
                    .font: UIFont.systemFont(ofSize: 10, weight: .semibold),
                    .foregroundColor: accentColor,
                    .paragraphStyle: reportPara
                ]
            )

            y += cardHeight + 18

            // Photo Pairs Section
            if !job.photoPairs.isEmpty {
                let sectionTitle = L10n.tr("pdf.photoProof").uppercased()
                (sectionTitle as NSString).draw(
                    in: CGRect(x: margin, y: y, width: contentWidth, height: 16),
                    withAttributes: [
                        .font: UIFont.systemFont(ofSize: 10, weight: .bold),
                        .foregroundColor: mutedColor
                    ]
                )
                y += 20

                let gap: CGFloat = 12
                let slotWidth = (contentWidth - gap) / 2
                let slotHeight: CGFloat = 205

                for pair in job.photoPairs {
                    let blockHeight: CGFloat = 26 + slotHeight + (pair.note.isEmpty ? 16 : 32)
                    ensureSpace(blockHeight)

                    (pair.areaTitle as NSString).draw(
                        in: CGRect(x: margin, y: y, width: contentWidth, height: 20),
                        withAttributes: [
                            .font: UIFont.systemFont(ofSize: 13, weight: .bold),
                            .foregroundColor: inkColor
                        ]
                    )
                    y += 22

                    drawPhotoSlot(
                        rect: CGRect(x: margin, y: y, width: slotWidth, height: slotHeight),
                        side: .before,
                        meta: pair.before,
                        config: watermarkConfig,
                        imageStore: imageStore,
                        locale: locale
                    )
                    drawPhotoSlot(
                        rect: CGRect(x: margin + slotWidth + gap, y: y, width: slotWidth, height: slotHeight),
                        side: .after,
                        meta: pair.after,
                        config: watermarkConfig,
                        imageStore: imageStore,
                        locale: locale
                    )
                    y += slotHeight + 6

                    if !pair.note.isEmpty {
                        (pair.note as NSString).draw(
                            in: CGRect(x: margin, y: y, width: contentWidth, height: 22),
                            withAttributes: [
                                .font: UIFont.italicSystemFont(ofSize: 9.5),
                                .foregroundColor: mutedColor
                            ]
                        )
                        y += 22
                    }
                    y += 14
                }
            }

            // Invoice Section (Pro)
            if includeInvoice && isPro && !job.lineItems.isEmpty {
                let neededHeight = CGFloat(120 + job.lineItems.count * 24)
                ensureSpace(neededHeight)

                let title = L10n.tr("pdf.invoiceSummary").uppercased()
                (title as NSString).draw(
                    in: CGRect(x: margin, y: y, width: contentWidth, height: 16),
                    withAttributes: [
                        .font: UIFont.systemFont(ofSize: 10, weight: .bold),
                        .foregroundColor: mutedColor
                    ]
                )
                y += 20

                // Table header
                let headerRect = CGRect(x: margin, y: y, width: contentWidth, height: 24)
                UIColor(hexString: "#0F172A").setFill()
                UIRectFill(headerRect)

                let headAttrs: [NSAttributedString.Key: Any] = [
                    .font: UIFont.systemFont(ofSize: 9.5, weight: .bold),
                    .foregroundColor: UIColor.white
                ]
                var rightHead = headAttrs
                rightHead[.paragraphStyle] = reportPara

                (L10n.tr("invoice.item") as NSString).draw(in: CGRect(x: margin + 10, y: y + 6, width: 270, height: 14), withAttributes: headAttrs)
                (L10n.tr("invoice.qty") as NSString).draw(in: CGRect(x: margin + 280, y: y + 6, width: 55, height: 14), withAttributes: rightHead)
                (L10n.tr("invoice.rate") as NSString).draw(in: CGRect(x: margin + 340, y: y + 6, width: 85, height: 14), withAttributes: rightHead)
                (L10n.tr("invoice.amount") as NSString).draw(in: CGRect(x: margin + 430, y: y + 6, width: contentWidth - 440, height: 14), withAttributes: rightHead)
                y += 24

                for (idx, item) in job.lineItems.enumerated() {
                    if idx % 2 == 1 {
                        UIColor(hexString: "#F8FAFC").setFill()
                        UIRectFill(CGRect(x: margin, y: y, width: contentWidth, height: 24))
                    }
                    let rowAttrs: [NSAttributedString.Key: Any] = [
                        .font: UIFont.systemFont(ofSize: 10, weight: .regular),
                        .foregroundColor: inkColor
                    ]
                    var rowRight = rowAttrs
                    rowRight[.font] = UIFont.monospacedDigitSystemFont(ofSize: 10, weight: .regular)
                    rowRight[.paragraphStyle] = reportPara

                    (item.title as NSString).draw(in: CGRect(x: margin + 10, y: y + 5, width: 270, height: 15), withAttributes: rowAttrs)
                    ("\(item.quantity)" as NSString).draw(in: CGRect(x: margin + 280, y: y + 5, width: 55, height: 15), withAttributes: rowRight)
                    (ExportFormatting.formatMoney(item.unitPrice, currencyCode: job.currencyCode, locale: locale) as NSString)
                        .draw(in: CGRect(x: margin + 340, y: y + 5, width: 85, height: 15), withAttributes: rowRight)
                    (ExportFormatting.formatMoney(item.subtotal, currencyCode: job.currencyCode, locale: locale) as NSString)
                        .draw(in: CGRect(x: margin + 430, y: y + 5, width: contentWidth - 440, height: 15), withAttributes: rowRight)
                    y += 24
                }

                UIColor(hexString: "#CBD5E1").setFill()
                UIRectFill(CGRect(x: margin, y: y, width: contentWidth, height: 1))
                y += 10

                let summary = ExportFormatting.calculateInvoice(items: job.lineItems, taxRatePercent: job.taxRatePercent)
                drawSummaryLine(label: L10n.tr("invoice.subtotal"), value: ExportFormatting.formatMoney(summary.subtotal, currencyCode: job.currencyCode, locale: locale), y: &y, margin: margin, contentWidth: contentWidth, bold: false, accentColor: accentColor, reportPara: reportPara)
                if job.taxRatePercent > 0 {
                    drawSummaryLine(label: "\(L10n.tr("invoice.tax")) (\(job.taxRatePercent)%)", value: ExportFormatting.formatMoney(summary.taxAmount, currencyCode: job.currencyCode, locale: locale), y: &y, margin: margin, contentWidth: contentWidth, bold: false, accentColor: accentColor, reportPara: reportPara)
                }
                let totalTopY = y
                drawSummaryLine(label: L10n.tr("invoice.total"), value: ExportFormatting.formatMoney(summary.total, currencyCode: job.currencyCode, locale: locale), y: &y, margin: margin, contentWidth: contentWidth, bold: true, accentColor: accentColor, reportPara: reportPara)

                // Official PAID stamp for paid invoices (Pro)
                if job.status == .paid {
                    let stampRect = CGRect(x: margin + 4, y: max(margin, totalTopY - 30), width: 108, height: 34)
                    let stampPath = UIBezierPath(roundedRect: stampRect, cornerRadius: 6)
                    let stampColor = UIColor(hexString: "#15803D")
                    stampColor.withAlphaComponent(0.08).setFill()
                    stampPath.fill()
                    stampColor.setStroke()
                    stampPath.lineWidth = 2.2
                    stampPath.stroke()

                    let stampPara = NSMutableParagraphStyle()
                    stampPara.alignment = .center
                    (L10n.tr("pdf.paidStamp").uppercased() as NSString).draw(
                        in: CGRect(x: stampRect.minX, y: stampRect.minY + 7, width: stampRect.width, height: 22),
                        withAttributes: [
                            .font: UIFont.systemFont(ofSize: 15, weight: .black),
                            .foregroundColor: stampColor,
                            .paragraphStyle: stampPara
                        ]
                    )
                }

                if !brand.paymentInstructions.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    y += 8
                    let payRect = CGRect(x: margin, y: y, width: contentWidth, height: 42)
                    let payPath = UIBezierPath(roundedRect: payRect, cornerRadius: 8)
                    UIColor(hexString: "#FFF7ED").setFill()
                    payPath.fill()
                    UIColor(hexString: "#FDBA74").setStroke()
                    payPath.lineWidth = 1
                    payPath.stroke()

                    (L10n.tr("pdf.paymentDetails").uppercased() as NSString).draw(
                        in: CGRect(x: margin + 12, y: y + 6, width: 200, height: 12),
                        withAttributes: [.font: UIFont.systemFont(ofSize: 8.5, weight: .bold), .foregroundColor: accentColor]
                    )
                    (brand.paymentInstructions as NSString).draw(
                        in: CGRect(x: margin + 12, y: y + 20, width: contentWidth - 24, height: 16),
                        withAttributes: [.font: UIFont.systemFont(ofSize: 10, weight: .medium), .foregroundColor: inkColor]
                    )
                    y += 52
                }
            }

            // Client Signature Section (Pro)
            if isPro, let sig = imageStore.loadImage(filename: job.clientSignatureFilename) {
                ensureSpace(110)
                y += 8
                (L10n.tr("pdf.clientSignature").uppercased() as NSString).draw(
                    in: CGRect(x: margin, y: y, width: contentWidth, height: 14),
                    withAttributes: [.font: UIFont.systemFont(ofSize: 9.5, weight: .bold), .foregroundColor: mutedColor]
                )
                y += 16
                let sigBox = CGRect(x: margin, y: y, width: 240, height: 68)
                UIColor(hexString: "#F8FAFC").setFill()
                UIRectFill(sigBox)
                UIColor(hexString: "#CBD5E1").setStroke()
                UIRectFrame(sigBox)
                sig.draw(in: sigBox.insetBy(dx: 8, dy: 6))

                if let signer = job.signedByName, !signer.isEmpty {
                    let signDate = job.signedAt.map { watermarkConfig.formattedTimestamp(for: $0, locale: locale) } ?? ""
                    let caption = signDate.isEmpty ? signer : "\(signer)  •  \(signDate)"
                    (caption as NSString).draw(
                        in: CGRect(x: margin, y: y + 72, width: 320, height: 15),
                        withAttributes: [.font: UIFont.systemFont(ofSize: 9.5, weight: .medium), .foregroundColor: mutedColor]
                    )
                }
            }
        }

        try data.write(to: outputURL, options: [.atomic])
        return outputURL
    }

    private static func drawPhotoSlot(
        rect: CGRect,
        side: PhotoSide,
        meta: CapturedPhotoMeta?,
        config: WatermarkConfig,
        imageStore: ImageStorageService,
        locale: Locale
    ) {
        let path = UIBezierPath(roundedRect: rect, cornerRadius: 10)
        UIColor(hexString: "#E2E8F0").setFill()
        path.fill()

        if let meta = meta, let raw = imageStore.loadImage(filename: meta.filename) {
            let stamped = WatermarkRenderer.render(
                baseImage: raw,
                side: side,
                meta: meta,
                config: config,
                locale: locale
            )
            let clipped = stamped.aspectFilled(into: rect.size)
            UIGraphicsGetCurrentContext()?.saveGState()
            path.addClip()
            clipped.draw(in: rect)
            UIGraphicsGetCurrentContext()?.restoreGState()
        } else {
            let label = side == .before ? L10n.tr("badge.before") : L10n.tr("badge.after")
            let attrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 12, weight: .semibold),
                .foregroundColor: UIColor(hexString: "#64748B")
            ]
            let size = (label as NSString).size(withAttributes: attrs)
            (label as NSString).draw(
                at: CGPoint(x: rect.midX - size.width / 2, y: rect.midY - size.height / 2),
                withAttributes: attrs
            )
        }

        UIColor(hexString: "#CBD5E1").setStroke()
        path.lineWidth = 0.8
        path.stroke()
    }

    private static func drawSummaryLine(
        label: String,
        value: String,
        y: inout CGFloat,
        margin: CGFloat,
        contentWidth: CGFloat,
        bold: Bool,
        accentColor: UIColor,
        reportPara: NSMutableParagraphStyle
    ) {
        let font = bold
            ? UIFont.systemFont(ofSize: 13, weight: .bold)
            : UIFont.systemFont(ofSize: 10.5, weight: .regular)
        let color = bold ? UIColor(hexString: "#0F172A") : UIColor(hexString: "#475569")
        (label as NSString).draw(
            in: CGRect(x: margin + contentWidth - 220, y: y, width: 110, height: 18),
            withAttributes: [.font: font, .foregroundColor: color, .paragraphStyle: reportPara]
        )
        (value as NSString).draw(
            in: CGRect(x: margin + contentWidth - 105, y: y, width: 105, height: 18),
            withAttributes: [
                .font: bold ? UIFont.monospacedDigitSystemFont(ofSize: 13, weight: .bold) : UIFont.monospacedDigitSystemFont(ofSize: 10.5, weight: .medium),
                .foregroundColor: bold ? accentColor : color,
                .paragraphStyle: reportPara
            ]
        )
        y += bold ? 24 : 18
    }

    private static func drawFooter(
        pageIndex: Int,
        pageSize: CGSize,
        margin: CGFloat,
        job: Job,
        brand: BrandProfile
    ) {
        // Deliberately NO third-party app promo watermark on free PDFs.
        let leftText = [brand.companyName, job.reportNumber]
            .filter { !$0.isEmpty }
            .joined(separator: "  •  ")
        let rightText = L10n.format("pdf.pageFormat", pageIndex)

        let attrs: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 8.5, weight: .regular),
            .foregroundColor: UIColor(hexString: "#94A3B8")
        ]
        (leftText as NSString).draw(
            in: CGRect(x: margin, y: pageSize.height - 26, width: pageSize.width / 2, height: 14),
            withAttributes: attrs
        )
        let para = NSMutableParagraphStyle()
        para.alignment = .right
        var rightAttrs = attrs
        rightAttrs[.paragraphStyle] = para
        (rightText as NSString).draw(
            in: CGRect(x: pageSize.width - margin - 120, y: pageSize.height - 26, width: 120, height: 14),
            withAttributes: rightAttrs
        )
    }
}
