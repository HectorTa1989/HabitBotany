import Foundation

/// A civil date, independent of device timezone changes and daylight-saving duration.
public struct Day: RawRepresentable, Codable, Hashable, Comparable, Sendable {
    public let rawValue: Int
    public init(rawValue: Int) { self.rawValue = rawValue }
    private static var calendar: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(secondsFromGMT: 0)!
        return c
    }
    public init(_ date: Date = Date(), calendar: Calendar = .current) {
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        let utc = Self.calendar.date(from: parts)!
        rawValue = Int(floor(utc.timeIntervalSince1970 / 86400))
    }
    public init(year: Int, month: Int, day: Int) {
        let date = Self.calendar.date(from: DateComponents(year: year, month: month, day: day))!
        self.init(date, calendar: Self.calendar)
    }
    public func adding(_ days: Int) -> Day { Day(rawValue: rawValue + days) }
    public static func < (lhs: Day, rhs: Day) -> Bool { lhs.rawValue < rhs.rawValue }
    public var weekday: Int { ((rawValue + 3) % 7 + 7) % 7 + 1 } // Monday = 1
    public var monthKey: Int {
        let p = Self.calendar.dateComponents([.year, .month], from: utcDate)
        return p.year! * 100 + p.month!
    }
    public var utcDate: Date { Date(timeIntervalSince1970: Double(rawValue) * 86400) }
    public func date(hour: Int = 12, minute: Int = 0, calendar: Calendar = .current) -> Date? {
        var p = Self.calendar.dateComponents([.year, .month, .day], from: utcDate)
        p.hour = hour; p.minute = minute
        return calendar.date(from: p)
    }
    public var dayOfMonth: Int { Self.calendar.component(.day, from: utcDate) }
}

public enum Species: String, Codable, CaseIterable, Identifiable, Sendable {
    case sunflower, lotus, bamboo, lavender, orchid, cherry, moneyTree, succulent
    public var id: String { rawValue }
    public var title: String {
        switch self {
        case .sunflower: return "Sunflower"
        case .lotus: return "Lotus"
        case .bamboo: return "Bamboo"
        case .lavender: return "Lavender"
        case .orchid: return "Orchid"
        case .cherry: return "Cherry blossom"
        case .moneyTree: return "Money tree"
        case .succulent: return "Succulent"
        }
    }
    public var category: String {
        switch self {
        case .sunflower: return "Movement"
        case .lotus: return "Mindfulness"
        case .bamboo: return "Learning"
        case .lavender: return "Rest"
        case .orchid: return "Creativity"
        case .cherry: return "Connection"
        case .moneyTree: return "Work & money"
        case .succulent: return "Your own"
        }
    }
    public var suggestion: String {
        switch self {
        case .sunflower: return "Take a morning walk"
        case .lotus: return "A mindful moment"
        case .bamboo: return "Read 20 pages"
        case .lavender: return "An earlier bedtime"
        case .orchid: return "Make something"
        case .cherry: return "Call someone I love"
        case .moneyTree: return "A little focused work"
        case .succulent: return "My small daily ritual"
        }
    }
    public var emoji: String {
        switch self {
        case .sunflower: return "🌻"
        case .lotus: return "🪷"
        case .bamboo: return "🎋"
        case .lavender: return "🪻"
        case .orchid: return "🌺"
        case .cherry: return "🌸"
        case .moneyTree: return "🌿"
        case .succulent: return "🌱"
        }
    }
}

public enum Variety: String, Codable, CaseIterable, Identifiable, Sendable {
    case classic, rose, ivory, violet, nightJasmine, bioluminescent, rainbowEucalyptus, ghostOrchid, corpseFlower
    public var id: String { rawValue }
    public var isRare: Bool { Self.rare.contains(self) }
    public static let rare: [Variety] = [.nightJasmine, .bioluminescent, .rainbowEucalyptus, .ghostOrchid, .corpseFlower]
    public var title: String {
        switch self {
        case .classic: return "Botanical"
        case .rose: return "Rose"
        case .ivory: return "Ivory"
        case .violet: return "Violet"
        case .nightJasmine: return "Night jasmine"
        case .bioluminescent: return "Bioluminescent succulent"
        case .rainbowEucalyptus: return "Rainbow eucalyptus"
        case .ghostOrchid: return "Ghost orchid"
        case .corpseFlower: return "Corpse flower"
        }
    }
    public var species: Species {
        switch self {
        case .nightJasmine, .ghostOrchid: return .orchid
        case .bioluminescent: return .succulent
        case .rainbowEucalyptus: return .moneyTree
        case .corpseFlower: return .lotus
        default: return .orchid
        }
    }
    public var entitlement: String { "seed_" + rawValue }
}

public struct ScheduleChange: Codable, Equatable, Sendable {
    public var effective: Day
    public var weekdays: Set<Int>
    public init(effective: Day, weekdays: Set<Int>) { self.effective = effective; self.weekdays = weekdays }
}

public struct Habit: Codable, Identifiable, Equatable, Sendable {
    public var id: UUID
    public var name: String
    public var species: Species
    public var variety: Variety
    public var created: Day
    public var initialDays: Set<Int>
    public var changes: [ScheduleChange]
    public var completions: Set<Day>
    public var graceDays: Set<Day>
    public var archived: Day?
    public var reminderMinute: Int
    public var reminders: Bool
    public init(id: UUID = UUID(), name: String, species: Species, variety: Variety = .classic,
                created: Day = Day(), days: Set<Int> = Set(1...7), completions: Set<Day> = [],
                reminderMinute: Int = 480, reminders: Bool = false) {
        self.id = id; self.name = name; self.species = species; self.variety = variety
        self.created = created; self.initialDays = days; self.completions = completions
        self.changes = []; self.graceDays = []; self.archived = nil
        self.reminderMinute = reminderMinute; self.reminders = reminders
    }
    public func days(on day: Day) -> Set<Int> {
        changes.filter { $0.effective <= day }.max { $0.effective < $1.effective }?.weekdays ?? initialDays
    }
    public func scheduled(_ day: Day) -> Bool { day >= created && days(on: day).contains(day.weekday) }
    public func canWater(on day: Day) -> Bool { archived == nil && scheduled(day) && !completions.contains(day) }
    public mutating func changeSchedule(_ days: Set<Int>, today: Day) {
        let effective = today.adding(1)
        changes.removeAll { $0.effective == effective }
        changes.append(.init(effective: effective, weekdays: days))
    }
}

public struct Growth: Equatable, Sendable {
    public var stage: Int
    public var highestStage: Int
    public var progress: Double
    public var streak: Int
    public var total: Int
    public var missed: Int
    public var wilt: Double
    public static let stages = ["Seed", "Sprout", "Seedling", "Growing", "Established", "Flowering", "Full bloom", "Rare specimen"]
    public var title: String { Self.stages[stage] }
    public var nextTitle: String { Self.stages[min(highestStage + 1, 7)] }
}

public enum GrowthEngine {
    public static let milestones: Set<Int> = [7, 14, 30, 60, 90, 180]
    private static let required = [2, 5, 10, 15, 25, 20]
    private static let windows = [2, 7, 14, 21, 35, 28]
    public static func calculate(_ habit: Habit, today: Day = Day()) -> Growth {
        let end = min(today, habit.archived ?? today)
        var stage = 0, streak = 0, calendarStreak = 0, missed = 0, total = 0
        var points = 0.0
        var stageStart = habit.created
        var stageCompletions: [Day] = []
        let legendary = habit.variety == .corpseFlower ? 180 : 90
        if end >= habit.created {
            for raw in habit.created.rawValue...end.rawValue {
                let day = Day(rawValue: raw)
                if habit.scheduled(day) && habit.completions.contains(day) {
                    total += 1; streak += 1; calendarStreak += 1; missed = 0; points += 1
                    stageCompletions.append(day)
                    if stage < 6 {
                        if streak % 7 == 0 { points += Double(required[stage]) / 2 }
                        var start = day, opportunities = 1
                        while opportunities < windows[stage] && start > stageStart {
                            start = start.adding(-1)
                            if habit.scheduled(start) { opportunities += 1 }
                        }
                        stageCompletions.removeAll { $0 < start }
                        let eligible = stage == 0 ? streak >= 2 : stageCompletions.count >= required[stage]
                        if eligible && points >= Double(required[stage]) {
                            stage += 1; points = 0; stageStart = day.adding(1); stageCompletions = []
                        }
                    }
                    if calendarStreak >= legendary { stage = 7 }
                } else if habit.scheduled(day) && habit.graceDays.contains(day) {
                    streak += 1; calendarStreak = 0; missed = 0
                } else if day < end {
                    calendarStreak = 0
                    if habit.scheduled(day) { streak = 0; missed += 1; points -= 0.5 }
                }
            }
        }
        let progress = stage == 7 ? 1 : stage == 6 ? Double(calendarStreak) / Double(legendary) : points / Double(required[stage])
        return Growth(stage: missed > 0 && points < 0 ? max(0, stage - 1) : stage,
                      highestStage: stage, progress: min(1, max(0, progress)), streak: streak,
                      total: total, missed: missed, wilt: habit.archived == nil ? min(1, Double(missed) / 7) : 1)
    }
    public static func canUseGrace(habit: Habit, allHabits: [Habit], today: Day) -> Bool {
        let yesterday = today.adding(-1)
        return habit.archived == nil && habit.scheduled(yesterday) && yesterday.monthKey == today.monthKey
            && !habit.completions.contains(yesterday) && !habit.graceDays.contains(yesterday)
            && !allHabits.contains { $0.graceDays.contains { $0.monthKey == today.monthKey } }
    }
}

public enum GardenTheme: String, CaseIterable, Codable, Identifiable, Sendable {
    case botanical, spring, summer, autumn, winter
    public var id: String { rawValue }
}

public struct GardenSnapshot: Codable, Sendable {
    public var habits: [Habit]
    public var theme: GardenTheme
    public var selectedPlant: UUID?
    public init(habits: [Habit], theme: GardenTheme, selectedPlant: UUID?) {
        self.habits = habits; self.theme = theme; self.selectedPlant = selectedPlant
    }
    public static let empty = GardenSnapshot(habits: [], theme: .botanical, selectedPlant: nil)
}

public func sampleGarden(today: Day = Day()) -> [Habit] {
    let entries: [(Species, Int)] = [(.sunflower, 79), (.lotus, 45), (.bamboo, 25), (.lavender, 61), (.orchid, 80)]
    return entries.map { species, count in
        Habit(name: species.suggestion, species: species, created: today.adding(-count),
              completions: Set((1...count).map { today.adding(-$0) }))
    }
}
