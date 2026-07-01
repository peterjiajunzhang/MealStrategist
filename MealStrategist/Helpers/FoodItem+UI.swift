import SwiftUI

extension FoodItem {
    var statusBadge: String? {
        if isDiscarded { return "已扔掉" }
        if isConsumed { return "已吃完" }
        if isUrgentRefrigeratedVegetable {
            if remainingDays <= 0 { return "今天过期" }
            return "还剩 \(remainingDays) 天"
        }
        if isUrgentFrozen { return "冷冻 \(daysInStorage) 天" }
        if remainingDays < 0 { return "已过期" }
        if remainingDays <= 5 { return "还剩 \(remainingDays) 天" }
        return nil
    }

    var statusColor: Color {
        if isDiscarded { return AppTheme.waste }
        if isConsumed { return .secondary }
        if isInventoryUrgent { return AppTheme.urgent }
        if remainingDays < 0 { return AppTheme.waste }
        if remainingDays <= 5 { return AppTheme.urgent.opacity(0.85) }
        return .secondary
    }

    var locationIcon: String {
        switch location {
        case .refrigerated: "refrigerator"
        case .frozen: "snowflake"
        case .pantry: "cabinet"
        }
    }
}
