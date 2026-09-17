# HabitBotany for Android

A native Kotlin / Jetpack Compose habit tracker with a living procedural garden. All botanical artwork is drawn in code; no raster plant assets or web views are used. The iOS folder is intentionally untouched.

## Run

Open this `android` directory in Android Studio and run the `app` configuration. Requirements: JDK 17, Android SDK 36, Android 8.0 (API 26) or later. The Gradle wrapper is included.

```powershell
.\gradlew.bat :app:assembleDebug
.\gradlew.bat :app:testDebugUnitTest :app:lintDebug
adb install -r app/build/outputs/apk/debug/app-debug.apk
adb shell am start -n com.habitbotany.app/.MainActivity
```

The debug APK is `app/build/outputs/apk/debug/app-debug.apk`. Release signing is intentionally left to the app owner. Dependencies are pinned to tested versions rather than floating to the newest release.

## Included

- Garden-first Compose UI with parchment surfaces, serif typography, raised soil beds, a gravel path, pebbles, insects, and a watering can.
- Eight procedural plant species, seed-to-legendary growth, wilt and recovery, breeze, watering particles, and three-second growth interpolation.
- Real-clock morning, day, golden-hour, dusk, and night lighting. Manual lighting previews in settings.
- Onboarding, a clearly labeled sample garden, and an initially empty personal garden. Sample actions never enter the Room database.
- Habit creation, orchid color selection, category/species selection, daily/weekday/custom schedules, reminder-time picker, rename, archive, and memorial plants.
- Tap for details, long press to water, pinch to zoom, swipe up on Today’s tending for the habit list. Additional gardens paginate when there are more than six plants.
- Idempotent daily watering, undo, streaks, stage progress, a completion calendar, milestone celebration cards, and sharing.
- Room persistence, completion uniqueness, frozen archive history, and schedule changes that take effect tomorrow without rewriting the past.
- A free limit of three active habits and two weeks of visible history. Pro entitlement unlocks unlimited habits, all history, seasonal palettes, watermark-free sharing, archive browsing, and one grace day per calendar month.
- Five rare seed renderers: night-blooming jasmine, bioluminescent succulent, rainbow eucalyptus, ghost orchid, and corpse flower. Purchased seeds become available in the planting form.
- 1080 × 1080 PNG garden sharing through Android’s share sheet and FileProvider. Sharing does not post automatically.
- Small/medium resizable Android widget, with a selectable featured plant for the small size and garden view for the medium size.
- WorkManager local reminders that honor the selected schedule, completion state, notification permission, and one delivery per habit per day. Tapping opens the corresponding habit.
- RevenueCat offerings, purchase, restore, and entitlement handling, plus optional OneSignal initialization and notification click deep links.

## Growth rules and deliberate interpretations

`GrowthEngine` is a pure function of a habit and a date. It replays scheduled days; the unfinished current day is never treated as missed. The first sprout needs two consecutive scheduled completions. Subsequent stage windows start after the prior stage is attained, using the prompt’s 5/7, 10/14, 15/21, 25/35, and 20/28 completion requirements. For daily habits these are calendar-day windows; for custom frequencies they count scheduled opportunities, so a weekly habit can still grow.

Seven-day milestones add half a stage of progress points, but cannot bypass the minimum real completions in a stage window. Misses remove half a point; displayed growth retreats at most one attained stage. Returning restores a plant’s healthy appearance. A grace day protects an ordinary scheduled-day streak but adds no watering points and cannot satisfy the uninterrupted 90-calendar-day legendary requirement (180 for corpse flower).

The prompt’s explicit sequential thresholds sum to **77 completions** before full bloom. This implementation follows those thresholds rather than changing them to match the approximate “100 days” prose. Legendary still requires the stated uninterrupted calendar streak. Changes to frequency begin tomorrow. Archives preserve their state as of the archive date.

## RevenueCat configuration

The app works offline without a key. Release builds without configured products show clearly marked preview pricing and disable purchases. Debug builds without a key use a local test store (the same package identifiers and prices) so the shop, Pro and seed gates can be tested on an emulator; its entitlements live only in local debug preferences, and release builds never use it (it is gated on `BuildConfig.DEBUG`).

Debug builds also include `DebugReceiver` (`src/debug`), adb hooks for testing on an emulator: add a habit, record waterings for a date range, run the reminder worker, refresh the widget, reset the test store, and log every habit's growth. See the class comment for the commands.

Pass the public Android SDK key as a Gradle project property, for example in your **user-level** Gradle properties, or as `-PREVENUECAT_API_KEY=goog_...`. Never put RevenueCat secret API keys into the app.

Configure:

| Item | RevenueCat identifier |
|---|---|
| Pro entitlement | `pro` |
| Default offering | Your current offering with monthly and annual packages |
| Rare seeds offering | `seeds` |
| Seed package identifiers | `jasmine`, `bioluminescent`, `eucalyptus`, `ghost_orchid`, `corpse_flower` |
| Seed entitlements | `seed_jasmine`, `seed_bioluminescent`, `seed_eucalyptus`, `seed_ghost_orchid`, `seed_corpse_flower` |

Each rare seed should be a **non-consumable** one-time product because ownership is permanent and restorable. The brief also calls cosmetics consumable in one paragraph; permanent entitlement ownership is the implementation choice here. Store-supplied localized prices replace preview amounts when offerings are available. Configure subscription disclosures and store listing privacy/terms before release.

References: [RevenueCat Android setup](https://www.revenuecat.com/docs/getting-started/installation/android), [purchase callbacks](https://www.revenuecat.com/docs/getting-started/making-purchases).

## Notifications and OneSignal

Set the public `ONESIGNAL_APP_ID` Gradle property to initialize the SDK. Configure Android/FCM credentials in the OneSignal dashboard. Remote push notifications can include `habit_id` in additional data to open a plant detail card. Permission is requested only when the user enables a habit reminder.

Personal per-habit reminders are scheduled **locally with WorkManager**, so they work without a backend or OneSignal account. Delivery is approximate (15-minute checks, subject to Doze/battery restrictions). Remote scheduling and milestone push delivery require OneSignal dashboard automation or a trusted service; no OneSignal REST secret is embedded in the APK, and the client does not send pushes to itself.

Reference: [OneSignal Android setup](https://documentation.onesignal.com/docs/en/android-sdk-setup).

## Remaining release work

- Configure and sandbox-test actual RevenueCat products and OneSignal delivery. No live purchase or remote push is claimed tested.
- Supabase cross-device sync and rotating limited-time seasonal seed releases are not implemented. Habits stay on this device.
- The current milestone UI is a botanical celebration dialog with a shareable card; bespoke full-screen particle choreography for each species is a further polish item.
- Sounds remain off. No audio assets are bundled.
- Final store icons, localization, release signing, privacy/terms pages, accessibility testing with TalkBack, and device/store QA remain release tasks.

## Code map

| File | Responsibility |
|---|---|
| `GardenModels.kt` | Habit model, schedules, pure growth engine, isolated sample garden |
| `GardenDatabase.kt` | Room schema, atomic watering and monthly grace transactions |
| `GardenViewModel.kt` | UI state, persistence coordination, habit actions |
| `BotanicalArt.kt` | Shared procedural Canvas renderer |
| `GardenScreen.kt` | App shell, onboarding, garden interaction |
| `HabitSheets.kt` | Create/edit, details, calendars, list, archives |
| `GardenExtras.kt` | Shop and garden settings |
| `GardenStore.kt` | RevenueCat billing and verified entitlements |
| `GardenReminderWorker.kt` | Local notification scheduling and delivery |
| `GardenSharing.kt` | Garden PNG and Android share sheet |
| `GardenWidget.kt` | Resizable home-screen widget |

Growth tests live in `app/src/test/java/com/habitbotany/app/GrowthEngineTest.kt`. Room schema snapshots are exported to `app/schemas`.

See [VERIFICATION.md](VERIFICATION.md) for build results, emulator checks, final screenshots, and the APK checksum.
