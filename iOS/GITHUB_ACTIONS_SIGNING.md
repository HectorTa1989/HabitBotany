# Build and sign HabitBotany on GitHub Actions

The workflow is at `.github/workflows/ios-release.yml`. It works on GitHub-hosted macOS runners, so a MacBook is not required.

| Trigger | Result | Credentials required |
| --- | --- | --- |
| Push or pull request | Core XCTest suite and unsigned app/widget simulator build | None |
| Actions → iOS build and release → Run workflow → `sign_app_store_build` | Signed App Store IPA attached as `HabitBotany-app-store-ipa` artifact | Apple certificate, two profiles, app configuration |
| Same run with `upload_to_app_store` | Signed IPA plus upload to App Store Connect | Above plus an App Store Connect API key |

## First create a GitHub repository

This workspace does not currently have a Git repository or GitHub remote. Create a **private** repository on GitHub, then add the whole workspace to it. Ensure `.gitignore` is retained: `Config/Local.xcconfig`, Xcode derived data, user data, archives, IPA files and local validation dependencies must not be committed.

The workflow is safe to commit because it contains only secret *names*, never signing material or API keys. Restrict write access to this repository. Create a GitHub Environment called `app-store`, then require an approver for it before adding secrets. That ensures a signed-release run pauses for review rather than allowing every commit to use Apple credentials.

## Required GitHub Environment secrets

Create the following in **Settings → Environments → app-store → Environment secrets**:

| Secret | Value |
| --- | --- |
| `APPLE_TEAM_ID` | Ten-character Apple Developer Team ID |
| `IOS_BUNDLE_PREFIX` | Reverse-DNS prefix, e.g. `com.yourcompany.habitbotany` |
| `IOS_APP_GROUP` | Matching App Group, e.g. `group.com.yourcompany.habitbotany.garden` |
| `APPLE_DISTRIBUTION_CERTIFICATE_BASE64` | Base64 of the Apple Distribution `.p12` file |
| `APPLE_DISTRIBUTION_CERTIFICATE_PASSWORD` | Password used when exporting that `.p12` file |
| `IOS_APP_PROFILE_BASE64` | Base64 of the App Store provisioning profile for `<prefix>.garden` |
| `IOS_WIDGET_PROFILE_BASE64` | Base64 of the App Store provisioning profile for `<prefix>.garden.widget` |
| `IOS_APP_PROFILE_NAME` | Name of that app provisioning profile |
| `IOS_WIDGET_PROFILE_NAME` | Name of that widget provisioning profile |
| `REVENUECAT_API_KEY` | Public Apple RevenueCat SDK key |
| `ONESIGNAL_APP_ID` | OneSignal application UUID |
| `PRIVACY_POLICY_URL` | Public HTTPS privacy-policy URL |

For optional direct upload, also add `APP_STORE_CONNECT_KEY_ID`, `APP_STORE_CONNECT_ISSUER_ID`, and `APP_STORE_CONNECT_PRIVATE_KEY_BASE64` (the Base64-encoded `.p8` App Store Connect API key). Give the API key only the App Manager role it needs. Rotate it immediately if exposed.

On macOS, create each Base64 value without line wrapping:

```sh
base64 -i Certificates.p12 | tr -d '\n'
base64 -i HabitBotany_AppStore.mobileprovision | tr -d '\n'
base64 -i HabitBotanyWidget_AppStore.mobileprovision | tr -d '\n'
base64 -i AuthKey_ABC123DEFG.p8 | tr -d '\n'
```

The distribution certificate and provisioning profiles must belong to the same Apple team and include the configured bundle IDs. Both profiles must grant the same App Group. The app profile must also grant Push Notifications if you configure OneSignal/APNs.

## Retrieve or upload the build

1. Go to **Actions → iOS build and release → Run workflow**.
2. Enable `sign_app_store_build`. Leave App Store upload off for the first run.
3. Approve the `app-store` environment when GitHub asks. When the job finishes, download the **HabitBotany-app-store-ipa** artifact from the run’s summary. It is retained for 14 days.
4. Validate that IPA through TestFlight. For a later run, enable `upload_to_app_store` to upload directly from the runner. Apple processes the build before it can be assigned to TestFlight or submitted.

The artifact is App Store-signed, so it is for TestFlight/App Store Connect, not direct installation on an iPhone. Do not attach it to a public issue, release or public repository.

GitHub encrypts Actions secrets and only injects them when the workflow explicitly requests them. That does not replace repository access controls: anyone who can change a trusted release workflow can potentially exfiltrate its secrets. Keep the release environment protected and review workflow changes carefully.

References: [GitHub Actions secrets](https://docs.github.com/en/actions/concepts/security/secrets), [GitHub’s secure-use guidance](https://docs.github.com/en/actions/reference/security/secure-use), [Apple App Store provisioning profiles](https://developer.apple.com/help/account/provisioning-profiles/create-an-app-store-provisioning-profile), and [Apple build upload](https://developer.apple.com/help/app-store-connect/manage-builds/upload-builds).
