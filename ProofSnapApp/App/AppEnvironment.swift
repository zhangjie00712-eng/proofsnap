import Foundation
import SwiftUI
import UIKit

@MainActor
final class AppEnvironment: ObservableObject {
    let store: LocalJobStore
    let imageStore: ImageStorageService
    let locationService: LocationService
    let storeKit: StoreKitManager

    @Published var jobs: [Job] = []
    @Published var clients: [Client] = []
    @Published var brand: BrandProfile = BrandProfile()
    @Published var watermarkConfig: WatermarkConfig = WatermarkConfig()
    @Published var servicePresets: [ServicePreset] = []
    @Published var hasCompletedOnboarding: Bool = false
    @Published var isPro: Bool = false
    @Published var activePaywallTrigger: ProFeature? = nil
    @Published var shouldRequestReview: Bool = false
    @Published var lastErrorMessage: String? = nil

    init() {
        self.store = LocalJobStore()
        self.imageStore = ImageStorageService()
        self.locationService = LocationService()
        self.storeKit = StoreKitManager()

        do {
            try store.load()
        } catch {
            lastErrorMessage = error.localizedDescription
        }
        syncFromStore()

        Task {
            await storeKit.bootstrap { [weak self] unlocked in
                self?.isPro = unlocked
            }
        }
    }

    func syncFromStore() {
        jobs = store.jobs
        clients = store.clients
        brand = store.brand
        watermarkConfig = store.watermarkConfig
        servicePresets = store.servicePresets
        hasCompletedOnboarding = store.hasCompletedOnboarding
    }

    func persist() {
        store.brand = brand
        store.watermarkConfig = watermarkConfig
        store.servicePresets = servicePresets
        store.hasCompletedOnboarding = hasCompletedOnboarding
        do {
            try store.save()
        } catch {
            lastErrorMessage = error.localizedDescription
        }
        syncFromStore()
    }

    func completeOnboarding() {
        hasCompletedOnboarding = true
        persist()
    }

    func replayOnboarding() {
        hasCompletedOnboarding = false
        persist()
    }

    func selectDefaultTrade(_ trade: TradeCategory) {
        brand.defaultTrade = trade
        store.replacePresetsWithTradeDefaults(trade)
        servicePresets = store.servicePresets
        persist()
    }

    func addServicePreset(title: String, price: Decimal) {
        store.addServicePreset(title: title, defaultPrice: price, trade: brand.defaultTrade)
        persist()
    }

    func deleteServicePreset(id: UUID) {
        store.deleteServicePreset(id: id)
        persist()
    }

    func recordExportAndMaybePromptReview() {
        if store.recordSuccessfulExport() {
            shouldRequestReview = true
        }
        persist()
    }

    func exportBackupFileURL() throws -> URL {
        let data = try store.exportBackupJSON()
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("ProofSnap-Backup-\(formatter.string(from: Date())).json")
        try data.write(to: url, options: [.atomic])
        return url
    }

    func importBackup(from url: URL) throws {
        let accessed = url.startAccessingSecurityScopedResource()
        defer {
            if accessed { url.stopAccessingSecurityScopedResource() }
        }
        let data = try Data(contentsOf: url)
        try store.importBackupJSON(data)
        syncFromStore()
    }

    var dashboardSummary: RevenueDashboardSummary {
        store.dashboardSummary()
    }

    func requestProFeature(_ feature: ProFeature) -> Bool {
        if PaywallPolicy.isFeatureAllowed(feature, isPro: isPro) {
            return true
        }
        activePaywallTrigger = feature
        return false
    }

    func canCreateNewJobOrShowPaywall() -> Bool {
        if PaywallPolicy.canCreateJob(existingJobs: jobs, isPro: isPro) {
            return true
        }
        activePaywallTrigger = .unlimitedJobs
        return false
    }

    @discardableResult
    func createJob(
        clientName: String,
        clientPhone: String,
        clientAddress: String,
        clientEmail: String = "",
        trade: TradeCategory,
        initialAreaTitle: String?,
        notes: String = ""
    ) -> Job {
        let job = store.createJob(
            clientName: clientName,
            clientPhone: clientPhone,
            clientAddress: clientAddress,
            clientEmail: clientEmail,
            trade: trade,
            initialAreaTitle: initialAreaTitle,
            notes: notes
        )
        persist()
        return job
    }

    func updateJob(_ job: Job) {
        store.updateJob(job)
        persist()
    }

    func deleteJob(id: UUID) {
        let filenames = store.deleteJob(id: id)
        for name in filenames {
            imageStore.deleteMedia(filename: name)
        }
        persist()
    }

    func deleteClient(id: UUID) {
        store.deleteClient(id: id)
        persist()
    }

    func jobs(forClientId id: UUID) -> [Job] {
        store.jobs(forClientId: id)
    }

    @discardableResult
    func loadSampleJob() -> Job {
        if let existing = jobs.first(where: { $0.isSample }) {
            return existing
        }

        let kitchenBefore = UIImage(named: "SampleKitchenBefore") ?? Self.makeDemoImage(isAfter: false, title: "Kitchen Oven")
        let kitchenAfter = UIImage(named: "SampleKitchenAfter") ?? Self.makeDemoImage(isAfter: true, title: "Kitchen Oven")
        let kitchenBeforeFile = (try? imageStore.saveJPEG(kitchenBefore)) ?? "demo_kitchen_before.jpg"
        let kitchenAfterFile = (try? imageStore.saveJPEG(kitchenAfter)) ?? "demo_kitchen_after.jpg"

        let now = Date()
        var pairs: [PhotoPair] = [
            PhotoPair(
                areaTitle: "Kitchen & Oven",
                note: "Removed baked-on grease and polished stainless doors.",
                before: CapturedPhotoMeta(
                    filename: kitchenBeforeFile,
                    capturedAt: now.addingTimeInterval(-7200),
                    latitude: 30.26715,
                    longitude: -97.74306,
                    addressLabel: "Austin, TX"
                ),
                after: CapturedPhotoMeta(
                    filename: kitchenAfterFile,
                    capturedAt: now,
                    latitude: 30.26715,
                    longitude: -97.74306,
                    addressLabel: "Austin, TX"
                ),
                createdAt: now
            )
        ]

        if let carBefore = UIImage(named: "SampleCarBefore"),
           let carAfter = UIImage(named: "SampleCarAfter") {
            let carBeforeFile = (try? imageStore.saveJPEG(carBefore)) ?? "demo_car_before.jpg"
            let carAfterFile = (try? imageStore.saveJPEG(carAfter)) ?? "demo_car_after.jpg"
            pairs.append(
                PhotoPair(
                    areaTitle: "SUV Driver Cabin",
                    note: "Vacuumed debris, shampooed floor mat, and conditioned seat.",
                    before: CapturedPhotoMeta(
                        filename: carBeforeFile,
                        capturedAt: now.addingTimeInterval(-5400),
                        latitude: 30.26715,
                        longitude: -97.74306,
                        addressLabel: "Austin, TX"
                    ),
                    after: CapturedPhotoMeta(
                        filename: carAfterFile,
                        capturedAt: now.addingTimeInterval(-900),
                        latitude: 30.26715,
                        longitude: -97.74306,
                        addressLabel: "Austin, TX"
                    ),
                    createdAt: now
                )
            )
        }

        if let patioBefore = UIImage(named: "SamplePatioBefore"),
           let patioAfter = UIImage(named: "SamplePatioAfter") {
            let patioBeforeFile = (try? imageStore.saveJPEG(patioBefore)) ?? "demo_patio_before.jpg"
            let patioAfterFile = (try? imageStore.saveJPEG(patioAfter)) ?? "demo_patio_after.jpg"
            pairs.append(
                PhotoPair(
                    areaTitle: "Backyard Stone Patio",
                    note: "Pressure washed moss and mildew buildup across walkway.",
                    before: CapturedPhotoMeta(
                        filename: patioBeforeFile,
                        capturedAt: now.addingTimeInterval(-3600),
                        latitude: 30.26715,
                        longitude: -97.74306,
                        addressLabel: "Austin, TX"
                    ),
                    after: CapturedPhotoMeta(
                        filename: patioAfterFile,
                        capturedAt: now.addingTimeInterval(-300),
                        latitude: 30.26715,
                        longitude: -97.74306,
                        addressLabel: "Austin, TX"
                    ),
                    createdAt: now
                )
            )
        }

        var sample = store.createJob(
            clientName: "Sarah Miller (Sample)",
            clientPhone: "(512) 555-0194",
            clientAddress: "1420 Congress Ave, Austin, TX",
            trade: brand.defaultTrade,
            initialAreaTitle: nil,
            notes: "Sample job showcasing Kitchen Cleaning, SUV Detailing, and Patio Pressure Washing.",
            isSample: true,
            createdAt: now
        )
        sample.status = .completed
        sample.photoPairs = pairs
        sample.lineItems = [
            InvoiceLineItem(title: "Kitchen Deep Clean", quantity: 1, unitPrice: Decimal(140)),
            InvoiceLineItem(title: "Oven Interior Degrease", quantity: 1, unitPrice: Decimal(45))
        ]
        sample.taxRatePercent = Decimal(0)
        sample.currencyCode = brand.defaultCurrencyCode
        store.updateJob(sample)
        persist()
        return sample
    }

    private static func makeDemoImage(isAfter: Bool, title: String) -> UIImage {
        let size = CGSize(width: 1080, height: 1080)
        let renderer = UIGraphicsImageRenderer(size: size)
        return renderer.image { context in
            let cg = context.cgContext
            let topColor = isAfter ? UIColor(hexString: "#E0F2FE").cgColor : UIColor(hexString: "#78716C").cgColor
            let bottomColor = isAfter ? UIColor(hexString: "#F8FAFC").cgColor : UIColor(hexString: "#44403C").cgColor
            if let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: [topColor, bottomColor] as CFArray, locations: [0.0, 1.0]) {
                cg.drawLinearGradient(gradient, start: .zero, end: CGPoint(x: size.width, y: size.height), options: [])
            }
            let caption = isAfter ? "\(title) — Spotless" : "\(title) — Before Service"
            let attrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 42, weight: .bold),
                .foregroundColor: isAfter ? UIColor(hexString: "#0F172A") : UIColor.white
            ]
            let attrStr = NSAttributedString(string: caption, attributes: attrs)
            let strSize = attrStr.size()
            attrStr.draw(at: CGPoint(x: (size.width - strSize.width) / 2, y: size.height / 2 - strSize.height / 2))
        }
    }
}
