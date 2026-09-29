import SwiftUI
import SwiftData
import HabitBotanyCore

@Model
final class HabitRecord {
    @Attribute(.unique) var id: UUID
    var payload: Data
    var position: Int
    init(habit: Habit, position: Int) throws {
        id = habit.id; payload = try JSONEncoder().encode(habit); self.position = position
    }
}

@MainActor
final class GardenStore: ObservableObject {
    @Published private(set) var habits: [Habit] = []
    @Published var today = Day()
    @Published var error: String?
    @Published var selected: UUID?
    @Published var celebration: Habit?
    @Published var watering: [UUID: Date] = [:]
    @Published var theme: GardenTheme {
        didSet { UserDefaults.standard.set(theme.rawValue, forKey: "gardenTheme"); publishSnapshot() }
    }
    @Published var widgetPlant: UUID? {
        didSet { UserDefaults.standard.set(widgetPlant?.uuidString, forKey: "widgetPlant"); publishSnapshot() }
    }
    @Published var soundEnabled: Bool {
        didSet { UserDefaults.standard.set(soundEnabled, forKey: "soundEnabled") }
    }
    private let context: ModelContext
    private var records: [HabitRecord] = []
    private var reminderTask: Task<Void, Never>?
    var active: [Habit] { habits.filter { $0.archived == nil } }
    var pending: [Habit] { active.filter { $0.canWater(on: today) } }
    var wateredCount: Int { active.filter { $0.completions.contains(today) }.count }

    init(container: ModelContainer) throws {
        context = ModelContext(container); context.autosaveEnabled = false
        theme = GardenTheme(rawValue: UserDefaults.standard.string(forKey: "gardenTheme") ?? "") ?? .botanical
        widgetPlant = UserDefaults.standard.string(forKey: "widgetPlant").flatMap(UUID.init(uuidString:))
        soundEnabled = UserDefaults.standard.bool(forKey: "soundEnabled")
        records = try context.fetch(FetchDescriptor<HabitRecord>(sortBy: [SortDescriptor(\HabitRecord.position)]))
        habits = try records.map { try JSONDecoder().decode(Habit.self, from: $0.payload) }
    }

    func refresh() {
        today = Day()
        publishSnapshot()
        scheduleReminders()
    }
    func enforceEntitlements(pro: Bool) {
        if !pro && theme != .botanical { theme = .botanical }
    }
    @discardableResult
    func plant(name: String, species: Species, variety: Variety, days: Set<Int>, reminder: Int, reminders: Bool, billing: BillingStore) -> Bool {
        let name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty, !days.isEmpty, days.isSubset(of: Set(1...7)), name.count <= 80 else {
            error = "Give your habit a name and choose at least one day."; return false
        }
        guard billing.pro || active.count < 3 else { error = "Your three free beds are full. Pro adds room for more habits."; return false }
        guard !variety.isRare || billing.owns(variety) else { error = "This seed pack is not unlocked."; return false }
        let habit = Habit(name: name, species: species, variety: variety, created: today, days: days, reminderMinute: reminder, reminders: reminders)
        do {
            let record = try HabitRecord(habit: habit, position: (records.map(\.position).max() ?? -1) + 1)
            context.insert(record)
            try context.save()
            records.append(record)
            withAnimation(.easeInOut(duration: 1.2)) { habits.append(habit) }
            publishSnapshot(); scheduleReminders(); return true
        } catch {
            context.rollback(); self.error = "Your seed couldn't be saved. \(error.localizedDescription)"; return false
        }
    }
    @discardableResult
    private func persist(_ habit: Habit) -> Bool {
        guard let index = habits.firstIndex(where: { $0.id == habit.id }), let record = records.first(where: { $0.id == habit.id }) else { return false }
        do {
            record.payload = try JSONEncoder().encode(habit)
            try context.save()
            withAnimation(.easeInOut(duration: 3)) { habits[index] = habit }
            publishSnapshot(); scheduleReminders(); return true
        } catch {
            context.rollback(); self.error = "Your change couldn't be saved. \(error.localizedDescription)"; return false
        }
    }
    func water(_ id: UUID) {
        today = Day()
        guard var habit = habits.first(where: { $0.id == id }), habit.canWater(on: today) else { return }
        let previous = GrowthEngine.calculate(habit, today: today)
        habit.completions.insert(today)
        guard persist(habit) else { return }
        watering[id] = Date()
        let growth = GrowthEngine.calculate(habit, today: today)
        UIImpactFeedbackGenerator(style: .soft).impactOccurred()
        if soundEnabled { GardenSound.play(growth: growth.stage > previous.stage) }
        if GrowthEngine.milestones.contains(growth.streak) {
            celebration = habit
            Task { await GardenNotifications.milestone(habit, streak: growth.streak) }
        }
    }
    @discardableResult
    func edit(_ original: Habit, name: String, days: Set<Int>, reminder: Int, reminders: Bool) -> Bool {
        guard var habit = habits.first(where: { $0.id == original.id }) else { return false }
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, trimmed.count <= 80, !days.isEmpty else { error = "Please enter a name and choose a day."; return false }
        habit.name = trimmed; habit.reminderMinute = reminder; habit.reminders = reminders
        if days != habit.days(on: today.adding(1)) { habit.changeSchedule(days, today: today) }
        return persist(habit)
    }
    func archive(_ id: UUID) {
        guard var habit = habits.first(where: { $0.id == id }) else { return }
        habit.archived = today
        if persist(habit) { selected = nil }
    }
    func grace(_ id: UUID, pro: Bool) {
        guard pro, var habit = habits.first(where: { $0.id == id }), GrowthEngine.canUseGrace(habit: habit, allHabits: habits, today: today) else { return }
        habit.graceDays.insert(today.adding(-1)); _ = persist(habit)
    }
    private func publishSnapshot() {
        do { try WidgetBridge.write(GardenSnapshot(habits: habits, theme: theme, selectedPlant: widgetPlant)) }
        catch { /* The personal garden remains saved even if the widget group is not provisioned. */ }
    }
    func scheduleReminders() {
        let previous = reminderTask
        previous?.cancel()
        let snapshot = habits
        reminderTask = Task {
            await previous?.value
            do { try await GardenNotifications.schedule(snapshot) }
            catch is CancellationError { }
            catch { self.error = "Your garden was saved, but reminders couldn't be updated: \(error.localizedDescription)" }
        }
    }
}

#if DEBUG
/// Debug builds only, for simulator screenshots and testing. Both replace the saved garden, so they run only
/// when asked for with a launch argument (`-demoGarden YES` or `-demoReset YES`).
extension GardenStore {
    func loadDemoGarden() {
        let today = Day()
        func grown(_ name: String, _ species: Species, days: Int, wateredToday: Bool = true) -> Habit {
            let past = Set((1...days).map { today.adding(-$0) })
            return Habit(name: name, species: species, created: today.adding(-days),
                         completions: wateredToday ? past.union([today]) : past)
        }
        replaceGarden(with: [
            grown("Morning run", .sunflower, days: 79),
            grown("Meditate for ten minutes", .lotus, days: 45),
            grown("Read 20 pages", .bamboo, days: 29, wateredToday: false),   // watering today reaches 30 days
            grown("In bed by eleven", .lavender, days: 61),
            grown("Sketch something", .orchid, days: 80),
        ])
    }
    func clearForDemo() { replaceGarden(with: []) }
    private func replaceGarden(with garden: [Habit]) {
        do {
            for record in records { context.delete(record) }
            for (position, habit) in garden.enumerated() { context.insert(try HabitRecord(habit: habit, position: position)) }
            try context.save()
            records = try context.fetch(FetchDescriptor<HabitRecord>(sortBy: [SortDescriptor(\HabitRecord.position)]))
            habits = garden
            publishSnapshot()
        } catch {
            context.rollback(); self.error = "The demo garden couldn't be created. \(error.localizedDescription)"
        }
    }
}
#endif
