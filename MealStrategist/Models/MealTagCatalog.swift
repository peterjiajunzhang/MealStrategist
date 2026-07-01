import Foundation

/// 饮食标签分类：与今晚三行选择器、饮食记录表单共用
enum MealTagCategory: String, CaseIterable {
    case style
    case cuisine
    case flavor

    var title: String {
        switch self {
        case .style: "怎么吃"
        case .cuisine: "菜系 / 类型"
        case .flavor: "口味"
        }
    }

    var predefinedTags: [String] {
        switch self {
        case .style: MealTagCatalog.styleTags
        case .cuisine: MealTagCatalog.cuisineTags
        case .flavor: MealTagCatalog.flavorTags
        }
    }
}

enum MealTagCatalog {
    static let styleTags = ["在家吃", "外卖", "出去吃", "在公司吃"]
    static let cuisineTags = ["美式", "意大利", "快餐", "中餐", "粤菜", "川菜", "汉堡", "炸鸡", "比萨"]
    static let flavorTags = ["酸辣", "清淡", "重口", "麻辣"]

    /// 系统预设 + 用户自定义 + 历史记录中出现过的同类标签
    static func allAvailableTags(category: MealTagCategory, logs: [MealLog]) -> [String] {
        var set = Set(category.predefinedTags)
        set.formUnion(UserTagStorage.customTags(for: category))
        for log in logs {
            for tag in log.tags where belongsToCategory(tag, category: category) {
                set.insert(tag)
            }
        }
        return Array(set)
    }

    static func tags(in category: MealTagCategory, from allTags: [String], logs: [MealLog] = []) -> [String] {
        let available = Set(allAvailableTags(category: category, logs: logs))
        return allTags.filter { available.contains($0) }
    }

    /// 搜索标签：无关键字时展示全部（按频次）；有关键字时只返回匹配项（前缀优先，其次子串）
    static func searchTags(
        category: MealTagCategory,
        logs: [MealLog],
        keyword: String
    ) -> [String] {
        let all = sortedByFrequency(
            allAvailableTags(category: category, logs: logs),
            logs: logs,
            category: category
        )
        let query = keyword.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return all }

        let matched = all.filter { tag in
            TagMatcher.matchRank(userTag: query, dishText: tag) != .none
        }
        return TagMatcher.sortTagsBySearchPriority(tags: matched, keyword: query)
    }

    static func belongsToCategory(_ tag: String, category: MealTagCategory) -> Bool {
        if category.predefinedTags.contains(tag) { return true }
        if UserTagStorage.customTags(for: category).contains(tag) { return true }
        for other in MealTagCategory.allCases where other != category {
            if other.predefinedTags.contains(tag) { return false }
            if UserTagStorage.customTags(for: other).contains(tag) { return false }
        }
        if category == .style, mealType(for: tag) != nil { return true }
        return false
    }

    static func mealType(for styleTag: String) -> MealType? {
        switch styleTag {
        case "在家吃": .homeCooked
        case "外卖": .delivery
        case "出去吃": .dineOut
        case "在公司吃": .office
        default: nil
        }
    }

    static func styleTag(for type: MealType) -> String? {
        switch type {
        case .homeCooked: "在家吃"
        case .delivery: "外卖"
        case .dineOut: "出去吃"
        case .office: "在公司吃"
        }
    }

    static func sortedByFrequency(_ tags: [String], logs: [MealLog], category: MealTagCategory) -> [String] {
        let counts = frequencyCounts(logs: logs, category: category)
        return tags.sorted { (counts[$0] ?? 0) > (counts[$1] ?? 0) }
    }

    static func frequencyCounts(logs: [MealLog], category: MealTagCategory) -> [String: Int] {
        let valid = Set(allAvailableTags(category: category, logs: logs))
        var counts: [String: Int] = [:]
        for log in logs {
            for tag in log.tags where valid.contains(tag) {
                counts[tag, default: 0] += 1
            }
            if category == .style, let style = styleTag(for: log.type) {
                counts[style, default: 0] += 1
            }
        }
        return counts
    }

    static func mergeSelected(style: Set<String>, cuisine: Set<String>, flavor: Set<String>) -> [String] {
        Array(style) + Array(cuisine) + Array(flavor)
    }

    static func moodString(cuisines: Set<String>, flavors: Set<String>) -> String? {
        let parts = Array(cuisines) + Array(flavors)
        guard !parts.isEmpty else { return nil }
        return parts.joined(separator: " ")
    }

    static func wantsDelivery(styles: Set<String>) -> Bool {
        styles.contains("外卖")
    }
}

struct TonightFilter {
    var styles: Set<String> = []
    var cuisines: Set<String> = []
    var flavors: Set<String> = []

    var isEmpty: Bool {
        styles.isEmpty && cuisines.isEmpty && flavors.isEmpty
    }

    func filteredLogs(_ logs: [MealLog]) -> [MealLog] {
        logs.filter { log in
            if !styles.isEmpty {
                let allowed = styles.compactMap { MealTagCatalog.mealType(for: $0) }
                guard allowed.contains(log.type) else { return false }
            }
            if !cuisines.isEmpty {
                guard log.tags.contains(where: { cuisines.contains($0) }) else { return false }
            }
            if !flavors.isEmpty {
                guard log.tags.contains(where: { flavors.contains($0) }) else { return false }
            }
            return true
        }
    }
}
