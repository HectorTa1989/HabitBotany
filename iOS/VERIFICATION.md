# Verification record

Date: 2026-09-17. Host: Windows. No Swift compiler or Xcode SDK was available.

## Checks performed

- Parsed all 13 Swift files with the tree-sitter Swift grammar: no error/missing nodes.
- Parsed the real OpenStep Xcode project: 72 objects, both native targets, valid object references and local file paths.
- Checked every app/shared/widget Swift file belongs to its expected target.
- Checked app-extension target dependency and embedding build phase.
- Loaded generated Info.plist, entitlements and privacy manifest with Python plistlib.
- Parsed shared scheme and workspace XML; checked asset references and generated resources.
- Reviewed mutations for completion idempotence, tomorrow-effective schedule edits, free active-habit limits, rare-seed ownership checks, archive behavior and save rollback.
- Fixed an extra closing parenthesis found by the parser, a missing Combine import found during review, archive-day drift, canceled reminder queue ordering, and celebration presentation from list/detail sheets.

These are static checks. They do not establish Apple SDK typechecking, simulator launch, UI appearance or live SDK behavior.

## Core test suite written (not run on this host)

23 XCTest cases cover local-day/DST arithmetic, weekday/month/leap-day boundaries, today's unfinished state, sprouting, duplicate completion, completion windows and bonuses, 77-completion bloom, 90/180-day legendary gates, capped regression, 48-hour recovery, scheduled off-days, off-schedule completions, historical and repeated schedule edits, grace rules and monthly limits, archive freezing (including an unfinished archive day), future history, Codable round trips, and separate sample data.

Run on a Mac:

```sh
cd iOS
bash Tools/verify-macos.sh
```

## Mac/device acceptance checks still required

1. Complete onboarding and plant all eight species over multiple fresh test installs; verify previews, keyboard handling and small-screen scrolling.
2. Relaunch after planting/watering/editing; verify saved state and that duplicate watering is disabled. Archive and confirm the memorial persists.
3. Exercise a custom schedule across midnight and a daylight-saving transition; confirm rest days and next-day frequency changes.
4. Inspect all stages, wilt recovery, night effects, pinch zoom, reduced motion, VoiceOver and larger text sizes.
5. Water at a milestone from the garden, detail and list; verify exactly one celebration and a working native share sheet.
6. Share a PNG, confirm 1080×1080 pixels and the correct entitlement-dependent watermark.
7. Grant/deny notification permission; water before the reminder; edit/disable a reminder; tap a delivered notification on a cold launch. Inspect the 60-request cap with many habits.
8. Sign both targets with the same App Group; add both widgets, choose a plant and verify snapshot refresh/deep links.
9. With sandbox products configured, test purchase, cancel, restore, renewal/expiry, permanent seed entitlement, offline cached access, and the three-habit limit. Confirm actual prices and product descriptions in the store dialog.
10. With OneSignal/APNs configured, verify basic dashboard push and launch URL. Remote per-habit scheduling is out of scope for this build.
11. Verify sounds remain off by default and inaudible under the device silent switch.

Live purchases, APNs, Apple signing, TestFlight and cloud sync were not tested or deployed.
