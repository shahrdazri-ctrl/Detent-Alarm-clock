import Observation
import Foundation
import StoreKit
import OSLog

enum PurchaseOutcome: Sendable, Equatable {
    case purchased
    case cancelled
    case pending
    case failed(String)
}

@MainActor
@Observable
final class StoreKitBillingManager: BillingProviderProtocol {
    private(set) var productsByID: [String: Product] = [:]
    private(set) var entitlementState: ProEntitlementState = .free
    private(set) var isAnnualTrialEligible: Bool = true
    private(set) var isLoadingProducts: Bool = false
    private(set) var lastErrorMessage: String?

    private let appGroupStore: AppGroupStore
    private let logger = Logger(subsystem: AppConstants.mainBundleID, category: "StoreKitBilling")
    private var updatesTask: Task<Void, Never>?

    init(appGroupStore: AppGroupStore = .shared) {
        self.appGroupStore = appGroupStore
        if appGroupStore.loadCachedProEntitlement() {
            // Instant zero-flash offline optimism; immediately verified against StoreKit Transaction.currentEntitlements
            self.entitlementState = .proSubscription(productID: AppConstants.ProductID.annual, expirationDate: nil, isInTrial: false)
        }
        startObservingTransactions()
    }

    func stopObserving() {
        updatesTask?.cancel()
        updatesTask = nil
    }

    private func startObservingTransactions() {
        updatesTask?.cancel()
        updatesTask = Task { [weak self] in
            for await verificationResult in Transaction.updates {
                guard let self else { return }
                if case .verified(let tx) = verificationResult {
                    await tx.finish()
                    await self.refreshEntitlements()
                }
            }
        }
    }

    func loadProducts() async {
        isLoadingProducts = true
        defer { isLoadingProducts = false }
        do {
            let loaded = try await Product.products(for: AppConstants.ProductID.all)
            var mapped: [String: Product] = [:]
            for product in loaded {
                mapped[product.id] = product
            }
            self.productsByID = mapped
            if let annual = mapped[AppConstants.ProductID.annual], let sub = annual.subscription {
                self.isAnnualTrialEligible = await sub.isEligibleForIntroOffer
            }
            await refreshEntitlements()
        } catch {
            logger.error("Failed to load StoreKit products: \(error.localizedDescription, privacy: .public)")
            lastErrorMessage = error.localizedDescription
        }
    }

    func refreshEntitlements() async {
        var resolved: ProEntitlementState = .free
        let now = Date()

        // Primary Source of Truth: Transaction.currentEntitlements (avoids empty Status.all Apple edge case)
        for await result in Transaction.currentEntitlements {
            guard case .verified(let tx) = result else { continue }
            if tx.revocationDate != nil { continue }
            if let exp = tx.expirationDate, exp < now { continue }

            if tx.productID == AppConstants.ProductID.lifetime {
                resolved = .proLifetime
                break
            } else if tx.productID == AppConstants.ProductID.annual || tx.productID == AppConstants.ProductID.monthly {
                let isTrial = tx.offer?.type == .introductory
                resolved = .proSubscription(productID: tx.productID, expirationDate: tx.expirationDate, isInTrial: isTrial)
            }
        }

        self.entitlementState = resolved
        appGroupStore.saveCachedProEntitlement(resolved.isPro)
    }

    func purchase(productID: String) async -> PurchaseOutcome {
        if productsByID[productID] == nil {
            await loadProducts()
        }
        guard let product = productsByID[productID] else {
            return .failed("Product unavailable. Please check your connection and try again.")
        }
        do {
            let result = try await product.purchase()
            switch result {
            case .success(let verification):
                switch verification {
                case .verified(let transaction):
                    await transaction.finish()
                    await refreshEntitlements()
                    return .purchased
                case .unverified(_, let error):
                    return .failed("Could not verify purchase: \(error.localizedDescription)")
                }
            case .userCancelled:
                return .cancelled
            case .pending:
                return .pending
            @unknown default:
                return .failed("Unexpected StoreKit purchase result.")
            }
        } catch {
            logger.error("StoreKit purchase error: \(error.localizedDescription, privacy: .public)")
            return .failed(error.localizedDescription)
        }
    }

    func restorePurchases() async -> Bool {
        do {
            try await AppStore.sync()
            await refreshEntitlements()
            return entitlementState.isPro
        } catch {
            logger.error("StoreKit restore error: \(error.localizedDescription, privacy: .public)")
            lastErrorMessage = error.localizedDescription
            return false
        }
    }
}
