import Foundation
import SwiftData

enum MockData {

    static var sampleFoodItems: [FoodItem] {
        let calendar = Calendar.current
        let today = Date.now.startOfDay

        let greens = FoodItem(
            name: "青菜",
            location: .refrigerated,
            kind: .vegetable,
            purchaseDate: calendar.date(byAdding: .day, value: -2, to: today)!,
            expiryDate: calendar.date(byAdding: .day, value: 1, to: today)!,
            emoji: "🥬"
        )

        let pork = FoodItem(
            name: "五花肉",
            location: .frozen,
            kind: .meat,
            purchaseDate: calendar.date(byAdding: .day, value: -45, to: today)!,
            expiryDate: calendar.date(byAdding: .day, value: 60, to: today)!,
            emoji: "🥩"
        )

        let bun = FoodItem(
            name: "馒头",
            location: .frozen,
            kind: .staple,
            purchaseDate: calendar.date(byAdding: .day, value: -10, to: today)!,
            expiryDate: calendar.date(byAdding: .day, value: 80, to: today)!,
            emoji: "🫓"
        )

        return [greens, pork, bun]
    }

    static var sampleMealLogs: [MealLog] {
        buildSampleMealLogs()
    }

    static func buildSampleMealLogs(consumedSample: FoodItem? = nil) -> [MealLog] {
        let calendar = Calendar.current
        let today = Date.now

        let fatigueLogs: [MealLog] = (0..<3).map { offset in
            MealLog(
                name: "黄焖鸡",
                type: .delivery,
                date: calendar.date(byAdding: .day, value: -offset, to: today)!,
                rating: 3,
                tags: ["外卖", "快餐", "重口"],
                emoji: "🍗"
            )
        }

        let sourBeef = MealLog(
            name: "酸汤肥牛",
            type: .delivery,
            date: calendar.date(byAdding: .day, value: -10, to: today)!,
            rating: 5,
            tags: ["外卖", "中餐", "酸辣", "麻辣"],
            emoji: "🍲"
        )

        let tomatoEgg = MealLog(
            name: "番茄炒蛋",
            type: .homeCooked,
            date: calendar.date(byAdding: .day, value: -5, to: today)!,
            rating: 4,
            tags: ["在家吃", "中餐", "清淡"],
            consumedIngredients: consumedSample.map { [$0] },
            emoji: "🍳"
        )

        return fatigueLogs + [sourBeef, tomatoEgg]
    }

    @MainActor
    static func inMemoryContainer() throws -> ModelContainer {
        let schema = Schema([FoodItem.self, MealLog.self])
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try ModelContainer(for: schema, configurations: [config])
        let context = container.mainContext

        for item in sampleFoodItems {
            context.insert(item)
        }
        let greens = sampleFoodItems.first
        for log in buildSampleMealLogs(consumedSample: greens) {
            context.insert(log)
        }
        try context.save()
        return container
    }
}
