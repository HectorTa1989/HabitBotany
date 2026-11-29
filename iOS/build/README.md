# iOS release output

The signed `.ipa` is produced by the GitHub Actions `ios-release.yml` workflow
when `sign_app_store_build` is enabled. The latest attempt reached the archive
step but was rejected by Xcode because the configured Apple Distribution
certificate is revoked or expired.

Update these repository/environment secrets before rerunning the workflow:

- `APPLE_DISTRIBUTION_CERTIFICATE_BASE64`: a current Apple Distribution `.p12`
- `APPLE_DISTRIBUTION_CERTIFICATE_PASSWORD`: its password
- `IOS_APP_PROFILE_BASE64`: a current App Store provisioning profile
- `IOS_WIDGET_PROFILE_BASE64`: a current widget provisioning profile

The workflow will then upload `HabitBotany-app-store-<run-number>.ipa` as a
GitHub Actions artifact and, when enabled, upload it to App Store Connect.
