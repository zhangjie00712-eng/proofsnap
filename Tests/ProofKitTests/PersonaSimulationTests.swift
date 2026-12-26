import XCTest
@testable import ProofKit

final class PersonaSimulationTests: XCTestCase {
    private var tempDir: URL!

    override func setUpWithError() throws {
        tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("ProofSnapPersonas-\(UUID().uuidString)", isDirectory: true)
    }

    override func tearDownWithError() throws {
        if let tempDir = tempDir, FileManager.default.fileExists(atPath: tempDir.path) {
            try? FileManager.default.removeItem(at: tempDir)
        }
    }

    func testPersona1_Maria_ES_MX_SoloCleaner_Houston() throws {
        let store = LocalJobStore(baseDirectory: tempDir.appendingPathComponent("p1"))
        store.replacePresetsWithTradeDefaults(.cleaning)
        store.brand.companyName = "Limpieza María"
        store.brand.googleReviewURL = "https://g.page/r/maria/review"

        let voice = VoiceNoteParser.parse("Limpieza de cocina 140 dólares y horno 45 dólares, 3 horas")
        XCTAssertEqual(voice.detectedItems.count, 2)
        XCTAssertEqual(voice.detectedTotal, Decimal(185))
        XCTAssertEqual(voice.detectedDurationHours, Decimal(3))

        var j1 = store.createJob(clientName: "Sofía Morales", clientPhone: "713-555-0101", trade: .cleaning)
        j1.lineItems = voice.detectedItems
        j1.status = .paid
        store.updateJob(j1)

        var j2 = store.createJob(clientName: "sofia morales", clientPhone: "+1 713 555 0101", trade: .cleaning)
        j2.lineItems = [InvoiceLineItem(title: "Baño", quantity: 1, unitPrice: 95)]
        j2.status = .invoiced
        store.updateJob(j2)

        XCTAssertEqual(store.clients.count, 1) // deduped across +1 format
        XCTAssertEqual(store.totalRevenue(forClientId: j1.clientId!), Decimal(280))
        XCTAssertTrue(ExportFormatting.prefersLetterPaper(locale: Locale(identifier: "es_MX")))
        let review = ExportFormatting.buildGoogleReviewRequestMessage(job: j1, brand: store.brand, locale: Locale(identifier: "es_MX"))
        XCTAssertTrue(review.contains("https://g.page/r/maria/review"))
    }

    func testPersona2_Mike_EN_US_AutoDetailer_Austin() throws {
        let store = LocalJobStore(baseDirectory: tempDir.appendingPathComponent("p2"))
        store.replacePresetsWithTradeDefaults(.detailing)
        store.brand.brandAccentHex = "#1D4ED8"

        let voice = VoiceNoteParser.parse("Full interior detail $165 and pet hair removal $45")
        XCTAssertEqual(voice.detectedItems.count, 2)
        XCTAssertEqual(voice.detectedTotal, Decimal(210))

        var job = store.createJob(clientName: "Mark Vance", clientPhone: "512-555-0199", trade: .detailing)
        job.lineItems = voice.detectedItems
        job.taxRatePercent = Decimal(string: "8.25")!
        let summary = ExportFormatting.calculateInvoice(items: job.lineItems, taxRatePercent: job.taxRatePercent)
        XCTAssertEqual(summary.subtotal, Decimal(210))
        XCTAssertEqual(summary.taxAmount, Decimal(string: "17.33")!)
        XCTAssertEqual(summary.total, Decimal(string: "227.33")!)
        XCTAssertFalse(PaywallPolicy.isFeatureAllowed(.animatedSliderVideo, isPro: false))
        XCTAssertTrue(PaywallPolicy.isFeatureAllowed(.animatedSliderVideo, isPro: true))
    }

    func testPersona3_Thomas_DE_Munich_EUR_Thousands() throws {
        let store = LocalJobStore(baseDirectory: tempDir.appendingPathComponent("p3"))
        store.brand.defaultCurrencyCode = "EUR"
        let parsed = ExportFormatting.parseLocalizedDecimal("1.250,50 €", preferEuropeanThousands: true)
        XCTAssertEqual(parsed, Decimal(string: "1250.50")!)

        let voice = VoiceNoteParser.parse("Fassadenreinigung 1.250,50 Euro, 6 Stunden", defaultCurrency: "EUR")
        XCTAssertEqual(voice.detectedTotal, Decimal(string: "1250.50")!)
        XCTAssertEqual(voice.detectedDurationHours, Decimal(6))

        XCTAssertFalse(ExportFormatting.prefersLetterPaper(locale: Locale(identifier: "de_DE")))
        let job = store.createJob(clientName: "Herr Weber", trade: .handyman)
        let msg = ExportFormatting.buildClientShareMessage(job: job, brand: store.brand, locale: Locale(identifier: "de_DE"))
        XCTAssertTrue(msg.contains("Hallo Herr Weber"))
    }

    func testPersona4_Claire_FR_Lyon_PhoneDedupe() throws {
        let store = LocalJobStore(baseDirectory: tempDir.appendingPathComponent("p4"))
        store.brand.defaultCurrencyCode = "EUR"

        let j1 = store.createJob(clientName: "Claire Martin", clientPhone: "+33 6 12 34 56 78", trade: .cleaning)
        let j2 = store.createJob(clientName: "claire martin", clientPhone: "06 12 34 56 78", trade: .cleaning)
        XCTAssertEqual(store.clients.count, 1)
        XCTAssertEqual(j1.clientId, j2.clientId)
        XCTAssertFalse(ExportFormatting.prefersLetterPaper(locale: Locale(identifier: "fr_FR")))
    }

    func testPersona5_Carlos_US_ThousandsCommaAndBackup() throws {
        let store = LocalJobStore(baseDirectory: tempDir.appendingPathComponent("p5"))
        XCTAssertEqual(ExportFormatting.parseLocalizedDecimal("$1,250.00"), Decimal(1250))
        let voice = VoiceNoteParser.parse("Deck restoration $1,250.00 and sealing $350", defaultCurrency: "USD")
        XCTAssertEqual(voice.detectedTotal, Decimal(1600))

        var j = store.createJob(clientName: "Elena Cruz", trade: .landscaping)
        j.lineItems = voice.detectedItems
        j.status = .paid
        store.updateJob(j)
        let backup = try store.exportBackupJSON()

        let restored = LocalJobStore(baseDirectory: tempDir.appendingPathComponent("p5_restored"))
        try restored.importBackupJSON(backup)
        XCTAssertEqual(restored.jobs.count, 1)
        XCTAssertEqual(restored.dashboardSummary().collectedThisMonth, Decimal(1600))
    }

    func testPersona6_Dave_FreeLimitAndMediaCleanup() {
        let store = LocalJobStore(baseDirectory: tempDir.appendingPathComponent("p6"))
        let sample = store.createJob(clientName: "Demo", isSample: true)
        _ = store.createJob(clientName: "C1")
        _ = store.createJob(clientName: "C2")
        XCTAssertTrue(PaywallPolicy.canCreateJob(existingJobs: store.jobs, isPro: false))
        let c3 = store.createJob(clientName: "C3")
        XCTAssertFalse(PaywallPolicy.canCreateJob(existingJobs: store.jobs, isPro: false))
        XCTAssertEqual(PaywallPolicy.billableJobCount(in: store.jobs), 3)
        XCTAssertNotEqual(sample.reportNumber, c3.reportNumber)

        // Negative tax safely clamped to 0
        let inv = ExportFormatting.calculateInvoice(
            items: [InvoiceLineItem(title: "Repair", quantity: 2, unitPrice: 75)],
            taxRatePercent: Decimal(-5)
        )
        XCTAssertEqual(inv.taxAmount, Decimal(0))
        XCTAssertEqual(inv.total, Decimal(150))
    }

    func testPersona7_Hannah_UK_GBP_AndSampleIsolation() {
        let store = LocalJobStore(baseDirectory: tempDir.appendingPathComponent("p7"))
        store.brand.defaultCurrencyCode = "GBP"
        let voice = VoiceNoteParser.parse("End of tenancy clean £260", defaultCurrency: "GBP")
        XCTAssertEqual(voice.detectedTotal, Decimal(260))

        var s = store.createJob(clientName: "Sample", isSample: true)
        s.status = .paid
        s.lineItems = [InvoiceLineItem(title: "Demo", quantity: 1, unitPrice: 999)]
        store.updateJob(s)
        XCTAssertEqual(store.dashboardSummary().collectedThisMonth, Decimal(0))
        XCTAssertFalse(ExportFormatting.prefersLetterPaper(locale: Locale(identifier: "en_GB")))
    }

    func testPersona8_Alex_Unicode_CorruptBackup_ReviewGuard() throws {
        let store = LocalJobStore(baseDirectory: tempDir.appendingPathComponent("p8"))
        let j = store.createJob(clientName: "Müller & José 🌸", clientAddress: "Münchenstraße 12", notes: String(repeating: "Verified spotless work. ", count: 15))
        XCTAssertEqual(store.searchJobs(query: "müller").count, 1)
        XCTAssertTrue(j.notes.count > 300)

        XCTAssertThrowsError(try store.importBackupJSON("not-json".data(using: .utf8)!))
        XCTAssertEqual(store.jobs.count, 1) // unchanged on corrupt restore

        XCTAssertFalse(store.recordSuccessfulExport())
        XCTAssertTrue(store.recordSuccessfulExport())
        XCTAssertFalse(store.recordSuccessfulExport())
    }
}
