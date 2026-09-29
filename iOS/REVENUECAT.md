# RevenueCat in HabitBotany (iOS)

HabitBotany Pro is sold through RevenueCat. The app uses:

- the **RevenueCat SDK** and **RevenueCatUI**, installed with Swift Package Manager from `https://github.com/RevenueCat/purchases-ios-spm.git` (5.91.0 up to the next major version);
- the **RevenueCat Paywall** you design in the dashboard;
- the **Customer Center** for managing a subscription;
- one entitlement, **`habitbotany_pro`**, unlocked by three products: **monthly**, **yearly** and **lifetime**.

The rare seed packs are separate one-time purchases with their own entitlements (see the end of this page).

## 1. Dashboard setup

Do these in the RevenueCat dashboard for the HabitBotany project.

### Products

| Test Store product | App Store product | Type | Price (US) |
|---|---|---|---|
| `monthly` | `habitbotany_monthly` | Auto-renewing subscription, 1 month | $9.99 |
| `yearly` | `habitbotany_yearly` | Auto-renewing subscription, 1 year | $79.99 |
| `lifetime` | `habitbotany_lifetime` | Non-consumable (one-time) | $99.99 |

- **Test Store:** add the three products under **Product catalog → Products → Test Store**. They work immediately, with no App Store setup.
- **App Store:** the three products exist in App Store Connect: the two subscriptions in the "HabitBotany Pro" group, and the lifetime unlock as a non-consumable. They have their own IDs because product IDs are unique across the whole developer account, and WakeProof already uses the plain names. Import them into the App Store app in RevenueCat.

### Entitlement

Create the entitlement **`habitbotany_pro`** and attach all three products to it, on both the Test Store and the App Store apps.

### Offering

Make one offering (for example `default`) and mark it **Current**. Give it three packages:

| Package | Product |
|---|---|
| `$rc_monthly` (Monthly) | `monthly` (Test Store), `habitbotany_monthly` (App Store) |
| `$rc_annual` (Annual) | `yearly` (Test Store), `habitbotany_yearly` (App Store) |
| `$rc_lifetime` (Lifetime) | `lifetime` (Test Store), `habitbotany_lifetime` (App Store) |

The app always shows the **current** offering, so you can change plans, prices or run experiments from the dashboard without shipping an update.

### Paywall

Open the offering, choose **Paywall → Create**, pick a template and publish it. A ready-made prompt matching the app's design, and a hero image, are in [`Paywall/`](Paywall/PAYWALL_PROMPT.md). Until a paywall is published, RevenueCat shows its default paywall for the offering. The app adds its own close button in the top-right corner, because dashboard paywalls have none unless you design one in.

Keep a link to your **Terms of Use** and **Privacy Policy** in the paywall design, as App Review requires both on subscription screens.

### Customer Center

Under **Customer Center**, review the default screens (plan details, cancel, refund request, restore) and adjust the wording or feedback survey if you like. No code changes are needed.

## 2. API keys

RevenueCat gives each app its own public SDK key. Both belong in the app; neither is a secret.

| Key | Used by | Where it lives |
|---|---|---|
| Test Store key (`test_…`) | **Debug** builds only | `REVENUECAT_TEST_API_KEY` in `Config/Development.xcconfig` |
| Apple App Store key (`appl_…`) | **Release** builds (TestFlight, App Store) | `REVENUECAT_API_KEY` in the git-ignored `Config/Local.xcconfig`, and the `REVENUECAT_API_KEY` GitHub secret for the signed CI build |

A Test Store key must never reach a release build: the SDK shows an alert and then deliberately crashes release builds configured with one. The project enforces this in two places:

- the Test Store key goes into `Info.plist` only in the Debug configuration (`HB_REVENUECAT_TEST_KEY` is empty in Release);
- `BillingStore` ignores any `test_` key in release builds.

To test real App Store sandbox purchases in a Debug build instead, set `REVENUECAT_TEST_API_KEY =` (empty) in `Local.xcconfig` and put the `appl_` key in `REVENUECAT_API_KEY`.

## 3. How the code works

| File | What it does |
|---|---|
| `HabitBotany/BillingStore.swift` | Configures RevenueCat once at launch (StoreKit 2, debug logging in Debug builds), listens to `customerInfoStream`, publishes `pro` (entitlement `habitbotany_pro` active), plan details (lifetime, renewal date), offerings, the seed purchases and restore, and turns RevenueCat errors into short messages. |
| `HabitBotany/ProPaywall.swift` | `ProPaywall` wraps RevenueCatUI's `PaywallView` for the current offering. On purchase or restore it updates the garden and closes. `manageSubscriptions(isPresented:billing:)` opens the Customer Center, or Apple's subscription sheet when RevenueCat isn't configured. |
| `HabitBotany/GardenHome.swift` | The fourth habit (beyond the free three) opens the paywall. |
| `HabitBotany/HabitSheets.swift` | "See your whole growing story with Pro" opens the paywall. |
| `HabitBotany/GardenExtras.swift` | The shop: "See Pro plans" (or your plan and **Manage subscription** once you're Pro), rare seeds, restore, terms and privacy links. Settings has **Manage subscription**, which opens the Customer Center. |

Checking the entitlement anywhere in SwiftUI:

```swift
@EnvironmentObject private var billing: BillingStore

if billing.pro {
    // HabitBotany Pro content
} else {
    Button("See Pro plans") { showPaywall = true }
}
// …
.sheet(isPresented: $showPaywall) { ProPaywall() }
```

`billing.pro` updates by itself after a purchase, restore, renewal, expiry or refund, so views never need to poll.

## 4. Testing with the Test Store

1. Build and run the **Debug** configuration in the simulator or on a device.
2. Open the shop (Settings → *A little more room to grow*) and tap **See Pro plans**, or try to plant a fourth habit.
3. Buy a plan. The Test Store shows a dialog where you choose a successful purchase, a failure or a cancellation.
4. After a successful purchase the paywall closes, a fourth bed can be planted, and the purchase appears in the RevenueCat dashboard under **Customers**.
5. **Manage subscription** opens the Customer Center.

In Debug builds you can also open the screens directly with launch arguments (Xcode: *Edit Scheme → Run → Arguments*): `-showProPaywall`, `-showShop` or `-showCustomerCenter`. For screenshots, `-demoGarden YES` replaces the saved garden with five grown plants, `-demoReset YES` empties it, and `-demoHour 17` fixes the garden light at that hour. The workflow's optional **app_store_screenshots** input runs `AppStoreScreenshotsUITests` on an iPhone Pro Max simulator and uploads the 6.9-inch App Store screenshots (artifact **app-store-screenshots**). The GitHub Actions workflow uses these to screenshot all three screens in a simulator on every run (artifact **purchase-screens**).

The workflow also runs `HabitBotanyUITests/PurchaseFlowUITests`. It buys the yearly plan through the paywall and the Test Store dialog (**Test valid purchase**), checks the paywall closes, and after a relaunch checks the shop shows Pro with a renewal date. That means RevenueCat reports `habitbotany_pro` as active. Its step-by-step screenshots are in the same artifact under `purchase-test/`. Each run creates a new anonymous test customer in the RevenueCat dashboard.

## 5. Before release

- Create the App Store Connect products and import them (step 1), then attach them to `habitbotany_pro` and the current offering.
- Put the `appl_` key in `Local.xcconfig` and in the `REVENUECAT_API_KEY` GitHub secret.
- Add the App Store Connect In-App Purchase key (`.p8`) to the RevenueCat App Store app, so RevenueCat can validate purchases and handle refunds.
- Test sandbox purchases, restore, cancellation and expiry on TestFlight.
- In App Store Connect's App Privacy answers, include the purchase history and identifiers RevenueCat processes.

## Rare seed packs

Each seed is a **non-consumable** product with its own offering and entitlement. The identifier is used for both:

| Seed | Offering and entitlement |
| --- | --- |
| Night jasmine | `seed_nightJasmine` |
| Bioluminescent succulent | `seed_bioluminescent` |
| Rainbow eucalyptus | `seed_rainbowEucalyptus` |
| Ghost orchid | `seed_ghostOrchid` |
| Corpse flower | `seed_corpseFlower` |

Put one package with the seed's product in each seed offering. The rare-seed section of the shop stays hidden until at least one seed offering has a package (or the customer already owns a seed), so version 1.0 ships without it. Once one seed is on sale, any seed without a configured offering shows as "Not currently available".
