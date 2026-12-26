import XCTest
@testable import ProofKit

final class VoiceNoteParserTests: XCTestCase {
    func testEnglishSingleItemWithDurationAndTotal() {
        let input = "Deep cleaned kitchen and oven for Sarah, 2.5 hours, total $180"
        let result = VoiceNoteParser.parse(input)

        XCTAssertEqual(result.detectedDurationHours, Decimal(string: "2.5"))
        XCTAssertEqual(result.detectedTotal, Decimal(180))
        XCTAssertEqual(result.detectedItems.count, 1)
        XCTAssertEqual(result.detectedItems.first?.unitPrice, Decimal(180))
    }

    func testEnglishMultiItemSplit() {
        let input = "Exterior wash $120 and interior detail $95.50"
        let result = VoiceNoteParser.parse(input)

        XCTAssertEqual(result.detectedItems.count, 2)
        XCTAssertEqual(result.detectedItems[0].unitPrice, Decimal(120))
        XCTAssertEqual(result.detectedItems[1].unitPrice, Decimal(string: "95.50"))
        XCTAssertEqual(result.detectedTotal, Decimal(string: "215.50"))
    }

    func testGermanTranscript() {
        let input = "Küche gründlich gereinigt, 2 Stunden, 180 Euro"
        let result = VoiceNoteParser.parse(input, defaultCurrency: "EUR")

        XCTAssertEqual(result.detectedDurationHours, Decimal(2))
        XCTAssertEqual(result.detectedTotal, Decimal(180))
        XCTAssertEqual(result.detectedItems.first?.unitPrice, Decimal(180))
    }

    func testSpanishTranscript() {
        let input = "Lavado de alfombra 85 dólares y limpieza de patio 60 dólares, 3 horas"
        let result = VoiceNoteParser.parse(input, defaultCurrency: "USD")

        XCTAssertEqual(result.detectedDurationHours, Decimal(3))
        XCTAssertEqual(result.detectedItems.count, 2)
        XCTAssertEqual(result.detectedTotal, Decimal(145))
    }

    func testFrenchTranscript() {
        let input = "Nettoyage complet du salon, 2 heures, 140 euros"
        let result = VoiceNoteParser.parse(input, defaultCurrency: "EUR")

        XCTAssertEqual(result.detectedDurationHours, Decimal(2))
        XCTAssertEqual(result.detectedTotal, Decimal(140))
    }

    func testNoPriceReturnsPlainNotes() {
        let input = "Trimmed front hedge and hauled away three bags of leaves"
        let result = VoiceNoteParser.parse(input)

        XCTAssertEqual(result.cleanedNotes, input)
        XCTAssertTrue(result.detectedItems.isEmpty)
        XCTAssertNil(result.detectedTotal)
        XCTAssertNil(result.detectedDurationHours)
    }
}
