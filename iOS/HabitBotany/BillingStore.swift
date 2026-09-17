import Foundation
import Combine
import RevenueCat
import HabitBotanyCore

@MainActor
final class BillingStore: ObservableObject {
    @Published private(set) var pro = false
    @Published private(set) var entitlements: Set<String> = []
    @Published private(set) var offerings: Offerings?
    @Published private(set) var busy = false
    @Published var message: String?
    let configured: Bool
    private var updates: Task<Void, Never>?
    init() {
        let key = Bundle.main.object(forInfoDictionaryKey: "RevenueCatAPIKey") as? String ?? ""
        configured = !key.isEmpty && !key.contains("$(") && !key.contains("YOUR_")
        if configured {
            Purchases.configure(withAPIKey: key)
            updates = Task { [weak self] in
                for await info in Purchases.shared.customerInfoStream { self?.apply(info) }
            }
        }
    }
    func owns(_ variety: HabitBotanyCore.Variety) -> Bool { entitlements.contains(variety.entitlement) }
    private func apply(_ info: CustomerInfo) {
        entitlements = Set(info.entitlements.active.keys)
        pro = entitlements.contains("pro")
    }
    func refresh() async {
        guard configured else { return }
        do {
            apply(try await Purchases.shared.customerInfo())
            offerings = try await Purchases.shared.offerings()
            message = nil
        } catch { message = error.localizedDescription }
    }
    func purchase(_ package: Package) async {
        guard configured, !busy else { return }
        busy = true; defer { busy = false }
        do {
            let result = try await Purchases.shared.purchase(package: package)
            if !result.userCancelled { apply(result.customerInfo); message = "Your garden is ready. Thank you for helping it grow." }
        } catch { message = error.localizedDescription }
    }
    func restore() async {
        guard configured, !busy else { return }
        busy = true; defer { busy = false }
        do {
            apply(try await Purchases.shared.restorePurchases())
            message = entitlements.isEmpty ? "No previous purchases were found for this Apple account." : "Your purchases have been restored."
        } catch { message = error.localizedDescription }
    }
}
