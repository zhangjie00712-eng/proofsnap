import Foundation

public enum ProFeature: String, CaseIterable, Identifiable, Sendable {
    case unlimitedJobs
    case customBrandLogo
    case invoiceAndSignature
    case animatedSliderVideo
    case voiceToInvoice
    case csvTaxExport

    public var id: String { rawValue }

    public var localizationKey: String {
        "paywall.feature.\(rawValue)"
    }

    public var headlineKey: String {
        "paywall.headline.\(rawValue)"
    }
}

public enum PaywallPolicy {
    /// Free tier lets pros send 3 real, clean, unwatermarked reports before paying.
    public static let freeJobLimit: Int = 3

    /// Never stamp spam/third-party ads onto free user PDF reports.
    public static let stampsAppAdWatermarkOnFreePDF: Bool = false

    public static func billableJobCount(in existingJobs: [Job]) -> Int {
        existingJobs.filter { !$0.isSample }.count
    }

    public static func canCreateJob(existingJobs: [Job], isPro: Bool) -> Bool {
        if isPro { return true }
        return billableJobCount(in: existingJobs) < freeJobLimit
    }

    public static func remainingFreeJobs(existingJobs: [Job], isPro: Bool) -> Int? {
        if isPro { return nil }
        return max(0, freeJobLimit - billableJobCount(in: existingJobs))
    }

    public static func isFeatureAllowed(_ feature: ProFeature, isPro: Bool) -> Bool {
        if isPro { return true }
        switch feature {
        case .unlimitedJobs,
             .customBrandLogo,
             .invoiceAndSignature,
             .animatedSliderVideo,
             .voiceToInvoice,
             .csvTaxExport:
            return false
        }
    }
}
