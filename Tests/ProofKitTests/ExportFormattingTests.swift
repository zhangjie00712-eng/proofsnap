import XCTest
@testable import ProofKit

final class ExportFormattingTests: XCTestCase {
    func testDecimalInvoiceRoundingWithoutFloatDrift() {
        let items = [
            InvoiceLineItem(title: "Deep Clean", quantity: Decimal(string: "1.5")!, unitPrice: Decimal(string: "33.33")!),
            InvoiceLineItem(title: "Oven", quantity: 1, unitPrice: Decimal(string: "45.10")!)
        ]
        // 1.5 * 33.33 = 49.995 -> rounded plain 2 decimals = 50.00
        // subtotal = 50.00 + 45.10 = 95.10
        // tax 8.25% of 95.10 = 7.84575 -> 7.85
        // total = 102.95
        let summary = ExportFormatting.calculateInvoice(items: items, taxRatePercent: Decimal(string: "8.25")!)
        XCTAssertEqual(summary.subtotal, Decimal(string: "95.10")!)
        XCTAssertEqual(summary.taxAmount, Decimal(string: "7.85")!)
        XCTAssertEqual(summary.total, Decimal(string: "102.95")!)
    }

    func testFormatCoordinatesAndMoney() {
        XCTAssertEqual(ExportFormatting.formatCoordinates(lat: 37.774929, lon: -122.419416), "37.77493, -122.41942")
        let usd = ExportFormatting.formatMoney(Decimal(string: "180.5")!, currencyCode: "USD", locale: Locale(identifier: "en_US"))
        XCTAssertTrue(usd.contains("180.50"))
        let eur = ExportFormatting.formatMoney(Decimal(string: "180.5")!, currencyCode: "EUR", locale: Locale(identifier: "de_DE"))
        XCTAssertTrue(eur.contains("180,50"))
    }

    func testShareMessageIncludesInvoiceAndPayment() {
        var job = Job(reportNumber: "PS-2026-0010", clientName: "Sarah")
        job.photoPairs = [PhotoPair(areaTitle: "Kitchen")]
        job.lineItems = [InvoiceLineItem(title: "Kitchen Deep Clean", quantity: 1, unitPrice: Decimal(180))]
        job.currencyCode = "USD"
        let brand = BrandProfile(companyName: "Sparkle Pros", paymentInstructions: "Zelle: 555-0100")

        let enMsg = ExportFormatting.buildClientShareMessage(job: job, brand: brand, locale: Locale(identifier: "en_US"))
        XCTAssertTrue(enMsg.contains("PS-2026-0010"))
        XCTAssertTrue(enMsg.contains("180.00"))
        XCTAssertTrue(enMsg.contains("Zelle: 555-0100"))
        XCTAssertTrue(enMsg.contains("Sparkle Pros"))

        let deMsg = ExportFormatting.buildClientShareMessage(job: job, brand: brand, locale: Locale(identifier: "de_DE"))
        XCTAssertTrue(deMsg.contains("Hallo Sarah"))
        XCTAssertTrue(deMsg.contains("Gesamtbetrag"))

        let esMsg = ExportFormatting.buildClientShareMessage(job: job, brand: brand, locale: Locale(identifier: "es_MX"))
        XCTAssertTrue(esMsg.contains("Hola Sarah"))
        XCTAssertTrue(esMsg.contains("Total a pagar"))

        let frMsg = ExportFormatting.buildClientShareMessage(job: job, brand: brand, locale: Locale(identifier: "fr_FR"))
        XCTAssertTrue(frMsg.contains("Bonjour Sarah"))
        XCTAssertTrue(frMsg.contains("Paiement"))
    }

    func testPaperSizePreferenceByLocale() {
        XCTAssertTrue(ExportFormatting.prefersLetterPaper(locale: Locale(identifier: "en_US")))
        XCTAssertTrue(ExportFormatting.prefersLetterPaper(locale: Locale(identifier: "es_MX")))
        XCTAssertFalse(ExportFormatting.prefersLetterPaper(locale: Locale(identifier: "de_DE")))
        XCTAssertFalse(ExportFormatting.prefersLetterPaper(locale: Locale(identifier: "fr_FR")))
    }

    func testGoogleReviewRequestMessage() {
        let job = Job(reportNumber: "PS-2026-0099", clientName: "Mark")
        let brand = BrandProfile(companyName: "Shine Pros", googleReviewURL: "https://g.page/r/shinepros/review")
        let en = ExportFormatting.buildGoogleReviewRequestMessage(job: job, brand: brand, locale: Locale(identifier: "en_US"))
        XCTAssertTrue(en.contains("https://g.page/r/shinepros/review") && en.contains("Shine Pros"))
        let de = ExportFormatting.buildGoogleReviewRequestMessage(job: job, brand: brand, locale: Locale(identifier: "de_DE"))
        XCTAssertTrue(de.contains("Google-Bewertung"))
        let es = ExportFormatting.buildGoogleReviewRequestMessage(job: job, brand: brand, locale: Locale(identifier: "es_MX"))
        XCTAssertTrue(es.contains("reseña rápida en Google"))
        let fr = ExportFormatting.buildGoogleReviewRequestMessage(job: job, brand: brand, locale: Locale(identifier: "fr_FR"))
        XCTAssertTrue(fr.contains("avis Google"))
    }
}
