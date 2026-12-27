import SwiftUI

struct JobsListView: View {
    @EnvironmentObject private var env: AppEnvironment
    @State private var searchText: String = ""
    @State private var selectedStatus: JobStatus? = nil
    @State private var showingNewJob: Bool = false
    @State private var activeJob: Job? = nil

    private var filteredJobs: [Job] {
        env.store.searchJobs(query: searchText, status: selectedStatus)
    }

    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottom) {
                AppColors.canvas.ignoresSafeArea()

                if env.jobs.isEmpty {
                    emptyState
                } else {
                    ScrollView {
                        LazyVStack(spacing: 12) {
                            let summary = env.dashboardSummary
                            if env.jobs.contains(where: { !$0.isSample }) {
                                revenueStrip(summary: summary)
                            }

                            if let remaining = PaywallPolicy.remainingFreeJobs(existingJobs: env.jobs, isPro: env.isPro) {
                                freeQuotaBanner(remaining: remaining)
                            }

                            statusFilterBar

                            ForEach(filteredJobs) { job in
                                NavigationLink(value: job) {
                                    JobRowCard(job: job, imageStore: env.imageStore)
                                }
                                .buttonStyle(.plain)
                                .contextMenu {
                                    Button {
                                        if env.canCreateNewJobOrShowPaywall() {
                                            activeJob = env.duplicateJobForRepeatVisit(job)
                                        }
                                    } label: {
                                        Label(L10n.tr("jobs.rebookVisit"), systemImage: "arrow.clockwise.circle")
                                    }
                                    Button(role: .destructive) {
                                        env.deleteJob(id: job.id)
                                    } label: {
                                        Label(L10n.tr("common.delete"), systemImage: "trash")
                                    }
                                }
                            }
                            .padding(.horizontal, 16)

                            Color.clear.frame(height: 92)
                        }
                        .padding(.top, 8)
                    }
                }

                // Sticky bottom New Job button
                StickyBottomDock {
                    Button {
                        if env.canCreateNewJobOrShowPaywall() {
                            showingNewJob = true
                        }
                    } label: {
                        Label(L10n.tr("jobs.newJob"), systemImage: "plus.circle.fill")
                    }
                    .buttonStyle(FieldPrimaryButtonStyle())
                }
            }
            .navigationTitle(L10n.tr("jobs.title"))
            .searchable(text: $searchText, prompt: Text(L10n.tr("jobs.searchPlaceholder")))
            .navigationDestination(for: Job.self) { job in
                JobDetailView(jobID: job.id)
            }
            .navigationDestination(isPresented: Binding(
                get: { activeJob != nil },
                set: { if !$0 { activeJob = nil } }
            )) {
                if let job = activeJob {
                    JobDetailView(jobID: job.id)
                }
            }
            .sheet(isPresented: $showingNewJob) {
                NewJobSheet { created in
                    activeJob = created
                }
                .environmentObject(env)
            }
        }
    }

    private var statusFilterBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                filterChip(title: L10n.tr("jobs.filterAll"), isSelected: selectedStatus == nil) {
                    selectedStatus = nil
                }
                ForEach(JobStatus.allCases) { status in
                    filterChip(title: L10n.tr(status.localizationKey), isSelected: selectedStatus == status) {
                        selectedStatus = status
                    }
                }
            }
            .padding(.horizontal, 16)
        }
    }

    private func revenueStrip(summary: RevenueDashboardSummary) -> some View {
        let code = env.brand.defaultCurrencyCode
        return HStack(spacing: 10) {
            Button {
                selectedStatus = .paid
            } label: {
                VStack(alignment: .leading, spacing: 3) {
                    Text(L10n.tr("dashboard.collected"))
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(AppColors.inkSecondary)
                    Text(ExportFormatting.formatMoney(summary.collectedThisMonth, currencyCode: code))
                        .font(.system(size: 16, weight: .heavy).monospacedDigit())
                        .foregroundColor(AppColors.verified)
                        .minimumScaleFactor(0.7)
                        .lineLimit(1)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .fieldCard(padding: 11)
            }
            .buttonStyle(.plain)

            Button {
                selectedStatus = .invoiced
            } label: {
                VStack(alignment: .leading, spacing: 3) {
                    Text(L10n.tr("dashboard.pending"))
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(AppColors.inkSecondary)
                    Text(ExportFormatting.formatMoney(summary.pendingBalance, currencyCode: code))
                        .font(.system(size: 16, weight: .heavy).monospacedDigit())
                        .foregroundColor(AppColors.accent)
                        .minimumScaleFactor(0.7)
                        .lineLimit(1)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .fieldCard(padding: 11)
            }
            .buttonStyle(.plain)

            VStack(alignment: .leading, spacing: 3) {
                Text(L10n.tr("dashboard.protected"))
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(AppColors.inkSecondary)
                Text("\(summary.completedJobsCount)")
                    .font(.system(size: 16, weight: .heavy).monospacedDigit())
                    .foregroundColor(AppColors.ink)
            }
            .frame(width: 78, alignment: .leading)
            .fieldCard(padding: 11)
        }
        .padding(.horizontal, 16)
    }

    private func filterChip(title: String, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(isSelected ? .white : AppColors.inkSecondary)
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(
                    Capsule()
                        .fill(isSelected ? AppColors.ink : Color.white)
                )
                .overlay(
                    Capsule()
                        .stroke(isSelected ? Color.clear : AppColors.border, lineWidth: 1)
                )
        }
    }

    private func freeQuotaBanner(remaining: Int) -> some View {
        Button {
            env.activePaywallTrigger = .unlimitedJobs
        } label: {
            HStack(spacing: 10) {
                Image(systemName: remaining > 0 ? "checkmark.seal.fill" : "lock.fill")
                    .foregroundColor(AppColors.accent)
                Text(L10n.format("jobs.freeQuotaFormat", remaining, PaywallPolicy.freeJobLimit))
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(AppColors.ink)
                Spacer()
                Text(L10n.tr("jobs.upgrade"))
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(AppColors.accent)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Color(hex: "#FFF7ED"))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(Color(hex: "#FDBA74"), lineWidth: 1)
            )
        }
        .padding(.horizontal, 16)
    }

    private var emptyState: some View {
        VStack(spacing: 20) {
            Spacer()
            ZStack {
                Circle()
                    .fill(AppColors.accent.opacity(0.12))
                    .frame(width: 92, height: 92)
                Image(systemName: "camera.viewfinder")
                    .font(.system(size: 40, weight: .semibold))
                    .foregroundColor(AppColors.accent)
            }
            VStack(spacing: 8) {
                Text(L10n.tr("jobs.emptyTitle"))
                    .font(.system(size: 22, weight: .bold))
                    .foregroundColor(AppColors.ink)
                Text(L10n.tr("jobs.emptySubtitle"))
                    .font(.system(size: 15))
                    .foregroundColor(AppColors.inkSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 28)
            }
            Button {
                let sample = env.loadSampleJob()
                activeJob = sample
            } label: {
                Label(L10n.tr("jobs.trySample"), systemImage: "sparkles")
            }
            .buttonStyle(FieldSecondaryButtonStyle())
            .padding(.horizontal, 44)
            Spacer()
            Spacer()
        }
    }
}

struct JobRowCard: View {
    let job: Job
    let imageStore: ImageStorageService

    private var thumbnailImage: UIImage? {
        for pair in job.photoPairs {
            if let img = imageStore.loadThumbnail(filename: pair.after?.filename, maxPixelSize: 220) { return img }
            if let img = imageStore.loadThumbnail(filename: pair.before?.filename, maxPixelSize: 220) { return img }
        }
        return nil
    }

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(AppColors.canvas)
                    .frame(width: 68, height: 68)
                if let thumb = thumbnailImage {
                    Image(uiImage: thumb)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 68, height: 68)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                } else {
                    Image(systemName: job.trade.sfSymbolName)
                        .font(.system(size: 24, weight: .semibold))
                        .foregroundColor(AppColors.accent)
                }
            }

            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 6) {
                    Text(job.clientName)
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(AppColors.ink)
                        .lineLimit(1)
                    Spacer(minLength: 4)
                    StatusPill(status: job.status)
                }

                if !job.clientAddress.isEmpty {
                    Text(job.clientAddress)
                        .font(.system(size: 13))
                        .foregroundColor(AppColors.inkSecondary)
                        .lineLimit(1)
                }

                HStack(spacing: 6) {
                    Label(L10n.format("jobs.areasCountFormat", job.photoPairs.count), systemImage: "photo.on.rectangle.angled")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(AppColors.inkSecondary)
                        .lineLimit(1)

                    Text("•")
                        .foregroundColor(AppColors.border)

                    Text(job.reportNumber)
                        .font(.system(size: 12, weight: .medium).monospacedDigit())
                        .foregroundColor(AppColors.inkSecondary)
                        .lineLimit(1)
                        .truncationMode(.tail)

                    Spacer(minLength: 4)

                    if !job.lineItems.isEmpty {
                        let summary = ExportFormatting.calculateInvoice(items: job.lineItems, taxRatePercent: job.taxRatePercent)
                        Text(ExportFormatting.formatMoney(summary.total, currencyCode: job.currencyCode))
                            .font(.system(size: 14, weight: .bold).monospacedDigit())
                            .foregroundColor(AppColors.ink)
                            .lineLimit(1)
                            .minimumScaleFactor(0.85)
                            .layoutPriority(1)
                    }
                }

                if job.missingAfterCount > 0 {
                    Label(L10n.format("jobs.missingAfterFormat", job.missingAfterCount), systemImage: "camera.badge.ellipsis")
                        .font(.system(size: 10.5, weight: .bold))
                        .foregroundColor(Color(hex: "#B45309"))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 2.5)
                        .background(Capsule().fill(Color(hex: "#FEF3C7")))
                        .lineLimit(1)
                }
            }
        }
        .fieldCard(padding: 12)
    }
}
