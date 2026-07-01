import SwiftData

enum SampleDataSeeder {
    @MainActor
    static func seedIfEmpty(context: ModelContext) throws {
        let itemDescriptor = FetchDescriptor<FoodItem>()
        let logDescriptor = FetchDescriptor<MealLog>()
        let hasItems = try context.fetchCount(itemDescriptor) > 0
        let hasLogs = try context.fetchCount(logDescriptor) > 0
        guard !hasItems && !hasLogs else { return }

        for item in MockData.sampleFoodItems {
            context.insert(item)
        }
        for log in MockData.sampleMealLogs {
            context.insert(log)
        }
        try context.save()
    }

    @MainActor
    static func seed(context: ModelContext) throws {
        for item in MockData.sampleFoodItems {
            context.insert(item)
        }
        for log in MockData.sampleMealLogs {
            context.insert(log)
        }
        try context.save()
    }
}
