import SwiftUI

struct ExportHubView: View {
    @EnvironmentObject private var env: AppEnvironment
    @Environment(\.dismiss) private var dismiss

    let jobID: UUID
    let onJobUpdated: (Job) -> Void

    enum ExportTab: Int, CaseIterable {
        case pdf = 0
        case social = 1
    }

    @State private var selectedTab: ExportTab = .pdf
    @State private var job: Job? = nil

    // PDF options
    @State private var includeInvoice: Bool = false
    @State private var newItemTitle: String = ""
    @State private var newItemQty: String = "1"
    @State private var newItemPrice: String = ""
    @State private var taxRateText: String = "0"
    @State private var showingSignaturePad: Bool = false

    // Social options
    @State private var selectedPairID: UUID? = nil
    @State private var selectedAspect: SocialAspectRatio = .square4x5
    @State private var selectedLayout: SocialLayoutStyle = .sideBySide
    @State private var isRenderingVideo: Bool = false
    @State private var videoProgress: Double = 0
    @State private var socialPreviewImage: UIImage? = nil

    // Share & Preview sheet state
    @State private var shareItems: [Any] = []
    @State private var showingShareSheet: Bool = false
    @State private var previewPDFURL: URL? = nil
    @State private var previewShareMessage: String = ""

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Picker("", selection: $selectedTab) {
                    Text(L10n.tr("export.tabPDF")).tag(ExportTab.pdf)
                    Text(L10n.tr("export.tabSocial")).tag(ExportTab.social)
                }
                .pickerStyle(.segmented)
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .background(Color.white)

                if let currentJob = job {
                    ScrollView {
                        VStack(spacing: 14) {
                            if selectedTab == .pdf {
                                pdfTabContent(currentJob)
                            } else {
                                socialTabContent(currentJob)
                            }
                        }
                        .padding(16)
                    }
                    .background(AppColors.canvas)
                }
            }
            .navigationTitle(L10n.tr("export.title"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.tr("common.done")) {
                        dismiss()
                    }
                }
            }
            .onAppear {
                if let loaded = env.jobs.first(where: { $0.id == jobID }) {
                    job = loaded
                    includeInvoice = (env.isPro || loaded.isSample) && !loaded.lineItems.isEmpty
                    taxRateText = "\(loaded.taxRatePercent)"
                    selectedPairID = loaded.photoPairs.first?.id
                    refreshSocialPreview(for: loaded)
                }
            }
            .onChange(of: selectedPairID) { _ in
                if let current = job { refreshSocialPreview(for: current) }
            }
            .onChange(of: selectedAspect) { _ in
                if let current = job { refreshSocialPreview(for: current) }
            }
            .onChange(of: selectedLayout) { _ in
                if let current = job { refreshSocialPreview(for: current) }
            }
            .onChange(of: selectedTab) { _ in
                if selectedTab == .social, let current = job { refreshSocialPreview(for: current) }
            }
            .onChange(of: env.isPro) { _ in
                if let current = job { refreshSocialPreview(for: current) }
            }
            .sheet(isPresented: $showingSignaturePad) {
                SignaturePadView { signatureImage, signerName in
                    saveSignature(signatureImage, signerName: signerName)
                }
            }
            .sheet(isPresented: $showingShareSheet) {
                ShareSheet(activityItems: shareItems)
            }
            .sheet(isPresented: Binding(
                get: { previewPDFURL != nil },
                set: { if !$0 { previewPDFURL = nil } }
            )) {
                if let url = previewPDFURL {
                    let showUpsell = !env.isPro
                    let isSamplePreview = job?.isSample ?? false
                    PDFPreviewSheet(
                        pdfURL: url,
                        shareMessage: previewShareMessage,
                        onShared: { env.recordExportAndMaybePromptReview() },
                        upsellBannerText: showUpsell
                            ? (isSamplePreview ? L10n.tr("export.sampleProPreviewCta") : L10n.tr("export.freeRealProCta"))
                            : nil,
                        onTapUpgrade: showUpsell ? {
                            previewPDFURL = nil
                            env.activePaywallTrigger = .invoiceAndSignature
                        } : nil
                    )
                }
            }
        }
    }

    @ViewBuilder
    private func pdfTabContent(_ currentJob: Job) -> some View {
        // Summary card
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text(currentJob.reportNumber)
                        .font(.system(size: 13, weight: .bold).monospacedDigit())
                        .foregroundColor(AppColors.accent)
                    Text(currentJob.clientName)
                        .font(.system(size: 18, weight: .bold))
                        .foregroundColor(AppColors.ink)
                }
                Spacer()
                Label(L10n.tr("export.noAdsBadge"), systemImage: "checkmark.shield.fill")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(AppColors.verified)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Capsule().fill(AppColors.verified.opacity(0.12)))
            }

            Text(L10n.format("export.pdfSummaryFormat", currentJob.photoPairs.count, currentJob.completedPairCount))
                .font(.system(size: 13))
                .foregroundColor(AppColors.inkSecondary)
        }
        .fieldCard()

        // Optional Invoice Breakdown (Pro)
        VStack(alignment: .leading, spacing: 12) {
            Toggle(isOn: Binding(
                get: { includeInvoice },
                set: { newValue in
                    if newValue {
                        if currentJob.isSample || env.requestProFeature(.invoiceAndSignature) {
                            includeInvoice = true
                        }
                    } else {
                        includeInvoice = false
                    }
                }
            )) {
                HStack(spacing: 6) {
                    Text(L10n.tr("export.includeInvoice"))
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(AppColors.ink)
                    if !env.isPro && currentJob.isSample {
                        Text(L10n.tr("export.sampleProPreviewHint"))
                            .font(.system(size: 10, weight: .heavy))
                            .foregroundColor(AppColors.verified)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 2)
                            .background(Capsule().fill(AppColors.verified.opacity(0.14)))
                    } else if !env.isPro {
                        ProBadge()
                    }
                }
            }
            .tint(AppColors.accent)

            if includeInvoice {
                if !env.servicePresets.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(env.servicePresets) { preset in
                                Button {
                                    addPresetItem(preset)
                                } label: {
                                    HStack(spacing: 4) {
                                        Image(systemName: "plus.circle.fill")
                                            .font(.system(size: 11))
                                        Text("\(preset.title) · \(ExportFormatting.formatMoney(preset.defaultPrice, currencyCode: currentJob.currencyCode))")
                                            .font(.system(size: 12, weight: .semibold))
                                    }
                                    .foregroundColor(AppColors.accent)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 6)
                                    .background(Capsule().fill(Color(hex: "#FFF7ED")))
                                    .overlay(Capsule().stroke(Color(hex: "#FDBA74"), lineWidth: 1))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }

                ForEach(currentJob.lineItems) { item in
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text(item.title)
                                .font(.system(size: 14, weight: .semibold))
                            Spacer()
                            Text(ExportFormatting.formatMoney(item.subtotal, currencyCode: currentJob.currencyCode))
                                .font(.system(size: 14, weight: .bold).monospacedDigit())
                            Button {
                                removeLineItem(item.id)
                            } label: {
                                Image(systemName: "minus.circle.fill")
                                    .foregroundColor(AppColors.alert)
                            }
                        }
                        HStack(spacing: 8) {
                            Text(verbatim: "\(NSDecimalNumber(decimal: item.quantity).stringValue) × \(ExportFormatting.formatMoney(item.unitPrice, currencyCode: currentJob.currencyCode))")
                                .font(.system(size: 11.5).monospacedDigit())
                                .foregroundColor(AppColors.inkSecondary)
                            Spacer()
                            Button {
                                adjustLineItemQty(item.id, delta: -1)
                            } label: {
                                Image(systemName: "minus.square")
                                    .foregroundColor(AppColors.inkSecondary)
                            }
                            .buttonStyle(.plain)
                            Button {
                                adjustLineItemQty(item.id, delta: 1)
                            } label: {
                                Image(systemName: "plus.square")
                                    .foregroundColor(AppColors.accent)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 2)
                }

                HStack(spacing: 6) {
                    TextField(L10n.tr("invoice.itemPlaceholder"), text: $newItemTitle)
                        .textFieldStyle(.roundedBorder)
                    TextField(L10n.tr("invoice.qtyPlaceholder"), text: $newItemQty)
                        .keyboardType(.decimalPad)
                        .multilineTextAlignment(.center)
                        .textFieldStyle(.roundedBorder)
                        .frame(width: 44)
                    TextField("0.00", text: $newItemPrice)
                        .keyboardType(.decimalPad)
                        .textFieldStyle(.roundedBorder)
                        .frame(width: 74)
                    Button {
                        addLineItem()
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.system(size: 28))
                            .foregroundColor(AppColors.accent)
                    }
                    .disabled(newItemTitle.trimmingCharacters(in: .whitespaces).isEmpty)
                }

                HStack {
                    Text(L10n.tr("invoice.taxPercent"))
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(AppColors.inkSecondary)
                    Spacer()
                    TextField("0", text: $taxRateText)
                        .keyboardType(.decimalPad)
                        .multilineTextAlignment(.trailing)
                        .textFieldStyle(.roundedBorder)
                        .frame(width: 72)
                        .onChange(of: taxRateText) { newVal in
                            updateTaxRate(newVal)
                        }
                }

                let summary = ExportFormatting.calculateInvoice(items: currentJob.lineItems, taxRatePercent: currentJob.taxRatePercent)
                Divider()
                HStack {
                    Text(L10n.tr("invoice.total"))
                        .font(.system(size: 16, weight: .bold))
                    Spacer()
                    Text(ExportFormatting.formatMoney(summary.total, currencyCode: currentJob.currencyCode))
                        .font(.system(size: 18, weight: .heavy).monospacedDigit())
                        .foregroundColor(AppColors.accent)
                }
            }
        }
        .fieldCard()

        // Client Signature (Pro)
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(L10n.tr("export.signatureTitle"))
                    .font(.system(size: 15, weight: .bold))
                    .foregroundColor(AppColors.ink)
                if !env.isPro { ProBadge() }
                Spacer()
                if currentJob.clientSignatureFilename != nil {
                    Label(L10n.tr("export.signed"), systemImage: "checkmark.circle.fill")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(AppColors.verified)
                }
            }

            if let sig = env.imageStore.loadImage(filename: currentJob.clientSignatureFilename) {
                Image(uiImage: sig)
                    .resizable()
                    .scaledToFit()
                    .frame(height: 64)
                    .frame(maxWidth: .infinity)
                    .background(RoundedRectangle(cornerRadius: 10).fill(AppColors.canvas))
            }

            Button {
                if env.requestProFeature(.invoiceAndSignature) {
                    showingSignaturePad = true
                }
            } label: {
                Label(
                    currentJob.clientSignatureFilename == nil ? L10n.tr("export.captureSignature") : L10n.tr("export.replaceSignature"),
                    systemImage: "signature"
                )
            }
            .buttonStyle(FieldSecondaryButtonStyle())
        }
        .fieldCard()

        HStack(spacing: 10) {
            Button {
                previewPDF(currentJob)
            } label: {
                Label(L10n.tr("export.previewShort"), systemImage: "eye.fill")
            }
            .buttonStyle(FieldSecondaryButtonStyle())

            Button {
                generateAndSharePDF(currentJob)
            } label: {
                Label(L10n.tr("export.shareShort"), systemImage: "doc.richtext.fill")
            }
            .buttonStyle(FieldPrimaryButtonStyle())
        }
    }

    @ViewBuilder
    private func socialTabContent(_ currentJob: Job) -> some View {
        if currentJob.photoPairs.isEmpty {
            VStack(spacing: 10) {
                Image(systemName: "photo.stack")
                    .font(.system(size: 36))
                    .foregroundColor(AppColors.inkSecondary)
                Text(L10n.tr("social.needPhotos"))
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(AppColors.inkSecondary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 40)
            .fieldCard()
        } else {
            // Pair Selector
            if currentJob.photoPairs.count > 1 {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(currentJob.photoPairs) { pair in
                            let selected = selectedPairID == pair.id
                            Button {
                                selectedPairID = pair.id
                            } label: {
                                Text(pair.areaTitle)
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundColor(selected ? .white : AppColors.ink)
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 8)
                                    .background(Capsule().fill(selected ? AppColors.ink : Color.white))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }

            if let pair = currentJob.photoPairs.first(where: { $0.id == selectedPairID }) ?? currentJob.photoPairs.first {
                Group {
                    if let preview = socialPreviewImage {
                        Image(uiImage: preview)
                            .resizable()
                            .scaledToFit()
                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                            .shadow(color: Color.black.opacity(0.12), radius: 12, y: 4)
                            .frame(maxHeight: 380)
                    } else {
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(AppColors.border.opacity(0.35))
                            .frame(height: 280)
                            .overlay(ProgressView())
                    }
                }

                VStack(spacing: 10) {
                    Picker(L10n.tr("social.aspectLabel"), selection: $selectedAspect) {
                        ForEach(SocialAspectRatio.allCases) { ratio in
                            Text(L10n.tr(ratio.localizationKey)).tag(ratio)
                        }
                    }
                    .pickerStyle(.segmented)

                    Picker(L10n.tr("social.layoutLabel"), selection: $selectedLayout) {
                        ForEach(SocialLayoutStyle.allCases) { layout in
                            Text(L10n.tr(layout.localizationKey)).tag(layout)
                        }
                    }
                    .pickerStyle(.segmented)
                }
                .fieldCard(padding: 12)

                Button {
                    guard let preview = socialPreviewImage ?? renderCurrentPreview(for: currentJob) else { return }
                    Haptics.success()
                    shareItems = [preview]
                    showingShareSheet = true
                } label: {
                    Label(L10n.tr("social.shareCollage"), systemImage: "photo.fill")
                }
                .buttonStyle(FieldSecondaryButtonStyle())

                Button {
                    if env.requestProFeature(.animatedSliderVideo) {
                        exportVideo(pair: pair)
                    }
                } label: {
                    HStack(spacing: 8) {
                        if isRenderingVideo {
                            ProgressView()
                                .tint(.white)
                            Text(L10n.format("social.renderingFormat", Int(videoProgress * 100)))
                        } else {
                            Image(systemName: "film.fill")
                            Text(L10n.tr("social.exportVideo"))
                            if !env.isPro { ProBadge() }
                        }
                    }
                }
                .buttonStyle(FieldPrimaryButtonStyle())
                .disabled(isRenderingVideo || !pair.isComplete)
            }
        }
    }

    private func addLineItem() {
        guard var current = job else { return }
        let title = newItemTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !title.isEmpty else { return }
        let isEuro = current.currencyCode.uppercased() == "EUR"
        let qty = max(Decimal(string: "0.25")!, ExportFormatting.parseLocalizedDecimal(newItemQty, preferEuropeanThousands: isEuro) ?? 1)
        let price = ExportFormatting.parseLocalizedDecimal(newItemPrice, preferEuropeanThousands: isEuro) ?? 0
        current.lineItems.append(InvoiceLineItem(title: title, quantity: qty, unitPrice: price))
        newItemTitle = ""
        newItemQty = "1"
        newItemPrice = ""
        job = current
        onJobUpdated(current)
    }

    private func adjustLineItemQty(_ id: UUID, delta: Decimal) {
        guard var current = job,
              let idx = current.lineItems.firstIndex(where: { $0.id == id }) else { return }
        let next = current.lineItems[idx].quantity + delta
        if next >= Decimal(string: "0.5")! {
            current.lineItems[idx].quantity = next
            job = current
            onJobUpdated(current)
        }
    }

    private func removeLineItem(_ id: UUID) {
        guard var current = job else { return }
        current.lineItems.removeAll { $0.id == id }
        job = current
        onJobUpdated(current)
    }

    private func updateTaxRate(_ text: String) {
        guard var current = job else { return }
        current.taxRatePercent = ExportFormatting.parseLocalizedDecimal(text) ?? 0
        job = current
        onJobUpdated(current)
    }

    private func saveSignature(_ image: UIImage, signerName: String) {
        guard var current = job else { return }
        if let filename = try? env.imageStore.savePNG(image) {
            env.imageStore.deleteMedia(filename: current.clientSignatureFilename)
            current.clientSignatureFilename = filename
            current.signedByName = signerName.trimmingCharacters(in: .whitespacesAndNewlines)
            current.signedAt = Date()
            job = current
            onJobUpdated(current)
        }
    }

    private func addPresetItem(_ preset: ServicePreset) {
        guard var current = job else { return }
        current.lineItems.append(InvoiceLineItem(title: preset.title, quantity: 1, unitPrice: preset.defaultPrice))
        job = current
        onJobUpdated(current)
    }

    private func previewPDF(_ currentJob: Job) {
        do {
            let pdfURL = try PDFReportRenderer.renderReport(
                job: currentJob,
                brand: env.brand,
                watermarkConfig: env.watermarkConfig,
                includeInvoice: includeInvoice,
                isPro: env.isPro || currentJob.isSample,
                imageStore: env.imageStore
            )
            previewShareMessage = ExportFormatting.buildClientShareMessage(job: currentJob, brand: env.brand)
            previewPDFURL = pdfURL
        } catch {
            env.lastErrorMessage = error.localizedDescription
        }
    }

    private func generateAndSharePDF(_ currentJob: Job) {
        do {
            let pdfURL = try PDFReportRenderer.renderReport(
                job: currentJob,
                brand: env.brand,
                watermarkConfig: env.watermarkConfig,
                includeInvoice: includeInvoice,
                isPro: env.isPro || currentJob.isSample,
                imageStore: env.imageStore
            )
            let message = ExportFormatting.buildClientShareMessage(job: currentJob, brand: env.brand)
            Haptics.success()
            shareItems = [pdfURL, message]
            showingShareSheet = true
            env.recordExportAndMaybePromptReview()
        } catch {
            env.lastErrorMessage = error.localizedDescription
        }
    }

    private func renderCurrentPreview(for currentJob: Job) -> UIImage? {
        guard let pair = currentJob.photoPairs.first(where: { $0.id == selectedPairID }) ?? currentJob.photoPairs.first else {
            return nil
        }
        return SocialExporter.renderCollage(
            pair: pair,
            brand: env.brand,
            aspect: selectedAspect,
            layout: selectedLayout,
            imageStore: env.imageStore,
            isPro: env.isPro
        )
    }

    private func refreshSocialPreview(for currentJob: Job) {
        guard selectedTab == .social || socialPreviewImage == nil else { return }
        socialPreviewImage = renderCurrentPreview(for: currentJob)
    }

    private func exportVideo(pair: PhotoPair) {
        isRenderingVideo = true
        videoProgress = 0
        Task {
            do {
                let url = try await SocialExporter.renderSliderVideo(
                    pair: pair,
                    brand: env.brand,
                    aspect: selectedAspect,
                    imageStore: env.imageStore,
                    isPro: env.isPro
                ) { progress in
                    Task { @MainActor in
                        videoProgress = progress
                    }
                }
                isRenderingVideo = false
                Haptics.success()
                shareItems = [url]
                showingShareSheet = true
                env.recordExportAndMaybePromptReview()
            } catch {
                isRenderingVideo = false
                env.lastErrorMessage = error.localizedDescription
            }
        }
    }
}
