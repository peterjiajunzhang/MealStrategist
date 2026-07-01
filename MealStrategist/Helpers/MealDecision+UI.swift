import SwiftUI

extension MealDecision.RecommendedAction {
    var symbolName: String {
        switch self {
        case .cookAtHome: "frying.pan.fill"
        case .orderDelivery: "takeoutbag.and.cup.and.straw.fill"
        case .dineOut: "figure.walk"
        }
    }

    var label: String {
        switch self {
        case .cookAtHome: "自己做"
        case .orderDelivery: "点外卖"
        case .dineOut: "出去吃"
        }
    }
}

extension MealDecision.Route {
    var label: String {
        switch self {
        case .inventoryClearance: "清库存"
        case .antiFatigue: "换口味"
        case .moodFiltered: "按心意"
        case .fallback: "常规"
        }
    }
}
