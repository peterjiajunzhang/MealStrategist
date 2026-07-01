import Foundation
import SwiftData

// MARK: - Enums

enum StorageLocation: String, Codable, CaseIterable {
    case refrigerated
    case frozen
    case pantry

    var displayName: String {
        switch self {
        case .refrigerated: "冷藏"
        case .frozen: "冷冻"
        case .pantry: "常温储物"
        }
    }
}

enum FoodKind: String, Codable, CaseIterable {
    case vegetable
    case meat
    case staple
    case other

    var displayName: String {
        switch self {
        case .vegetable: "蔬菜"
        case .meat: "肉类"
        case .staple: "主食"
        case .other: "其它"
        }
    }
}

enum MealType: String, Codable, CaseIterable {
    case homeCooked
    case delivery
    case dineOut
    case office

    var displayName: String {
        switch self {
        case .homeCooked: "自己做"
        case .delivery: "点外卖"
        case .dineOut: "出去吃"
        case .office: "在公司吃"
        }
    }
}

// MARK: - Date helpers

extension Date {
    var startOfDay: Date {
        Calendar.current.startOfDay(for: self)
    }
}

extension Calendar {
    func daysBetween(from start: Date, to end: Date) -> Int {
        dateComponents([.day], from: start.startOfDay, to: end.startOfDay).day ?? 0
    }
}

// MARK: - FoodItem

@Model
final class FoodItem {
    var id: UUID
    var name: String
    var location: StorageLocation
    var kind: FoodKind
    var purchaseDate: Date
    var expiryDate: Date
    var isDiscarded: Bool
    var isConsumed: Bool
    var emoji: String?
    @Attribute(.externalStorage) var photoData: Data?

    init(
        id: UUID = UUID(),
        name: String,
        location: StorageLocation,
        kind: FoodKind,
        purchaseDate: Date,
        expiryDate: Date,
        isDiscarded: Bool = false,
        isConsumed: Bool = false,
        emoji: String? = nil,
        photoData: Data? = nil
    ) {
        self.id = id
        self.name = name
        self.location = location
        self.kind = kind
        self.purchaseDate = purchaseDate
        self.expiryDate = expiryDate
        self.isDiscarded = isDiscarded
        self.isConsumed = isConsumed
        self.emoji = emoji
        self.photoData = photoData
    }

    var remainingDays: Int {
        Calendar.current.daysBetween(from: .now, to: expiryDate)
    }

    var daysInStorage: Int {
        Calendar.current.daysBetween(from: purchaseDate, to: .now)
    }

    var isUrgentRefrigeratedVegetable: Bool {
        !isConsumed && !isDiscarded
            && location == .refrigerated
            && kind == .vegetable
            && remainingDays <= 2
    }

    var isUrgentFrozen: Bool {
        !isConsumed && !isDiscarded
            && location == .frozen
            && daysInStorage > 30
    }

    var isInventoryUrgent: Bool {
        isUrgentRefrigeratedVegetable || isUrgentFrozen
    }
}

// MARK: - MealLog

@Model
final class MealLog {
    var id: UUID
    var name: String
    var type: MealType
    var date: Date
    var rating: Int
    var tags: [String]
    var emoji: String?
    @Attribute(.externalStorage) var photoData: Data?

    @Relationship(deleteRule: .nullify)
    var consumedIngredients: [FoodItem]?

    init(
        id: UUID = UUID(),
        name: String,
        type: MealType,
        date: Date,
        rating: Int,
        tags: [String] = [],
        consumedIngredients: [FoodItem]? = nil,
        emoji: String? = nil,
        photoData: Data? = nil
    ) {
        self.id = id
        self.name = name
        self.type = type
        self.date = date
        self.rating = min(5, max(1, rating))
        self.tags = tags
        self.consumedIngredients = consumedIngredients
        self.emoji = emoji
        self.photoData = photoData
    }
}

// MARK: - MealDecision（引擎输出，非持久化）

struct MealDecision {
    enum Route: Equatable {
        case inventoryClearance
        case antiFatigue
        case moodFiltered
        case fallback
    }

    enum RecommendedAction: Equatable {
        case cookAtHome
        case orderDelivery
        case dineOut
    }

    let action: RecommendedAction
    let route: Route
    let headline: String
    let detail: String
    let urgentItems: [FoodItem]
    let suggestedName: String?
    let matchedTags: [String]
}
