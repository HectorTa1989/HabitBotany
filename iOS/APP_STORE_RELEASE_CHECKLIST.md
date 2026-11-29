# HabitBotany App Store release checklist

This folder is a source handoff. It is **not** the file uploaded to App Store Connect. Apple receives a signed archive made on a Mac after the steps below are complete.

## 1. Set up the Apple identities

- Join the Apple Developer Program and make sure the App Store Connect agreements, tax and banking details are accepted.
- Register the app's bundle identifier and the widget's (`<app id>.widget`) in the Apple Developer portal. HabitBotany's own values (`com.hectorta.habitbotany`, team `A7DMW5P55P`, App Group `group.com.hectorta.habitbotany.garden`) are already in `Config/Development.xcconfig`; see `GITHUB_ACTIONS_SIGNING.md`.
- Create the matching App Group, for example `group.com.yourcompany.habitbotany.garden`.
- Enable App Groups for the app and widget identifiers. Enable Push Notifications for the app identifier if OneSignal/APNs will be used.
- On a Mac, create the ignored `Config/Local.xcconfig` file from the values below. Keep keys and team IDs out of Git and source archives intended for third parties.

```xcconfig
DEVELOPMENT_TEAM = YOUR_APPLE_TEAM_ID
APP_BUNDLE_ID = com.yourcompany.habitbotany
GARDEN_APP_GROUP = group.com.yourcompany.habitbotany.garden
REVENUECAT_API_KEY = YOUR_PUBLIC_APPLE_REVENUECAT_KEY
ONESIGNAL_APP_ID = YOUR_ONESIGNAL_APP_UUID
PRIVACY_POLICY_URL = https:/$()/your-domain.example/privacy
APS_ENVIRONMENT = production
```

The unusual `https:/$()/` spelling is the correct `.xcconfig` form: it prevents the two slashes from being read as a comment.

## 2. Configure real services before testing monetized features

- Create a RevenueCat app for this iOS bundle ID. Add the Apple App Store key and sandbox configuration.
- In App Store Connect, create the two auto-renewable subscriptions (`monthly`, `yearly`) and the non-consumable `lifetime` unlock. In RevenueCat, attach all three to the `habitbotany_pro` entitlement and the current offering, and publish a paywall. The RevenueCat Paywall reads prices from the store. Details: `REVENUECAT.md`.
- Set the Apple `appl_` SDK key as `REVENUECAT_API_KEY`. The Test Store key is for Debug builds only; the SDK crashes release builds configured with it.
- Create each rare seed as a **non-consumable** purchase, not a consumable, and map it to the matching RevenueCat entitlement shown in `README.md`.
- Create a OneSignal app, add APNs credentials, and set `ONESIGNAL_APP_ID`. Local reminders work without OneSignal. Do not enable overlapping remote reminder campaigns until they are implemented and tested.

## 3. Build and validate on a Mac

1. Copy `HabitBotany_Codex/iOS` to the Mac, or extract the supplied source archive there.
2. Open `HabitBotany.xcodeproj` with Xcode 16 or newer; allow package resolution.
3. Select the HabitBotany target and set the same Apple Team plus App Group for both targets.
4. Run `bash Tools/verify-macos.sh` from the `iOS` folder. It runs the 23 core tests and builds the app plus widget for the simulator.
5. Run on at least one real iPhone. Complete every item in `VERIFICATION.md`, including reminders, widgets, purchase/restore and share sheet tests.
6. For every upload, increment `CURRENT_PROJECT_VERSION`; update `MARKETING_VERSION` when creating a new public App Store version.

If a Mac is not available, use the checked-in GitHub-hosted macOS workflow instead. Follow `GITHUB_ACTIONS_SIGNING.md`; it creates the signed IPA as a protected Actions artifact and can upload it directly to App Store Connect. It does not replace testing on real iPhones: use TestFlight once Apple has processed the uploaded build.

## 4. Prepare App Store Connect

Create the app record *before* uploading the first archive. Provide:

- Name, subtitle, description, keywords, category, age rating, support URL, copyright, availability, and App Review contact details.
- A public HTTPS privacy-policy URL. The app’s current placeholder must be replaced.
- App Privacy answers that include the practices of RevenueCat and OneSignal if enabled. Do not select “no data collected” merely because HabitBotany’s local SwiftData store is local; assess the exact SDK/service configuration and their current documentation.
- One to ten iPhone screenshots in PNG or JPEG. Capture real app screens from the release candidate; do not use mocked marketing art. The animated app preview is optional.
- If App Store Connect requests the 13-inch iPad display family, run the release workflow with `app_store_screenshots` enabled and upload the `app-store-ipad-screenshots` artifact from the real iPad Pro simulator.
- Subscription metadata, required localization, review screenshot, and review notes explaining Pro and each rare seed. Add the in-app purchases to the version being reviewed.
- The privacy nutrition label and the privacy manifest as separate checks: the manifest in the Xcode project does not complete App Store Connect’s privacy questionnaire.

This app has no login and does not require a demo account. If that changes, supply working review credentials and instructions.

## 5. Upload via Xcode

1. In Xcode select a physical iPhone (or “Any iOS Device”), then choose **Product → Archive**.
2. In Organizer select the completed archive, choose **Distribute App → App Store Connect → Upload** and let Xcode validate and upload it.
3. Wait for Apple processing, then attach the build to a TestFlight group. Test the processed build before submitting it for App Review.
4. Select that build for version 1.0, answer export-compliance questions truthfully, complete the App Review notes, and submit.

Use TestFlight before public release. A successful static check on Windows does not validate signing, Swift Package resolution, an Apple SDK build, runtime layout, StoreKit, APNs, widgets, or App Review metadata.

Apple references: [create an app record](https://developer.apple.com/help/app-store-connect/create-an-app-record/add-a-new-app), [upload a build](https://developer.apple.com/help/app-store-connect/manage-builds/upload-builds), [distribution workflow](https://developer.apple.com/documentation/xcode/distributing-your-app-for-beta-testing-and-releases), [app privacy](https://developer.apple.com/help/app-store-connect/manage-app-information/manage-app-privacy), and [screenshots](https://developer.apple.com/help/app-store-connect/manage-app-information/upload-app-previews-and-screenshots).
