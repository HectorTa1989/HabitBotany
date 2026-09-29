import SwiftUI
import HabitBotanyCore

struct PlantHabitSheet: View {
    @EnvironmentObject private var store: GardenStore
    @EnvironmentObject private var billing: BillingStore
    @Environment(\.dismiss) private var dismiss
    var firstSeed = false
    @State private var name = ""
    @State private var species: Species = .sunflower
    @State private var variety: Variety = .classic
    @State private var days = Set(1...7)
    @State private var reminders = false
    @State private var time = Calendar.current.date(from: DateComponents(hour: 8)) ?? Date()
    @State private var saving = false
    @State private var notice: String?
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 25) {
                    Text(firstSeed ? "Choose your\nfirst seed." : "A small beginning.").font(.custom("Georgia", size: 34)).padding(.top, 12)
                    Text("A habit is a little promise to yourself.\nGive it a place to grow.").font(.custom("Georgia-Italic", size: 15)).foregroundStyle(BotanyPalette.muted)
                    ScrollView(.horizontal) {
                        HStack(spacing: 12) {
                            ForEach(Species.allCases) { item in
                                Button {
                                    species = item; variety = .classic
                                } label: {
                                    VStack(spacing: 6) {
                                        PlantArt(species: item, stage: firstSeed ? 6 : 4).frame(width: 104, height: 126)
                                        Text(item.category).font(.custom("Georgia", size: 12))
                                        Text(item.title).font(.system(size: 10)).foregroundStyle(BotanyPalette.muted)
                                    }.padding(9).background(species == item ? BotanyPalette.moss.opacity(0.12) : Color.white.opacity(0.35), in: RoundedRectangle(cornerRadius: 20))
                                        .overlay(RoundedRectangle(cornerRadius: 20).stroke(species == item ? BotanyPalette.moss.opacity(0.6) : .clear, lineWidth: 1))
                                }.buttonStyle(.plain).accessibilityLabel("\(item.category), \(item.title)").accessibilityAddTraits(species == item ? .isSelected : [])
                            }
                        }
                    }.scrollIndicators(.hidden)
                    VStack(alignment: .leading, spacing: 10) {
                        fieldLabel("YOUR HABIT")
                        TextField(species.suggestion, text: $name).textInputAutocapitalization(.sentences).font(.custom("Georgia", size: 19))
                            .padding(16).background(.white.opacity(0.65), in: RoundedRectangle(cornerRadius: 14))
                    }
                    if species == .orchid {
                        Picker("Orchid color", selection: $variety) {
                            ForEach([Variety.classic, .rose, .ivory, .violet], id: \.self) { Text($0.title).tag($0) }
                        }.pickerStyle(.segmented)
                    }
                    let owned = Variety.rare.filter { billing.owns($0) }
                    if !owned.isEmpty {
                        Picker("Seed variety", selection: $variety) {
                            Text("Classic seed").tag(Variety.classic)
                            ForEach(owned) { Text($0.title).tag($0) }
                        }.onChange(of: variety) { _, value in if value.isRare { species = value.species } }
                    }
                    FrequencyPicker(days: $days)
                    VStack(spacing: 12) {
                        Toggle("A gentle reminder", isOn: $reminders).font(.custom("Georgia", size: 16))
                        if reminders { DatePicker("Time to tend", selection: $time, displayedComponents: .hourAndMinute) }
                    }
                    if let notice { Text(notice).font(.footnote).foregroundStyle(BotanyPalette.muted) }
                    Button(saving ? "Planting…" : "Plant it") {
                        saving = true
                        Task {
                            let enabled = reminders ? await GardenNotifications.request() : false
                            if reminders && !enabled { notice = "Reminders are off in iOS Settings. Your habit will still grow here." }
                            let parts = Calendar.current.dateComponents([.hour, .minute], from: time)
                            if store.plant(name: name, species: species, variety: variety, days: days, reminder: (parts.hour ?? 8) * 60 + (parts.minute ?? 0), reminders: enabled, billing: billing) {
                                if reminders && !enabled { store.error = notice }
                                dismiss()
                            }
                            saving = false
                        }
                    }.buttonStyle(GardenButton()).disabled(saving || name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || name.count > 80 || days.isEmpty)
                }.padding(26)
            }
            .toolbar { ToolbarItem(placement: .topBarTrailing) { Button("Close") { dismiss() } } }
            .toolbarBackground(BotanyPalette.paper, for: .navigationBar)
            .gardenSheet()
        }
    }
}

func fieldLabel(_ text: String) -> some View {
    Text(text).font(.system(size: 10, weight: .semibold)).tracking(2).foregroundStyle(BotanyPalette.muted)
}

struct FrequencyPicker: View {
    @Binding var days: Set<Int>
    private let labels = ["M", "T", "W", "T", "F", "S", "S"]
    private let full = ["Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday"]
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack { fieldLabel("MAKE A LITTLE TIME"); Spacer()
                Menu("Choose") {
                    Button("Every day") { days = Set(1...7) }
                    Button("Weekdays") { days = Set(1...5) }
                    Button("Weekends") { days = [6, 7] }
                }.font(.caption)
            }
            HStack(spacing: 5) {
                ForEach(1...7, id: \.self) { day in
                    Button { if days.contains(day) { days.remove(day) } else { days.insert(day) } } label: {
                        Text(labels[day - 1]).font(.custom("Georgia", size: 14)).frame(maxWidth: .infinity).frame(minHeight: 44)
                            .foregroundStyle(days.contains(day) ? BotanyPalette.paper : BotanyPalette.muted)
                            .background(days.contains(day) ? BotanyPalette.moss : .white.opacity(0.5), in: Capsule())
                    }.buttonStyle(.plain).accessibilityLabel(full[day - 1]).accessibilityValue(days.contains(day) ? "Selected" : "Not selected")
                }
            }
        }
    }
}

struct HabitDetail: View {
    @EnvironmentObject private var store: GardenStore
    @EnvironmentObject private var billing: BillingStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    var id: UUID
    @State private var editing = false
    @State private var share: GardenShare?
    @State private var historyPage = 0
    @State private var showShop = false
    var body: some View {
        NavigationStack {
            ScrollView {
                if let habit = store.habits.first(where: { $0.id == id }) {
                    let growth = GrowthEngine.calculate(habit, today: store.today)
                    VStack(spacing: 21) {
                        TimelineView(.animation(minimumInterval: reduceMotion ? 60 : 1.0 / 24)) { timeline in
                            ZStack {
                                Ellipse().fill(BotanyPalette.moss.opacity(0.07)).frame(width: 235, height: 210).blur(radius: 15)
                                PlantArt(species: habit.species, variety: habit.variety, stage: Double(growth.stage), wilt: growth.wilt,
                                    time: reduceMotion ? 0 : timeline.date.timeIntervalSinceReferenceDate, hour: Double(Calendar.current.component(.hour, from: timeline.date)), watered: habit.completions.contains(store.today))
                                WaterParticles(start: store.watering[id], time: timeline.date)
                            }.frame(height: 255)
                        }
                        VStack(spacing: 10) {
                            fieldLabel(habit.variety.isRare ? habit.variety.title.uppercased() : habit.species.title.uppercased())
                            Text(habit.name).font(.custom("Georgia", size: 30)).multilineTextAlignment(.center)
                            Text(habit.archived == nil ? "🔥 \(growth.streak) days of care" : "A memory of something you nurtured").font(.custom("Georgia-Italic", size: 16)).foregroundStyle(BotanyPalette.muted)
                        }
                        VStack(spacing: 8) {
                            HStack { Text(growth.title); Spacer(); Text(growth.nextTitle) }.font(.system(size: 11)).foregroundStyle(BotanyPalette.muted)
                            ProgressView(value: growth.progress).tint(BotanyPalette.moss)
                            Text(growth.stage == 7 ? "A rare specimen. Look how far you've grown." : "\(Int(growth.progress * 100))% toward your next chapter").font(.custom("Georgia-Italic", size: 12)).foregroundStyle(BotanyPalette.muted)
                        }
                        if habit.archived == nil {
                            Button { store.water(id) } label: {
                                Label(habit.completions.contains(store.today) ? "Watered with care" : habit.scheduled(store.today) ? "Water today" : "Rest day — let it grow",
                                    systemImage: habit.completions.contains(store.today) ? "checkmark" : "drop.fill")
                            }.buttonStyle(GardenButton(secondary: !habit.canWater(on: store.today)))
                                .disabled(!habit.canWater(on: store.today))
                            if growth.missed > 0 {
                                Text("There's always room to begin again. A little water brings it back.").font(.custom("Georgia-Italic", size: 14)).foregroundStyle(BotanyPalette.muted).multilineTextAlignment(.center)
                            }
                        }
                        VStack(alignment: .leading, spacing: 16) {
                            HStack {
                                fieldLabel("LITTLE MOMENTS, ADDING UP")
                                Spacer()
                                if billing.pro {
                                    Button { historyPage += 1 } label: { Image(systemName: "chevron.left").frame(width: 28, height: 32) }
                                        .disabled(store.today.adding(-(historyPage + 1) * 28) < habit.created)
                                    Button { historyPage = max(0, historyPage - 1) } label: { Image(systemName: "chevron.right").frame(width: 28, height: 32) }.disabled(historyPage == 0)
                                }
                            }
                            CompletionCalendar(habit: habit, today: store.today, weeks: billing.pro ? 4 : 2, page: billing.pro ? historyPage : 0)
                            HStack(spacing: 14) {
                                Label("Watered", systemImage: "circle.fill").foregroundStyle(BotanyPalette.moss)
                                Label("Grace", systemImage: "circle.lefthalf.filled").foregroundStyle(BotanyPalette.gold)
                                Label("Rest", systemImage: "minus")
                            }.font(.system(size: 9)).foregroundStyle(BotanyPalette.muted)
                            if !billing.pro { Button("See your whole growing story with Pro") { showShop = true }.font(.custom("Georgia-Italic", size: 13)) }
                        }.padding(.top, 9)
                        if billing.pro && GrowthEngine.canUseGrace(habit: habit, allHabits: store.habits, today: store.today) {
                            Button("Use this month's grace for yesterday") { store.grace(id, pro: billing.pro) }.font(.custom("Georgia", size: 13))
                            Text("Protects your ordinary streak. No growth points or legendary streak credit.").font(.caption2).foregroundStyle(BotanyPalette.muted)
                        }
                        Button { share = GardenExporter.card(habits: store.habits, theme: store.theme, pro: billing.pro, milestone: habit) } label: {
                            Label("Share a little growth", systemImage: "square.and.arrow.up")
                        }.buttonStyle(GardenButton(secondary: true)).padding(.top, 8)
                    }.padding(26)
                    .toolbar {
                        ToolbarItem(placement: .topBarLeading) { Button("Done") { dismiss() } }
                        ToolbarItem(placement: .topBarTrailing) {
                            if habit.archived == nil { Button { editing = true } label: { Image(systemName: "gearshape") }.accessibilityLabel("Edit habit") }
                        }
                    }
                    .sheet(isPresented: $editing) { EditHabitSheet(habit: habit) }
                }
            }.gardenSheet()
            .sheet(item: $share) { ShareSheet(share: $0) }
            .sheet(isPresented: $showShop) { ProPaywall() }
            .fullScreenCover(item: $store.celebration) { habit in CelebrationView(habit: habit, dismiss: { store.celebration = nil }) }
        }
    }
}

struct CompletionCalendar: View {
    var habit: Habit
    var today: Day
    var weeks: Int
    var page: Int
    var body: some View {
        let end = today.adding(7 - today.weekday - page * weeks * 7)
        let start = end.adding(1 - weeks * 7)
        VStack(alignment: .leading, spacing: 12) {
            Text("\(start.date() ?? Date(), format: .dateTime.day().month(.abbreviated).year()) – \(end.date() ?? Date(), format: .dateTime.day().month(.abbreviated).year())")
                .font(.system(size: 11)).foregroundStyle(BotanyPalette.muted)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 5), count: 7), spacing: 10) {
                // Header ids are negative: sharing ids 0...6 with the day cells in one grid blanked the first week.
                ForEach(Array(zip(-7..<0, ["M", "T", "W", "T", "F", "S", "S"])), id: \.0) { _, text in Text(text).font(.system(size: 10)).foregroundStyle(BotanyPalette.muted) }
                ForEach(0..<(weeks * 7), id: \.self) { offset in
                    let day = start.adding(offset)
                    let complete = habit.completions.contains(day), grace = habit.graceDays.contains(day)
                    let unavailable = day > today || day < habit.created || (habit.archived.map { day > $0 } ?? false)
                    Text(habit.scheduled(day) || complete ? "\(day.dayOfMonth)" : "–")
                        .font(.system(size: 11)).frame(maxWidth: .infinity).frame(height: 31)
                        .foregroundStyle(complete ? BotanyPalette.paper : BotanyPalette.muted.opacity(unavailable ? 0.35 : 1))
                        .background(complete ? BotanyPalette.moss : grace ? BotanyPalette.gold.opacity(0.6) : .clear, in: Circle())
                        .overlay(Circle().stroke(day == today ? BotanyPalette.gold : BotanyPalette.muted.opacity(unavailable ? 0.05 : 0.15), lineWidth: 1))
                        .accessibilityLabel(Text("\(day.date() ?? Date(), format: .dateTime.day().month()), \(complete ? "watered" : grace ? "grace" : unavailable ? "unavailable" : habit.scheduled(day) ? "not watered" : "rest day")"))
                }
            }
        }
    }
}

struct EditHabitSheet: View {
    @EnvironmentObject private var store: GardenStore
    @Environment(\.dismiss) private var dismiss
    var habit: Habit
    @State private var name: String
    @State private var days: Set<Int>
    @State private var reminders: Bool
    @State private var time: Date
    @State private var confirming = false
    @State private var saving = false
    init(habit: Habit) {
        self.habit = habit
        _name = State(initialValue: habit.name)
        _days = State(initialValue: habit.days(on: Day().adding(1)))
        _reminders = State(initialValue: habit.reminders)
        _time = State(initialValue: Day().date(hour: habit.reminderMinute / 60, minute: habit.reminderMinute % 60) ?? Date())
    }
    var body: some View {
        NavigationStack {
            Form {
                Section("A little intention") { TextField("Habit name", text: $name) }
                Section {
                    FrequencyPicker(days: $days)
                    Text("Frequency changes start tomorrow. Your past growth stays intact.").font(.footnote)
                }
                Section {
                    Toggle("Reminders", isOn: $reminders)
                    if reminders { DatePicker("Time", selection: $time, displayedComponents: .hourAndMinute) }
                }
                Section {
                    Button("Archive this plant", role: .destructive) { confirming = true }
                } footer: { Text("Your plant stays in the garden as a dried memorial. Archiving frees a bed for a new active habit.") }
            }.scrollContentBackground(.hidden).gardenSheet().navigationTitle("Tend your habit").navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Save") {
                            saving = true
                            Task {
                                let allowed = reminders ? await GardenNotifications.request() : false
                                let p = Calendar.current.dateComponents([.hour, .minute], from: time)
                                if store.edit(habit, name: name, days: days, reminder: (p.hour ?? 8) * 60 + (p.minute ?? 0), reminders: allowed) {
                                    if reminders && !allowed { store.error = "Your change was saved. Enable notifications in iOS Settings to receive reminders." }
                                    dismiss()
                                }
                                saving = false
                            }
                        }.disabled(saving || name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || days.isEmpty)
                    }
                }
                .confirmationDialog("Keep this plant as a garden memory?", isPresented: $confirming, titleVisibility: .visible) {
                    Button("Archive plant", role: .destructive) { store.archive(habit.id); dismiss() }
                }
        }
    }
}

struct HabitListSheet: View {
    @EnvironmentObject private var store: GardenStore
    @EnvironmentObject private var billing: BillingStore
    @Environment(\.dismiss) private var dismiss
    var pendingOnly: Bool
    @State private var archives = false
    @State private var detail: Habit?
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Text(pendingOnly ? "A little water?" : archives ? "Garden memories." : "Your daily rituals.").font(.custom("Georgia", size: 32))
                    Text(pendingOnly ? "Small moments of care make beautiful things." : "Every one is a seed of who you're becoming.").font(.custom("Georgia-Italic", size: 15)).foregroundStyle(BotanyPalette.muted)
                    if billing.pro && !pendingOnly { Toggle("Show archived plants", isOn: $archives).font(.caption) }
                    let habits = pendingOnly ? store.pending : store.habits.filter { archives ? $0.archived != nil : $0.archived == nil }
                    if habits.isEmpty {
                        ContentUnavailableView(pendingOnly ? "All cared for" : "A little room to grow", systemImage: "leaf", description: Text(pendingOnly ? "Your garden can rest for today." : "Plant a new habit from the garden."))
                    }
                    ForEach(habits) { habit in
                        HStack(spacing: 12) {
                            Button { detail = habit } label: {
                                HStack {
                                    PlantArt(species: habit.species, variety: habit.variety, stage: Double(GrowthEngine.calculate(habit).stage), wilt: GrowthEngine.calculate(habit).wilt).frame(width: 55, height: 75)
                                    VStack(alignment: .leading, spacing: 5) {
                                        Text(habit.name).font(.custom("Georgia", size: 17))
                                        Text("\(GrowthEngine.calculate(habit).streak) days · \(habit.species.title)").font(.system(size: 11)).foregroundStyle(BotanyPalette.muted)
                                    }
                                }.frame(maxWidth: .infinity, alignment: .leading)
                            }.buttonStyle(.plain)
                            if habit.archived == nil {
                                Button { store.water(habit.id) } label: {
                                    Image(systemName: habit.completions.contains(store.today) ? "checkmark" : "drop").frame(width: 44, height: 44).background(BotanyPalette.moss.opacity(0.1), in: Circle())
                                }.disabled(!habit.canWater(on: store.today)).accessibilityLabel("Water \(habit.name)")
                            }
                        }.padding(12).background(.white.opacity(0.45), in: RoundedRectangle(cornerRadius: 20))
                    }
                }.padding(26)
            }.gardenSheet().toolbar { ToolbarItem(placement: .topBarTrailing) { Button("Done") { dismiss() } } }
            .sheet(item: $detail) { HabitDetail(id: $0.id) }
            .fullScreenCover(item: Binding(get: { detail == nil ? store.celebration : nil }, set: { store.celebration = $0 })) { habit in
                CelebrationView(habit: habit, dismiss: { store.celebration = nil })
            }
        }
    }
}
