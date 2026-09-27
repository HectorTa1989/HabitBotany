import SwiftUI
import StoreKit
import RevenueCat
import RevenueCatUI

/// HabitBotany Pro, shown with the paywall designed in the RevenueCat dashboard for the current offering
/// (monthly, yearly and lifetime packages granting `habitbotany_pro`). Change prices, copy or layout in
/// the dashboard without an app update. With no published paywall, RevenueCat shows its default one.
struct ProPaywall: View {
    @EnvironmentObject private var billing: BillingStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        Group {
            if billing.configured {
                PaywallView()
                    // RevenueCatUI shows its own alerts for failures and restores; this only syncs the garden.
                    .onPurchaseCompleted { customerInfo in
                        billing.apply(customerInfo)
                        dismiss()
                    }
                    .onRestoreCompleted { customerInfo in
                        billing.apply(customerInfo)
                        if billing.pro { dismiss() }
                    }
                    .onRequestedDismissal { dismiss() }
                    // Dashboard (v2) paywalls have no close button unless one is designed in, so always offer one.
                    .overlay(alignment: .topTrailing) { closeButton }
            } else {
                VStack(spacing: 18) {
                    Image(systemName: "leaf").font(.system(size: 36)).foregroundStyle(BotanyPalette.moss)
                    Text("HabitBotany Pro isn't available in this build yet.").font(.custom("Georgia", size: 20)).multilineTextAlignment(.center)
                    Text("Your free garden keeps growing in the meantime.").font(.custom("Georgia-Italic", size: 15)).foregroundStyle(BotanyPalette.muted)
                }
                .padding(32).frame(maxWidth: .infinity, maxHeight: .infinity).background(BotanyPalette.paper)
                .overlay(alignment: .topTrailing) { closeButton }
            }
        }
    }

    private var closeButton: some View {
        Button { dismiss() } label: {
            Image(systemName: "xmark").font(.system(size: 14, weight: .semibold)).foregroundStyle(BotanyPalette.ink)
                .frame(width: 34, height: 34).background(.ultraThinMaterial, in: Circle())
        }
        .padding(.top, 14).padding(.trailing, 16)
        .accessibilityLabel("Close")
    }
}

extension View {
    /// Subscription management. When RevenueCat is configured this is the Customer Center (plan details,
    /// cancel, refund requests and restore, configured in the dashboard); otherwise the App Store's own sheet.
    func manageSubscriptions(isPresented: Binding<Bool>, billing: BillingStore) -> some View {
        modifier(ManageSubscriptions(isPresented: isPresented, billing: billing))
    }
}

private struct ManageSubscriptions: ViewModifier {
    @Binding var isPresented: Bool
    let billing: BillingStore

    func body(content: Content) -> some View {
        if billing.configured {
            content.presentCustomerCenter(
                isPresented: $isPresented,
                restoreCompleted: { customerInfo in billing.apply(customerInfo) },
                onDismiss: {
                    isPresented = false
                    Task { await billing.refresh() }
                })
        } else {
            content.onChange(of: isPresented) { _, show in
                guard show else { return }
                isPresented = false
                Task {
                    if let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene {
                        try? await AppStore.showManageSubscriptions(in: scene)
                    }
                }
            }
        }
    }
}
