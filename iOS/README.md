# HabitBotany for iOS

A native SwiftUI implementation of the root HabitBotany prompt. Requires **Xcode 16 or newer** and **iOS 17 or newer**. This folder is independent of the existing Android application.

## Open and run

1. Open `HabitBotany.xcodeproj` on a Mac.
2. Allow Swift Package Manager to resolve RevenueCat and RevenueCatUI (`purchases-ios-spm`), OneSignal and the local `HabitBotanyCore` package.
3. Choose the **HabitBotany** scheme and an iPhone simulator, then Run.
4. For a physical device, set your team, unique bundle prefix and registered App Group in `Config/Development.xcconfig` (or ignored `Config/Local.xcconfig`). Enable App Groups for **both targets**, and Push Notifications for the app target.

The free garden runs with empty service keys. Purchases stay unavailable until configured; there are no fake Pro switches or fabricated purchase successes.

```sh
bash Tools/verify-macos.sh
```

This runs the 23 core XCTest cases, then builds the app and embedded WidgetKit extension for the simulator. The package tests are also runnable independently with `swift test --package-path HabitBotanyCore` on a supported Swift host.

**Current verification:** Swift syntax, Xcode object references, target source membership, extension embedding, XML/property lists and assets pass static validation on Windows. Xcode compilation, XCTest execution and iPhone runtime checks have **not** been performed here. See `VERIFICATION.md`.

## Built features

- Garden home without tabs; organic soil beds, pebble borders, five time-of-day lighting states and four Pro seasonal palettes.
- SwiftUI Canvas backed by a shared Bezier renderer: eight species, eight growth stages, four orchid colors and five rare seed variants. Night jasmine closes by day; ghost orchid is translucent; bioluminescent succulent glows at night; legendary plants have species-specific details.
- Three-part onboarding, a separate five-plant sample garden, first planting, long-press watering, drop particles, three-second growth transitions, pinch zoom, and a bottom-swipe habit list.
- SwiftData persistence; day-specific completion history; every-day, weekday and custom schedules; edits that take effect tomorrow; archived memorials; calendar history; monthly Pro grace.
- Local reminder permission flow, personalized dated notifications, milestone notifications, habit deep links, and background-safe reminder scheduling within iOS's queue limit.
- Milestones at 7, 14, 30, 60 and 90 days (also 180 for long streaks), botanical celebrations, native sharing, and exact 1080×1080 PNG garden cards with a free-tier watermark.
- Small and medium WidgetKit widgets sharing an App Group snapshot. The small plant is selectable in Settings; timeline entries cover reminders and daylight changes. WidgetKit controls actual refresh timing.
- HabitBotany Pro through the RevenueCat Paywall (monthly, yearly and lifetime, entitlement `habitbotany_pro`), the RevenueCat Customer Center for managing a subscription, live entitlement updates, Pro restrictions and permanent rare-seed ownership. See [REVENUECAT.md](REVENUECAT.md).
- VoiceOver actions and labels, reduced motion, optional generated water/chime sounds using the ambient audio category to respect the silent switch.

## Service configuration

`Config/Local.xcconfig` can override:

```xcconfig
DEVELOPMENT_TEAM = YOUR_APPLE_TEAM_ID
PRODUCT_BUNDLE_PREFIX = com.yourcompany.habitbotany
GARDEN_APP_GROUP = group.com.yourcompany.habitbotany.garden
REVENUECAT_API_KEY = YOUR_PUBLIC_APPLE_REVENUECAT_KEY
ONESIGNAL_APP_ID = YOUR_ONESIGNAL_APP_UUID
// xcconfig treats // as a comment; use this form for a URL:
PRIVACY_POLICY_URL = https:/$()/your-domain.example/privacy
```

**RevenueCat:** step-by-step setup is in [REVENUECAT.md](REVENUECAT.md). In short: a current offering with `monthly`, `yearly` and `lifetime` packages, all granting the entitlement `habitbotany_pro`, and a paywall published for it. Debug builds use the Test Store key; release builds need the `appl_` key. US prices: $9.99/month, $79.99/year and $99.99 for lifetime. Each rare seed needs a **non-consumable** product, its own offering, and matching entitlement:

| Seed | Offering and entitlement |
| --- | --- |
| Night jasmine | `seed_nightJasmine` |
| Bioluminescent succulent | `seed_bioluminescent` |
| Rainbow eucalyptus | `seed_rainbowEucalyptus` |
| Ghost orchid | `seed_ghostOrchid` |
| Corpse flower | `seed_corpseFlower` |

Put one lifetime package in each seed offering. The intended price is $1.99 per seed. Actual UI prices always come from the store. These are permanent unlocks: the prompt also calls them consumables in one paragraph, but a consumable would not provide restorable ownership. The entitlement names above are specific to this iOS build; map them explicitly if using the Android app's existing RevenueCat project.

**OneSignal:** the SDK initializes only with a supplied App ID. Connect your Apple APNs credentials in OneSignal. For dashboard-originated messages, use `habitbotany://habit/<UUID>` as the launch URL. No REST API secret is included in the app. Reminders and milestones currently use **UserNotifications locally**. Remote per-habit scheduling/event delivery, rich notification service extensions and server orchestration are not implemented; initializing the SDK alone does not provide them. Avoid duplicate local and remote reminder campaigns.

**Notifications:** the app schedules the nearest 60 reminders within a rolling 28-day horizon, refreshing after mutations and when active. This reserves slots for milestones. After a prolonged absence, reminders can run out; an unlimited repeating personalized schedule is not claimed.

## Growth rules resolved from the prompt

The explicit successive thresholds are 2, 5, 10, 15, 25 and 20 completions. They sum to **77**, despite the prompt's approximate 100-day statement. The implementation follows the explicit numbers. Seven-day bonuses increase progress but cannot bypass each stage's required completion count.

Custom schedules use scheduled opportunities for the rolling windows. Off-days preserve ordinary streaks. Legendary growth requires actual consecutive **calendar-day** completions: 90 days, or 180 for the corpse flower. Grace protects the ordinary streak but awards no completion, growth point or legendary credit; it can repair yesterday once per calendar month across the entire garden. First-of-month grace cannot reach into the previous month.

Missed scheduled days deduct half a point. Visible regression is capped at one attained stage. Watering restores the plant's healthy appearance, including a return within 48 hours; a late return remains welcome. Archived state is frozen, including an unfinished archive day. Device-local civil dates are stored independently of daylight-saving duration.

## Scope still pending

Optional Supabase cloud sync, rotating quarterly limited-time seed collections, remotely scheduled OneSignal campaigns, TestFlight and App Store distribution are not included. None are advertised as available in the paywall. Configure real service accounts and perform the Mac/device verification before release.

## Source map

- `HabitBotanyCore/`: deterministic Foundation-only habit model, dates, growth engine and XCTest cases.
- `Shared/BotanicalArt.swift`: procedural Canvas/CGContext artwork shared with the widget and export.
- `HabitBotany/GardenStore.swift`: SwiftData persistence and habit mutations.
- `HabitBotany/GardenHome.swift`, `HabitSheets.swift`, `GardenExtras.swift`: garden and native screens.
- `HabitBotany/GardenServices.swift`: reminders, sound, deep links and PNG sharing.
- `HabitBotany/BillingStore.swift`: RevenueCat configuration, entitlements, seed purchases and restore.
- `HabitBotany/ProPaywall.swift`: the RevenueCat Paywall and Customer Center.
- `HabitBotanyWidget/`: WidgetKit timeline and small/medium views.
- `Tools/generate_project.py`: reproducible checked-in `.xcodeproj` and property lists; no XcodeGen dependency.
- `Tools/make_assets.py`: original seed icon and generated audio cues (requires Pillow).
- `Tools/validate.py`: optional Windows static checker (requires `tree-sitter`, `tree-sitter-swift`, `openstep-parser`).

SDK integration references: [RevenueCat quickstart](https://www.revenuecat.com/docs/getting-started/quickstart), [purchase flow](https://www.revenuecat.com/docs/getting-started/making-purchases), and [OneSignal iOS setup](https://documentation.onesignal.com/docs/en/ios-sdk-setup).
