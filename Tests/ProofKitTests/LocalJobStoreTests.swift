import XCTest
@testable import ProofKit

final class LocalJobStoreTests: XCTestCase {
    private var tempDir: URL!

    override func setUpWithError() throws {
        tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("ProofSnapTests-\(UUID().uuidString)", isDirectory: true)
    }

    override func tearDownWithError() throws {
        if let tempDir = tempDir, FileManager.default.fileExists(atPath: tempDir.path) {
            try? FileManager.default.removeItem(at: tempDir)
        }
    }

    func testCreateSaveReloadAndReportNumberIncrement() throws {
        let fixedDate = ISO8601DateFormatter().date(from: "2026-06-15T10:00:00Z")!
        let store = LocalJobStore(baseDirectory: tempDir)

        let job1 = store.createJob(
            clientName: "Sarah Miller",
            clientPhone: "(555) 123-4567",
            clientAddress: "742 Evergreen Terrace",
            trade: .cleaning,
            initialAreaTitle: "Kitchen & Oven",
            createdAt: fixedDate
        )
        let job2 = store.createJob(
            clientName: "Mark Vance",
            clientPhone: "555-999-0000",
            trade: .detailing,
            initialAreaTitle: "Front Cabin",
            createdAt: fixedDate
        )
        store.brand.companyName = "Sparkle Pros"
        store.brand.paymentInstructions = "Zelle: pay@sparklepros.com"
        store.watermarkConfig.use24HourClock = false
        try store.save()

        XCTAssertEqual(job1.reportNumber, "PS-2026-0001")
        XCTAssertEqual(job2.reportNumber, "PS-2026-0002")

        let reloaded = LocalJobStore(baseDirectory: tempDir)
        try reloaded.load()

        XCTAssertEqual(reloaded.jobs.count, 2)
        XCTAssertEqual(reloaded.clients.count, 2)
        XCTAssertEqual(reloaded.nextReportSequence, 3)
        XCTAssertEqual(reloaded.brand.companyName, "Sparkle Pros")
        XCTAssertFalse(reloaded.watermarkConfig.use24HourClock)

        let nextJob = reloaded.createJob(clientName: "Lisa Park", createdAt: fixedDate)
        XCTAssertEqual(nextJob.reportNumber, "PS-2026-0003")
    }

    func testClientDeduplicationAndJobsForClient() throws {
        let store = LocalJobStore(baseDirectory: tempDir)
        let job1 = store.createJob(
            clientName: "Sarah Miller",
            clientPhone: "(555) 123-4567",
            clientAddress: "123 Oak St",
            trade: .cleaning
        )
        let job2 = store.createJob(
            clientName: "  sarah miller ",
            clientPhone: "5551234567",
            clientEmail: "sarah@example.com",
            trade: .cleaning
        )

        XCTAssertEqual(store.clients.count, 1)
        XCTAssertEqual(job1.clientId, job2.clientId)
        XCTAssertEqual(store.clients.first?.email, "sarah@example.com")
        XCTAssertEqual(store.jobs(forClientId: job1.clientId!).count, 2)
    }

    func testSearchAndStatusFiltering() {
        let store = LocalJobStore(baseDirectory: tempDir)
        var j1 = store.createJob(clientName: "Alice", clientAddress: "Pine Ave", trade: .cleaning, initialAreaTitle: "Kitchen")
        j1.status = .completed
        store.updateJob(j1)

        _ = store.createJob(clientName: "Bob", clientAddress: "Maple Rd", trade: .detailing, initialAreaTitle: "Driver Seat")

        XCTAssertEqual(store.searchJobs(query: "kitchen").count, 1)
        XCTAssertEqual(store.searchJobs(query: "", status: .completed).count, 1)
        XCTAssertEqual(store.searchJobs(query: "maple", status: .inProgress).count, 1)
        XCTAssertEqual(store.searchJobs(query: "maple", status: .completed).count, 0)
    }

    func testDeleteJobReturnsMediaFilenamesForCleanup() {
        let store = LocalJobStore(baseDirectory: tempDir)
        var job = store.createJob(clientName: "Test User")
        job.photoPairs = [
            PhotoPair(
                areaTitle: "Patio",
                before: CapturedPhotoMeta(filename: "before_1.jpg"),
                after: CapturedPhotoMeta(filename: "after_1.jpg")
            )
        ]
        job.clientSignatureFilename = "sig_1.png"
        store.updateJob(job)

        let removedFiles = store.deleteJob(id: job.id)
        XCTAssertEqual(Set(removedFiles), Set(["before_1.jpg", "after_1.jpg", "sig_1.png"]))
        XCTAssertTrue(store.jobs.isEmpty)
    }

    func testRevenueDashboardPresetsAndReviewTrigger() throws {
        let store = LocalJobStore(baseDirectory: tempDir)
        let now = Date()

        store.replacePresetsWithTradeDefaults(.detailing)
        XCTAssertFalse(store.servicePresets.isEmpty)
        XCTAssertEqual(store.brand.defaultTrade, .detailing)

        // Sample job must NOT pollute real earnings
        var sample = store.createJob(clientName: "Sample", isSample: true, createdAt: now)
        sample.status = .paid
        sample.lineItems = [InvoiceLineItem(title: "Demo", quantity: 1, unitPrice: Decimal(999))]
        store.updateJob(sample)

        var paidJob = store.createJob(clientName: "Alice", trade: .detailing, createdAt: now)
        paidJob.status = .paid
        paidJob.lineItems = [InvoiceLineItem(title: "Full Detail", quantity: 1, unitPrice: Decimal(220))]
        store.updateJob(paidJob)

        var unpaidJob = store.createJob(clientName: "Bob", trade: .detailing, createdAt: now)
        unpaidJob.status = .invoiced
        unpaidJob.lineItems = [InvoiceLineItem(title: "Wash", quantity: 1, unitPrice: Decimal(95))]
        store.updateJob(unpaidJob)

        let summary = store.dashboardSummary(referenceDate: now)
        XCTAssertEqual(summary.collectedThisMonth, Decimal(220))
        XCTAssertEqual(summary.pendingBalance, Decimal(95))
        XCTAssertEqual(summary.completedJobsCount, 2)
        XCTAssertEqual(summary.unpaidJobsCount, 1)

        // Review prompt fires exactly once on export #2
        XCTAssertFalse(store.recordSuccessfulExport())
        XCTAssertTrue(store.recordSuccessfulExport())
        XCTAssertFalse(store.recordSuccessfulExport())
        try store.save()

        // Backwards-compatible v1 decode
        let v1JSON = """
        {
          "jobs": [],
          "clients": [],
          "brand": { "companyName": "Old Co", "phone": "555", "email": "", "socialHandle": "", "paymentInstructions": "", "defaultCurrencyCode": "USD", "defaultTaxRatePercent": 0 },
          "watermarkConfig": { "showTimestamp": true, "showLocation": true, "showBeforeAfterBadge": true, "dateFormatStyle": "yyyy-MM-dd", "use24HourClock": true },
          "nextReportSequence": 5,
          "schemaVersion": 1
        }
        """.data(using: .utf8)!
        let v1Dir = tempDir.appendingPathComponent("v1", isDirectory: true)
        try FileManager.default.createDirectory(at: v1Dir, withIntermediateDirectories: true)
        try v1JSON.write(to: v1Dir.appendingPathComponent("store.json"))
        let legacyStore = LocalJobStore(baseDirectory: v1Dir)
        try legacyStore.load()
        XCTAssertEqual(legacyStore.brand.companyName, "Old Co")
        XCTAssertEqual(legacyStore.brand.googleReviewURL, "")
        XCTAssertEqual(legacyStore.brand.brandAccentHex, "#EA580C")
        XCTAssertFalse(legacyStore.hasCompletedOnboarding)
        XCTAssertFalse(legacyStore.servicePresets.isEmpty)

        // Backup export/import + client lifetime revenue
        store.brand.brandAccentHex = "#1D4ED8"
        let backupData = try store.exportBackupJSON()
        let restoredDir = tempDir.appendingPathComponent("restored", isDirectory: true)
        let restored = LocalJobStore(baseDirectory: restoredDir)
        try restored.importBackupJSON(backupData)
        XCTAssertEqual(restored.brand.brandAccentHex, "#1D4ED8")
        XCTAssertEqual(restored.jobs.count, store.jobs.count)
        if let cid = paidJob.clientId {
            XCTAssertEqual(restored.totalRevenue(forClientId: cid), Decimal(220))
        }
    }

    func testDuplicateJobForRepeatVisit() {
        let store = LocalJobStore(baseDirectory: tempDir)
        let firstDate = ISO8601DateFormatter().date(from: "2026-06-15T10:00:00Z")!
        let nextDate = ISO8601DateFormatter().date(from: "2026-07-15T10:00:00Z")!

        var source = store.createJob(
            clientName: "Sofía Morales",
            clientPhone: "555-0101",
            clientAddress: "400 Main St",
            trade: .cleaning,
            initialAreaTitle: "Kitchen & Oven",
            notes: "Use eco spray",
            createdAt: firstDate
        )
        source.status = .paid
        source.photoPairs = [
            PhotoPair(
                areaTitle: "Kitchen & Oven",
                note: "Old note",
                before: CapturedPhotoMeta(filename: "old_b.jpg"),
                after: CapturedPhotoMeta(filename: "old_a.jpg")
            ),
            PhotoPair(areaTitle: "Master Bath")
        ]
        source.lineItems = [InvoiceLineItem(title: "Bi-weekly Clean", quantity: 1, unitPrice: Decimal(160))]
        source.clientSignatureFilename = "old_sig.png"
        source.signedByName = "Sofía"
        source.signedAt = firstDate
        store.updateJob(source)

        let repeatJob = store.duplicateJobForRepeatVisit(from: source, createdAt: nextDate)
        XCTAssertNotEqual(repeatJob.id, source.id)
        XCTAssertEqual(repeatJob.reportNumber, "PS-2026-0002")
        XCTAssertEqual(repeatJob.clientId, source.clientId)
        XCTAssertEqual(repeatJob.status, .inProgress)
        XCTAssertFalse(repeatJob.isSample)
        XCTAssertEqual(repeatJob.photoPairs.count, 2)
        XCTAssertEqual(repeatJob.photoPairs[0].areaTitle, "Kitchen & Oven")
        XCTAssertNil(repeatJob.photoPairs[0].before)
        XCTAssertNil(repeatJob.photoPairs[0].after)
        XCTAssertEqual(repeatJob.photoPairs[0].note, "")
        XCTAssertEqual(repeatJob.lineItems.count, 1)
        XCTAssertEqual(repeatJob.lineItems[0].unitPrice, Decimal(160))
        XCTAssertNotEqual(repeatJob.lineItems[0].id, source.lineItems[0].id)
        XCTAssertNil(repeatJob.clientSignatureFilename)
        XCTAssertNil(repeatJob.signedByName)
        XCTAssertNil(repeatJob.signedAt)
        XCTAssertEqual(store.jobs.first?.id, repeatJob.id)
    }

    func testMissingAfterCount() {
        var job = Job(reportNumber: "PS-2026-0088", clientName: "Alex")
        job.photoPairs = [
            PhotoPair(areaTitle: "Kitchen", before: CapturedPhotoMeta(filename: "b1.jpg"), after: nil),
            PhotoPair(areaTitle: "Bath", before: CapturedPhotoMeta(filename: "b2.jpg"), after: CapturedPhotoMeta(filename: "a2.jpg")),
            PhotoPair(areaTitle: "Patio", before: nil, after: nil),
            PhotoPair(areaTitle: "Oven", before: CapturedPhotoMeta(filename: "b3.jpg"), after: nil)
        ]
        XCTAssertEqual(job.missingAfterCount, 2)
        XCTAssertEqual(job.completedPairCount, 1)
    }
}
