import Foundation

public struct InvoiceSummary: Equatable, Sendable {
    public let subtotal: Decimal
    public let taxAmount: Decimal
    public let total: Decimal

    public init(subtotal: Decimal, taxAmount: Decimal, total: Decimal) {
        self.subtotal = subtotal
        self.taxAmount = taxAmount
        self.total = total
    }
}

public enum ExportFormatting {
    public static func roundedCurrency(_ value: Decimal) -> Decimal {
        var source = value
        var result = Decimal()
        NSDecimalRound(&result, &source, 2, .plain)
        return result
    }

    /// Parses user-entered or dictated currency/quantity strings across EN/DE/ES/FR locales.
    /// Handles "1,250.00", "1.250,50", "180,50", "$1,250", "2.5", etc.
    public static func parseLocalizedDecimal(
        _ raw: String,
        preferEuropeanThousands: Bool = false
    ) -> Decimal? {
        let stripped = raw
            .replacingOccurrences(of: "\u{00A0}", with: "")
            .replacingOccurrences(of: "$", with: "")
            .replacingOccurrences(of: "€", with: "")
            .replacingOccurrences(of: "£", with: "")
            .replacingOccurrences(of: " ", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)

        guard !stripped.isEmpty else { return nil }

        let hasComma = stripped.contains(",")
        let hasDot = stripped.contains(".")
        var normalized = stripped

        if hasComma && hasDot {
            // Last separator is the decimal point
            let lastComma = stripped.lastIndex(of: ",")!
            let lastDot = stripped.lastIndex(of: ".")!
            if lastComma > lastDot {
                normalized = stripped
                    .replacingOccurrences(of: ".", with: "")
                    .replacingOccurrences(of: ",", with: ".")
            } else {
                normalized = stripped.replacingOccurrences(of: ",", with: "")
            }
        } else if hasComma {
            let parts = stripped.components(separatedBy: ",")
            if parts.count > 2 {
                normalized = stripped.replacingOccurrences(of: ",", with: "")
            } else if parts.count == 2 {
                let frac = parts[1]
                if frac.count == 3 && !preferEuropeanThousands {
                    normalized = parts.joined()
                } else {
                    normalized = "\(parts[0]).\(frac)"
                }
            }
        } else if hasDot {
            let parts = stripped.components(separatedBy: ".")
            if parts.count > 2 {
                normalized = parts.joined()
            } else if parts.count == 2 && preferEuropeanThousands && parts[1].count == 3 {
                normalized = parts.joined()
            }
        }

        return Decimal(string: normalized, locale: Locale(identifier: "en_US_POSIX"))
    }

    public static func calculateInvoice(items: [InvoiceLineItem], taxRatePercent: Decimal) -> InvoiceSummary {
        let subtotal = roundedCurrency(
            items.reduce(Decimal(0)) { partial, item in
                partial + item.subtotal
            }
        )
        let safeTaxRate = max(Decimal(0), taxRatePercent)
        let rawTax = subtotal * safeTaxRate / Decimal(100)
        let taxAmount = roundedCurrency(rawTax)
        let total = roundedCurrency(subtotal + taxAmount)
        return InvoiceSummary(subtotal: subtotal, taxAmount: taxAmount, total: total)
    }

    public static func formatMoney(
        _ amount: Decimal,
        currencyCode: String,
        locale: Locale = .current
    ) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = currencyCode
        formatter.locale = locale
        formatter.minimumFractionDigits = 2
        formatter.maximumFractionDigits = 2
        let rounded = roundedCurrency(amount)
        return formatter.string(from: NSDecimalNumber(decimal: rounded)) ?? "\(currencyCode) \(rounded)"
    }

    public static func formatCoordinates(lat: Double, lon: Double) -> String {
        String(format: "%.5f, %.5f", locale: Locale(identifier: "en_US_POSIX"), lat, lon)
    }

    public static func prefersLetterPaper(locale: Locale = .current) -> Bool {
        let region = locale.region?.identifier.uppercased() ?? "US"
        return ["US", "CA", "MX", "PH", "CL", "CO"].contains(region)
    }

    public static func buildClientShareMessage(
        job: Job,
        brand: BrandProfile,
        locale: Locale = .current
    ) -> String {
        let lang = locale.language.languageCode?.identifier ?? "en"
        let company = brand.companyName.trimmingCharacters(in: .whitespacesAndNewlines)
        let hasInvoice = !job.lineItems.isEmpty
        let invoice = calculateInvoice(items: job.lineItems, taxRatePercent: job.taxRatePercent)
        let totalString = formatMoney(invoice.total, currencyCode: job.currencyCode, locale: locale)
        let payment = brand.paymentInstructions.trimmingCharacters(in: .whitespacesAndNewlines)
        let pairCount = job.photoPairs.count

        var lines: [String] = []
        switch lang {
        case "de":
            lines.append("Hallo \(job.clientName),")
            lines.append("hier ist Ihr Vorher/Nachher-Bericht (\(job.reportNumber)) mit \(pairCount) dokumentierten Bereich(en).")
            if hasInvoice {
                lines.append("Gesamtbetrag: \(totalString)")
            }
            if !payment.isEmpty && hasInvoice {
                lines.append("Zahlung: \(payment)")
            }
            lines.append("Vielen Dank!" + (company.isEmpty ? "" : " – \(company)"))
        case "es":
            lines.append("Hola \(job.clientName),")
            lines.append("aquí tienes tu reporte de fotos antes/después (\(job.reportNumber)) con \(pairCount) área(s).")
            if hasInvoice {
                lines.append("Total a pagar: \(totalString)")
            }
            if !payment.isEmpty && hasInvoice {
                lines.append("Pago: \(payment)")
            }
            lines.append("¡Gracias!" + (company.isEmpty ? "" : " – \(company)"))
        case "fr":
            lines.append("Bonjour \(job.clientName),")
            lines.append("voici votre rapport photo avant/après (\(job.reportNumber)) avec \(pairCount) zone(s).")
            if hasInvoice {
                lines.append("Total : \(totalString)")
            }
            if !payment.isEmpty && hasInvoice {
                lines.append("Paiement : \(payment)")
            }
            lines.append("Merci !" + (company.isEmpty ? "" : " – \(company)"))
        default:
            lines.append("Hi \(job.clientName),")
            lines.append("here is your Before & After photo report (\(job.reportNumber)) with \(pairCount) documented area(s).")
            if hasInvoice {
                lines.append("Total due: \(totalString)")
            }
            if !payment.isEmpty && hasInvoice {
                lines.append("Payment: \(payment)")
            }
            lines.append("Thank you!" + (company.isEmpty ? "" : " – \(company)"))
        }

        return lines.joined(separator: "\n")
    }

    public static func buildGoogleReviewRequestMessage(
        job: Job,
        brand: BrandProfile,
        locale: Locale = .current
    ) -> String {
        let lang = locale.language.languageCode?.identifier ?? "en"
        let company = brand.companyName.trimmingCharacters(in: .whitespacesAndNewlines)
        let reviewURL = brand.googleReviewURL.trimmingCharacters(in: .whitespacesAndNewlines)
        let signoff = company.isEmpty ? "" : " – \(company)"

        var lines: [String] = []
        switch lang {
        case "de":
            lines.append("Hallo \(job.clientName),")
            lines.append("vielen Dank für Ihren Auftrag! Wenn Sie mit dem Ergebnis zufrieden sind, hilft uns eine kurze Google-Bewertung sehr:")
            if !reviewURL.isEmpty { lines.append(reviewURL) }
            lines.append("Herzlichen Dank!\(signoff)")
        case "es":
            lines.append("Hola \(job.clientName),")
            lines.append("¡muchas gracias por tu confianza! Si quedaste feliz con el resultado, una reseña rápida en Google nos ayuda muchísimo:")
            if !reviewURL.isEmpty { lines.append(reviewURL) }
            lines.append("¡Gracias!\(signoff)")
        case "fr":
            lines.append("Bonjour \(job.clientName),")
            lines.append("merci pour votre confiance ! Si le résultat vous plaît, un rapide avis Google nous aide énormément :")
            if !reviewURL.isEmpty { lines.append(reviewURL) }
            lines.append("Merci beaucoup !\(signoff)")
        default:
            lines.append("Hi \(job.clientName),")
            lines.append("thank you for choosing us! If you're happy with how everything turned out, a quick Google review means a ton to our small business:")
            if !reviewURL.isEmpty { lines.append(reviewURL) }
            lines.append("Thanks again!\(signoff)")
        }
        return lines.joined(separator: "\n")
    }
}
