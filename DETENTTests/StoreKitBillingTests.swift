import XCTest
import StoreKit
import StoreKitTest
@testable import DETENT

@MainActor
final class StoreKitBillingTests: XCTestCase {
    private var session: SKTestSession!
    private var billing: StoreKitBillingManager!

    override func setUp() async throws {
        session = try SKTestSession(configurationFileNamed: "Detent")
        session.resetToDefaultState()
        session?.clearTransactions()
        session.disableDialogs = true
        billing = StoreKitBillingManager(appGroupStore: AppGroupStore(suiteName: "test.storekit.\(UUID().uuidString)"))
    }

    override func tearDown() async throws {
        billing?.stopObserving()
        session?.clearTransactions()
        session = nil
        billing = nil
    }

    func testLoadsAllThreeProductsFromLocalStoreKitConfig() async throws {
        await billing.loadProducts()
        XCTAssertEqual(billing.productsByID.count, 3)
        XCTAssertNotNil(billing.productsByID[AppConstants.ProductID.annual])
        XCTAssertNotNil(billing.productsByID[AppConstants.ProductID.monthly])
        XCTAssertNotNil(billing.productsByID[AppConstants.ProductID.lifetime])
        XCTAssertEqual(billing.entitlementState, .free)
    }

    func testPurchaseAnnualSubscriptionWithSevenDayFreeTrialGrantsPro() async throws {
        await billing.loadProducts()
        let outcome = await billing.purchase(productID: AppConstants.ProductID.annual)
        XCTAssertEqual(outcome, .purchased)
        XCTAssertTrue(billing.entitlementState.isPro)
        if case .proSubscription(let pid, _, let isInTrial) = billing.entitlementState {
            XCTAssertEqual(pid, AppConstants.ProductID.annual)
            XCTAssertTrue(isInTrial)
        } else {
            XCTFail("Expected .proSubscription with introductory trial")
        }
    }

    func testPurchaseFoundingLifetimeGrantsPermanentLifetimePro() async throws {
        await billing.loadProducts()
        let outcome = await billing.purchase(productID: AppConstants.ProductID.lifetime)
        XCTAssertEqual(outcome, .purchased)
        XCTAssertEqual(billing.entitlementState, .proLifetime)
    }

    func testPurchaseMonthlyGrantsProSubscription() async throws {
        await billing.loadProducts()
        let outcome = await billing.purchase(productID: AppConstants.ProductID.monthly)
        XCTAssertEqual(outcome, .purchased)
        XCTAssertTrue(billing.entitlementState.isPro)
    }

    func testLifetimeTakesPriorityOverActiveSubscription() async throws {
        await billing.loadProducts()
        _ = await billing.purchase(productID: AppConstants.ProductID.monthly)
        _ = await billing.purchase(productID: AppConstants.ProductID.lifetime)
        XCTAssertEqual(billing.entitlementState, .proLifetime)
    }

    func testRestorePurchasesRestoresExistingTransactionInFreshManager() async throws {
        _ = try await session.buyProduct(identifier: AppConstants.ProductID.lifetime)
        let freshManager = StoreKitBillingManager(appGroupStore: AppGroupStore(suiteName: "test.restore.\(UUID().uuidString)"))
        defer { freshManager.stopObserving() }
        await freshManager.loadProducts()
        let restored = await freshManager.restorePurchases()
        XCTAssertTrue(restored)
        XCTAssertEqual(freshManager.entitlementState, .proLifetime)
    }

    func testRevokedTransactionDropsEntitlementBackToFree() async throws {
        await billing.loadProducts()
        _ = await billing.purchase(productID: AppConstants.ProductID.lifetime)
        XCTAssertEqual(billing.entitlementState, .proLifetime)
        for tx in session.allTransactions() {
            try session.refundTransaction(identifier: tx.identifier)
        }
        let deadline = ContinuousClock.now.advanced(by: .seconds(8))
        repeat {
            await billing.refreshEntitlements()
            if billing.entitlementState == .free { break }
            await Task.yield()
        } while ContinuousClock.now < deadline
        XCTAssertEqual(billing.entitlementState, .free)
    }

    func testSimulatedPurchaseFailureReturnsCleanErrorWithoutCrashing() async throws {
        try await session.setSimulatedError(.generic(.unknown), forAPI: .purchase)
        await billing.loadProducts()
        let outcome = await billing.purchase(productID: AppConstants.ProductID.annual)
        if case .failed = outcome {
            XCTAssertFalse(billing.entitlementState.isPro)
        } else {
            XCTFail("Expected clean .failed outcome for simulated purchase error")
        }
    }
}
