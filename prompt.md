# HabitBotany — Build Prompt
## Habit Tracker with a Living Procedural Garden
### Shipathon 2026 | SwiftUI (iOS primary) · Jetpack Compose (Android)

---

## The One-Line Pitch

Every habit you build grows a plant. Your consistency makes it HabitBotany. Your absence makes it wilt. Your garden is a living portrait of who you are right now.

---

## Why This Wins

Every habit tracker on the App Store looks like a spreadsheet with checkboxes. HabitBotany looks like a garden. But this is not decoration — the garden is the product. When your meditation habit is a fully HabitBotanyed orchid, missing a day feels like neglecting something alive. That emotional connection is what makes HabitBotany actually work as a habit tool, which is what makes it worth designing beautifully, which is why it wins Design Award.

The core insight: the reason most habit apps fail is that checking a box feels meaningless after day three. Watching a plant grow feels meaningful on day 90. HabitBotany solves the engagement problem through design — and that is exactly the argument a Design Award submission needs.

It simultaneously targets Peace Prize because habit formation is a genuine mental health and wellbeing intervention. It targets OneSignal because morning garden check-ins are a legitimate reason to send a thoughtful daily notification. And it has strong RevenueCat monetization because gardeners pay for rare seeds.

---

## Target Prizes

| Prize | Why HabitBotany Wins |
|---|---|
| **Design Award — $20,000** | A procedurally generated garden is beautiful by design. Judges will spend 10 minutes in the app. |
| **Peace Prize — $20,000** | Habit formation has proven mental health benefits. The garden metaphor reduces habit anxiety. |
| **OneSignal — $25,000** | "Your basil is ready to water" is the best push notification ever written. |
| **#BuildInPublic — $30,000** | Daily posts of plant growth stages, color palettes, and animation details are irresistible content |
| **HAMM Award — $20,000** | Rare seed packs and seasonal collections create a compelling IAP story beyond subscription |
| **Grand Prize — $100,000** | Habit apps are a massive market. A beautiful one with genuine word-of-mouth spreads. |

---

## Tech Stack

**iOS (primary platform):**
- SwiftUI for all interface elements
- SwiftUI Canvas for procedural plant drawing — every plant is drawn in code, not an image file. This is what makes the plants feel alive and animated.
- SwiftUI animations (withAnimation, spring, timing curves) for growth transitions, watering effects, wilting
- SwiftData for local persistence of habits, completion history, plant states, and garden layout
- UserNotifications framework for daily morning reminders
- RevenueCat SDK for subscription and one-time purchase management
- OneSignal SDK for scheduled and triggered push notifications
- UIKit UIGraphicsImageRenderer (wrapped in SwiftUI) for generating the shareable garden card image

**Android (secondary):**
- Jetpack Compose for all interface elements
- Compose Canvas for procedural plant drawing — same approach as iOS, different API
- Room database for persistence
- WorkManager for scheduled notification triggers
- RevenueCat SDK for Android
- OneSignal SDK for Android

**No backend required.** All plant state, growth calculations, and rendering are local. The only network calls are RevenueCat for subscription status and OneSignal for notification delivery.

If you add cloud sync for cross-device garden access (Pro feature), use Supabase REST API — simple, fast, and free tier handles Shipathon volume easily.

---

## Core Concept: Plant State Machine

Every habit in HabitBotany is backed by a plant. The plant has a state that changes based on the user's behavior. Understanding this state machine is the foundation of everything else in the app.

**Growth stages (0 through 7):**
- Stage 0 — Seed: just planted, a small oval in the soil
- Stage 1 — Sprout: two small leaves emerging, fragile
- Stage 2 — Seedling: a recognizable young plant, establishing itself
- Stage 3 — Growing: the plant's distinct shape is clear, actively developing
- Stage 4 — Established: full size, leafy, clearly healthy
- Stage 5 — Flowering: first buds appear, a milestone moment
- Stage 6 — Full HabitBotany: flowers open, the plant at its most beautiful, radiating health
- Stage 7 — Rare Specimen: a legendary version of the plant, unlocked at 90-day streak, visually distinct — larger, more ornate, a subtle glow effect

**Daily mechanics:**
- Complete a habit today → plant gains 1 progress point toward next stage
- Miss a habit today → plant loses 0.5 progress points (wilts slightly, but never more than one full stage)
- Complete after missing (within 48 hours) → plant recovers — wilt reverses with a healing animation
- Complete a habit 7 days in a row → plant jumps half a stage with a celebration animation
- Abandon a habit (archived by user) → plant remains in garden, dried/withered aesthetic, as a memorial

**Progress to next stage requires:**
- Stages 0→1: 2 consecutive completions
- Stages 1→2: 5 completions in 7 days
- Stages 2→3: 10 completions in 14 days
- Stages 3→4: 15 completions in 21 days
- Stages 4→5: 25 completions in 35 days
- Stages 5→6: 20 completions in 28 days (final push to full HabitBotany)
- Stage 6→7: 90-day streak (no misses allowed — this is the legendary achievement)

These thresholds are designed so that consistent daily habits reach Full HabitBotany in approximately 100 days, which is both achievable and meaningful.

---

## Plant Species and Visual Design

Each habit category maps to a plant species. The mapping is thematic and intuitive. The plant species determines the visual shape at every growth stage — same state machine, radically different appearance.

**Habit categories and their plants:**

**Health / Exercise** → Sunflower. Starts as a small round seed in soil. Grows a thick green stalk progressively. Leaves emerge in pairs. At full HabitBotany, a large yellow flower head with detailed petal arrangement, facing slightly toward the viewer. At legendary stage, the sunflower is enormous, with a warm golden glow around the petals.

**Mindfulness / Meditation** → Lotus. Starts as a single bud at water level. The plant exists in a small circular water feature rendered within the garden plot. Leaves spread across the water. At full HabitBotany, the lotus flower opens fully, petals arranged in concentric rings. At legendary stage, subtle animated ripples extend from the flower across the water surface.

**Learning / Reading** → Bamboo. Starts as a single thin shoot. Grows in characteristic segmented sections. New shoots appear beside the original. At full HabitBotany, a dense grove of bamboo with subtle leaf detail. At legendary stage, the bamboo sways gently in a simulated breeze — a looped animation.

**Sleep / Rest** → Lavender. Starts as small grey-green stems. Grows into a rounded bush shape. At flowering stage, purple flower spikes emerge from the top. At full HabitBotany, a full lavender bush with dense purple flowers, a gentle purple haze rendered around it. At legendary stage, tiny animated bees visit the flowers.

**Creative Work** → Orchid. Starts as a single stem with a leaf. An aerial root extends from the base. At mid stages, an arching stem develops. At full HabitBotany, three to five orchid flowers hang from the arching stem — complex petal shapes in a chosen color (user selects orchid color variety at planting). At legendary stage, additional flower spikes emerge.

**Social / Relationships** → Cherry Blossom sapling. Starts as a thin trunk with two branches. Grows by adding branch complexity. At flowering stage, pink buds appear across branches. At full HabitBotany, the tree is covered in dense blossom clusters. At legendary stage, petals drift downward in a looped particle animation.

**Finance / Work** → Money Tree (Pachira). Starts as a braided trunk base. Grows upward with a distinctive braided stem pattern. Leaves emerge in groups of five (palmate). At full HabitBotany, a bushy canopy of palmate leaves. At legendary stage, small golden coins appear nestled among the leaves.

**Custom habits** → Succulent (default). A versatile, recognizable shape that works for any habit category without a specific plant. Starts as a small rosette. Grows wider and adds satellite rosettes at its base. At full HabitBotany, a large succulent cluster with a flowering spike in the center.

**Wilted states:** Every plant has a wilt variant for each growth stage. When a habit is missed, the plant's colors desaturate by 30%, leaves droop slightly (change their angle in the drawing), and a small drooping animation plays. Multiple missed days increase the droop. The wilt should feel sad but not hopeless — the plant is clearly recoverable.

---

## The Garden View (Main Screen)

The garden is the home screen. It fills the entire display. No tabs, no navigation bar visible by default — just the garden.

**Garden layout:** A top-down view of a garden plot divided into individual plant beds. Each habit occupies one bed. The beds are arranged in a grid pattern, but the grid is not perfectly regular — slight position variation gives it an organic feel. The garden has a soil background (warm brown, slight texture), a perimeter fence or stone border, and ambient environmental details like small pebbles, decorative stones, and a watering can prop in one corner.

**Perspective:** Slightly isometric — tilted at approximately 20 degrees from overhead. This gives depth to the plant beds and makes taller plants feel tall. Plants grow upward, toward the viewer, making them more expressive.

**Time of day:** The garden's ambient light changes with the real clock. Morning (6am–10am): soft golden light from the upper left. Midday (10am–4pm): bright, full light, all colors at maximum saturation. Afternoon (4pm–7pm): warm amber light, long shadows. Evening (7pm–10pm): purple-blue dusk, plants glow slightly against the darker sky. Night (10pm–6am): a moon is visible, the garden is lit softly by moonlight, completed habits for the day emit a gentle glow.

**Interactions:**
- Tap any plant → open the habit detail card. Shows: habit name, current streak, completion history calendar, plant stage, growth progress bar, completion button for today.
- Long press any plant → quick complete (checks off the habit for today immediately, plays watering animation). 
- Pinch to zoom → zoom into an individual plant to see its full detail up close.
- Swipe from bottom → open the habit list view (alternative to garden for users who prefer a list).
- Tap the watering can prop → show a summary of which habits still need completing today.

**Watering animation:** When a habit is completed (either from the detail card or via long press), a brief watering animation plays directly over that plant. Small water droplet particles fall from above the plant, the plant sways slightly, and its colors briefly saturate beyond normal — a moment of visible health. This animation is the emotional payoff of completing a habit. It must feel satisfying. The droplets should glitter briefly before disappearing.

**Growth animation:** When a plant reaches a new stage, it does not instantly change appearance. The new growth animates in over 3 seconds — new leaves unfurl, the stem extends, new branches reach outward. A small sparkle particle effect accompanies this. The animation is triggered immediately when the stage threshold is crossed, even if the user is in the middle of using the app. Growth should feel like a surprise gift.

**Empty beds:** When a user has no habits, the garden shows empty beds with small "+" markers in each one and a gentle prompt: "Plant your first habit." As habits are added, beds fill one by one. An empty bed looks like prepared soil — dark, tilled, ready.

---

## Core Features

### Adding a Habit

Tap any empty bed or the "+" button (top right, appears on tap). A bottom sheet slides up with:

- Habit name (text field, required, placeholder examples: "Morning run," "Read 20 pages," "Meditate")
- Category selector (horizontally scrollable row of category pills, each with a plant preview thumbnail at Stage 4 — so the user knows which plant they're getting)
- Reminder time (time picker — sets a daily OneSignal notification for this habit)
- Frequency (every day / weekdays only / custom days — checkboxes for each day of the week)

Confirm taps "Plant it" — the button label, not "Save" or "Add." A seed animation plays as the new plant appears in the selected bed.

### Habit Detail Card

Slides up from the bottom when a plant is tapped. Shows:

The plant rendered at its current stage, large, centered in the card. Below: habit name in large bold type. Streak counter with a fire emoji: "🔥 24 days." Growth progress bar showing percentage progress to next stage, with the next stage name labeled at the end.

Completion button: a large circular button labeled "Water today" with a water drop icon. Green when available to complete, grey with a checkmark when already completed today. Tapping it plays the watering animation on both the full-screen plant in the card and the plant in the garden below.

Completion history: a 4-week calendar grid showing green dots for completed days, empty circles for missed days, and grey for future days. This lets users see their pattern at a glance. Longer history available by scrolling (Pro feature — free tier shows 2 weeks only).

Habit settings: accessible via a gear icon. Change name, change reminder time, archive habit (which begins the "dried and wilted memorial" state rather than deleting).

### Garden Card — Shareable Image

Accessible from a camera icon in the top left of the main garden view. Generates a 1080×1080 PNG of the current garden view at the current time of day, with a tasteful "HabitBotany" watermark in the corner (free tier) or no watermark (Pro). The image is cropped to show the garden only, without any UI chrome.

The share sheet opens immediately. The suggested text is pre-populated: "Day [streak] of [most advanced habit name] 🌸 #HabitBotany." This is designed to be posted to Instagram, TikTok, and Reddit. The garden card is the viral sharing mechanic — it is beautiful by construction.

### Streak Celebrations

When a habit reaches 7, 14, 30, 60, and 90 days, a full-screen celebration animation plays briefly. The celebration is themed to the plant: sunflower habits shower the screen with sunflower petals, lotus habits ripple water rings across the display. A celebration card is generated automatically and offered for sharing. This moment should feel like a genuine achievement — not a confetti gif, but something that matches the emotional aesthetic of the garden.

### Widget (Home Screen)

A small and medium home screen widget showing the garden (or a single plant the user selects). The small widget shows one plant with its current growth stage and streak count. The medium widget shows the full garden layout at small scale. Widgets update at the time of the user's habit reminders and once more in the evening. On iOS, implemented via WidgetKit.

---

## RevenueCat Monetization

**Free tier:**
- Up to 3 habits simultaneously
- All plant species available
- 2-week completion history
- Garden card sharing with watermark
- Daily reminder notifications (OneSignal)
- Home screen widgets

**HabitBotany Pro — $4.99/month or $34.99/year:**
- Unlimited habits
- Full completion history (all time)
- Garden card sharing without watermark
- Cloud sync across devices (Supabase)
- Seasonal garden themes: Spring, Summer, Autumn, Winter (ambient color palette shifts, different pebble and border designs)
- Streak recovery grace — one "free day" per month that does not break a streak
- Archive view: see all past habits and their plant memorials

**Rare Seed Packs — one-time purchases, $1.99 each:**
These are the most compelling IAP for HAMM Award judges. Rare seeds unlock plant variants not available in the default species set:

- Night-HabitBotanying Jasmine: a flower that only fully opens in the evening time-of-day view
- Bioluminescent Succulent: glows with a subtle blue-green in the night garden view
- Rainbow Eucalyptus: the bark progressively reveals different colors at each growth stage
- Ghost Orchid: white, ethereal, semi-transparent appearance
- Corpse Flower: a slow-growing, dramatic plant for the most determined habit builders — only reaches legendary stage at 180 days

Rare seeds are cosmetic only — they follow the same state machine as regular plants. Buying a rare seed does not give any habit-building advantage. The rarity is aesthetic. Gardeners will buy these because they want their garden to be beautiful, not because they want to cheat.

For HAMM judges: the monetization architecture has three layers — subscription for utility features, consumable purchases for cosmetics, and a clear free tier that creates genuine habit engagement before asking for money. The rare seed model has excellent LTV because collectors return each season for new limited-time rare seeds.

**Limited seasonal seeds** (Pro-only, new each quarter): seeds themed to the current season, available for 8 weeks, then retired. This drives Pro subscription retention — users who want next season's seed must remain subscribed.

---

## OneSignal Notification Design

The daily reminder notification is the most important notification in the app. It must feel like the garden itself — warm, alive, and personal.

The notification copy is dynamically assembled from the user's current habit states. Here are the templates:

- "Your [plant name] is ready to be watered. 💧" (when a habit has not been completed today and a reminder time is set)
- "[Habit name] — day [streak]. Your [plant] is counting on you. 🌱"
- "A new growth stage is within reach. [Habit name] is almost ready to HabitBotany. 🌸"
- "Your garden misses you. [Most overdue habit name] hasn't been watered in [N] days. 🌿"
- "Congratulations — [habit name] hit [N] days! Your [plant name] is glowing. 🌟" (streak milestone notification, sent immediately when milestone is reached)

The notification includes the plant species emoji relevant to the habit being reminded about. This small detail makes the notification feel like it's actually about the garden, not just a generic habit reminder. Tapping the notification deep-links directly to that plant's detail card.

For OneSignal prize judges: each notification has a clear user benefit (reminding them to do something they signed up to do), personalization (it mentions the specific habit and plant), and emotional resonance (the garden framing). The milestone notifications are triggered by app events, not scheduled — demonstrating the conditional notification capability. Opt-out rate for these notifications should be very low because users who set up a garden want the garden-themed reminders.

---

## Design Direction

**Palette:** The garden uses a naturalistic color system. Soil is warm sienna. Grass borders are muted sage. Individual plant colors are saturated and vivid but not neon — the richness of real botanical illustration rather than cartoon brightness.

The UI chrome (the habit list view, detail cards, paywall) should recede behind the garden — dark cream or off-white surfaces that feel like parchment or watercolor paper. Typography is serif: Georgia or a similar serif system font suggests the botanical field guide aesthetic. Headings are warm brown. Body text is dark charcoal, not pure black.

**Plant rendering principles:** All plants are drawn programmatically using Bezier curves and simple shapes. The aesthetic should look hand-drawn and organic, not geometric. Leaves have slight asymmetry. Petals are not perfect circles. Stems have slight curvature. This hand-drawn quality is what makes the plants feel alive rather than like icons.

Every plant is drawn fresh from its state parameters on every render. There are no static images. This means plants can be animated by interpolating their drawing parameters — a leaf unfurls by interpolating its curve control points from closed to open. This is the technical secret that makes growth animations and watering animations possible without video assets.

**Sound design:** Soft, optional. A gentle water droplet sound on habit completion. A soft chime on growth stage advancement. A quiet rustling on garden scroll. All sounds are off by default and respecting the device silent switch absolutely. Good design includes knowing when not to play a sound.

---

## Onboarding

Three screens, then into the garden immediately.

Screen 1: The garden view, fully animated, showing a sample garden with five plants at different growth stages, cycling through a time-lapse from morning to evening. No text on this screen except a small "Let's plant your first habit" button at the bottom.

Screen 2: The habit creation flow — but presented as "choose your first seed." The category selector is the focal point. Large plant previews at Stage 6 (full HabitBotany) so users can see what they're working toward.

Screen 3: The garden with their first plant as a seed. A single instruction: "Come back tomorrow to watch it grow." Then full app access.

No tutorial overlays. No feature walkthroughs. The app teaches itself through use.

---

## Shipathon-Specific Notes

**Demo video (2 minutes):** Open with the garden at golden hour — five plants at different stages, the lighting beautiful. Time-lapse through morning to dusk. Cut to completing a habit — the watering animation. Cut to a growth stage advancement — the unfurling animation. Cut to a 30-day streak celebration. Cut to the garden card being shared to Instagram. Show the paywall for one second (rare seed pack), then the garden at night with the bioluminescent succulent glowing. Close on the app icon and "Available on the App Store."

**#BuildInPublic strategy:** The plant drawing progression is extraordinary content. Post a leaf being drawn with Bezier curves on day 3. Post the first growth animation on day 6. Post the first complete plant at all 7 stages on day 9. Post the time-of-day lighting system on day 12. The garden at night with the bioluminescent succulent on day 14. These posts will be shared by design and developer communities because the technique is interesting and the output is beautiful.

**Peace Prize framing:** In the devpost submission, frame HabitBotany around the research on habit formation and behavioral psychology. The garden metaphor specifically addresses the two biggest failure modes in habit apps: lack of immediate emotional reward (addressed by the watering animation and visual growth) and fear of failure breaking progress (addressed by the wilt recovery mechanic and the 48-hour grace period). The design is intentionally designed to reduce habit anxiety — strict streak counters create anxiety; a living garden creates nurturing. This framing is genuine, not manufactured.

**Community seeding:** Post the garden screenshot to r/HabitTracking, r/productivity, r/iosapps, and r/androidapps immediately on launch. The garden screenshot is inherently shareable — Reddit users will post their own gardens in the comments within 24 hours, creating organic word-of-mouth.

---

## Build Timeline (18 days)

**Days 1–2:** SwiftData models for Habit, Completion, PlantState. Growth stage calculator. State machine logic. Test without any UI.

**Days 3–5:** Plant rendering engine. Implement 3 plant species at all 7 growth stages using SwiftUI Canvas. Sunflower, succulent, and lotus first. Get the drawing system right — all other plants follow the same pattern.

**Days 6–7:** Garden view layout. Top-down tilted perspective. Plant beds. Soil texture. Place the first three plants in the garden. Time-of-day lighting system.

**Day 8:** Watering animation and growth animation. These are the emotional core of the product — invest real time here.

**Days 9–10:** Remaining plant species (bamboo, lavender, orchid, cherry blossom, money tree). Each takes approximately 2–3 hours with the drawing system established.

**Day 11:** Habit detail card. Completion calendar. Habit creation flow.

**Day 12:** Streak celebrations. Full-screen celebration animations.

**Day 13:** RevenueCat paywall. Rare seed packs as one-time purchases. Seasonal themes as Pro feature.

**Day 14:** OneSignal daily reminders with dynamic copy generation.

**Day 15:** Garden card export and sharing. Home screen widget.

**Day 16:** Polish. Onboarding. Sound design. Edge cases.

**Days 17–18:** TestFlight beta, App Store submission.
