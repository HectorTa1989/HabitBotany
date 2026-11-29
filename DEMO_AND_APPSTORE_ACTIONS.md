# Demo videos and App Store build outputs

The workflow at `.github/workflows/cross-platform-demo.yml` runs on GitHub-hosted macOS and Ubuntu runners. It does not require a MacBook.

It produces these private Actions artifacts:

- `habitbotany-android-output`: Android unit-test result, debug APK, release unsigned APK, and Android garden screenshots.
- `habitbotany-ios-output`: iOS simulator app and fresh iPhone screenshots from the UI test suite.
- `habitbotany-demo-videos`: `HabitBotany-android-demo.mp4`, `HabitBotany-ios-demo.mp4`, and the existing demo video.

Run it from **Actions → Cross-platform demo outputs → Run workflow**. Leave the App Store upload option off while checking the test and video artifacts. FFmpeg turns the real screenshot sequences into review/demo MP4s; the iOS screenshots come from the actual SwiftUI UI tests and Android screenshots come from the Android app captures.

The signed App Store IPA remains protected by `.github/workflows/ios-release.yml`. This workflow calls that reusable workflow when `upload_ios_to_app_store` is enabled, so the `app-store` environment approval and Apple signing secrets are still required. The IPA is uploaded to App Store Connect/TestFlight and is not automatically sent to App Review.

Apple review submission also requires the App Store record, privacy answers, screenshots, IAP metadata, export-compliance answers, review notes, and an approved build. Those fields cannot safely be invented by CI. Complete them in App Store Connect, then submit the processed build for review. The release checklist is in `iOS/APP_STORE_RELEASE_CHECKLIST.md`.

If you want CI to submit automatically after upload, add a separate protected approval job using an App Store Connect API key only after the metadata and review information are complete. Keep that action manual because it is an irreversible external submission.
