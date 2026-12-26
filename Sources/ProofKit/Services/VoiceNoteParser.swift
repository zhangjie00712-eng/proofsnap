import Foundation

public struct ParsedVoiceResult: Equatable, Sendable {
    public var cleanedNotes: String
    public var detectedItems: [InvoiceLineItem]
    public var detectedDurationHours: Decimal?
    public var detectedTotal: Decimal?

    public init(
        cleanedNotes: String,
        detectedItems: [InvoiceLineItem] = [],
        detectedDurationHours: Decimal? = nil,
        detectedTotal: Decimal? = nil
    ) {
        self.cleanedNotes = cleanedNotes
        self.detectedItems = detectedItems
        self.detectedDurationHours = detectedDurationHours
        self.detectedTotal = detectedTotal
    }
}

public enum VoiceNoteParser {
    private static let durationPattern = #"(\d+(?:[.,]\d+)?)\s*(?:hours?|hrs?|h|stunden?|std\.?|horas?|heures?)\b"#
    private static let prefixPricePattern = #"(?:[$€£])\s*((?:\d{1,3}(?:[.,]\d{3})+|\d{1,6})(?:[.,]\d{1,2})?)"#
    private static let suffixPricePattern = #"((?:\d{1,3}(?:[.,]\d{3})+|\d{1,6})(?:[.,]\d{1,2})?)\s*(?:[$€£]|dollars?|usd|bucks?|euros?|eur|d[oó]lares?|pounds?|gbp)\b"#
    private static let totalKeywordPattern = #"\b(?:total|gesamt|summe|sum|altogether|insgesamt|totale?)\b"#
    private static let clauseSplitPattern = #"(?:,(?!\d)|;|\band\b|\bund\b|\by\b|\bet\b|\bplus\b)"#

    public static func parse(_ transcript: String, defaultCurrency: String = "USD") -> ParsedVoiceResult {
        let cleaned = transcript
            .replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)

        guard !cleaned.isEmpty else {
            return ParsedVoiceResult(cleanedNotes: "")
        }

        let duration = extractDurationHours(from: cleaned)
        let clauses = splitClauses(cleaned)

        var items: [InvoiceLineItem] = []
        var explicitTotal: Decimal? = nil

        for clause in clauses {
            guard let match = extractFirstPrice(from: clause, defaultCurrency: defaultCurrency) else { continue }
            let amount = ExportFormatting.roundedCurrency(match.amount)
            let isTotalClause = clause.range(of: totalKeywordPattern, options: [.regularExpression, .caseInsensitive]) != nil

            let label = cleanItemTitle(clause: clause, removingRange: match.range)
            if isTotalClause && !items.isEmpty {
                explicitTotal = amount
                continue
            }

            if isTotalClause && label.isEmpty {
                explicitTotal = amount
                if items.isEmpty {
                    let descriptiveParts = clauses
                        .filter { extractFirstPrice(from: $0) == nil && !isDurationOnly($0) }
                        .map { $0.replacingOccurrences(of: durationPattern, with: " ", options: [.regularExpression, .caseInsensitive]).trimmingCharacters(in: .whitespacesAndNewlines) }
                        .filter { !$0.isEmpty }
                    let fallbackTitle: String
                    if let first = descriptiveParts.first {
                        let combined = descriptiveParts.joined(separator: " & ")
                        fallbackTitle = combined.prefix(1).uppercased() + combined.dropFirst()
                        _ = first
                    } else {
                        fallbackTitle = "Service"
                    }
                    items.append(InvoiceLineItem(title: fallbackTitle, quantity: 1, unitPrice: amount))
                }
                continue
            }

            let title = label.isEmpty ? "Service" : label
            items.append(InvoiceLineItem(title: title, quantity: 1, unitPrice: amount))
            if isTotalClause {
                explicitTotal = amount
            }
        }

        let computedTotal: Decimal?
        if let explicitTotal = explicitTotal {
            computedTotal = explicitTotal
        } else if !items.isEmpty {
            computedTotal = items.reduce(Decimal(0)) { $0 + $1.subtotal }
        } else {
            computedTotal = nil
        }

        return ParsedVoiceResult(
            cleanedNotes: cleaned,
            detectedItems: items,
            detectedDurationHours: duration,
            detectedTotal: computedTotal
        )
    }

    private static func splitClauses(_ text: String) -> [String] {
        guard let regex = try? NSRegularExpression(pattern: clauseSplitPattern, options: [.caseInsensitive]) else {
            return [text]
        }
        let ns = text as NSString
        let matches = regex.matches(in: text, range: NSRange(location: 0, length: ns.length))
        var results: [String] = []
        var cursor = 0
        for match in matches {
            let chunk = ns.substring(with: NSRange(location: cursor, length: match.range.location - cursor))
                .trimmingCharacters(in: .whitespacesAndNewlines)
            if !chunk.isEmpty {
                results.append(chunk)
            }
            cursor = match.range.location + match.range.length
        }
        let tail = ns.substring(from: cursor).trimmingCharacters(in: .whitespacesAndNewlines)
        if !tail.isEmpty {
            results.append(tail)
        }
        return results
    }

    private static func extractDurationHours(from text: String) -> Decimal? {
        guard let regex = try? NSRegularExpression(pattern: durationPattern, options: [.caseInsensitive]) else {
            return nil
        }
        let ns = text as NSString
        guard let match = regex.firstMatch(in: text, range: NSRange(location: 0, length: ns.length)),
              match.numberOfRanges > 1 else {
            return nil
        }
        let raw = ns.substring(with: match.range(at: 1))
        return parseDecimal(raw)
    }

    private static func isDurationOnly(_ text: String) -> Bool {
        let stripped = text
            .replacingOccurrences(of: durationPattern, with: "", options: [.regularExpression, .caseInsensitive])
            .trimmingCharacters(in: CharacterSet.whitespacesAndNewlines.union(CharacterSet(charactersIn: ".,;:")))
        return stripped.isEmpty
    }

    private static func extractFirstPrice(from text: String, defaultCurrency: String = "USD") -> (amount: Decimal, range: NSRange)? {
        let lower = text.lowercased()
        let isEuro = defaultCurrency.uppercased() == "EUR" || lower.contains("€") || lower.contains("euro") || lower.contains("eur")
        for pattern in [prefixPricePattern, suffixPricePattern] {
            guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) else {
                continue
            }
            let ns = text as NSString
            if let match = regex.firstMatch(in: text, range: NSRange(location: 0, length: ns.length)),
               match.numberOfRanges > 1 {
                let raw = ns.substring(with: match.range(at: 1))
                if let value = ExportFormatting.parseLocalizedDecimal(raw, preferEuropeanThousands: isEuro), value > 0 {
                    return (value, match.range)
                }
            }
        }
        return nil
    }

    private static func cleanItemTitle(clause: String, removingRange: NSRange) -> String {
        let ns = clause as NSString
        let mutable = NSMutableString(string: clause)
        if removingRange.location != NSNotFound && NSMaxRange(removingRange) <= ns.length {
            mutable.replaceCharacters(in: removingRange, with: " ")
        }
        var title = String(mutable)
        let fillerPatterns = [
            durationPattern,
            #"\b(?:total|charged|charge|billed|bill|for|für|para|pour|of|at|is|was|gesamt|summe|insgesamt|totale?)\b"#,
            #"\b(?:i|we|ich|wir|yo|je)\b"#
        ]
        for pattern in fillerPatterns {
            title = title.replacingOccurrences(of: pattern, with: " ", options: [.regularExpression, .caseInsensitive])
        }
        title = title
            .replacingOccurrences(of: #"[\-–—:]+"#, with: " ", options: .regularExpression)
            .replacingOccurrences(of: #"\s+"#, with: " ", options: .regularExpression)
            .trimmingCharacters(in: CharacterSet.whitespacesAndNewlines.union(CharacterSet(charactersIn: ".,;:")))

        guard let first = title.first else { return "" }
        return first.uppercased() + title.dropFirst()
    }

    private static func parseDecimal(_ raw: String) -> Decimal? {
        let normalized = raw.replacingOccurrences(of: ",", with: ".")
        return Decimal(string: normalized, locale: Locale(identifier: "en_US_POSIX"))
    }
}
