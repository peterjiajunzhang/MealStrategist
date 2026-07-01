import Foundation

/// UI 专用决策展示模型（值类型，避免 @State 持有 SwiftData 对象导致不刷新）
struct MealDecisionDisplay: Equatable, Identifiable {
    let id = UUID()

    struct UrgentItem: Equatable, Identifiable {
        let id: UUID
        let name: String
        let badge: String?
        let locationIcon: String
        let emoji: String?
        let photoData: Data?
    }

    let action: MealDecision.RecommendedAction
    let route: MealDecision.Route
    let headline: String
    let detail: String
    let suggestedName: String?
    let urgentItems: [UrgentItem]

    init(from decision: MealDecision) {
        action = decision.action
        route = decision.route
        headline = decision.headline
        detail = decision.detail
        suggestedName = decision.suggestedName
        urgentItems = decision.urgentItems.map {
            UrgentItem(
                id: $0.id,
                name: $0.name,
                badge: $0.statusBadge,
                locationIcon: $0.locationIcon,
                emoji: $0.emoji,
                photoData: $0.photoData
            )
        }
    }
}
