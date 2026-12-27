import Foundation
import StoreKit

@MainActor
final class StoreKitManager: ObservableObject {
    static let monthlyID = "io.github.zhangjie00712.snapafter.pro.monthly"
    static let annualID = "io.github.zhangjie00712.snapafter.pro.annual"
    static let lifetimeID = "io.github.zhangjie00712.snapafter.pro.lifetime"
    static let allProductIDs = [monthlyID, annualID, lifetimeID]

    @Published var products: [Product] = []
    @Published var isPurchasing: Bool = false
    @Published var statusMessage: String? = nil
    @Published var isProEntitled: Bool = false
    @Published var isEligibleForAnnualTrial: Bool = true

    private var updatesTask: Task<Void, Never>? = nil
    private var onEntitlementChanged: ((Bool) -> Void)? = nil

    deinit {
        updatesTask?.cancel()
    }

    func bootstrap(onEntitlementChanged: @escaping (Bool) -> Void) async {
        self.onEntitlementChanged = onEntitlementChanged
        startTransactionListener()
        await loadProducts()
        await refreshEntitlements()
    }

    func loadProducts() async {
        do {
            let loaded = try await Product.products(for: Self.allProductIDs)
            self.products = loaded.sorted { a, b in
                Self.sortOrder(a.id) < Self.sortOrder(b.id)
            }
            if let annual = product(for: Self.annualID) {
                if let sub = annual.subscription {
                    self.isEligibleForAnnualTrial = await sub.isEligibleForIntroOffer
                } else {
                    self.isEligibleForAnnualTrial = false
                }
            }
        } catch {
            // Products can still show fallback localized copy when offline.
            self.statusMessage = nil
        }
    }

    func product(for id: String) -> Product? {
        products.first { $0.id == id }
    }

    func displayPrice(for id: String, fallback: String) -> String {
        product(for: id)?.displayPrice ?? fallback
    }

    func monthlyEquivalentPrice(for id: String, fallback: String) -> String {
        guard let prod = product(for: id) else { return fallback }
        let perMonth = ExportFormatting.roundedCurrency(prod.price / Decimal(12))
        return perMonth.formatted(prod.priceFormatStyle)
    }

    func purchase(productID: String) async -> Bool {
        guard let product = product(for: productID) else {
            await loadProducts()
            guard let retried = product(for: productID) else {
                statusMessage = L10n.tr("paywall.storeUnavailable")
                return false
            }
            return await executePurchase(retried)
        }
        return await executePurchase(product)
    }

    private func executePurchase(_ product: Product) async -> Bool {
        isPurchasing = true
        statusMessage = nil
        defer { isPurchasing = false }

        do {
            let result = try await product.purchase()
            switch result {
            case .success(let verification):
                let transaction = try checkVerified(verification)
                await transaction.finish()
                await refreshEntitlements()
                if isProEntitled && product.id == Self.annualID && isEligibleForAnnualTrial {
                    let price = product.displayPrice
                    Task {
                        await ReminderNotificationService.scheduleTrialDay5Reminder(annualPrice: price)
                    }
                }
                return isProEntitled
            case .pending:
                statusMessage = L10n.tr("paywall.purchasePending")
                return false
            case .userCancelled:
                return false
            @unknown default:
                return false
            }
        } catch {
            statusMessage = error.localizedDescription
            return false
        }
    }

    func restorePurchases() async {
        isPurchasing = true
        statusMessage = nil
        defer { isPurchasing = false }

        do {
            try await AppStore.sync()
            await refreshEntitlements()
            statusMessage = isProEntitled
                ? L10n.tr("paywall.restoredSuccess")
                : L10n.tr("paywall.restoredNone")
        } catch {
            statusMessage = error.localizedDescription
        }
    }

    func refreshEntitlements() async {
        var active = false
        for await result in Transaction.currentEntitlements {
            if case .verified(let transaction) = result,
               Self.allProductIDs.contains(transaction.productID),
               transaction.revocationDate == nil {
                active = true
                break
            }
        }
        setEntitled(active)
    }

    #if DEBUG
    func setDebugPro(_ enabled: Bool) {
        setEntitled(enabled)
    }
    #endif

    private func setEntitled(_ entitled: Bool) {
        isProEntitled = entitled
        onEntitlementChanged?(entitled)
    }

    private func startTransactionListener() {
        updatesTask?.cancel()
        updatesTask = Task.detached(priority: .background) { [weak self] in
            for await result in Transaction.updates {
                guard let self = self else { return }
                if case .verified(let transaction) = result {
                    await transaction.finish()
                    await self.refreshEntitlements()
                }
            }
        }
    }

    private func checkVerified<T>(_ result: VerificationResult<T>) throws -> T {
        switch result {
        case .unverified(_, let error):
            throw error
        case .verified(let safe):
            return safe
        }
    }

    private static func sortOrder(_ id: String) -> Int {
        switch id {
        case annualID: return 0
        case monthlyID: return 1
        case lifetimeID: return 2
        default: return 9
        }
    }
}
