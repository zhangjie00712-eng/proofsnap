import PhotosUI
import StoreKit
import SwiftUI
import UniformTypeIdentifiers

struct SettingsView: View {
    @EnvironmentObject private var env: AppEnvironment
    @Environment(\.requestReview) private var requestReview
    @State private var selectedLogoItem: PhotosPickerItem? = nil
    @State private var newPresetTitle: String = ""
    @State private var newPresetPrice: String = ""
    @State private var backupShareURL: URL? = nil
    @State private var showingBackupShare: Bool = false
    @State private var showingBackupImporter: Bool = false
    @State private var backupNotice: String? = nil
    @State private var showingManageSubscriptions: Bool = false

    private let currencies = ["USD", "EUR", "GBP", "CAD", "AUD"]

    private var appVersionString: String {
        let short = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return "\(short) (\(build))"
    }

    var body: some View {
        NavigationStack {
            Form {
                // Pro Status Card
                Section {
                    Button {
                        env.activePaywallTrigger = .unlimitedJobs
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: env.isPro ? "checkmark.seal.fill" : "crown.fill")
                                .font(.system(size: 26))
                                .foregroundColor(env.isPro ? AppColors.verified : AppColors.accent)
                            VStack(alignment: .leading, spacing: 3) {
                                Text(env.isPro ? L10n.tr("settings.proActive") : L10n.tr("settings.upgradeTitle"))
                                    .font(.system(size: 16, weight: .bold))
                                    .foregroundColor(AppColors.ink)
                                Text(env.isPro ? L10n.tr("settings.proActiveSub") : L10n.tr("settings.upgradeSubtitle"))
                                    .font(.system(size: 13))
                                    .foregroundColor(AppColors.inkSecondary)
                                if env.isPro && env.dashboardSummary.totalRealJobsCount > 0 {
                                    Text(L10n.format(
                                        "settings.roiSummaryFormat",
                                        env.dashboardSummary.totalRealJobsCount,
                                        ExportFormatting.formatMoney(env.dashboardSummary.allTimeTrackedRevenue, currencyCode: env.brand.defaultCurrencyCode)
                                    ))
                                    .font(.system(size: 12, weight: .semibold).monospacedDigit())
                                    .foregroundColor(AppColors.verified)
                                }
                            }
                            Spacer()
                            if !env.isPro {
                                Image(systemName: "chevron.right")
                                    .foregroundColor(AppColors.inkSecondary)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                    .buttonStyle(.plain)

                    if env.isPro {
                        Button {
                            showingManageSubscriptions = true
                        } label: {
                            Text(L10n.tr("settings.manageSubscription"))
                        }
                    }

                    Button {
                        Task { await env.storeKit.restorePurchases() }
                    } label: {
                        Text(L10n.tr("paywall.restore"))
                    }
                }

                // Brand Profile
                Section(L10n.tr("settings.brandSection")) {
                    HStack {
                        if let logo = env.imageStore.loadImage(filename: env.brand.logoFilename) {
                            Image(uiImage: logo)
                                .resizable()
                                .scaledToFill()
                                .frame(width: 48, height: 48)
                                .clipShape(RoundedRectangle(cornerRadius: 10))
                        } else {
                            RoundedRectangle(cornerRadius: 10)
                                .fill(AppColors.canvas)
                                .frame(width: 48, height: 48)
                                .overlay(Image(systemName: "building.2.fill").foregroundColor(AppColors.inkSecondary))
                        }

                        if env.isPro {
                            PhotosPicker(selection: $selectedLogoItem, matching: .images) {
                                Text(L10n.tr("settings.chooseLogo"))
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundColor(AppColors.accent)
                            }
                        } else {
                            Button {
                                _ = env.requestProFeature(.customBrandLogo)
                            } label: {
                                HStack(spacing: 6) {
                                    Text(L10n.tr("settings.chooseLogo"))
                                        .font(.system(size: 14, weight: .semibold))
                                        .foregroundColor(AppColors.accent)
                                    ProBadge()
                                }
                            }
                        }
                    }

                    TextField(L10n.tr("settings.companyName"), text: $env.brand.companyName)
                    TextField(L10n.tr("settings.phone"), text: $env.brand.phone)
                        .keyboardType(.phonePad)
                    TextField(L10n.tr("settings.email"), text: $env.brand.email)
                        .keyboardType(.emailAddress)
                        .autocapitalization(.none)
                    TextField(L10n.tr("settings.socialHandle"), text: $env.brand.socialHandle)
                        .autocapitalization(.none)
                    TextField(L10n.tr("settings.paymentInstructions"), text: $env.brand.paymentInstructions, axis: .vertical)
                        .lineLimit(2...3)
                    TextField(L10n.tr("settings.googleReviewURL"), text: $env.brand.googleReviewURL)
                        .keyboardType(.URL)
                        .autocapitalization(.none)

                    Picker(L10n.tr("settings.defaultTrade"), selection: Binding(
                        get: { env.brand.defaultTrade },
                        set: { env.selectDefaultTrade($0) }
                    )) {
                        ForEach(TradeCategory.allCases) { trade in
                            Text(L10n.tr(trade.localizationKey)).tag(trade)
                        }
                    }

                    Picker(L10n.tr("settings.currency"), selection: $env.brand.defaultCurrencyCode) {
                        ForEach(currencies, id: \.self) { code in
                            Text(code).tag(code)
                        }
                    }

                    // Brand Accent Color Swatch Picker (Pro)
                    HStack {
                        HStack(spacing: 6) {
                            Text(L10n.tr("settings.brandColor"))
                                .font(.system(size: 15))
                            if !env.isPro { ProBadge() }
                        }
                        Spacer()
                        HStack(spacing: 8) {
                            ForEach(BrandProfile.brandAccentOptions, id: \.hex) { option in
                                let selected = env.brand.brandAccentHex.uppercased() == option.hex.uppercased()
                                Circle()
                                    .fill(Color(hex: option.hex))
                                    .frame(width: 24, height: 24)
                                    .overlay(
                                        Circle()
                                            .stroke(AppColors.ink, lineWidth: selected ? 2.5 : 0)
                                            .padding(-2)
                                    )
                                    .onTapGesture {
                                        if env.requestProFeature(.customBrandLogo) {
                                            env.brand.brandAccentHex = option.hex
                                            env.persist()
                                        }
                                    }
                            }
                        }
                    }
                }

                // Quick Service Price Presets
                Section(L10n.tr("settings.presetsSection")) {
                    ForEach(env.servicePresets) { preset in
                        HStack {
                            Text(preset.title)
                                .font(.system(size: 14, weight: .medium))
                            Spacer()
                            Text(ExportFormatting.formatMoney(preset.defaultPrice, currencyCode: env.brand.defaultCurrencyCode))
                                .font(.system(size: 14, weight: .bold).monospacedDigit())
                                .foregroundColor(AppColors.inkSecondary)
                        }
                    }
                    .onDelete { offsets in
                        for idx in offsets {
                            env.deleteServicePreset(id: env.servicePresets[idx].id)
                        }
                    }

                    HStack(spacing: 8) {
                        TextField(L10n.tr("invoice.itemPlaceholder"), text: $newPresetTitle)
                        TextField("0.00", text: $newPresetPrice)
                            .keyboardType(.decimalPad)
                            .frame(width: 72)
                            .multilineTextAlignment(.trailing)
                        Button {
                            let isEuro = env.brand.defaultCurrencyCode.uppercased() == "EUR"
                            let val = ExportFormatting.parseLocalizedDecimal(newPresetPrice, preferEuropeanThousands: isEuro) ?? 0
                            env.addServicePreset(title: newPresetTitle, price: val)
                            newPresetTitle = ""
                            newPresetPrice = ""
                        } label: {
                            Image(systemName: "plus.circle.fill")
                                .font(.system(size: 24))
                                .foregroundColor(AppColors.accent)
                        }
                        .disabled(newPresetTitle.trimmingCharacters(in: .whitespaces).isEmpty)
                    }
                }

                // Watermark defaults
                Section(L10n.tr("settings.watermarkSection")) {
                    Toggle(L10n.tr("settings.showTimestamp"), isOn: $env.watermarkConfig.showTimestamp)
                    Toggle(L10n.tr("settings.showLocation"), isOn: $env.watermarkConfig.showLocation)
                    Toggle(L10n.tr("settings.showBadges"), isOn: $env.watermarkConfig.showBeforeAfterBadge)
                    Toggle(L10n.tr("settings.use24Hour"), isOn: $env.watermarkConfig.use24HourClock)
                }
                .tint(AppColors.accent)

                // Offline Privacy Info
                Section(L10n.tr("settings.privacySection")) {
                    Label(L10n.tr("settings.offlineGuarantee"), systemImage: "lock.shield.fill")
                        .font(.system(size: 13))
                        .foregroundColor(AppColors.inkSecondary)
                }

                // Offline Backup & Restore (JSON)
                Section(L10n.tr("settings.backupSection")) {
                    Button {
                        do {
                            backupShareURL = try env.exportBackupFileURL()
                            showingBackupShare = true
                        } catch {
                            env.lastErrorMessage = error.localizedDescription
                        }
                    } label: {
                        Label(L10n.tr("settings.exportBackup"), systemImage: "square.and.arrow.up")
                    }

                    Button {
                        showingBackupImporter = true
                    } label: {
                        Label(L10n.tr("settings.importBackup"), systemImage: "square.and.arrow.down")
                    }

                    Button {
                        if env.requestProFeature(.csvTaxExport) {
                            do {
                                backupShareURL = try env.exportRevenueCSVFileURL()
                                showingBackupShare = true
                            } catch {
                                env.lastErrorMessage = error.localizedDescription
                            }
                        }
                    } label: {
                        HStack {
                            Label(L10n.tr("settings.exportCSV"), systemImage: "tablecells")
                            Spacer()
                            if !env.isPro { ProBadge() }
                        }
                    }

                    if let notice = backupNotice {
                        Text(notice)
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(AppColors.verified)
                    }
                }

                // Support & Legal (App Store Review ready)
                Section(L10n.tr("settings.legalSection")) {
                    Link(destination: AppLinks.supportURL) {
                        Label(L10n.tr("settings.support"), systemImage: "questionmark.circle")
                    }
                    Link(destination: AppLinks.privacyPolicyURL) {
                        Label(L10n.tr("settings.privacyPolicy"), systemImage: "hand.raised")
                    }
                    Link(destination: AppLinks.termsOfUseURL) {
                        Label(L10n.tr("settings.termsOfUse"), systemImage: "doc.text")
                    }
                    Button {
                        requestReview()
                    } label: {
                        Label(L10n.tr("settings.rateApp"), systemImage: "star")
                    }
                    Button {
                        env.replayOnboarding()
                    } label: {
                        Label(L10n.tr("settings.replayOnboarding"), systemImage: "sparkles")
                    }
                    Link(destination: AppLinks.leaseSnapURL) {
                        Label(L10n.tr("settings.sisterApp"), systemImage: "house.and.flag")
                    }
                    HStack {
                        Text(L10n.tr("settings.version"))
                            .foregroundColor(AppColors.inkSecondary)
                        Spacer()
                        Text(appVersionString)
                            .font(.system(size: 14).monospacedDigit())
                            .foregroundColor(AppColors.inkSecondary)
                    }
                }

                #if DEBUG
                Section("Debug") {
                    Toggle("Simulate Pro Unlocked", isOn: Binding(
                        get: { env.isPro },
                        set: { env.storeKit.setDebugPro($0) }
                    ))
                }
                #endif
            }
            .navigationTitle(L10n.tr("settings.title"))
            .onDisappear {
                env.persist()
            }
            .onChange(of: env.brand) { _ in
                env.persist()
            }
            .onChange(of: env.watermarkConfig) { _ in
                env.persist()
            }
            .onChange(of: selectedLogoItem) { newItem in
                guard let item = newItem else { return }
                Task {
                    if let data = try? await item.loadTransferable(type: Data.self),
                       let img = UIImage(data: data),
                       let filename = try? env.imageStore.savePNG(img) {
                        env.imageStore.deleteMedia(filename: env.brand.logoFilename)
                        env.brand.logoFilename = filename
                        env.persist()
                    }
                }
            }
            .sheet(isPresented: $showingBackupShare) {
                if let url = backupShareURL {
                    ShareSheet(activityItems: [url])
                }
            }
            .manageSubscriptionsSheet(isPresented: $showingManageSubscriptions)
            .fileImporter(
                isPresented: $showingBackupImporter,
                allowedContentTypes: [.json],
                allowsMultipleSelection: false
            ) { result in
                switch result {
                case .success(let urls):
                    if let url = urls.first {
                        do {
                            try env.importBackup(from: url)
                            backupNotice = L10n.tr("settings.backupImported")
                        } catch {
                            env.lastErrorMessage = error.localizedDescription
                        }
                    }
                case .failure(let error):
                    env.lastErrorMessage = error.localizedDescription
                }
            }
        }
    }
}
