import SwiftUI

struct JobDetailView: View {
    @EnvironmentObject private var env: AppEnvironment
    let jobID: UUID

    @State private var job: Job? = nil
    @State private var showingAddAreaSheet = false
    @State private var cameraTarget: CameraTarget? = nil
    @State private var markupTarget: MarkupTarget? = nil
    @State private var sliderTarget: SliderTarget? = nil
    @State private var showingExportHub = false
    @State private var showingVoiceSheet = false
    @State private var shareReviewItems: [Any] = []
    @State private var showingReviewShare = false
    @State private var shareReminderItems: [Any] = []
    @State private var showingReminderShare = false
    @State private var rebookedJob: Job? = nil

    struct SliderTarget: Identifiable {
        let id = UUID()
        let pair: PhotoPair
        let before: UIImage
        let after: UIImage
    }

    struct CameraTarget: Identifiable {
        let id = UUID()
        let pairID: UUID
        let side: PhotoSide
        let ghostImage: UIImage?
    }

    struct MarkupTarget: Identifiable {
        let id = UUID()
        let pairID: UUID
        let side: PhotoSide
    }

    var body: some View {
        Group {
            if let currentJob = job {
                contentView(currentJob)
            } else {
                ProgressView()
            }
        }
        .background(AppColors.canvas.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            job = env.jobs.first { $0.id == jobID }
        }
        .sheet(isPresented: $showingAddAreaSheet) {
            AddAreaSheet(trade: job?.trade ?? env.brand.defaultTrade) { chosenTitle in
                addArea(title: chosenTitle)
            }
        }
        .fullScreenCover(item: $sliderTarget) { target in
            BeforeAfterSliderView(
                areaTitle: target.pair.areaTitle,
                pair: target.pair,
                beforeImage: target.before,
                afterImage: target.after,
                brand: env.brand,
                imageStore: env.imageStore,
                isPro: env.isPro
            )
        }
        .sheet(isPresented: $showingReviewShare) {
            ShareSheet(activityItems: shareReviewItems)
        }
        .sheet(isPresented: $showingReminderShare) {
            ShareSheet(activityItems: shareReminderItems)
        }
        .navigationDestination(isPresented: Binding(
            get: { rebookedJob != nil },
            set: { if !$0 { rebookedJob = nil } }
        )) {
            if let next = rebookedJob {
                JobDetailView(jobID: next.id)
            }
        }
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                if let currentJob = job {
                    Menu {
                        Button {
                            if env.canCreateNewJobOrShowPaywall() {
                                rebookedJob = env.duplicateJobForRepeatVisit(currentJob)
                            }
                        } label: {
                            Label(L10n.tr("jobs.rebookVisit"), systemImage: "arrow.clockwise.circle")
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                            .font(.system(size: 17, weight: .semibold))
                    }
                }
            }
        }
        .fullScreenCover(item: $cameraTarget) { target in
            GhostCameraView(
                side: target.side,
                ghostBeforeImage: target.ghostImage,
                onCaptured: { image in
                    Task {
                        await attachCapturedPhoto(image: image, pairID: target.pairID, side: target.side)
                    }
                }
            )
            .environmentObject(env)
        }
        .fullScreenCover(item: $markupTarget) { target in
            if let currentJob = job,
               let pair = currentJob.photoPairs.first(where: { $0.id == target.pairID }),
               let meta = (target.side == .before ? pair.before : pair.after),
               let base = env.imageStore.loadImage(filename: meta.filename) {
                PhotoMarkupView(
                    image: base,
                    initialAnnotations: meta.annotations,
                    onSave: { annotations in
                        updateAnnotations(annotations, pairID: target.pairID, side: target.side)
                    }
                )
            }
        }
        .sheet(isPresented: $showingExportHub) {
            if let currentJob = job {
                ExportHubView(jobID: currentJob.id) { updated in
                    job = updated
                    env.updateJob(updated)
                }
                .environmentObject(env)
            }
        }
        .sheet(isPresented: $showingVoiceSheet) {
            VoiceNoteSheet(currencyCode: job?.currencyCode ?? env.brand.defaultCurrencyCode) { result in
                applyVoiceResult(result)
            }
        }
    }

    private func contentView(_ currentJob: Job) -> some View {
        ZStack(alignment: .bottom) {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    // Header Card
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(currentJob.clientName)
                                    .font(.system(size: 20, weight: .bold))
                                    .foregroundColor(AppColors.ink)
                                Text(currentJob.reportNumber)
                                    .font(.system(size: 13, weight: .semibold).monospacedDigit())
                                    .foregroundColor(AppColors.accent)
                            }
                            Spacer()
                            StatusPill(status: currentJob.status)
                        }

                        if !currentJob.clientAddress.isEmpty {
                            Label(currentJob.clientAddress, systemImage: "mappin.and.ellipse")
                                .font(.system(size: 13))
                                .foregroundColor(AppColors.inkSecondary)
                        }

                        Picker(L10n.tr("capture.status"), selection: Binding(
                            get: { currentJob.status },
                            set: { newStatus in
                                if newStatus == .paid && currentJob.status != .paid {
                                    Haptics.success()
                                } else {
                                    Haptics.selection()
                                }
                                var copy = currentJob
                                copy.status = newStatus
                                save(copy)
                            }
                        )) {
                            ForEach(JobStatus.allCases) { st in
                                Text(L10n.tr(st.localizationKey)).tag(st)
                            }
                        }
                        .pickerStyle(.segmented)
                    }
                    .fieldCard()

                    // Notes + Voice-to-Invoice Card
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text(L10n.tr("capture.jobNotes"))
                                .font(.system(size: 14, weight: .bold))
                                .foregroundColor(AppColors.ink)
                            Spacer()
                            Button {
                                if env.requestProFeature(.voiceToInvoice) {
                                    showingVoiceSheet = true
                                }
                            } label: {
                                HStack(spacing: 5) {
                                    Image(systemName: "mic.fill")
                                    Text(L10n.tr("voice.button"))
                                    if !env.isPro { ProBadge() }
                                }
                                .font(.system(size: 12, weight: .bold))
                                .foregroundColor(AppColors.accent)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(Capsule().fill(Color(hex: "#FFF7ED")))
                            }
                        }

                        TextField(
                            L10n.tr("capture.notesPlaceholder"),
                            text: Binding(
                                get: { currentJob.notes },
                                set: { text in
                                    var copy = currentJob
                                    copy.notes = text
                                    save(copy)
                                }
                            ),
                            axis: .vertical
                        )
                        .font(.system(size: 14))
                        .lineLimit(2...5)
                    }
                    .fieldCard()

                    // Photo Pairs
                    HStack {
                        Text(L10n.tr("capture.beforeAfterAreas"))
                            .font(.system(size: 15, weight: .bold))
                            .foregroundColor(AppColors.ink)
                        Spacer()
                        Button {
                            showingAddAreaSheet = true
                        } label: {
                            Label(L10n.tr("capture.addArea"), systemImage: "plus.circle.fill")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundColor(AppColors.accent)
                        }
                    }
                    .padding(.top, 4)

                    if currentJob.photoPairs.isEmpty {
                        Button {
                            showingAddAreaSheet = true
                        } label: {
                            VStack(spacing: 8) {
                                Image(systemName: "photo.badge.plus")
                                    .font(.system(size: 28))
                                    .foregroundColor(AppColors.accent)
                                Text(L10n.tr("capture.addFirstArea"))
                                    .font(.system(size: 15, weight: .semibold))
                                    .foregroundColor(AppColors.ink)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 28)
                            .fieldCard()
                        }
                        .buttonStyle(.plain)
                    } else {
                        ForEach(currentJob.photoPairs) { pair in
                            PhotoPairCard(
                                pair: pair,
                                imageStore: env.imageStore,
                                watermarkConfig: env.watermarkConfig,
                                onTapSlot: { side in
                                    let ghost = (side == .after) ? env.imageStore.loadImage(filename: pair.before?.filename) : nil
                                    cameraTarget = CameraTarget(pairID: pair.id, side: side, ghostImage: ghost)
                                },
                                onTapMarkup: { side in
                                    markupTarget = MarkupTarget(pairID: pair.id, side: side)
                                },
                                onTapCompare: {
                                    if let b = env.imageStore.loadImage(filename: pair.before?.filename),
                                       let a = env.imageStore.loadImage(filename: pair.after?.filename) {
                                        sliderTarget = SliderTarget(pair: pair, before: b, after: a)
                                    }
                                },
                                onUpdateNote: { noteText in
                                    updatePairNote(noteText, pairID: pair.id)
                                },
                                onDelete: {
                                    deletePair(pair.id)
                                }
                            )
                        }
                    }

                    // 1-Tap Payment Reminder Card (Invoiced w/ line items)
                    if currentJob.status == .invoiced && !currentJob.lineItems.isEmpty {
                        Button {
                            Haptics.success()
                            let msg = ExportFormatting.buildPaymentReminderMessage(job: currentJob, brand: env.brand)
                            shareReminderItems = [msg]
                            showingReminderShare = true
                        } label: {
                            HStack(spacing: 12) {
                                Image(systemName: "bell.and.waves.left.and.right.fill")
                                    .font(.system(size: 20))
                                    .foregroundColor(Color(hex: "#2563EB"))
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(L10n.tr("capture.paymentReminderTitle"))
                                        .font(.system(size: 14, weight: .bold))
                                        .foregroundColor(AppColors.ink)
                                    Text(L10n.tr("capture.paymentReminderSub"))
                                        .font(.system(size: 12))
                                        .foregroundColor(AppColors.inkSecondary)
                                }
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .foregroundColor(AppColors.inkSecondary)
                            }
                            .fieldCard(padding: 13)
                        }
                        .buttonStyle(.plain)
                    }

                    // 1-Tap Google Review Growth Card
                    if currentJob.status != .inProgress {
                        Button {
                            Haptics.success()
                            var copy = currentJob
                            copy.status = .paid
                            save(copy)
                            let msg = ExportFormatting.buildGoogleReviewRequestMessage(job: copy, brand: env.brand)
                            shareReviewItems = [msg]
                            showingReviewShare = true
                        } label: {
                            HStack(spacing: 12) {
                                Image(systemName: "star.bubble.fill")
                                    .font(.system(size: 22))
                                    .foregroundColor(Color(hex: "#D97706"))
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(L10n.tr("review.askTitle"))
                                        .font(.system(size: 14, weight: .bold))
                                        .foregroundColor(AppColors.ink)
                                    Text(env.brand.googleReviewURL.isEmpty ? L10n.tr("review.askNoLink") : L10n.tr("review.askSub"))
                                        .font(.system(size: 12))
                                        .foregroundColor(AppColors.inkSecondary)
                                }
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .foregroundColor(AppColors.inkSecondary)
                            }
                            .fieldCard(padding: 13)
                        }
                        .buttonStyle(.plain)
                    }

                    Color.clear.frame(height: 92)
                }
                .padding(.horizontal, 16)
                .padding(.top, 12)
            }

            // Sticky Export Button
            Button {
                showingExportHub = true
            } label: {
                Label(L10n.tr("capture.exportButton"), systemImage: "square.and.arrow.up.fill")
            }
            .buttonStyle(FieldPrimaryButtonStyle())
            .padding(.horizontal, 16)
            .padding(.bottom, 12)
        }
        .navigationTitle(currentJob.clientName)
    }

    private func save(_ updated: Job) {
        job = updated
        env.updateJob(updated)
    }

    private func addArea(title: String) {
        guard var current = job else { return }
        let cleaned = title.trimmingCharacters(in: .whitespacesAndNewlines)
        current.photoPairs.append(PhotoPair(areaTitle: cleaned.isEmpty ? L10n.tr("newJob.defaultArea") : cleaned))
        save(current)
    }

    private func deletePair(_ pairID: UUID) {
        guard var current = job,
              let idx = current.photoPairs.firstIndex(where: { $0.id == pairID }) else { return }
        let removed = current.photoPairs.remove(at: idx)
        env.imageStore.deleteMedia(filename: removed.before?.filename)
        env.imageStore.deleteMedia(filename: removed.after?.filename)
        save(current)
    }

    private func attachCapturedPhoto(image: UIImage, pairID: UUID, side: PhotoSide) async {
        guard var current = job,
              let idx = current.photoPairs.firstIndex(where: { $0.id == pairID }) else { return }

        let loc = await env.locationService.captureCurrentLocation(timeoutSeconds: 2.5)
        guard let filename = try? env.imageStore.saveJPEG(image) else { return }

        let meta = CapturedPhotoMeta(
            filename: filename,
            capturedAt: Date(),
            latitude: loc?.latitude,
            longitude: loc?.longitude,
            addressLabel: loc?.addressLabel
        )

        if side == .before {
            env.imageStore.deleteMedia(filename: current.photoPairs[idx].before?.filename)
            current.photoPairs[idx].before = meta
        } else {
            env.imageStore.deleteMedia(filename: current.photoPairs[idx].after?.filename)
            current.photoPairs[idx].after = meta
        }

        if current.photoPairs.allSatisfy(\.isComplete) && current.status == .inProgress {
            current.status = .completed
        }
        save(current)
    }

    private func updatePairNote(_ text: String, pairID: UUID) {
        guard var current = job,
              let idx = current.photoPairs.firstIndex(where: { $0.id == pairID }) else { return }
        current.photoPairs[idx].note = text
        save(current)
    }

    private func updateAnnotations(_ annotations: [PhotoAnnotation], pairID: UUID, side: PhotoSide) {
        guard var current = job,
              let idx = current.photoPairs.firstIndex(where: { $0.id == pairID }) else { return }
        if side == .before {
            current.photoPairs[idx].before?.annotations = annotations
        } else {
            current.photoPairs[idx].after?.annotations = annotations
        }
        save(current)
    }

    private func applyVoiceResult(_ result: ParsedVoiceResult) {
        guard var current = job else { return }
        if !result.cleanedNotes.isEmpty {
            current.notes = current.notes.isEmpty
                ? result.cleanedNotes
                : "\(current.notes)\n\(result.cleanedNotes)"
        }
        if !result.detectedItems.isEmpty {
            current.lineItems.append(contentsOf: result.detectedItems)
        }
        save(current)
    }
}

struct PhotoPairCard: View {
    let pair: PhotoPair
    let imageStore: ImageStorageService
    let watermarkConfig: WatermarkConfig
    let onTapSlot: (PhotoSide) -> Void
    let onTapMarkup: (PhotoSide) -> Void
    let onTapCompare: () -> Void
    let onUpdateNote: (String) -> Void
    let onDelete: () -> Void

    @State private var noteDraft: String = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(pair.areaTitle)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(AppColors.ink)
                Spacer()
                if pair.isComplete {
                    Button(action: onTapCompare) {
                        HStack(spacing: 4) {
                            Image(systemName: "slider.horizontal.below.rectangle")
                            Text(L10n.tr("capture.compare"))
                        }
                        .font(.system(size: 11.5, weight: .bold))
                        .foregroundColor(AppColors.accent)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 5)
                        .background(Capsule().fill(Color(hex: "#FFF7ED")))
                    }
                    .buttonStyle(.plain)
                }
                Menu {
                    Button(role: .destructive, action: onDelete) {
                        Label(L10n.tr("common.delete"), systemImage: "trash")
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                        .foregroundColor(AppColors.inkSecondary)
                        .font(.system(size: 18))
                }
            }

            HStack(spacing: 10) {
                photoSlot(side: .before, meta: pair.before)
                photoSlot(side: .after, meta: pair.after)
            }

            TextField(L10n.tr("capture.areaNotePlaceholder"), text: $noteDraft)
                .font(.system(size: 12.5))
                .foregroundColor(AppColors.inkSecondary)
                .padding(.horizontal, 10)
                .padding(.vertical, 7)
                .background(RoundedRectangle(cornerRadius: 8).fill(AppColors.canvas))
                .onAppear { noteDraft = pair.note }
                .onChange(of: noteDraft) { newVal in
                    onUpdateNote(newVal)
                }
        }
        .fieldCard(padding: 12)
    }

    private func photoSlot(side: PhotoSide, meta: CapturedPhotoMeta?) -> some View {
        let image = imageStore.loadThumbnail(filename: meta?.filename, maxPixelSize: 720)
        return VStack(spacing: 6) {
            Button {
                onTapSlot(side)
            } label: {
                ZStack(alignment: .topLeading) {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(AppColors.canvas)
                        .aspectRatio(4 / 5, contentMode: .fit)

                    if let image = image {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFill()
                            .frame(maxWidth: .infinity)
                            .aspectRatio(4 / 5, contentMode: .fit)
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    } else {
                        VStack(spacing: 8) {
                            Image(systemName: side == .after && pair.before != nil ? "square.on.square.dashed" : "camera.fill")
                                .font(.system(size: 24))
                                .foregroundColor(AppColors.accent)
                            Text(side == .before ? L10n.tr("capture.tapBefore") : L10n.tr("capture.tapAfter"))
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundColor(AppColors.inkSecondary)
                                .multilineTextAlignment(.center)
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                    }

                    Text(side == .before ? L10n.tr("badge.before") : L10n.tr("badge.after"))
                        .font(.system(size: 10, weight: .heavy))
                        .foregroundColor(.white)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(side == .before ? AppColors.beforeBadge : AppColors.afterBadge))
                        .padding(8)
                }
            }
            .buttonStyle(.plain)

            if image != nil {
                HStack(spacing: 12) {
                    Button {
                        onTapMarkup(side)
                    } label: {
                        Label(L10n.tr("capture.markup"), systemImage: "pencil.tip.crop.circle")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundColor(AppColors.inkSecondary)
                    }
                    Spacer()
                    Button {
                        onTapSlot(side)
                    } label: {
                        Label(L10n.tr("capture.retake"), systemImage: "arrow.triangle.2.circlepath.camera")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundColor(AppColors.accent)
                    }
                }
                .padding(.horizontal, 4)
            }
        }
    }
}

struct AddAreaSheet: View {
    @Environment(\.dismiss) private var dismiss
    let trade: TradeCategory
    let onAdd: (String) -> Void

    @State private var areaName: String = ""

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 16) {
                TextField(L10n.tr("capture.areaPlaceholder"), text: $areaName)
                    .padding(14)
                    .background(RoundedRectangle(cornerRadius: 12).fill(Color.white))
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppColors.border, lineWidth: 1))

                Text(L10n.tr("capture.quickPick"))
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(AppColors.inkSecondary)

                LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                    ForEach(trade.defaultAreaTitles, id: \.self) { preset in
                        Button {
                            onAdd(preset)
                            dismiss()
                        } label: {
                            Text(preset)
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundColor(AppColors.ink)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .background(RoundedRectangle(cornerRadius: 12).fill(Color.white))
                                .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppColors.border, lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                    }
                }

                Spacer()

                Button {
                    onAdd(areaName)
                    dismiss()
                } label: {
                    Text(L10n.tr("capture.addArea"))
                }
                .buttonStyle(FieldPrimaryButtonStyle())
                .disabled(areaName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
            .padding(20)
            .background(AppColors.canvas.ignoresSafeArea())
            .navigationTitle(L10n.tr("capture.addArea"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.tr("common.cancel")) { dismiss() }
                }
            }
        }
    }
}

struct VoiceNoteSheet: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var speech = SpeechCaptureService()

    let currencyCode: String
    let onApply: (ParsedVoiceResult) -> Void

    @State private var manualDraft: String = ""

    private var activeTranscript: String {
        speech.transcript.isEmpty ? manualDraft : speech.transcript
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 18) {
                Text(L10n.tr("voice.promptExample"))
                    .font(.system(size: 14))
                    .foregroundColor(AppColors.inkSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 16)

                Button {
                    if speech.isRecording {
                        speech.stopRecording()
                    } else {
                        Task { await speech.startRecording() }
                    }
                } label: {
                    ZStack {
                        Circle()
                            .fill(speech.isRecording ? AppColors.alert : AppColors.accent)
                            .frame(width: 96, height: 96)
                            .shadow(color: (speech.isRecording ? AppColors.alert : AppColors.accent).opacity(0.35), radius: 14)
                        Image(systemName: speech.isRecording ? "stop.fill" : "mic.fill")
                            .font(.system(size: 36, weight: .bold))
                            .foregroundColor(.white)
                    }
                }

                Text(speech.isRecording ? L10n.tr("voice.listening") : L10n.tr("voice.tapToSpeak"))
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(speech.isRecording ? AppColors.alert : AppColors.ink)

                if let err = speech.errorMessage {
                    Text(err)
                        .font(.system(size: 13))
                        .foregroundColor(AppColors.alert)
                        .multilineTextAlignment(.center)
                }

                TextEditor(text: Binding(
                    get: { activeTranscript },
                    set: { manualDraft = $0; speech.transcript = $0 }
                ))
                .frame(minHeight: 110)
                .padding(10)
                .background(RoundedRectangle(cornerRadius: 12).fill(Color.white))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppColors.border, lineWidth: 1))

                let preview = VoiceNoteParser.parse(activeTranscript, defaultCurrency: currencyCode)
                if !preview.detectedItems.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(L10n.tr("voice.detectedItems"))
                            .font(.system(size: 13, weight: .bold))
                            .foregroundColor(AppColors.verified)
                        ForEach(preview.detectedItems) { item in
                            HStack {
                                Text(item.title)
                                    .font(.system(size: 14))
                                Spacer()
                                Text(ExportFormatting.formatMoney(item.unitPrice, currencyCode: currencyCode))
                                    .font(.system(size: 14, weight: .bold).monospacedDigit())
                            }
                        }
                    }
                    .fieldCard(padding: 12)
                }

                Spacer()

                Button {
                    speech.stopRecording()
                    let parsed = VoiceNoteParser.parse(activeTranscript, defaultCurrency: currencyCode)
                    onApply(parsed)
                    dismiss()
                } label: {
                    Text(L10n.tr("voice.applyButton"))
                }
                .buttonStyle(FieldPrimaryButtonStyle())
                .disabled(activeTranscript.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
            .padding(20)
            .background(AppColors.canvas.ignoresSafeArea())
            .navigationTitle(L10n.tr("voice.title"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.tr("common.cancel")) {
                        speech.stopRecording()
                        dismiss()
                    }
                }
            }
        }
    }
}
