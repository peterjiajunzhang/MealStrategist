import Foundation

/// 用户 tag 与菜品字段的匹配强度（前缀 > 子串）
enum TagMatcher {

    enum MatchRank: Int, Comparable {
        case none = 0
        case substring = 1
        case prefix = 2

        static func < (lhs: MatchRank, rhs: MatchRank) -> Bool {
            lhs.rawValue < rhs.rawValue
        }
    }

    /// 单条用户输入 vs 菜品某字段（tag 或菜名）
    static func matchRank(userTag: String, dishText: String) -> MatchRank {
        let user = userTag.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let dish = dishText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !user.isEmpty, !dish.isEmpty else { return .none }

        if user == dish { return .prefix }
        if dish.hasPrefix(user) || user.hasPrefix(dish) { return .prefix }
        if dish.contains(user) || user.contains(dish) { return .substring }
        return .none
    }

    /// 每个用户 tag 至多计 1 次：有前缀匹配则计前缀分，否则有子串则计子串分
    static func score(
        userTags: Set<String>,
        dishTags: Set<String>,
        dishName: String
    ) -> (prefix: Int, substring: Int) {
        let corpus = Array(dishTags) + [dishName]
        var prefix = 0
        var substring = 0

        for userTag in userTags {
            var best: MatchRank = .none
            for text in corpus {
                best = max(best, matchRank(userTag: userTag, dishText: text))
            }
            switch best {
            case .prefix: prefix += 1
            case .substring: substring += 1
            case .none: break
            }
        }
        return (prefix, substring)
    }

    static func totalTagScore(prefix: Int, substring: Int) -> Int {
        prefix + substring
    }

    /// 搜索关键字：前缀匹配 tag 排最前，其次子串匹配，其余保持相对顺序
    static func sortTagsBySearchPriority(tags: [String], keyword: String) -> [String] {
        let query = keyword.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !query.isEmpty else { return tags }

        var prefixMatches: [String] = []
        var substringMatches: [String] = []
        var rest: [String] = []

        for tag in tags {
            switch matchRank(userTag: query, dishText: tag) {
            case .prefix: prefixMatches.append(tag)
            case .substring: substringMatches.append(tag)
            case .none: rest.append(tag)
            }
        }
        return prefixMatches + substringMatches + rest
    }
}
