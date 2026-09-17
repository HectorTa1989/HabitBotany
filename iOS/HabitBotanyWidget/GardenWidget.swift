import WidgetKit
import SwiftUI
import HabitBotanyCore

struct GardenEntry: TimelineEntry {
    var date: Date
    var snapshot: GardenSnapshot
}

struct GardenProvider: TimelineProvider {
    func placeholder(in context: Context) -> GardenEntry {
        GardenEntry(date: Date(), snapshot: GardenSnapshot(habits: sampleGarden(), theme: .botanical, selectedPlant: nil))
    }
    func getSnapshot(in context: Context, completion: @escaping (GardenEntry) -> Void) {
        completion(context.isPreview ? placeholder(in: context) : GardenEntry(date: Date(), snapshot: WidgetBridge.read()))
    }
    func getTimeline(in context: Context, completion: @escaping (Timeline<GardenEntry>) -> Void) {
        let snapshot = WidgetBridge.read(), now = Date(), today = Day()
        var dates: Set<Date> = [now]
        for offset in 0...1 {
            let day = today.adding(offset)
            for hour in [0, 6, 10, 16, 19, 22] { if let date = day.date(hour: hour), date > now { dates.insert(date) } }
            for habit in snapshot.habits where habit.archived == nil && habit.reminders && habit.scheduled(day) {
                if let date = day.date(hour: habit.reminderMinute / 60, minute: habit.reminderMinute % 60), date > now { dates.insert(date) }
            }
        }
        let entries = dates.sorted().map { GardenEntry(date: $0, snapshot: snapshot) }
        completion(Timeline(entries: entries, policy: .after(now.addingTimeInterval(86400))))
    }
}

struct GardenWidgetView: View {
    @Environment(\.widgetFamily) private var family
    var entry: GardenEntry
    var body: some View {
        let snapshot = entry.snapshot
        let active = snapshot.habits.filter { $0.archived == nil }
        let plant = active.first { $0.id == snapshot.selectedPlant } ?? active.first
        let hour = Double(Calendar.current.component(.hour, from: entry.date))
        let today = Day(entry.date)
        let columns = min(6, max(1, Int(ceil(sqrt(Double(active.count) * 2)))))
        let rows = max(1, Int(ceil(Double(active.count) / Double(columns))))
        Group {
            if family == .systemSmall {
                if let plant {
                    let growth = GrowthEngine.calculate(plant, today: today)
                    VStack(spacing: 0) {
                        PlantArt(species: plant.species, variety: plant.variety, stage: Double(growth.stage), wilt: growth.wilt, hour: hour, watered: plant.completions.contains(today)).frame(maxHeight: .infinity)
                        Text(plant.name).font(.custom("Georgia", size: 12)).lineLimit(1)
                        Text("\(growth.streak) days of care").font(.system(size: 9)).opacity(0.7).padding(.top, 3)
                    }.widgetURL(URL(string: "habitbotany://habit/\(plant.id.uuidString)"))
                } else { empty }
            } else {
                VStack(alignment: .leading, spacing: 2) {
                    HStack {
                        Text("Your little garden").font(.custom("Georgia", size: 14))
                        Spacer()
                        Text("\(active.filter { $0.completions.contains(today) }.count)/\(active.filter { $0.scheduled(today) }.count) cared for").font(.system(size: 9))
                    }
                    if active.isEmpty { empty }
                    else {
                        // All plants fit in a grid; each links directly to its habit.
                        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 0), count: columns), spacing: 0) {
                            ForEach(active) { habit in
                                let growth = GrowthEngine.calculate(habit, today: today)
                                Link(destination: URL(string: "habitbotany://habit/\(habit.id.uuidString)")!) {
                                    PlantArt(species: habit.species, variety: habit.variety, stage: Double(growth.stage), wilt: growth.wilt, hour: hour, watered: habit.completions.contains(today))
                                        .frame(height: 112 / CGFloat(rows))
                                }.accessibilityLabel(habit.name)
                            }
                        }.frame(maxHeight: .infinity)
                    }
                }.widgetURL(URL(string: "habitbotany://garden"))
            }
        }
        .foregroundStyle(GardenLight.isNight(hour) ? Color(hex: 0xF5EAD6) : BotanyPalette.ink)
        .containerBackground(for: .widget) { LinearGradient(colors: GardenLight.sky(hour, theme: snapshot.theme), startPoint: .topLeading, endPoint: .bottomTrailing) }
    }
    private var empty: some View {
        VStack(spacing: 8) { Image(systemName: "leaf").font(.title); Text("Plant your first habit.").font(.custom("Georgia", size: 13)) }.frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

@main
struct HabitBotanyWidget: Widget {
    let kind = "HabitBotanyGarden"
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: GardenProvider()) { GardenWidgetView(entry: $0) }
            .configurationDisplayName("A little daily growth")
            .description("Your living garden, a glance away. Choose your small widget plant in HabitBotany settings.")
            .supportedFamilies([.systemSmall, .systemMedium])
    }
}
