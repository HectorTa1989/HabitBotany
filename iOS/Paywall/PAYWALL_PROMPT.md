# Prompt for the RevenueCat paywall

Paste the prompt below into RevenueCat's paywall builder (Offering `default` → Paywall → create with AI) and upload `paywall-hero-orchid.png` from this folder as the hero image.

---

Design a single-screen paywall for **HabitBotany**, an iOS habit tracker where every habit grows a hand-drawn plant in a living garden. The paywall must feel like a page from a vintage botanical field guide, matching the app's quiet, warm, hand-drawn style. It should be calm and generous, not flashy, pushy or "techy".

**Colours (light mode only, the app has no dark mode):**
- Background: warm parchment `#F4F0E4`, flat or with a very subtle paper texture. No gradients to bright colours.
- Main text: dark ink brown `#403C2E`.
- Secondary text: muted olive grey `#827E6C`.
- Primary accent (buttons, selected plan, checkmarks): moss green `#52664B`, with parchment `#F4F0E4` text on it.
- Highlight (the savings badge only): antique gold `#C6A363`.
- Unselected plan cards: moss green at about 8% opacity on the parchment, with a thin `#52664B` outline at 20% opacity. The selected card gets a 1.5 pt solid moss outline and a moss checkmark.
- Do not use pure white, pure black, red, blue or neon colours.

**Typography:**
- Headings and plan names: a classic serif, **Georgia** (or Libre Baskerville / Lora if Georgia isn't available).
- Taglines and small notes: the same serif in *italic*.
- Legal footer: a small system sans-serif is fine.
- Generous line spacing; sentence case, never all-caps headlines.
- One small spaced-out caps label above the headline is the only exception.

**Layout, top to bottom:**
1. Leave the top-right corner (about 60 × 60 pt) empty. The app draws its own close button there, so **do not add a close button**.
2. Hero image: the uploaded ivory orchid illustration, centred, about 200 pt tall, on the parchment background with no frame or card around it.
3. Small label in spaced caps, muted colour: `HABITBOTANY PRO`
4. Headline (serif, about 32 pt, two lines): **Room for all you want to become.**
5. Subtitle (italic serif, muted): *A little more room to bloom.*
6. Benefits list, five rows, each with a small moss-green leaf or checkmark icon:
   - Unlimited habits, not just three
   - Your whole growing story, every day of history
   - Four seasonal garden palettes
   - One gentle grace day each month
   - Garden memories and watermark-free garden cards
7. Three plan cards, stacked vertically, full width, rounded corners (about 18 pt). Show the price and period clearly on each:
   - **Yearly**: $79.99 / year. Preselected. A small gold pill badge reading "Save 33%". Secondary line: "Just $6.67 a month".
   - **Monthly**: $9.99 / month.
   - **Lifetime**: $99.99 once. Secondary line: "Pay once, grow forever".

   Use the package prices and periods from the offering (monthly `$rc_monthly`, annual `$rc_annual`, lifetime `$rc_lifetime`); don't hard-code them.
8. Primary button: full width, moss green `#52664B`, rounded (about 18 pt), serif text in parchment, label **Grow with Pro**.
9. Under the button, a small italic muted line: *Cancel anytime. Your free garden keeps growing either way.*
10. Footer row, small muted text: **Restore purchases · Terms of Use · Privacy Policy**. All three must be tappable links.
11. A small disclosure line under the footer: "Subscriptions renew automatically unless cancelled at least 24 hours before the end of the period. Lifetime is a one-time purchase."

**Tone of the copy:** gentle, encouraging and nature-themed ("grow", "tend", "bloom"). No urgency tricks, countdowns, "limited time" or exclamation marks. No emoji.

**Must keep (App Store requirements):**
- The price and billing period of every plan are clearly visible.
- The auto-renewal disclosure is shown.
- Terms of Use and Privacy Policy links are present.
- A Restore purchases button is present.

---

## After it's generated

- Terms of Use link: `https://www.apple.com/legal/internet-services/itunes/dev/stdeula/` (Apple's standard licence, as the app uses), or your own terms page.
- Privacy Policy link: your hosted privacy policy URL (still to be created).
- If you later change prices, the "Save 33%" and "$6.67 a month" lines must change too. Prefer the builder's variables for relative discount and price per month, if it offers them, so they stay correct automatically.
- Check it on a small iPhone size (iPhone SE / 13 mini) in the builder's preview. The whole screen should fit, or scroll without hiding the button.
