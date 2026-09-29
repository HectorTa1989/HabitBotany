import SwiftUI
import RevenueCat
import StoreKit
import HabitBotanyCore

struct GardenSettings: View {
    @EnvironmentObject private var store: GardenStore
    @EnvironmentObject private var billing: BillingStore
    @Environment(\.dismiss) private var dismiss
    @State private var shop = false
    @State private var demo = false
    @State private var manage = false
    @State private var notificationStatus = "Checking…"
    var body: some View {
        NavigationStack {
            Form {
                Section {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Make yourself\nat home.").font(.custom("Georgia", size: 30))
                        Text("Your garden grows at your pace.").font(.custom("Georgia-Italic", size: 15)).foregroundStyle(BotanyPalette.muted)
                    }.padding(.vertical, 12)
                }.listRowBackground(Color.clear)
                Section("In the garden") {
                    Toggle("Gentle garden sounds", isOn: $store.soundEnabled)
                    Picker("Season", selection: $store.theme) {
                        ForEach(GardenTheme.allCases) { theme in
                            Text(theme.rawValue.capitalized + (theme != .botanical && !billing.pro ? " · Pro" : "")).tag(theme)
                        }
                    }.disabled(!billing.pro)
                    Picker("Small widget plant", selection: $store.widgetPlant) {
                        Text("First active plant").tag(Optional<UUID>.none)
                        ForEach(store.active) { Text($0.name).tag(Optional($0.id)) }
                    }
                }
                Section("A gentle nudge") {
                    LabeledContent("Notifications", value: notificationStatus)
                    Button("Open notification settings") {
                        if let url = URL(string: UIApplication.openNotificationSettingsURLString) { UIApplication.shared.open(url) }
                    }
                    Text("Local reminders are refreshed when you visit. iOS can hold the next 60 reminders, up to 28 days ahead.").font(.footnote).foregroundStyle(BotanyPalette.muted)
                }
                Section {
                    Button { shop = true } label: { Label(billing.pro ? (billing.seedsAvailable ? "Your Pro garden & rare seeds" : "Your Pro garden") : "A little more room to grow", systemImage: "sparkles") }
                    Button("Restore purchases") { Task { await billing.restore() } }.disabled(!billing.configured || billing.busy)
                    Button("Manage subscription") { manage = true }
                }
                Section("A field guide") {
                    Button("Visit the sample garden") { demo = true }
                    Text("Water on your chosen days. Plants grow through eight stages; a missed day can wilt a plant, but never erase more than one stage. Return whenever you're ready.").font(.custom("Georgia", size: 14))
                    Text("An uninterrupted daily streak earns a rare specimen at 90 days, or 180 days for a corpse flower. Grace protects an ordinary streak but does not count toward legendary growth.").font(.footnote)
                    Text("Saved on this device with SwiftData. Cloud sync is not available in this version.").font(.footnote).foregroundStyle(BotanyPalette.muted)
                }
                Section {
                    Text("HABITBOTANY  ·  1.0\nA little care, every day.").font(.custom("Georgia-Italic", size: 12)).frame(maxWidth: .infinity).multilineTextAlignment(.center).foregroundStyle(BotanyPalette.muted)
                }.listRowBackground(Color.clear)
            }.scrollContentBackground(.hidden).gardenSheet()
                .toolbar { ToolbarItem(placement: .topBarTrailing) { Button("Done") { dismiss() } } }
                .sheet(isPresented: $shop) { GardenShop() }
                .fullScreenCover(isPresented: $demo) { SampleGardenView() }
                .manageSubscriptions(isPresented: $manage, billing: billing)
                .task {
                    let status = await UNUserNotificationCenter.current().notificationSettings().authorizationStatus
                    notificationStatus = status == .authorized || status == .provisional ? "Allowed" : "Off"
                }
        }
    }
}

struct GardenShop: View {
    @EnvironmentObject private var billing: BillingStore
    @Environment(\.dismiss) private var dismiss
    @State private var paywall = false
    @State private var manage = false
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 23) {
                    HStack {
                        Spacer()
                        PlantArt(species: .orchid, variety: .ivory, stage: 7, hour: 19).frame(width: 200, height: 220)
                        Spacer()
                    }
                    fieldLabel("HABITBOTANY PRO")
                    Text("Room for all\nyou want to become.").font(.custom("Georgia", size: 34))
                    Text("Unlimited habits. Your whole growing story. Four seasonal gardens. One gentle grace day each month. Garden memories and watermark-free sharing.")
                        .font(.custom("Georgia", size: 16)).lineSpacing(5).foregroundStyle(BotanyPalette.muted)
                    if billing.pro {
                        VStack(alignment: .leading, spacing: 8) {
                            Label(billing.proIsLifetime ? "Pro for life. Thank you." : "Your Pro garden is growing", systemImage: "checkmark.seal")
                                .font(.custom("Georgia", size: 17))
                            if !billing.proIsLifetime, let entitlement = billing.proEntitlement, let date = entitlement.expirationDate {
                                Text((entitlement.willRenew ? "Renews " : "Ends ") + date.formatted(date: .abbreviated, time: .omitted))
                                    .font(.footnote).foregroundStyle(BotanyPalette.muted)
                            }
                        }
                        Button("Manage subscription") { manage = true }.buttonStyle(GardenButton(secondary: true))
                    } else if !billing.configured {
                        Text("Purchases aren't available in this build yet. The free garden is ready to use.")
                            .font(.footnote).padding(18).background(.white.opacity(0.6), in: RoundedRectangle(cornerRadius: 16))
                    } else {
                        Button("See Pro plans") { paywall = true }.buttonStyle(GardenButton())
                        Text("Monthly, yearly, or once for life.").font(.custom("Georgia-Italic", size: 14)).foregroundStyle(BotanyPalette.muted)
                    }
                    if billing.usingTestStore {
                        Label("Test Store: purchases here are simulated.", systemImage: "hammer").font(.caption2).foregroundStyle(BotanyPalette.muted)
                    }
                    if billing.seedsAvailable {
                        Divider().padding(.vertical, 5)
                        Text("Something a little rare.").font(.custom("Georgia", size: 25))
                        Text("Permanent seed varieties. Same small acts of care, a different kind of beauty.").font(.custom("Georgia-Italic", size: 14)).foregroundStyle(BotanyPalette.muted)
                        ForEach(Variety.rare) { seed in
                            HStack(spacing: 18) {
                                PlantArt(species: seed.species, variety: seed, stage: 6, hour: 22).frame(width: 72, height: 100)
                                VStack(alignment: .leading, spacing: 8) {
                                    Text(seed.title).font(.custom("Georgia", size: 17))
                                    Text(seed == .corpseFlower ? "For the patient gardener. Legendary at 180 days." : "A little wonder in your daily ritual.").font(.caption).foregroundStyle(BotanyPalette.muted)
                                    if billing.owns(seed) {
                                        Label("In your seed collection", systemImage: "checkmark").font(.caption)
                                    } else if let package = billing.offerings?.all[seed.entitlement]?.availablePackages.first {
                                        Button("Unlock · \(package.storeProduct.localizedPriceString)") { Task { await billing.purchase(package) } }.font(.custom("Georgia", size: 14)).disabled(billing.busy)
                                    } else { Text("Not currently available").font(.caption2).foregroundStyle(BotanyPalette.muted) }
                                }
                                Spacer(minLength: 0)
                            }.padding(12).background(.white.opacity(0.4), in: RoundedRectangle(cornerRadius: 18))
                        }
                    }
                    if billing.busy { ProgressView("Tending to your purchase…").frame(maxWidth: .infinity) }
                    if let message = billing.message { Text(message).font(.footnote).foregroundStyle(BotanyPalette.muted) }
                    Button("Restore purchases") { Task { await billing.restore() } }.disabled(!billing.configured || billing.busy).frame(maxWidth: .infinity)
                    Text("Monthly and yearly subscriptions renew automatically unless canceled in your Apple account settings. " + (billing.seedsAvailable ? "Lifetime and rare seeds are one-time, permanent unlocks." : "Lifetime is a one-time, permanent unlock.") + " The App Store confirms the price before purchase.").font(.caption2).foregroundStyle(BotanyPalette.muted)
                    HStack {
                        Link("Terms of use", destination: URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!)
                        Spacer()
                        if let raw = Bundle.main.object(forInfoDictionaryKey: "PrivacyPolicyURL") as? String, let url = URL(string: raw), url.scheme == "https" { Link("Privacy", destination: url) }
                    }.font(.caption)
                }.padding(26)
            }.gardenSheet()
                .toolbar { ToolbarItem(placement: .topBarTrailing) { Button("Done") { dismiss() } } }
                .task { await billing.refresh() }
                .sheet(isPresented: $paywall) { ProPaywall() }
                .manageSubscriptions(isPresented: $manage, billing: billing)
        }
    }
}

struct CelebrationView: View {
    @EnvironmentObject private var store: GardenStore
    @EnvironmentObject private var billing: BillingStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    var habit: Habit
    var dismiss: () -> Void
    @State private var share: GardenShare?
    @State private var appeared = false
    var body: some View {
        ZStack {
            BotanyPalette.paper.ignoresSafeArea()
            TimelineView(.animation(minimumInterval: reduceMotion ? 60 : 1.0 / 24)) { timeline in
                let time = reduceMotion ? 0 : timeline.date.timeIntervalSinceReferenceDate
                Canvas { context, size in
                    if habit.species == .lotus {
                        for i in 0..<6 {
                            let r = (time * 20 + Double(i * 50)).truncatingRemainder(dividingBy: 330)
                            context.opacity = 0.25 * (1 - r / 330)
                            context.stroke(Path(ellipseIn: CGRect(x: size.width / 2 - r, y: size.height * 0.48 - r * 0.5, width: r * 2, height: r)), with: .color(BotanyPalette.moss), lineWidth: 2)
                        }
                    } else {
                        for i in 0..<35 {
                            let x = Double(i * 47 % 370) / 370 * size.width + sin(time + Double(i)) * 12
                            let y = (time * 26 + Double(i * 63)).truncatingRemainder(dividingBy: size.height)
                            context.opacity = 0.3
                            context.fill(Path(ellipseIn: CGRect(x: x, y: y, width: 5, height: 11)), with: .color(habit.species == .sunflower ? BotanyPalette.gold : Color(hex: 0xD7A1B1)))
                        }
                    }
                }
            }.allowsHitTesting(false)
            VStack(spacing: 24) {
                Spacer()
                fieldLabel("LOOK WHAT A LITTLE CARE CAN DO")
                Text("\(GrowthEngine.calculate(habit).streak) days\nof growing.").font(.custom("Georgia", size: 48)).multilineTextAlignment(.center)
                PlantArt(species: habit.species, variety: habit.variety, stage: Double(GrowthEngine.calculate(habit).stage)).frame(height: 260)
                    .scaleEffect(appeared ? 1 : 0.7).opacity(appeared ? 1 : 0)
                Text(habit.name).font(.custom("Georgia-Italic", size: 20))
                Text("Small promises. Beautiful roots.").font(.custom("Georgia", size: 15)).foregroundStyle(BotanyPalette.muted)
                Spacer()
                Button("Share this little milestone") { share = GardenExporter.card(habits: store.habits, theme: store.theme, pro: billing.pro, milestone: habit) }.buttonStyle(GardenButton())
                Button("Back to my garden", action: dismiss).font(.custom("Georgia", size: 15)).padding(.bottom, 20)
            }.padding(30)
        }.foregroundStyle(BotanyPalette.ink)
            .onAppear { withAnimation(reduceMotion ? nil : .easeInOut(duration: 1.5)) { appeared = true } }
            .sheet(item: $share) { ShareSheet(share: $0) }
    }
}

struct SampleGardenView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var hour = 17.0
    private let plants = sampleGarden()
    var body: some View {
        ZStack {
            LinearGradient(colors: GardenLight.sky(hour, theme: .botanical), startPoint: .top, endPoint: .bottom).ignoresSafeArea()
            VStack {
                HStack { Text("The sample garden").font(.custom("Georgia", size: 24)); Spacer(); Button("Done") { dismiss() } }.padding(24)
                Text("A glimpse of what your little rituals can become.").font(.custom("Georgia-Italic", size: 14))
                ScrollView {
                    TimelineView(.animation(minimumInterval: reduceMotion ? 60 : 1.0 / 24)) { timeline in
                        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())]) {
                            ForEach(Array(plants.enumerated()), id: \.element.id) { i, habit in
                                GardenBed(habit: habit, index: i, time: reduceMotion ? 0 : timeline.date.timeIntervalSinceReferenceDate, hour: hour, now: timeline.date, theme: .botanical)
                            }
                        }
                    }
                }
                VStack {
                    Text(GardenLight.name(hour: hour)).font(.custom("Georgia-Italic", size: 16))
                    Slider(value: $hour, in: 0...23).accessibilityLabel("Time of day")
                    Text("An example garden. Your habits stay yours.").font(.caption2)
                }.padding(26)
            }
        }.foregroundStyle(GardenLight.isNight(hour) ? .white : BotanyPalette.ink)
    }
}

import UserNotifications
