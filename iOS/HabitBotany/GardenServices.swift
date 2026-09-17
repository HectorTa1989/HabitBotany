import SwiftUI
import UserNotifications
import AVFoundation
import OneSignalFramework
import HabitBotanyCore

final class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        UNUserNotificationCenter.current().delegate = self
        let appID = (Bundle.main.object(forInfoDictionaryKey: "OneSignalAppID") as? String) ?? ""
        if !appID.isEmpty && !appID.contains("$(") && !appID.contains("YOUR_") {
            OneSignal.initialize(appID, withLaunchOptions: launchOptions)
        }
        return true
    }
    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse) async {
        let raw = response.notification.request.content.userInfo["habitID"] as? String
        if let raw, let url = URL(string: "habitbotany://habit/\(raw)") {
            await MainActor.run { UIApplication.shared.open(url) }
        }
    }
    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification) async -> UNNotificationPresentationOptions { [.banner, .sound] }
}

enum GardenNotifications {
    static func request() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge])) ?? false
    }
    /// A bounded rolling queue respects schedule history and skips completed days.
    static func schedule(_ habits: [Habit]) async throws {
        let center = UNUserNotificationCenter.current()
        let settings = await center.notificationSettings()
        guard settings.authorizationStatus == .authorized || settings.authorizationStatus == .provisional else { return }
        try Task.checkCancellation()
        let existing = await center.pendingNotificationRequests()
        try Task.checkCancellation()
        center.removePendingNotificationRequests(withIdentifiers: existing.filter { $0.identifier.hasPrefix("habit.") }.map(\.identifier))
        let today = Day()
        var requests: [(Date, UNNotificationRequest)] = []
        // Rolling dated notifications respect tomorrow-effective frequency edits and completions.
        for habit in habits where habit.archived == nil && habit.reminders {
            for offset in 0..<28 {
                let day = today.adding(offset)
                guard habit.scheduled(day), !habit.completions.contains(day),
                      let date = day.date(hour: habit.reminderMinute / 60, minute: habit.reminderMinute % 60), date > Date() else { continue }
                let content = UNMutableNotificationContent()
                content.title = "\(habit.species.emoji) \(habit.name)"
                content.body = "Your \(habit.species.title.lowercased()) is ready to be watered. A little care goes a long way. 💧"
                if offset == 0 {
                    let growth = GrowthEngine.calculate(habit, today: today)
                    if growth.missed > 2 {
                        content.body = "Your garden misses you. \(habit.name) is ready for a fresh start. 🌿"
                    } else if growth.progress >= 0.8 {
                        content.body = "A new growth stage is within reach. Your \(habit.species.title.lowercased()) is almost ready to bloom. 🌸"
                    } else if growth.streak > 0 {
                        content.body = "\(habit.name) — \(growth.streak) days of care. Your \(habit.species.title.lowercased()) is ready for a little water. 🌱"
                    }
                }
                content.sound = .default
                content.userInfo = ["habitID": habit.id.uuidString]
                let parts = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: date)
                requests.append((date, UNNotificationRequest(identifier: "habit.\(habit.id).\(day.rawValue)", content: content,
                    trigger: UNCalendarNotificationTrigger(dateMatching: parts, repeats: false))))
            }
        }
        // iOS allows 64 pending requests. Keep the nearest 60, reserving room for milestones.
        for (_, request) in requests.sorted(by: { $0.0 < $1.0 }).prefix(60) {
            try Task.checkCancellation()
            try await center.add(request)
        }
    }
    static func milestone(_ habit: Habit, streak: Int) async {
        let content = UNMutableNotificationContent()
        content.title = "\(habit.species.emoji) A little care. A beautiful change."
        content.body = "\(habit.name) reached \(streak) days. Your \(habit.species.title.lowercased()) is glowing."
        content.userInfo = ["habitID": habit.id.uuidString]
        try? await UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: "milestone.\(habit.id).\(streak)", content: content, trigger: nil))
    }
}

enum GardenSound {
    private static var player: AVAudioPlayer?
    static func play(growth: Bool) {
        guard let url = Bundle.main.url(forResource: growth ? "growth" : "water", withExtension: "wav") else { return }
        try? AVAudioSession.sharedInstance().setCategory(.ambient, options: [.mixWithOthers])
        player = try? AVAudioPlayer(contentsOf: url)
        player?.volume = 0.25; player?.play()
    }
}

struct GardenShare: Identifiable {
    let id = UUID()
    let image: UIImage
    let caption: String
}

enum GardenExporter {
    @MainActor static func card(habits: [Habit], theme: GardenTheme, pro: Bool, milestone: Habit? = nil) -> GardenShare {
        let today = Day(), hour = Double(Calendar.current.component(.hour, from: Date()))
        let format = UIGraphicsImageRendererFormat(); format.scale = 1; format.opaque = true
        let selected = milestone.map { [$0] } ?? habits
        let image = UIGraphicsImageRenderer(size: CGSize(width: 1080, height: 1080), format: format).image { renderer in
            let c = renderer.cgContext
            let colors = GardenLight.sky(hour, theme: theme).map { UIColor($0).cgColor } as CFArray
            if let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: [0, 1]) {
                c.drawLinearGradient(gradient, start: .zero, end: CGPoint(x: 1080, y: 1080), options: [])
            }
            let columns = selected.count <= 1 ? 1 : max(2, Int(ceil(sqrt(Double(selected.count)))))
            let rows = max(1, Int(ceil(Double(selected.count) / Double(columns))))
            let width = 920 / CGFloat(columns), height = min(690 / CGFloat(rows), 620)
            let top = (1080 - CGFloat(rows) * height) / 2
            for (i, habit) in selected.enumerated() {
                let rect = CGRect(x: 80 + CGFloat(i % columns) * width, y: top + CGFloat(i / columns) * height, width: width, height: height)
                BotanicalPainter.bed(c, rect: CGRect(x: rect.minX + width * 0.06, y: rect.maxY - height * 0.23, width: width * 0.88, height: height * 0.3), theme: theme, index: i)
                let growth = GrowthEngine.calculate(habit, today: today)
                BotanicalPainter.plant(c, rect: rect.insetBy(dx: 8, dy: 0), species: habit.species, variety: habit.variety,
                    stage: Double(growth.stage), wilt: growth.wilt, time: 0, hour: hour, watered: habit.completions.contains(today))
            }
            if let milestone {
                let streak = GrowthEngine.calculate(milestone, today: today).streak
                let style = NSMutableParagraphStyle(); style.alignment = .center
                ("\(streak) days of growing" as NSString).draw(in: CGRect(x: 60, y: 84, width: 960, height: 70), withAttributes: [
                    .font: UIFont(name: "Georgia", size: 48) ?? UIFont.systemFont(ofSize: 48),
                    .foregroundColor: UIColor(BotanyPalette.ink), .paragraphStyle: style])
            }
            if !pro {
                ("HabitBotany" as NSString).draw(at: CGPoint(x: 817, y: 1006), withAttributes: [.font: UIFont(name: "Georgia", size: 30) ?? UIFont.systemFont(ofSize: 30), .foregroundColor: UIColor(BotanyPalette.ink).withAlphaComponent(0.7)])
            }
        }
        let most = milestone ?? habits.max { GrowthEngine.calculate($0).streak < GrowthEngine.calculate($1).streak }
        let caption = most.map { "Day \(GrowthEngine.calculate($0).streak) of \($0.name) 🌸 #HabitBotany" } ?? "A little care, every day. 🌱 #HabitBotany"
        return GardenShare(image: image, caption: caption)
    }
}

struct ShareSheet: UIViewControllerRepresentable {
    var share: GardenShare
    func makeUIViewController(context: Context) -> UIActivityViewController {
        var items: [Any] = [share.caption]
        // A PNG file preserves the exact 1080 × 1080 export when saved or shared.
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("HabitBotany-\(share.id).png")
        if let data = share.image.pngData(), (try? data.write(to: url)) != nil { items.insert(url, at: 0) }
        else { items.insert(share.image, at: 0) }
        let controller = UIActivityViewController(activityItems: items, applicationActivities: nil)
        controller.completionWithItemsHandler = { _, _, _, _ in try? FileManager.default.removeItem(at: url) }
        return controller
    }
    func updateUIViewController(_ controller: UIActivityViewController, context: Context) { }
}
