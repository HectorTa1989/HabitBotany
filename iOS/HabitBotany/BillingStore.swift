import Foundation
import Combine
import RevenueCat
import HabitBotanyCore

/// Identifiers that must match the RevenueCat dashboard.
enum RevenueCatConfig {
    /// Granted by the monthly, yearly and lifetime products in the current offering.
    static let proEntitlement = "habitbotany_pro"
}

/// The app's single source of truth for purchases. RevenueCat is configured once, at launch.
/// Every CustomerInfo change (purchase, restore, renewal, expiry, refund, another device) arrives
/// through `customerInfoStream`, so `pro` and the seed entitlements are always current.
@MainActor
final class BillingStore: ObservableObject {
    @Published private(set) var pro = false
    @Published private(set) var entitlements: Set<String> = []
    @Published private(set) var customerInfo: CustomerInfo?
    @Published private(set) var offerings: Offerings?
    @Published private(set) var busy = false
    @Published var message: String?
    let configured: Bool
    /// True when running against RevenueCat's Test Store (Debug builds only).
    let usingTestStore: Bool
    private var updates: Task<Void, Never>?

    init() {
        let key = Self.apiKey()
        configured = key != nil
        usingTestStore = key?.hasPrefix("test_") == true
        guard let key else { return }
        #if DEBUG
        Purchases.logLevel = .debug
        #endif
        Purchases.configure(with: Configuration.Builder(withAPIKey: key)
            .with(storeKitVersion: .storeKit2)
            .build())
        updates = Task { [weak self] in
            for await info in Purchases.shared.customerInfoStream { self?.apply(info) }
        }
    }

    /// Debug builds prefer the Test Store key; release builds only accept the platform key. The SDK
    /// deliberately stops a release build that is configured with a Test Store key, so one is never used there.
    private static func apiKey() -> String? {
        func value(_ name: String) -> String? {
            guard let raw = Bundle.main.object(forInfoDictionaryKey: name) as? String else { return nil }
            let key = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            return key.isEmpty || key.contains("$(") || key.contains("YOUR_") ? nil : key
        }
        #if DEBUG
        return value("RevenueCatTestAPIKey") ?? value("RevenueCatAPIKey")
        #else
        guard let key = value("RevenueCatAPIKey"), !key.hasPrefix("test_") else { return nil }
        return key
        #endif
    }

    // MARK: Entitlements

    var proEntitlement: EntitlementInfo? { customerInfo?.entitlements[RevenueCatConfig.proEntitlement] }
    /// A lifetime unlock has no expiration date.
    var proIsLifetime: Bool { pro && proEntitlement?.expirationDate == nil }
    /// The offering the paywall shows: monthly, yearly and lifetime packages.
    var proOffering: Offering? { offerings?.current }

    func owns(_ variety: HabitBotanyCore.Variety) -> Bool { entitlements.contains(variety.entitlement) }
    /// Rare seed packs appear only once at least one is on sale in the store, or already owned.
    var seedsAvailable: Bool {
        HabitBotanyCore.Variety.rare.contains { owns($0) || offerings?.all[$0.entitlement]?.availablePackages.isEmpty == false }
    }

    func apply(_ info: CustomerInfo) {
        customerInfo = info
        entitlements = Set(info.entitlements.active.keys)
        pro = info.entitlements[RevenueCatConfig.proEntitlement]?.isActive == true
    }

    // MARK: Loading

    /// Refreshes customer info (cached when fresh) and offerings. Safe to call on every foreground.
    func refresh() async {
        guard configured else { return }
        do {
            apply(try await Purchases.shared.customerInfo())
        } catch { message = Self.describe(error) }
        do {
            offerings = try await Purchases.shared.offerings()
        } catch { message = Self.describe(error) }
    }

    // MARK: Purchases (rare seeds; Pro is bought through the RevenueCat Paywall)

    func purchase(_ package: Package) async {
        guard configured, !busy else { return }
        busy = true; defer { busy = false }
        do {
            let result = try await Purchases.shared.purchase(package: package)
            apply(result.customerInfo)
            if !result.userCancelled { message = "Your garden is ready. Thank you for helping it grow." }
        } catch { message = Self.describe(error) }
    }

    func restore() async {
        guard configured, !busy else { return }
        busy = true; defer { busy = false }
        do {
            apply(try await Purchases.shared.restorePurchases())
            message = entitlements.isEmpty ? "No previous purchases were found for this Apple account." : "Your purchases have been restored."
        } catch { message = Self.describe(error) }
    }

    /// A short, friendly explanation, or nil when there is nothing to tell the user (they cancelled).
    static func describe(_ error: Error) -> String? {
        guard let code = error as? RevenueCat.ErrorCode else { return error.localizedDescription }
        switch code {
        case .purchaseCancelledError: return nil
        case .networkError, .offlineConnectionError: return "You seem to be offline. Please try again when you're connected."
        case .purchaseNotAllowedError: return "Purchases aren't allowed on this device. Check Screen Time restrictions."
        case .paymentPendingError: return "Your purchase is waiting for approval. Your garden will update once it's confirmed."
        case .productNotAvailableForPurchaseError, .configurationError: return "This item isn't available right now. Please try again later."
        case .receiptAlreadyInUseError: return "These purchases belong to another account on this device."
        case .storeProblemError: return "The App Store had a problem. Please try again in a moment."
        default: return error.localizedDescription
        }
    }
}
