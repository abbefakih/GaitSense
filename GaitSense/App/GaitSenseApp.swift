import SwiftUI
import SwiftData

@main
struct GaitSenseApp: App {
    private let container: ModelContainer
    init() {
        do {
            let schema = Schema([WalkingSession.self])
            let configuration = ModelConfiguration(
                "GaitSense",
                schema: schema,
                isStoredInMemoryOnly: false,
                cloudKitDatabase: .none
            )
            container = try ModelContainer(for: schema, configurations: [configuration])
        } catch {
            fatalError("Unable to create the local GaitSense data store: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .modelContainer(container)
                
        }
    }
}
