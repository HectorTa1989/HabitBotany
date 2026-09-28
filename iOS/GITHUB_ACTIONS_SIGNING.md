# Build, sign and upload HabitBotany with GitHub Actions

The workflow is `.github/workflows/ios-release.yml`. It runs on GitHub-hosted macOS runners with Xcode 26 (App Store Connect only accepts builds made with the iOS 26 SDK or later), so no Mac is needed.

| Trigger | Result |
| --- | --- |
| Push to `main`, pull request, or **Run workflow** | Core tests, Debug and Release simulator builds, screenshots of the purchase screens, and the Test Store purchase UI test |
| **Run workflow** with `sign_app_store_build` | Also a signed App Store IPA, kept as a run artifact for 30 days |
| … plus `upload_to_app_store` | Also uploaded to App Store Connect, ready for TestFlight |

## What lives where

**Committed** in `Config/Development.xcconfig` (none of it is secret):

| Setting | Value |
| --- | --- |
| `APP_BUNDLE_ID` | `com.hectorta.habitbotany` (the widget is `com.hectorta.habitbotany.widget`) |
| `DEVELOPMENT_TEAM` | `A7DMW5P55P` |
| `GARDEN_APP_GROUP` | `group.com.hectorta.habitbotany.garden` |
| `PRIVACY_POLICY_URL` | `https://hectorta1989.github.io/habitbotany-site/privacy.html` |
| `REVENUECAT_API_KEY` | The public RevenueCat Apple key (`appl_…`). The release job stops if it is missing. |
| `REVENUECAT_TEST_API_KEY` | The Test Store key, used by Debug builds only |

The provisioning profile names are set in the workflow: **HabitBotany App Store** and **HabitBotany Widget App Store**. Both use the team's **Apple Distribution** certificate and grant the App Group; the app profile also grants Push Notifications.

**Secrets** in the GitHub Environment **`app-store`** (Settings → Environments → app-store):

| Secret | Value |
| --- | --- |
| `APPLE_DISTRIBUTION_CERTIFICATE_BASE64` | Base64 of the Apple Distribution `.p12` |
| `APPLE_DISTRIBUTION_CERTIFICATE_PASSWORD` | Password of that `.p12` |
| `IOS_APP_PROFILE_BASE64` | Base64 of `HabitBotany_App_Store.mobileprovision` |
| `IOS_WIDGET_PROFILE_BASE64` | Base64 of `HabitBotany_Widget_App_Store.mobileprovision` |
| `APP_STORE_CONNECT_KEY_ID` | App Store Connect API key ID |
| `APP_STORE_CONNECT_ISSUER_ID` | App Store Connect issuer ID |
| `APP_STORE_CONNECT_PRIVATE_KEY_BASE64` | Base64 of the API key's `.p8` |

Upload them with the helper script outside the repository (`C:\Users\HLC\.cache\habitbotany-signing\set_secrets.py`). It encrypts each value with the environment's public key and prints only names and status codes. Never commit a `.p12`, `.p8` or `.mobileprovision`.

## Upload a build to TestFlight

1. Make sure `REVENUECAT_API_KEY` in `Config/Development.xcconfig` holds the `appl_` key and the change is on `main`.
2. Open **Actions → iOS build and release → Run workflow**, choose `main`, and tick both `sign_app_store_build` and `upload_to_app_store`.
3. When the run finishes, Apple processes the build (usually 5–30 minutes). It then appears in App Store Connect under **TestFlight**. The build number is the workflow run number, so every upload is unique.
4. Install it on your iPhone with the **TestFlight** app and run through `VERIFICATION.md`, including a sandbox purchase and restore.

The repository is public, so keep the `app-store` environment limited to `main` (Settings → Environments → app-store → Deployment branches). Signed builds then can't be triggered from other branches or pull requests.
