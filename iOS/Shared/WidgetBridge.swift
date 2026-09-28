import Foundation
import WidgetKit
import HabitBotanyCore

enum WidgetBridge {
    static var group: String { Bundle.main.object(forInfoDictionaryKey: "GardenAppGroup") as? String ?? "group.com.hectorta.habitbotany.garden" }
    static var url: URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: group)?.appendingPathComponent("garden-v1.json")
    }
    static func write(_ snapshot: GardenSnapshot) throws {
        guard let url else { return }
        try JSONEncoder().encode(snapshot).write(to: url, options: .atomic)
        WidgetCenter.shared.reloadAllTimelines()
    }
    static func read() -> GardenSnapshot {
        guard let url, let data = try? Data(contentsOf: url), let value = try? JSONDecoder().decode(GardenSnapshot.self, from: data) else { return .empty }
        return value
    }
}
