import SwiftUI
import SwiftData

@main
struct MealStrategistApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
                .tint(AppTheme.accent)
        }
        .modelContainer(for: [FoodItem.self, MealLog.self])
    }
}
