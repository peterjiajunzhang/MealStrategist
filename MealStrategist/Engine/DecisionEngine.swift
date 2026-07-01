import Foundation

/// 饭点决策引擎：纯函数式静态方法，无 UI 依赖。
enum DecisionEngine {

    // MARK: - 主入口

    /// 今晚吃啥：有 mood 走路线3，否则 路线1 → 路线2 → 兜底。
    static func tonightDecision(
        items: [FoodItem],
        logs: [MealLog],
        mood: String? = nil,
        filter: TonightFilter = TonightFilter()
    ) -> MealDecision {
        let scopedLogs = filter.isEmpty ? logs : filter.filteredLogs(logs)
        let trimmedMood = mood?.trimmingCharacters(in: .whitespacesAndNewlines)
        let effectiveMood: String? = {
            if let trimmedMood, !trimmedMood.isEmpty { return trimmedMood }
            if MealTagCatalog.wantsDelivery(styles: filter.styles) { return "外卖" }
            return nil
        }()

        if let effectiveMood {
            return recommend(mood: effectiveMood, items: items, logs: scopedLogs)
        }

        if let clearance = recommendInventoryClearance(items: items) {
            return clearance
        }
        if let antiFatigue = recommendAntiFatigueDelivery(logs: scopedLogs) {
            return antiFatigue
        }
        return fallbackDecision(items: items)
    }

    // MARK: - 路线 1：清库存优先

    static func recommendInventoryClearance(items: [FoodItem]) -> MealDecision? {
        let active = activeItems(items)
        var urgent = active.filter(\.isUrgentRefrigeratedVegetable)
        urgent.sort { $0.remainingDays < $1.remainingDays }
        let frozenUrgent = active.filter(\.isUrgentFrozen)
        urgent.append(contentsOf: frozenUrgent)

        guard !urgent.isEmpty else { return nil }

        let messages = urgent.map { item -> String in
            if item.isUrgentRefrigeratedVegetable {
                if item.remainingDays <= 0 {
                    return "你的\(item.name)今天就会烂"
                }
                return "你的\(item.name)还有\(item.remainingDays)天就烂了"
            }
            return "你的\(item.name)已冷冻\(item.daysInStorage)天，今晚建议自己做解决它们！"
        }

        let detail = messages.joined(separator: "；") + "。"
        return MealDecision(
            action: .cookAtHome,
            route: .inventoryClearance,
            headline: "今晚建议自己做",
            detail: detail,
            urgentItems: urgent,
            suggestedName: nil,
            matchedTags: []
        )
    }

    // MARK: - 路线 2：外卖反疲劳

    static func recommendAntiFatigueDelivery(
        logs: [MealLog],
        excludingRecentDays: Int = 3,
        lookbackHighRatingDays: Int = 15,
        minRating: Int = 4
    ) -> MealDecision? {
        guard let pick = pickAntiFatigueLog(
            logs: logs,
            excludingRecentDays: excludingRecentDays,
            lookbackHighRatingDays: lookbackHighRatingDays,
            minRating: minRating
        ) else { return nil }

        let action: MealDecision.RecommendedAction = pick.type == .dineOut ? .dineOut : .orderDelivery
        let verb = pick.type == .dineOut ? "出去吃" : "点外卖"
        return MealDecision(
            action: action,
            route: .antiFatigue,
            headline: "今晚建议\(verb)",
            detail: "你最近连吃腻了，试试 \(lookbackHighRatingDays) 天前好评的「\(pick.name)」吧（\(pick.rating) 星）。",
            urgentItems: [],
            suggestedName: pick.name,
            matchedTags: pick.tags
        )
    }

    // MARK: - 路线 3：口味意向筛选

    static func recommend(mood: String, items: [FoodItem], logs: [MealLog]) -> MealDecision {
        let normalizedMood = mood.lowercased()
        let wantsDelivery = normalizedMood.contains("外卖") || normalizedMood.contains("外送")

        // 清库存优先（除非用户明确要外卖）
        if !wantsDelivery, let clearance = recommendInventoryClearance(items: items) {
            if normalizedMood.isEmpty == false {
                let moodHint = "做完后也可以顺手处理这些临期食材。"
                return MealDecision(
                    action: clearance.action,
                    route: .moodFiltered,
                    headline: clearance.headline,
                    detail: clearance.detail + moodHint,
                    urgentItems: clearance.urgentItems,
                    suggestedName: clearance.suggestedName,
                    matchedTags: [mood]
                )
            }
            return MealDecision(
                action: clearance.action,
                route: .moodFiltered,
                headline: clearance.headline,
                detail: clearance.detail,
                urgentItems: clearance.urgentItems,
                suggestedName: clearance.suggestedName,
                matchedTags: [mood]
            )
        }

        // 按 mood 过滤外卖候选
        let pool = antiFatigueCandidateLogs(logs: logs)
        let moodMatches = pool.filter { logMatchesMood($0, mood: normalizedMood) }

        if let pick = moodMatches.randomElement() {
            return deliveryDecision(for: pick, route: .moodFiltered, mood: mood, matchedTags: pick.tags.filter { $0.lowercased().contains(normalizedMood) })
        }

        // 无 mood 命中则退回路线2随机
        if let antiFatigue = recommendAntiFatigueDelivery(logs: logs) {
            return MealDecision(
                action: antiFatigue.action,
                route: .moodFiltered,
                headline: antiFatigue.headline,
                detail: "没找到「\(mood)」相关的历史好评，\(antiFatigue.detail)",
                urgentItems: [],
                suggestedName: antiFatigue.suggestedName,
                matchedTags: []
            )
        }

        return fallbackDecision(items: items, mood: mood)
    }

    // MARK: - Private helpers

    private static func activeItems(_ items: [FoodItem]) -> [FoodItem] {
        items.filter { !$0.isConsumed && !$0.isDiscarded }
    }

    private static func outdoorLogs(_ logs: [MealLog]) -> [MealLog] {
        logs.filter { $0.type == .delivery || $0.type == .dineOut }
    }

    private static func recentFatigueSet(logs: [MealLog], withinDays: Int) -> Set<String> {
        let cutoff = Calendar.current.date(byAdding: .day, value: -withinDays, to: .now) ?? .now
        var set = Set<String>()
        for log in outdoorLogs(logs) where log.date >= cutoff {
            set.insert(log.name.lowercased())
            for tag in log.tags {
                set.insert(tag.lowercased())
            }
        }
        return set
    }

    private static func recentNameSet(logs: [MealLog], withinDays: Int) -> Set<String> {
        let cutoff = Calendar.current.date(byAdding: .day, value: -withinDays, to: .now) ?? .now
        return Set(
            outdoorLogs(logs)
                .filter { $0.date >= cutoff }
                .map { $0.name.lowercased() }
        )
    }

    private static func antiFatigueCandidateLogs(
        logs: [MealLog],
        excludingRecentDays: Int = 3,
        lookbackHighRatingDays: Int = 15,
        minRating: Int = 4
    ) -> [MealLog] {
        let now = Date.now
        let recentCutoff = Calendar.current.date(byAdding: .day, value: -excludingRecentDays, to: now) ?? now
        let lookbackStart = Calendar.current.date(byAdding: .day, value: -lookbackHighRatingDays, to: now) ?? now
        let fatigue = recentFatigueSet(logs: logs, withinDays: excludingRecentDays)

        let primary = outdoorLogs(logs).filter { log in
            log.rating >= minRating
                && log.date < recentCutoff
                && log.date >= lookbackStart
                && !fatigue.contains(log.name.lowercased())
                && !log.tags.contains { fatigue.contains($0.lowercased()) }
        }

        if !primary.isEmpty { return primary }

        // 降级：15 天内高评分，仅排除近 3 天同名
        let recentNames = recentNameSet(logs: logs, withinDays: excludingRecentDays)
        let fallbackStart = Calendar.current.date(byAdding: .day, value: -lookbackHighRatingDays, to: now) ?? now
        return outdoorLogs(logs).filter { log in
            log.rating >= minRating
                && log.date >= fallbackStart
                && !recentNames.contains(log.name.lowercased())
        }
    }

    private static func pickAntiFatigueLog(
        logs: [MealLog],
        excludingRecentDays: Int,
        lookbackHighRatingDays: Int,
        minRating: Int
    ) -> MealLog? {
        antiFatigueCandidateLogs(
            logs: logs,
            excludingRecentDays: excludingRecentDays,
            lookbackHighRatingDays: lookbackHighRatingDays,
            minRating: minRating
        ).randomElement()
    }

    private static func logMatchesMood(_ log: MealLog, mood: String) -> Bool {
        if log.name.lowercased().contains(mood) { return true }
        return log.tags.contains { $0.lowercased().contains(mood) }
    }

    private static func deliveryDecision(
        for log: MealLog,
        route: MealDecision.Route,
        mood: String,
        matchedTags: [String]
    ) -> MealDecision {
        let action: MealDecision.RecommendedAction = log.type == .dineOut ? .dineOut : .orderDelivery
        let verb = log.type == .dineOut ? "出去吃" : "点外卖"
        return MealDecision(
            action: action,
            route: route,
            headline: "今晚建议\(verb)",
            detail: "根据你想吃「\(mood)」，推荐 \(log.rating) 星好评「\(log.name)」。",
            urgentItems: [],
            suggestedName: log.name,
            matchedTags: matchedTags.isEmpty ? log.tags : matchedTags
        )
    }

    private static func fallbackDecision(items: [FoodItem], mood: String? = nil) -> MealDecision {
        let active = activeItems(items)
        if active.isEmpty {
            let detail = mood.map { "暂无库存与匹配「\($0)」的记录，随便吃点喜欢的吧。" }
                ?? "暂无库存与饮食记录，随便吃点喜欢的吧。"
            return MealDecision(
                action: .orderDelivery,
                route: .fallback,
                headline: "今晚随便吃点",
                detail: detail ?? "暂无库存与饮食记录，随便吃点喜欢的吧。",
                urgentItems: [],
                suggestedName: nil,
                matchedTags: []
            )
        }
        return MealDecision(
            action: .cookAtHome,
            route: .fallback,
            headline: "今晚建议自己做",
            detail: mood.map { "没有紧急临期食材，可以做一顿「\($0)」口味的家常菜。" }
                ?? "没有紧急临期食材，用冰箱里的东西做顿清淡家常菜吧。",
            urgentItems: [],
            suggestedName: nil,
            matchedTags: mood.map { [$0] } ?? []
        )
    }
}
