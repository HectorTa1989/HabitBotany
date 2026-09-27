# HabitBotany

> Every habit you build grows a plant. Your consistency makes it bloom. Your absence makes it wilt. Your garden is a living portrait of who you are right now.

A native habit tracker with a living procedural garden. All botanical artwork is drawn in code — no raster plant assets or web views. Built for the Shipathon 2026 competition, targeting Design Award, Peace Prize, OneSignal, #BuildInPublic, HAMM Award, and Grand Prize.

![HabitBotany Garden](android/screenshots/02-garden.png)

## 🌱 The Concept

Most habit trackers look like spreadsheets with checkboxes. HabitBotany looks like a garden. But this is not decoration — the garden is the product. When your meditation habit is a fully bloomed orchid, missing a day feels like neglecting something alive. That emotional connection is what makes HabitBotany actually work as a habit tool.

**The core insight:** Checking a box feels meaningless after day three. Watching a plant grow feels meaningful on day 90. HabitBotany solves the engagement problem through design.

## 🏆 Target Prizes

| Prize | Why HabitBotany Wins |
|---|---|
| **Design Award — $20,000** | A procedurally generated garden is beautiful by design. Judges will spend 10 minutes in the app. |
| **Peace Prize — $20,000** | Habit formation has proven mental health benefits. The garden metaphor reduces habit anxiety. |
| **OneSignal — $25,000** | "Your basil is ready to water" is the best push notification ever written. |
| **#BuildInPublic — $30,000** | Daily posts of plant growth stages, color palettes, and animation details are irresistible content |
| **HAMM Award — $20,000** | Rare seed packs and seasonal collections create a compelling IAP story beyond subscription |
| **Grand Prize — $100,000** | Habit apps are a massive market. A beautiful one with genuine word-of-mouth spreads. |

## ✨ Features

### 🌸 Procedural Plant Growth
- **8 plant species** mapped to habit categories: Sunflower, Lotus, Bamboo, Lavender, Orchid, Cherry Blossom, Money Tree, Succulent
- **8 growth stages** from seed to legendary (90-day streak achievement)
- **5 rare seed variants**: Night-blooming Jasmine, Bioluminescent Succulent, Rainbow Eucalyptus, Ghost Orchid, Corpse Flower
- **Real-time animations**: Watering particles, three-second growth transitions, breeze effects
- **Time-of-day lighting**: Morning golden light, midday brightness, afternoon amber, dusk purple-blue, night moonlight

### 🎮 Garden Interaction
- **Garden-first UI**: No tabs, no navigation bars — just the living garden
- **Tap for details**: View habit name, streak, completion history, growth progress
- **Long-press to water**: Quick completion with satisfying watering animation
- **Pinch to zoom**: Get up close with your plants
- **Swipe for list**: Alternative habit list view for power users

### 📱 Habit Management
- **Flexible scheduling**: Every day, weekdays only, or custom days
- **Personalized reminders**: OneSignal notifications with garden-themed copy
- **Streak tracking**: Fire emoji counters with milestone celebrations
- **Completion calendar**: 4-week grid showing your pattern at a glance
- **Archive memorials**: Withered plants preserve your habit history

### 💰 Monetization
- **Free tier**: Up to 3 habits, 2-week history, watermarked sharing
- **HabitBotany Pro ($9.99/month, $79.99/year, or $99.99 once for life)**: Unlimited habits, full history, seasonal themes, grace days, archive browsing
- **Rare seed packs ($1.99 each)**: Cosmetic plant variants with permanent ownership

### 🔔 Notifications
- **Daily reminders**: "Your basil is ready to water. 💧"
- **Milestone alerts**: "Congratulations — meditation hit 30 days! Your lotus is glowing. 🌟"
- **Personalized copy**: Dynamic messages based on your habit states
- **Deep linking**: Tapping opens the specific plant detail card

### 🖼️ Sharing & Widgets
- **Garden cards**: 1080×1080 PNG export with tasteful watermark (free) or clean (Pro)
- **Social sharing**: Pre-populated text for Instagram, TikTok, Reddit
- **Home screen widgets**: Small (single plant) and medium (full garden) sizes
- **Celebration cards**: Auto-generated milestone achievements

## 📸 Screenshots

### Android
<div style="display: flex; gap: 10px; flex-wrap: wrap;">
  <img src="android/screenshots/01-welcome.png" alt="Welcome" width="200"/>
  <img src="android/screenshots/02-garden.png" alt="Garden" width="200"/>
  <img src="android/screenshots/03-watered.png" alt="Watered" width="200"/>
  <img src="android/screenshots/04-planting.png" alt="Planting" width="200"/>
  <img src="android/screenshots/05-personal-habit.png" alt="Personal Habit" width="200"/>
  <img src="android/screenshots/06-persistence.png" alt="Persistence" width="200"/>
  <img src="android/screenshots/07-final-personal-garden.png" alt="Final Garden" width="200"/>
  <img src="android/screenshots/08-share-sheet.png" alt="Share Sheet" width="200"/>
  <img src="android/screenshots/09-first-sprout.png" alt="First Sprout" width="200"/>
  <img src="android/screenshots/10-garden-card.png" alt="Garden Card" width="200"/>
  <img src="android/screenshots/11-final-sample-garden.png" alt="Sample Garden" width="200"/>
</div>

## 🛠️ Tech Stack

### iOS (Primary Platform)
- **SwiftUI** for all interface elements
- **SwiftUI Canvas** for procedural plant drawing (Bezier curves, no images)
- **SwiftData** for local persistence
- **UserNotifications** for daily reminders
- **RevenueCat SDK** for subscription and purchase management
- **OneSignal SDK** for push notifications
- **WidgetKit** for home screen widgets
- **UIGraphicsImageRenderer** for garden card export

### Android (Secondary Platform)
- **Jetpack Compose** for all interface elements
- **Compose Canvas** for procedural plant drawing
- **Room database** for persistence
- **WorkManager** for scheduled notifications
- **RevenueCat SDK** for Android
- **OneSignal SDK** for Android
- **AppWidget** for home screen widgets

**No backend required.** All plant state, growth calculations, and rendering are local. The only network calls are RevenueCat for subscription status and OneSignal for notification delivery.

## 🚀 Installation

### iOS

**Requirements:**
- Xcode 16 or newer
- iOS 17 or newer
- Apple Developer account (for physical device deployment)

**Steps:**
1. Open `iOS/HabitBotany.xcodeproj` on a Mac
2. Allow Swift Package Manager to resolve RevenueCat, OneSignal, and the local `HabitBotanyCore` package
3. Choose the **HabitBotany** scheme and an iPhone simulator, then Run
4. For a physical device, set your team, unique bundle prefix, and registered App Group in `iOS/Config/Development.xcconfig`
5. Enable App Groups for **both targets**, and Push Notifications for the app target

**Configuration:**
Create `iOS/Config/Local.xcconfig` to override defaults:
```xcconfig
DEVELOPMENT_TEAM = YOUR_APPLE_TEAM_ID
PRODUCT_BUNDLE_PREFIX = com.yourcompany.habitbotany
GARDEN_APP_GROUP = group.com.yourcompany.habitbotany.garden
REVENUECAT_API_KEY = YOUR_PUBLIC_APPLE_REVENUECAT_KEY
ONESIGNAL_APP_ID = YOUR_ONESIGNAL_APP_UUID
PRIVACY_POLICY_URL = https://your-domain.example/privacy
```

**Verification:**
```bash
cd iOS
bash Tools/verify-macos.sh
```

### Android

**Requirements:**
- JDK 17
- Android SDK 36
- Android 8.0 (API 26) or later
- Android Studio

**Steps:**
1. Open the `android` directory in Android Studio
2. Run the `app` configuration
3. The Gradle wrapper is included

**Build commands:**
```powershell
cd android
.\gradlew.bat :app:assembleDebug
.\gradlew.bat :app:testDebugUnitTest :app:lintDebug
adb install -r app/build/outputs/apk/debug/app-debug.apk
adb shell am start -n com.habitbotany.app/.MainActivity
```

**Configuration:**
Pass the public Android SDK key as a Gradle project property:
```bash
.\gradlew.bat :app:assembleDebug -PREVENUECAT_API_KEY=goog_...
```

Or add to your user-level Gradle properties:
```properties
REVENUECAT_API_KEY=goog_...
ONESIGNAL_APP_ID=your-onesignal-app-id
```

## 🧪 Testing

### iOS
```bash
cd iOS
swift test --package-path HabitBotanyCore
```

### Android
```bash
cd android
.\gradlew.bat :app:testDebugUnitTest
```

## 📊 Growth Rules

Every habit follows a deterministic growth state machine:

**Growth stages (0 through 7):**
- Stage 0 — Seed: just planted
- Stage 1 — Sprout: two small leaves emerging
- Stage 2 — Seedling: recognizable young plant
- Stage 3 — Growing: distinct shape clear
- Stage 4 — Established: full size, leafy
- Stage 5 — Flowering: first buds appear
- Stage 6 — Full Bloom: flowers open, most beautiful
- Stage 7 — Rare Specimen: legendary version (90-day streak)

**Progress requirements:**
- Stages 0→1: 2 consecutive completions
- Stages 1→2: 5 completions in 7 days
- Stages 2→3: 10 completions in 14 days
- Stages 3→4: 15 completions in 21 days
- Stages 4→5: 25 completions in 35 days
- Stages 5→6: 20 completions in 28 days
- Stage 6→7: 90-day streak (no misses allowed)

**Daily mechanics:**
- Complete habit today → +1 progress point
- Miss habit today → -0.5 progress points (wilts, but never more than one full stage)
- Complete after missing (within 48 hours) → plant recovers with healing animation
- Complete 7 days in a row → +0.5 stage with celebration animation

## 💾 RevenueCat Configuration

### Entitlements
| Item | Identifier |
|---|---|
| Pro entitlement (iOS) | `habitbotany_pro`, granted by `monthly`, `yearly` and `lifetime`; see [iOS/REVENUECAT.md](iOS/REVENUECAT.md) |
| Pro entitlement (Android) | `pro` |
| Default offering | Your current offering with monthly and annual packages |
| Rare seeds offering | `seeds` |

### iOS Seed Products
| Seed | Offering and entitlement |
| --- | --- |
| Night jasmine | `seed_nightJasmine` |
| Bioluminescent succulent | `seed_bioluminescent` |
| Rainbow eucalyptus | `seed_rainbowEucalyptus` |
| Ghost orchid | `seed_ghostOrchid` |
| Corpse flower | `seed_corpseFlower` |

### Android Seed Products
| Seed | Package identifier | Entitlement |
| --- | --- | --- |
| Night jasmine | `jasmine` | `seed_jasmine` |
| Bioluminescent succulent | `bioluminescent` | `seed_bioluminescent` |
| Rainbow eucalyptus | `eucalyptus` | `seed_eucalyptus` |
| Ghost orchid | `ghost_orchid` | `seed_ghost_orchid` |
| Corpse flower | `corpse_flower` | `seed_corpse_flower` |

**Important:** Each rare seed should be a **non-consumable** one-time product because ownership is permanent and restorable.

## 🔔 OneSignal Configuration

### iOS
- Connect your Apple APNs credentials in OneSignal dashboard
- Use `habitbotany://habit/<UUID>` as the launch URL for dashboard-originated messages
- The SDK initializes only with a supplied App ID

### Android
- Configure Android/FCM credentials in the OneSignal dashboard
- Remote push notifications can include `habit_id` in additional data to open a plant detail card
- Permission is requested only when the user enables a habit reminder

**Note:** Personal per-habit reminders are scheduled **locally** (UserNotifications on iOS, WorkManager on Android), so they work without a backend or OneSignal account. Remote scheduling and milestone push delivery require OneSignal dashboard automation.

## 📁 Project Structure

```
HabitBotany/
├── android/                 # Android Jetpack Compose implementation
│   ├── app/                # Main application module
│   │   ├── src/main/       # Source code
│   │   ├── src/test/       # Unit tests
│   │   └── schemas/        # Room database schema exports
│   ├── screenshots/        # Android screenshots
│   └── README.md           # Android-specific documentation
├── iOS/                    # iOS SwiftUI implementation
│   ├── HabitBotany/        # Main app target
│   ├── HabitBotanyCore/    # Shared Swift Package (models, growth engine)
│   ├── HabitBotanyWidget/  # WidgetKit extension
│   ├── Shared/             # Shared artwork and widget bridge
│   ├── Tools/              # Project generation and validation scripts
│   └── README.md           # iOS-specific documentation
├── demo/                   # Demo materials
│   ├── devpost.md          # DevPost submission
│   └── versions/           # Feature documentation
├── .github/workflows/      # CI/CD configuration
├── prompt.md               # Original build specification
└── README.md               # This file
```

## 🎨 Design Philosophy

**Visual Style:**
- Naturalistic color system with warm sienna soil and muted sage grass borders
- Parchment/watercolor paper surfaces for UI chrome
- Serif typography (Georgia or similar) for botanical field guide aesthetic
- Hand-drawn organic quality — leaves have asymmetry, petals aren't perfect circles

**Plant Rendering:**
- All plants drawn programmatically using Bezier curves
- No static images — plants animate by interpolating drawing parameters
- Growth animations: new leaves unfurl, stems extend, branches reach outward
- Watering animations: droplet particles, color saturation boost, gentle sway

**Sound Design:**
- Soft, optional water droplet sound on habit completion
- Gentle chime on growth stage advancement
- Quiet rustling on garden scroll
- All sounds off by default, respecting device silent switch

## 🤝 Contributing

This is a Shipathon competition project. Contributions are welcome but please:

1. Follow the existing code style and architecture
2. Add tests for new features
3. Update documentation as needed
4. Ensure both iOS and Android implementations remain feature-parity

## 📄 License

This project is part of the Shipathon 2026 competition. Please contact the maintainers for licensing information.

## 🙏 Acknowledgments

- Built for the Shipathon 2026 RevenueCat competition
- Inspired by the beauty of real gardens and the psychology of habit formation
- Powered by RevenueCat for subscription management and OneSignal for notifications

## 📞 Contact

For questions about this project, please open an issue on GitHub or contact the maintainers through the Shipathon platform.

---

**Built with ❤️ for the Shipathon 2026 Design Award**
