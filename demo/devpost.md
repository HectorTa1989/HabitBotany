# HabitBotany: a habit tracker that grows a living garden

**Tagline:** Every habit you keep grows a plant. Keep showing up and it blooms. Miss a day and it wilts a little, then recovers when you come back.

**Demo video:** `HabitBotany-demo.mp4` (in this folder)

---

## Inspiration

Most habit trackers look like spreadsheets. Checking a box feels good on day three and means nothing by day thirty, and one broken streak can make people quit altogether. We wanted progress you can *see* and care about. A plant you've watered for two weeks is harder to ignore than a checkbox, and a wilted plant that perks up when you return is kinder than a streak counter falling back to zero.

## What it does

HabitBotany's home screen is a garden. Each habit gets its own plant bed, and the plant's species comes from the habit's category:

| Category | Plant |
|---|---|
| Movement | Sunflower |
| Mindfulness | Lotus |
| Learning | Bamboo |
| Rest | Lavender |
| Creativity | Orchid (rose, ivory or violet) |
| Connection | Cherry blossom |
| Work & money | Money tree |
| Your own | Succulent |

**Growing, wilting, recovering**
- Every plant has eight stages: Seed, Sprout, Seedling, Growing, Established, Flowering, Full bloom and Rare specimen. Crossing a stage animates the new growth in over three seconds.
- Watering a plant (checking in on the habit) plays a watering animation. A missed day costs half a point and the plant wilts a little. It can drop at most one stage, and it looks healthy again as soon as you return.
- Seven days in a row adds a growth bonus. Milestones at 7, 14, 30, 60, 90 and 180 days open a celebration card you can share.
- Rare specimen needs an unbroken 90-day streak.

**Using it every day**
- **Tap** a plant to open its card: streak, times tended, stage progress, a completion calendar, and *Water today* (with *Undo*).
- **Long-press** a plant to water it straight from the garden.
- Pinch to zoom, swipe up on *Today's tending* for a list view, or tap the watering can to see what still needs care.
- **Rhythms:** every day, weekdays, or any custom set of days. Schedule changes start tomorrow and never rewrite past days.
- **Gentle reminders** at a time you choose. They're scheduled on the device, and tapping one opens that habit's plant card.
- **Garden light follows the clock:** morning, afternoon, golden hour, evening and moonlight. Habits you've already watered glow faintly at night. You can also set the light by hand.
- **Share cards:** a 1080 × 1080 image of your garden, or of a milestone, with a caption like "Day 14 of Morning run 🌸 #HabitBotany".
- **Home-screen widget:** a resizable Android widget. Small sizes show one featured plant and its streak; wider sizes show the whole garden.
- **Archive** a habit and its plant stays behind as a dried memorial instead of disappearing.
- A **sample garden** lets new users look around before planting anything. Nothing they do there is saved.

**Free vs HabitBotany Pro (RevenueCat)**

| | Free | Pro ($9.99/month, $79.99/year, or $99.99 for life) |
|---|---|---|
| Active habits | 3 | Unlimited |
| History calendar | Last 2 weeks | Everything, with paging back through time |
| Garden palettes | Natural | + Spring, Summer, Autumn, Winter |
| Share cards | With a small watermark | No watermark |
| Grace day | – | One per month; it keeps a streak alive but earns no growth |
| Garden memories | – | Browse archived habits and their memorials |

**Rare seed packs** are $1.99 one-time purchases: Night-blooming jasmine (it opens at night), Bioluminescent succulent (it glows after dark), Rainbow eucalyptus, Ghost orchid, and Corpse flower (its rare-specimen streak is 180 days). They're purely cosmetic. A rare seed follows the same growth rules as every other plant, so buying one never gives an advantage.

## How we built it

- **Android:** Kotlin and Jetpack Compose (Material 3), with serif type and parchment surfaces for a botanical field-guide look.
- **Plants drawn in code:** every plant is drawn from its growth parameters with Bézier curves on a Compose `Canvas`. There are no plant image files. Because each drawing is a function of a continuous stage value, new growth unfurls by interpolating that value, and breeze, wilt and watering are just more parameters.
- **Growth engine:** `GrowthEngine` is a pure, deterministic function that replays a habit's history up to a date. The same code drives the garden, the widget, the share card and the unit tests.
- **Storage:** Room, with one completion per habit per day, frozen history for archived habits, and a transaction that allows one grace day per calendar month.
- **Reminders and widget:** WorkManager for per-habit local reminders that respect the schedule and today's check-in, an `AppWidgetProvider` that renders the garden to a bitmap, and `FileProvider` with the Android share sheet for the garden cards. OneSignal can be switched on with an app ID, and its notifications open the matching plant.
- **Monetization:** the RevenueCat Android SDK. The default offering holds the monthly and annual packages behind the `pro` entitlement. A separate `seeds` offering holds the five seed packs, each unlocking a `seed_*` entitlement, so owned seeds restore on any device. Prices shown in the shop come from the store listing through RevenueCat.

## Challenges we ran into

- **Stage rules that feel fair.** The brief's thresholds (5 of 7 days, 10 of 14, and so on) had to work for custom rhythms too. Windows are counted in scheduled days, so a weekday-only habit still grows at the right pace, and weekends never count as misses.
- **Hand-drawn, not geometric.** Asymmetric leaves, curved stems and petals that aren't perfect circles took many iterations to look organic at every stage and every size, from the widget up to a full-screen card.
- **Forgiveness without cheating.** A grace day protects a streak but adds no growth and doesn't count toward the unbroken 90-day Rare specimen streak, so it stays a kindness rather than a shortcut.

## Accomplishments that we're proud of

- A habit tracker that works without an account or a network connection. Your habits and history stay on your phone.
- One growth engine behind every surface, covered by unit tests.
- A monetization model with three layers: a genuinely useful free tier, a Pro subscription for utility, and purely cosmetic one-time seed packs.

## What we learned

A little forgiveness keeps people going. A plant that droops but recovers keeps them coming back far better than a streak that resets to zero. Designing the "missed day" state carefully mattered as much as designing the "full bloom" state.

## What's next for HabitBotany

- Publish on Google Play with the production RevenueCat offerings and OneSignal delivery.
- Cloud sync between devices for Pro, and limited-time seasonal seeds.
- Full-screen celebration animations for each species (the milestone card is the first step).
- The iOS version in SwiftUI, sharing the same RevenueCat entitlements.

## Built with

Kotlin · Jetpack Compose · Material 3 · Compose Canvas · Room · WorkManager · Android App Widgets · RevenueCat · OneSignal
