import SwiftUI
import SwiftData

@MainActor
final class GardenBootstrap: ObservableObject {
    @Published var store: GardenStore?
    @Published var error: String?
    private var container: ModelContainer?
    init() { load() }
    func load() {
        do {
            let container = try ModelContainer(for: HabitRecord.self)
            let store = try GardenStore(container: container)
            #if DEBUG
            if UserDefaults.standard.bool(forKey: "demoGarden") { store.loadDemoGarden() }
            else if UserDefaults.standard.bool(forKey: "demoReset") { store.clearForDemo() }
            #endif
            self.store = store
            self.container = container; error = nil
        } catch { self.error = error.localizedDescription }
    }
}

@main
struct HabitBotanyApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) var delegate
    @StateObject private var bootstrap = GardenBootstrap()
    @StateObject private var billing = BillingStore()
    var body: some Scene {
        WindowGroup {
            Group {
                if let store = bootstrap.store {
                    GardenHome().environmentObject(store).environmentObject(billing)
                } else {
                    ContentUnavailableView {
                        Label("Your garden needs a moment", systemImage: "leaf")
                    } description: {
                        Text("We couldn't open the saved garden. Your data has not been reset.\n\(bootstrap.error ?? "")")
                    } actions: { Button("Try again") { bootstrap.load() } }
                }
            }
            .tint(BotanyPalette.moss)
            .preferredColorScheme(.light)
        }
    }
}
