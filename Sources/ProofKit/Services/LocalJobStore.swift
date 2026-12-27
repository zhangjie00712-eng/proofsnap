import Foundation

public struct RevenueDashboardSummary: Equatable, Sendable {
    public let collectedThisMonth: Decimal
    public let pendingBalance: Decimal
    public let completedJobsCount: Int
    public let unpaidJobsCount: Int
    public let allTimeTrackedRevenue: Decimal
    public let totalRealJobsCount: Int

    public init(
        collectedThisMonth: Decimal,
        pendingBalance: Decimal,
        completedJobsCount: Int,
        unpaidJobsCount: Int,
        allTimeTrackedRevenue: Decimal = 0,
        totalRealJobsCount: Int = 0
    ) {
        self.collectedThisMonth = collectedThisMonth
        self.pendingBalance = pendingBalance
        self.completedJobsCount = completedJobsCount
        self.unpaidJobsCount = unpaidJobsCount
        self.allTimeTrackedRevenue = allTimeTrackedRevenue
        self.totalRealJobsCount = totalRealJobsCount
    }
}

public struct ProofStoreSnapshot: Codable, Sendable {
    public var jobs: [Job]
    public var clients: [Client]
    public var brand: BrandProfile
    public var watermarkConfig: WatermarkConfig
    public var nextReportSequence: Int
    public var hasCompletedOnboarding: Bool
    public var completedExportsCount: Int
    public var hasPromptedReview: Bool
    public var servicePresets: [ServicePreset]
    public var schemaVersion: Int

    public init(
        jobs: [Job] = [],
        clients: [Client] = [],
        brand: BrandProfile = BrandProfile(),
        watermarkConfig: WatermarkConfig = WatermarkConfig(),
        nextReportSequence: Int = 1,
        hasCompletedOnboarding: Bool = false,
        completedExportsCount: Int = 0,
        hasPromptedReview: Bool = false,
        servicePresets: [ServicePreset] = [],
        schemaVersion: Int = 2
    ) {
        self.jobs = jobs
        self.clients = clients
        self.brand = brand
        self.watermarkConfig = watermarkConfig
        self.nextReportSequence = nextReportSequence
        self.hasCompletedOnboarding = hasCompletedOnboarding
        self.completedExportsCount = completedExportsCount
        self.hasPromptedReview = hasPromptedReview
        self.servicePresets = servicePresets
        self.schemaVersion = schemaVersion
    }

    private enum CodingKeys: String, CodingKey {
        case jobs, clients, brand, watermarkConfig, nextReportSequence
        case hasCompletedOnboarding, completedExportsCount, hasPromptedReview
        case servicePresets, schemaVersion
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.jobs = try c.decodeIfPresent([Job].self, forKey: .jobs) ?? []
        self.clients = try c.decodeIfPresent([Client].self, forKey: .clients) ?? []
        self.brand = try c.decodeIfPresent(BrandProfile.self, forKey: .brand) ?? BrandProfile()
        self.watermarkConfig = try c.decodeIfPresent(WatermarkConfig.self, forKey: .watermarkConfig) ?? WatermarkConfig()
        self.nextReportSequence = max(1, try c.decodeIfPresent(Int.self, forKey: .nextReportSequence) ?? 1)
        self.hasCompletedOnboarding = try c.decodeIfPresent(Bool.self, forKey: .hasCompletedOnboarding) ?? false
        self.completedExportsCount = try c.decodeIfPresent(Int.self, forKey: .completedExportsCount) ?? 0
        self.hasPromptedReview = try c.decodeIfPresent(Bool.self, forKey: .hasPromptedReview) ?? false
        self.servicePresets = try c.decodeIfPresent([ServicePreset].self, forKey: .servicePresets) ?? []
        self.schemaVersion = try c.decodeIfPresent(Int.self, forKey: .schemaVersion) ?? 1
    }
}

public final class LocalJobStore {
    public let baseDirectory: URL
    public let storeFileURL: URL

    public private(set) var jobs: [Job] = []
    public private(set) var clients: [Client] = []
    public var brand: BrandProfile = BrandProfile()
    public var watermarkConfig: WatermarkConfig = WatermarkConfig()
    public private(set) var nextReportSequence: Int = 1
    public var hasCompletedOnboarding: Bool = false
    public private(set) var completedExportsCount: Int = 0
    public private(set) var hasPromptedReview: Bool = false
    public var servicePresets: [ServicePreset] = []

    private let fileManager: FileManager
    private let encoder: JSONEncoder
    private let decoder: JSONDecoder

    public init(baseDirectory: URL? = nil, fileManager: FileManager = .default) {
        self.fileManager = fileManager
        if let baseDirectory = baseDirectory {
            self.baseDirectory = baseDirectory
        } else {
            let appSupport = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
                ?? URL(fileURLWithPath: NSTemporaryDirectory())
            self.baseDirectory = appSupport.appendingPathComponent("SnapAfter", isDirectory: true)
        }
        self.storeFileURL = self.baseDirectory.appendingPathComponent("store.json")

        let enc = JSONEncoder()
        enc.dateEncodingStrategy = .iso8601
        enc.outputFormatting = [.prettyPrinted, .sortedKeys]
        self.encoder = enc

        let dec = JSONDecoder()
        dec.dateDecodingStrategy = .iso8601
        self.decoder = dec
    }

    public func ensureDirectoryExists() throws {
        if !fileManager.fileExists(atPath: baseDirectory.path) {
            try fileManager.createDirectory(at: baseDirectory, withIntermediateDirectories: true)
        }
    }

    public func load() throws {
        try ensureDirectoryExists()
        guard fileManager.fileExists(atPath: storeFileURL.path) else {
            seedDefaultPresetsIfEmpty(for: brand.defaultTrade)
            return
        }
        let data = try Data(contentsOf: storeFileURL)
        let snapshot = try decoder.decode(ProofStoreSnapshot.self, from: data)
        self.jobs = snapshot.jobs
        self.clients = snapshot.clients
        self.brand = snapshot.brand
        self.watermarkConfig = snapshot.watermarkConfig
        self.nextReportSequence = max(1, snapshot.nextReportSequence)
        self.hasCompletedOnboarding = snapshot.hasCompletedOnboarding
        self.completedExportsCount = snapshot.completedExportsCount
        self.hasPromptedReview = snapshot.hasPromptedReview
        self.servicePresets = snapshot.servicePresets
        seedDefaultPresetsIfEmpty(for: brand.defaultTrade)
    }

    public func save() throws {
        try ensureDirectoryExists()
        let snapshot = ProofStoreSnapshot(
            jobs: jobs,
            clients: clients,
            brand: brand,
            watermarkConfig: watermarkConfig,
            nextReportSequence: nextReportSequence,
            hasCompletedOnboarding: hasCompletedOnboarding,
            completedExportsCount: completedExportsCount,
            hasPromptedReview: hasPromptedReview,
            servicePresets: servicePresets,
            schemaVersion: 2
        )
        let data = try encoder.encode(snapshot)
        try data.write(to: storeFileURL, options: [.atomic])
    }

    public func exportBackupJSON() throws -> Data {
        let snapshot = ProofStoreSnapshot(
            jobs: jobs,
            clients: clients,
            brand: brand,
            watermarkConfig: watermarkConfig,
            nextReportSequence: nextReportSequence,
            hasCompletedOnboarding: hasCompletedOnboarding,
            completedExportsCount: completedExportsCount,
            hasPromptedReview: hasPromptedReview,
            servicePresets: servicePresets,
            schemaVersion: 2
        )
        return try encoder.encode(snapshot)
    }

    public func importBackupJSON(_ data: Data) throws {
        let snapshot = try decoder.decode(ProofStoreSnapshot.self, from: data)
        self.jobs = snapshot.jobs
        self.clients = snapshot.clients
        self.brand = snapshot.brand
        self.watermarkConfig = snapshot.watermarkConfig
        self.nextReportSequence = max(1, snapshot.nextReportSequence)
        self.hasCompletedOnboarding = snapshot.hasCompletedOnboarding
        self.completedExportsCount = snapshot.completedExportsCount
        self.hasPromptedReview = snapshot.hasPromptedReview
        self.servicePresets = snapshot.servicePresets
        seedDefaultPresetsIfEmpty(for: brand.defaultTrade)
        try save()
    }

    public func seedDefaultPresetsIfEmpty(for trade: TradeCategory) {
        if servicePresets.isEmpty {
            servicePresets = trade.defaultServicePresets
        }
    }

    public func replacePresetsWithTradeDefaults(_ trade: TradeCategory) {
        brand.defaultTrade = trade
        servicePresets = trade.defaultServicePresets
    }

    public func addServicePreset(title: String, defaultPrice: Decimal, trade: TradeCategory? = nil) {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        servicePresets.append(
            ServicePreset(title: trimmed, defaultPrice: max(0, defaultPrice), trade: trade ?? brand.defaultTrade)
        )
    }

    public func deleteServicePreset(id: UUID) {
        servicePresets.removeAll { $0.id == id }
    }

    @discardableResult
    public func recordSuccessfulExport() -> Bool {
        completedExportsCount += 1
        if completedExportsCount == 2 && !hasPromptedReview {
            hasPromptedReview = true
            return true
        }
        return false
    }

    public func dashboardSummary(
        referenceDate: Date = Date(),
        calendar: Calendar = .current
    ) -> RevenueDashboardSummary {
        let monthComponents = calendar.dateComponents([.year, .month], from: referenceDate)
        var collected: Decimal = 0
        var pending: Decimal = 0
        var allTime: Decimal = 0
        var completedCount = 0
        var unpaidCount = 0
        var realJobsCount = 0

        for job in jobs where !job.isSample {
            realJobsCount += 1
            let isDone = job.status == .completed || job.status == .invoiced || job.status == .paid
            if isDone {
                completedCount += 1
            }

            guard !job.lineItems.isEmpty else { continue }
            let total = ExportFormatting.calculateInvoice(
                items: job.lineItems,
                taxRatePercent: job.taxRatePercent
            ).total
            allTime += total

            if job.status == .paid {
                let jobComponents = calendar.dateComponents([.year, .month], from: job.updatedAt)
                if jobComponents.year == monthComponents.year && jobComponents.month == monthComponents.month {
                    collected += total
                }
            } else {
                pending += total
                unpaidCount += 1
            }
        }

        return RevenueDashboardSummary(
            collectedThisMonth: ExportFormatting.roundedCurrency(collected),
            pendingBalance: ExportFormatting.roundedCurrency(pending),
            completedJobsCount: completedCount,
            unpaidJobsCount: unpaidCount,
            allTimeTrackedRevenue: ExportFormatting.roundedCurrency(allTime),
            totalRealJobsCount: realJobsCount
        )
    }

    public func nextReportNumber(for date: Date = Date(), advance: Bool = true) -> String {
        let year = Calendar(identifier: .gregorian).component(.year, from: date)
        let number = String(format: "SA-%04d-%04d", year, nextReportSequence)
        if advance {
            nextReportSequence += 1
        }
        return number
    }

    @discardableResult
    public func createJob(
        clientName: String,
        clientPhone: String = "",
        clientAddress: String = "",
        clientEmail: String = "",
        trade: TradeCategory = .cleaning,
        initialAreaTitle: String? = nil,
        notes: String = "",
        isSample: Bool = false,
        createdAt: Date = Date()
    ) -> Job {
        let trimmedName = clientName.trimmingCharacters(in: .whitespacesAndNewlines)
        var linkedClientId: UUID? = nil

        if !trimmedName.isEmpty && !isSample {
            let client = upsertClient(Client(
                name: trimmedName,
                phone: clientPhone.trimmingCharacters(in: .whitespacesAndNewlines),
                email: clientEmail.trimmingCharacters(in: .whitespacesAndNewlines),
                address: clientAddress.trimmingCharacters(in: .whitespacesAndNewlines),
                createdAt: createdAt
            ))
            linkedClientId = client.id
        }

        var pairs: [PhotoPair] = []
        if let area = initialAreaTitle?.trimmingCharacters(in: .whitespacesAndNewlines), !area.isEmpty {
            pairs.append(PhotoPair(areaTitle: area, createdAt: createdAt))
        }

        let job = Job(
            reportNumber: isSample ? "SA-DEMO-0001" : nextReportNumber(for: createdAt, advance: true),
            clientId: linkedClientId,
            clientName: trimmedName.isEmpty ? "New Client" : trimmedName,
            clientPhone: clientPhone.trimmingCharacters(in: .whitespacesAndNewlines),
            clientAddress: clientAddress.trimmingCharacters(in: .whitespacesAndNewlines),
            trade: trade,
            status: .inProgress,
            createdAt: createdAt,
            updatedAt: createdAt,
            notes: notes,
            photoPairs: pairs,
            lineItems: [],
            taxRatePercent: brand.defaultTaxRatePercent,
            currencyCode: brand.defaultCurrencyCode,
            isSample: isSample
        )
        jobs.insert(job, at: 0)
        return job
    }

    public func insertJob(_ job: Job) {
        if let idx = jobs.firstIndex(where: { $0.id == job.id }) {
            jobs[idx] = job
        } else {
            jobs.insert(job, at: 0)
        }
    }

    @discardableResult
    public func duplicateJobForRepeatVisit(
        from source: Job,
        createdAt: Date = Date()
    ) -> Job {
        let clonedPairs = source.photoPairs.map { pair in
            PhotoPair(
                id: UUID(),
                areaTitle: pair.areaTitle,
                note: "",
                before: nil,
                after: nil,
                createdAt: createdAt
            )
        }
        let clonedItems = source.lineItems.map { item in
            InvoiceLineItem(
                id: UUID(),
                title: item.title,
                quantity: item.quantity,
                unitPrice: item.unitPrice
            )
        }
        let duplicate = Job(
            id: UUID(),
            reportNumber: nextReportNumber(for: createdAt, advance: true),
            clientId: source.clientId,
            clientName: source.clientName,
            clientPhone: source.clientPhone,
            clientAddress: source.clientAddress,
            trade: source.trade,
            status: .inProgress,
            createdAt: createdAt,
            updatedAt: createdAt,
            notes: source.notes,
            photoPairs: clonedPairs,
            lineItems: clonedItems,
            taxRatePercent: source.taxRatePercent,
            currencyCode: source.currencyCode,
            clientSignatureFilename: nil,
            signedByName: nil,
            signedAt: nil,
            isSample: false
        )
        jobs.insert(duplicate, at: 0)
        return duplicate
    }

    public func updateJob(_ job: Job) {
        var mutable = job
        mutable.updatedAt = Date()
        if let idx = jobs.firstIndex(where: { $0.id == job.id }) {
            jobs[idx] = mutable
        } else {
            jobs.insert(mutable, at: 0)
        }
    }

    @discardableResult
    public func deleteJob(id: UUID) -> [String] {
        guard let idx = jobs.firstIndex(where: { $0.id == id }) else {
            return []
        }
        let removed = jobs.remove(at: idx)
        return removed.allMediaFilenames
    }

    @discardableResult
    public func upsertClient(_ incoming: Client) -> Client {
        let normName = normalize(incoming.name)
        let normPhone = normalizePhone(incoming.phone)
        let normAddress = normalize(incoming.address)

        if let existingIndex = clients.firstIndex(where: { existing in
            if existing.id == incoming.id { return true }
            let sameName = !normName.isEmpty && normalize(existing.name) == normName
            guard sameName else { return false }
            let existingPhone = normalizePhone(existing.phone)
            let existingAddress = normalize(existing.address)
            if !normPhone.isEmpty && !existingPhone.isEmpty {
                if normPhone == existingPhone {
                    return true
                }
                if normPhone.count >= 9 && existingPhone.count >= 9 && normPhone.suffix(9) == existingPhone.suffix(9) {
                    return true
                }
            }
            if !normAddress.isEmpty && !existingAddress.isEmpty && normAddress == existingAddress {
                return true
            }
            if normPhone.isEmpty && existingPhone.isEmpty && normAddress.isEmpty && existingAddress.isEmpty {
                return true
            }
            return false
        }) {
            var merged = clients[existingIndex]
            if !incoming.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                merged.name = incoming.name.trimmingCharacters(in: .whitespacesAndNewlines)
            }
            if !incoming.phone.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                merged.phone = incoming.phone.trimmingCharacters(in: .whitespacesAndNewlines)
            }
            if !incoming.email.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                merged.email = incoming.email.trimmingCharacters(in: .whitespacesAndNewlines)
            }
            if !incoming.address.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                merged.address = incoming.address.trimmingCharacters(in: .whitespacesAndNewlines)
            }
            clients[existingIndex] = merged
            return merged
        } else {
            var clean = incoming
            clean.name = incoming.name.trimmingCharacters(in: .whitespacesAndNewlines)
            clean.phone = incoming.phone.trimmingCharacters(in: .whitespacesAndNewlines)
            clean.email = incoming.email.trimmingCharacters(in: .whitespacesAndNewlines)
            clean.address = incoming.address.trimmingCharacters(in: .whitespacesAndNewlines)
            clients.append(clean)
            clients.sort { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
            return clean
        }
    }

    public func deleteClient(id: UUID) {
        clients.removeAll { $0.id == id }
    }

    public func jobs(forClientId clientId: UUID) -> [Job] {
        jobs
            .filter { $0.clientId == clientId }
            .sorted { $0.createdAt > $1.createdAt }
    }

    public func totalRevenue(forClientId clientId: UUID) -> Decimal {
        let total = jobs
            .filter { $0.clientId == clientId && !$0.isSample && !$0.lineItems.isEmpty }
            .reduce(Decimal(0)) { partial, job in
                partial + ExportFormatting.calculateInvoice(
                    items: job.lineItems,
                    taxRatePercent: job.taxRatePercent
                ).total
            }
        return ExportFormatting.roundedCurrency(total)
    }

    public func searchJobs(query: String, status: JobStatus? = nil) -> [Job] {
        let trimmed = normalize(query)
        return jobs.filter { job in
            if let status = status, job.status != status {
                return false
            }
            guard !trimmed.isEmpty else { return true }
            return normalize(job.clientName).contains(trimmed)
                || normalize(job.clientAddress).contains(trimmed)
                || normalize(job.reportNumber).contains(trimmed)
                || normalize(job.notes).contains(trimmed)
                || normalize(job.trade.rawValue).contains(trimmed)
                || job.photoPairs.contains { normalize($0.areaTitle).contains(trimmed) }
        }
    }

    private func normalize(_ value: String) -> String {
        value
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "en_US_POSIX"))
            .components(separatedBy: .whitespacesAndNewlines)
            .filter { !$0.isEmpty }
            .joined(separator: " ")
    }

    private func normalizePhone(_ value: String) -> String {
        value.filter(\.isNumber)
    }
}
