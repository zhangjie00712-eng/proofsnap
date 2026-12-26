import XCTest

final class LocalizationParityTests: XCTestCase {
    private let languages = ["en", "de", "es", "fr"]

    func testAllLanguagesHaveIdenticalKeysAndSpecifiers() throws {
        let packageRoot = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent() // ProofKitTests
            .deletingLastPathComponent() // Tests
            .deletingLastPathComponent() // ProofSnap root

        let resourcesDir = packageRoot
            .appendingPathComponent("ProofSnapApp")
            .appendingPathComponent("Resources")

        var tables: [String: [String: String]] = [:]
        for lang in languages {
            let fileURL = resourcesDir
                .appendingPathComponent("\(lang).lproj")
                .appendingPathComponent("Localizable.strings")
            XCTAssertTrue(FileManager.default.fileExists(atPath: fileURL.path), "Missing \(fileURL.path)")

            let data = try Data(contentsOf: fileURL)
            let plist = try PropertyListSerialization.propertyList(from: data, format: nil)
            guard let dict = plist as? [String: String] else {
                XCTFail("Failed to parse \(fileURL.path) as [String: String]")
                return
            }
            tables[lang] = dict
        }

        guard let enTable = tables["en"], !enTable.isEmpty else {
            XCTFail("English localization table must not be empty")
            return
        }
        let enKeys = Set(enTable.keys)

        for lang in languages {
            guard let table = tables[lang] else { continue }
            let keys = Set(table.keys)
            let missing = enKeys.subtracting(keys).sorted()
            let extra = keys.subtracting(enKeys).sorted()
            XCTAssertTrue(missing.isEmpty, "[\(lang)] Missing keys: \(missing)")
            XCTAssertTrue(extra.isEmpty, "[\(lang)] Extra keys: \(extra)")

            for (key, value) in table {
                XCTAssertFalse(value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, "[\(lang)] Empty value for key: \(key)")
                if let enVal = enTable[key] {
                    XCTAssertEqual(
                        formatSpecifiers(in: value),
                        formatSpecifiers(in: enVal),
                        "[\(lang)] Format specifier mismatch for key '\(key)': '\(value)' vs '\(enVal)'"
                    )
                }
            }
        }
    }

    private func formatSpecifiers(in text: String) -> [String] {
        let pattern = #"%(?:\d+\$)?[@dDuUxXfFeEgGcCsSp]|%lld|%ld|%llu"#
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return [] }
        let ns = text as NSString
        return regex.matches(in: text, range: NSRange(location: 0, length: ns.length))
            .map { ns.substring(with: $0.range) }
            .sorted()
    }
}
