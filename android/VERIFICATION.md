# Android verification — 2026-09-14

The native Android implementation is built and installed on the existing `Medium_Phone` emulator. The project is a local folder, not a Git repository. iOS has not been modified.

## Automated checks

- `:app:assembleDebug :app:testDebugUnitTest :app:lintDebug` — **BUILD SUCCESSFUL** (`build-check.log`).
- After the usage-limit interruption, `:app:testDebugUnitTest --rerun-tasks` — **BUILD SUCCESSFUL** (`resume-tests.log`).
- **13 growth tests, 0 failures, 0 errors, 0 skipped.** Report: `app/build/reports/tests/testDebugUnitTest/index.html`.
- Lint: **0 errors, 24 warnings**. Remaining warnings cover pinned dependency versions, optional KTX idioms, API compatibility metadata, and Compose/style suggestions. Full report: `app/build/reports/lint-results-debug.html`.

## Emulator checks performed

1. Opened onboarding and the explicit sample garden. Inspected procedural sunflower, lotus, bamboo, lavender, and orchid rendering.
2. Opened a sample plant, watered it, and observed the streak and total advance from 79 to 80, with a disabled “Watered for today” action and an undo control.
3. Left preview mode, created a personal habit named `Read 20 pages` with the Learning/Bamboo species, and observed its seed stage.
4. Watered the personal habit and force-stopped/relaunched the app. Its name and “1 of 1 habits watered” state persisted.
5. Reinstalled the final APK with `adb install -r`. The personal habit remained. On the next local date, today’s completion reset while yesterday’s history remained.
6. Long-pressed the personal plant on its second day. It advanced from Seed to Sprout and showed “1 of 1 habits watered.”
7. Opened Android’s image share sheet. The suggested caption was “Day 1 of Read 20 pages 🌸 #HabitBotany.” No external destination was selected and nothing was posted.
8. Copied the generated image from the test app and checked the PNG signature and **1080 × 1080** dimensions. Visually checked that the garden card contains the garden and free-tier watermark without app controls.
9. Captured the final personal and sample gardens. Android crash diagnostics contained no `AndroidRuntime` errors during these checks.

Screenshots are in `screenshots/`. The final sample preview is `11-final-sample-garden.png`; the exported image is `10-garden-card.png`. One test habit remains in the emulator's personal garden; sample garden data is kept only in memory.

## Artifact

- APK: `app/build/outputs/apk/debug/app-debug.apk`
- Size: **25,129,386 bytes**
- SHA-256: `33FB788EDA938327E7D642004D153DC5FCFF8D41239BD8D2CCF3A471174759D9`
- Package: `com.habitbotany.app`
- Minimum Android: API 26; target/compile SDK: 36.

## Not verified live

RevenueCat purchases/restore, OneSignal remote delivery, timed reminder delivery under Doze, and launcher widget installation were not exercised end-to-end. Those paths compile but need configured services and device QA. Multi-page garden export, TalkBack, and the full device-size matrix also need broader release testing. See `README.md` for configuration and unimplemented release scope, including cloud sync and seasonal seed rotations.
