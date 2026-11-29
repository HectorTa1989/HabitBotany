import SwiftUI
import HabitBotanyCore

enum GardenSheet: String, Identifiable {
    case plant, list, pending, settings, shop, paywall
    var id: String { rawValue }
}

struct GardenHome: View {
    @EnvironmentObject private var store: GardenStore
    @EnvironmentObject private var billing: BillingStore
    @Environment(\.scenePhase) private var phase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage("onboardingFinished") private var onboarded = false
    @State private var onboardingStep = 0
    @State private var sheet: GardenSheet?
    @State private var manageSubscription = false
    @State private var share: GardenShare?
    @State private var zoom: CGFloat = 1
    @GestureState private var pinch: CGFloat = 1
    @State private var sample = sampleGarden()
    #if DEBUG
    // The simulator demo is recorded from real XCTest taps. This small, fading
    // indicator makes those touches legible in the exported App Store video.
    @State private var demoTouch: CGPoint?
    @State private var demoTouchVisible = false
    #endif
    private var onboarding: Bool { !onboarded && store.habits.isEmpty }

    // The garden view is split into small pieces: as one expression it is at the edge of what the Swift
    // type checker solves in reasonable time.
    var body: some View {
        lifecycle(presentations(garden))
    }

    private var garden: some View {
        TimelineView(.animation(minimumInterval: reduceMotion ? 60 : 1.0 / 24)) { timeline in
            scene(at: timeline.date)
        }
    }

    private func scene(at date: Date) -> some View {
        var hour: Double = onboarding ? (date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 30) / 30 * 24) : Double(Calendar.current.component(.hour, from: date))
        #if DEBUG
        if UserDefaults.standard.object(forKey: "demoHour") != nil { hour = UserDefaults.standard.double(forKey: "demoHour") }
        #endif
        let night = GardenLight.isNight(hour)
        return ZStack {
            LinearGradient(colors: GardenLight.sky(hour, theme: store.theme), startPoint: .topLeading, endPoint: .bottomTrailing).ignoresSafeArea()
            ambient(hour: hour)
            VStack(spacing: 0) {
                if !onboarding { header(hour: hour, night: night) }
                Spacer(minLength: 0)
                beds(at: date, hour: hour, night: night)
                Spacer(minLength: 0)
                bottom(night: night)
            }
            #if DEBUG
            if demoTouchVisible, let demoTouch {
                Circle()
                    .stroke(Color.white.opacity(0.9), lineWidth: 3)
                    .background(Circle().fill(BotanyPalette.moss.opacity(0.30)))
                    .frame(width: 58, height: 58)
                    .position(demoTouch)
                    .allowsHitTesting(false)
                    .transition(.scale.combined(with: .opacity))
                    .accessibilityHidden(true)
            }
            #endif
        }
        #if DEBUG
        .simultaneousGesture(SpatialTapGesture().onEnded { value in
            guard ProcessInfo.processInfo.arguments.contains("-demoTouchIndicators") else { return }
            demoTouch = value.location
            withAnimation(.easeOut(duration: 0.12)) { demoTouchVisible = true }
            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(500))
                withAnimation(.easeIn(duration: 0.20)) { demoTouchVisible = false }
            }
        })
        #endif
    }

    private func beds(at date: Date, hour: Double, night: Bool) -> some View {
        let plants: [Habit] = onboarding ? sample : store.habits
        return ScrollView {
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 3), GridItem(.flexible(), spacing: 3)], spacing: 0) {
                ForEach(Array(plants.enumerated()), id: \.element.id) { index, habit in
                    plantedBed(habit, index: index, at: date, hour: hour)
                }
                if !onboarding {
                    ForEach(0..<max(1, 4 - plants.count), id: \.self) { index in
                        emptyBed(index: index, first: plants.isEmpty, night: night)
                    }
                }
            }
            .padding(.horizontal, 16).padding(.top, 20).padding(.bottom, 20)
            .scaleEffect(min(1.8, max(0.8, zoom * pinch)))
        }
        .scrollIndicators(.hidden)
        .simultaneousGesture(MagnifyGesture().updating($pinch) { value, state, _ in state = value.magnification }.onEnded { value in zoom = min(1.8, max(0.8, zoom * value.magnification)) })
    }

    private func plantedBed(_ habit: Habit, index: Int, at date: Date, hour: Double) -> some View {
        let time: Double = reduceMotion ? 0 : date.timeIntervalSinceReferenceDate
        let stage = GrowthEngine.calculate(habit, today: store.today).title
        let watered = habit.completions.contains(store.today)
        return GardenBed(habit: habit, index: index, time: time, hour: hour, waterStart: store.watering[habit.id], now: date, theme: store.theme, showName: !onboarding)
            .onTapGesture { if !onboarding { store.selected = habit.id } }
            .onLongPressGesture { if !onboarding { store.water(habit.id) } }
            .transition(.scale(scale: 0.35, anchor: .bottom).combined(with: .opacity))
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(habit.name), \(stage)")
            .accessibilityValue(watered ? "Watered today" : "Not watered today")
            .accessibilityAddTraits(.isButton)
            .accessibilityAction(named: "Open habit") { store.selected = habit.id }
            .accessibilityAction(named: "Water today") { store.water(habit.id) }
    }

    private func emptyBed(index: Int, first: Bool, night: Bool) -> some View {
        Button { openPlanting() } label: {
            VStack(spacing: 8) {
                ZStack {
                    SoilBed(theme: store.theme, index: index).frame(height: 70)
                    Image(systemName: "plus").font(.system(size: 23, weight: .ultraLight)).foregroundStyle(Color(hex: 0xE5D5AF))
                }.padding(.top, 105)
                Text(first ? "Plant your first habit" : "Room to grow").font(.custom("Georgia-Italic", size: 12))
                    .foregroundStyle(night ? Color.white.opacity(0.7) : BotanyPalette.muted)
            }.frame(height: 225)
        }.buttonStyle(.plain).accessibilityLabel("Plant a new habit")
    }

    @ViewBuilder private func bottom(night: Bool) -> some View {
        if onboarding {
            Button("Let's plant your first habit") { onboardingStep = 1; sheet = .plant }
                .buttonStyle(GardenButton()).padding(.horizontal, 32).padding(.bottom, 40)
        } else if !onboarded {
            VStack(spacing: 18) {
                Text("Come back tomorrow\nto watch it grow.").font(.custom("Georgia", size: 25)).multilineTextAlignment(.center)
                Button("Into my garden") { onboarded = true }.buttonStyle(GardenButton())
            }.padding(28)
        } else { footer(night: night) }
    }

    @ViewBuilder private func sheetContent(_ item: GardenSheet) -> some View {
        switch item {
        case .plant: PlantHabitSheet(firstSeed: onboardingStep == 1)
        case .list: HabitListSheet(pendingOnly: false)
        case .pending: HabitListSheet(pendingOnly: true)
        case .settings: GardenSettings()
        case .shop: GardenShop()
        case .paywall: ProPaywall()
        }
    }

    private var selectedHabit: Binding<Habit?> {
        Binding(get: { store.selected.flatMap { id in store.habits.first { $0.id == id } } }, set: { store.selected = $0?.id })
    }

    private var celebration: Binding<Habit?> {
        Binding(get: { sheet == nil && store.selected == nil ? store.celebration : nil }, set: { store.celebration = $0 })
    }

    private var errorShown: Binding<Bool> {
        Binding(get: { store.error != nil }, set: { if !$0 { store.error = nil } })
    }

    private func presentations<Content: View>(_ content: Content) -> some View {
        content
            .sheet(item: $sheet) { item in sheetContent(item) }
            .sheet(item: selectedHabit) { habit in HabitDetail(id: habit.id) }
            .sheet(item: $share) { ShareSheet(share: $0) }
            .manageSubscriptions(isPresented: $manageSubscription, billing: billing)
            .fullScreenCover(item: celebration) { habit in CelebrationView(habit: habit, dismiss: { store.celebration = nil }) }
            .alert("A moment in the garden", isPresented: errorShown) {
                Button("OK", role: .cancel) { store.error = nil }
            } message: { Text(store.error ?? "") }
    }

    private func lifecycle<Content: View>(_ content: Content) -> some View {
        content
            .task {
                store.refresh(); await billing.refresh(); store.enforceEntitlements(pro: billing.pro)
                #if DEBUG
                // Launch arguments for testing the purchase screens in a simulator.
                if ProcessInfo.processInfo.arguments.contains("-showProPaywall") { sheet = .paywall }
                if ProcessInfo.processInfo.arguments.contains("-showShop") { sheet = .shop }
                if ProcessInfo.processInfo.arguments.contains("-showCustomerCenter") { manageSubscription = true }
                #endif
            }
            .onChange(of: phase) { _, value in
                if value == .active { store.refresh(); Task { await billing.refresh() } }
            }
            .onReceive(Timer.publish(every: 60, on: .main, in: .common).autoconnect()) { _ in
                if store.today != Day() { store.refresh() }
            }
            .onChange(of: billing.pro) { _, value in store.enforceEntitlements(pro: value) }
            .onOpenURL { url in
                guard url.scheme == "habitbotany" else { return }
                if url.host == "habit", let id = UUID(uuidString: url.lastPathComponent) { sheet = nil; store.selected = id }
            }
            .transaction { if reduceMotion { $0.disablesAnimations = true } }
    }

    private func openPlanting() { sheet = billing.pro || store.active.count < 3 ? .plant : .paywall }
    private func header(hour: Double, night: Bool) -> some View {
        VStack(spacing: 20) {
            HStack {
                roundButton("camera", label: "Share your garden") { share = GardenExporter.card(habits: store.habits, theme: store.theme, pro: billing.pro) }
                Spacer()
                Text("H A B I T B O T A N Y").font(.system(size: 10, weight: .semibold, design: .serif)).tracking(1.8)
                Spacer()
                roundButton("plus", label: "Plant a habit", action: openPlanting)
            }
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 7) {
                    Text("Your little\ncorner of growth.").font(.custom("Georgia", size: 34)).lineSpacing(-1)
                    Text(GardenLight.name(hour: hour)).font(.custom("Georgia-Italic", size: 14)).opacity(0.7)
                }
                Spacer()
                VStack(spacing: 4) {
                    Image(systemName: night ? "moon.stars" : "sun.max").font(.system(size: 27, weight: .ultraLight))
                    Text(Date(), format: .dateTime.day().month(.abbreviated)).font(.system(size: 10)).textCase(.uppercase)
                }.padding(.top, 7)
            }
        }.foregroundStyle(night ? Color(hex: 0xF2E8D0) : BotanyPalette.ink).padding(.horizontal, 26).padding(.top, 14)
    }
    private func footer(night: Bool) -> some View {
        VStack(spacing: 18) {
            HStack(spacing: 10) {
                Image(systemName: "drop.fill").font(.system(size: 11)).foregroundStyle(BotanyPalette.moss)
                Text(store.pending.isEmpty ? "All cared for. Take a breath." : "\(store.wateredCount) watered · \(store.pending.count) waiting for a little care")
                    .font(.custom("Georgia-Italic", size: 13))
            }.padding(.horizontal, 18).padding(.vertical, 11).background(BotanyPalette.paper.opacity(0.78), in: Capsule())
            HStack {
                roundButton("slider.horizontal.3", label: "Garden settings") { sheet = .settings }
                Spacer()
                Button { sheet = .list } label: {
                    VStack(spacing: 5) { Capsule().frame(width: 26, height: 3).opacity(0.4); Text("MY HABITS").font(.system(size: 9, weight: .medium)).tracking(2) }.frame(width: 100, height: 44)
                }.buttonStyle(.plain)
                Spacer()
                roundButton("drop", label: "Habits waiting for water") { sheet = .pending }
            }.foregroundStyle(night ? Color(hex: 0xF2E8D0) : BotanyPalette.ink)
        }.padding(.horizontal, 28).padding(.bottom, 12)
        .gesture(DragGesture(minimumDistance: 20).onEnded { if $0.translation.height < -30 { sheet = .list } })
    }
    private func ambient(hour: Double) -> some View {
        GeometryReader { geometry in
            if GardenLight.isNight(hour) {
                Circle().fill(Color(hex: 0xF8E6B5).opacity(0.7)).frame(width: 32, height: 32).blur(radius: 1).offset(x: geometry.size.width - 90, y: 205)
            }
            Ellipse().fill(Color.white.opacity(0.08)).frame(width: 650, height: 280).rotationEffect(.degrees(-35)).offset(x: -190, y: 320)
        }.allowsHitTesting(false).accessibilityHidden(true)
    }
}

struct GardenBed: View {
    var habit: Habit
    var index: Int
    var time: Double
    var hour: Double
    var waterStart: Date?
    var now: Date
    var theme: GardenTheme
    var showName = true
    var body: some View {
        let growth = GrowthEngine.calculate(habit)
        VStack(spacing: 2) {
            ZStack(alignment: .bottom) {
                SoilBed(theme: theme, index: index).frame(height: 66).offset(y: 2)
                PlantArt(species: habit.species, variety: habit.variety, stage: Double(growth.stage), wilt: growth.wilt, time: time, hour: hour, watered: habit.completions.contains(Day()))
                    .frame(height: 194).padding(.bottom, 9)
                WaterParticles(start: waterStart, time: now)
            }.frame(height: 205).offset(x: index % 2 == 0 ? -2 : 3, y: index % 2 == 0 ? 6 : -5)
            if showName {
                Text(habit.name).font(.custom("Georgia", size: 12)).lineLimit(1)
                    .foregroundStyle(GardenLight.isNight(hour) ? .white.opacity(0.9) : BotanyPalette.ink)
                HStack(spacing: 4) {
                    if habit.completions.contains(Day()) { Image(systemName: "checkmark").font(.system(size: 7, weight: .bold)) }
                    Text(habit.archived == nil ? "\(growth.streak) days of care" : "A garden memory").font(.system(size: 9))
                }.foregroundStyle(GardenLight.isNight(hour) ? .white.opacity(0.6) : BotanyPalette.muted)
            }
        }.padding(.bottom, 12).contentShape(Rectangle())
    }
}

struct GardenButton: ButtonStyle {
    var secondary = false
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.custom("Georgia", size: 16)).frame(maxWidth: .infinity).padding(.vertical, 17)
            .foregroundStyle(secondary ? BotanyPalette.moss : BotanyPalette.paper)
            .background(secondary ? BotanyPalette.moss.opacity(0.08) : BotanyPalette.moss, in: RoundedRectangle(cornerRadius: 18))
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}

func roundButton(_ symbol: String, label: String, action: @escaping () -> Void) -> some View {
    Button(action: action) { Image(systemName: symbol).font(.system(size: 18, weight: .light)).frame(width: 44, height: 44)
        .background(BotanyPalette.paper.opacity(0.22), in: Circle()) }.buttonStyle(.plain).accessibilityLabel(label)
}

extension View {
    func gardenSheet() -> some View {
        self.foregroundStyle(BotanyPalette.ink).background(BotanyPalette.paper)
            .presentationBackground(BotanyPalette.paper).presentationDragIndicator(.visible)
    }
}
