import StoreKit
import Foundation

enum ProEntitlementState: Sendable, Equatable {
    case free, proLifetime
    case proSubscription(productID: String, expirationDate: Date?, isInTrial: Bool)
    var isPro: Bool { self != .free }
}

@MainActor protocol BillingProviderProtocol: AnyObject {
    var productsByID: [String: Product] { get }
    var entitlementState: ProEntitlementState { get }
    func loadProducts() async
    func refreshEntitlements() async
    func purchase(productID: String) async -> PurchaseOutcome
    func restorePurchases() async -> Bool
}
