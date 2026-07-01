import Foundation

enum TonightRecommendationService {

    struct ScoredDish {
        let candidate: MealCandidate
        let prefixScore: Int
        let substringScore: Int
        let freqScore: Int

        var tagScore: Int {
            TagMatcher.totalTagScore(prefix: prefixScore, substring: substringScore)
        }
    }

    // MARK: - 推荐 Top 5：前缀匹配分 > 子串匹配分 > 频次，并列随机

    static func topRanked(
        logs: [MealLog],
        userTags: Set<String>,
        limit: Int = 5
    ) -> [MealCandidate] {
        let scored = scoreAllDishes(logs: logs, userTags: userTags)
        let ordered = orderByMatchScoresWithRandomTies(scored)
        return ordered.prefix(limit).map(\.candidate)
    }

    // MARK: - 随机 5 个：标签分>0 进池；不足则从全部补足

    static func randomPick(
        logs: [MealLog],
        userTags: Set<String>,
        limit: Int = 5
    ) -> [MealCandidate] {
        let scored = scoreAllDishes(logs: logs, userTags: userTags)
        var pool = scored.filter { $0.tagScore > 0 }.map(\.candidate).shuffled()
        var result = Array(pool.prefix(limit))

        guard result.count < limit else { return result }

        let pickedNames = Set(result.map(\.name))
        let remainder = scored
            .map(\.candidate)
            .filter { !pickedNames.contains($0.name) }
            .shuffled()
        result.append(contentsOf: remainder.prefix(limit - result.count))
        return result
    }

    // MARK: - 打分

    static func scoreAllDishes(logs: [MealLog], userTags: Set<String>) -> [ScoredDish] {
        let grouped = Dictionary(grouping: logs, by: \.name)
        return grouped.map { name, nameLogs in
            let dishTags = effectiveTags(for: nameLogs)
            let match = TagMatcher.score(userTags: userTags, dishTags: dishTags, dishName: name)
            let freqScore = nameLogs.count
            let representative = nameLogs.max(by: { $0.rating < $1.rating }) ?? nameLogs[0]
            var candidate = MealCandidate(log: representative)
            candidate.prefixMatchCount = match.prefix
            candidate.substringMatchCount = match.substring
            candidate.freqScore = freqScore
            candidate.tagScore = match.prefix + match.substring
            return ScoredDish(
                candidate: candidate,
                prefixScore: match.prefix,
                substringScore: match.substring,
                freqScore: freqScore
            )
        }
    }

    private static func effectiveTags(for logs: [MealLog]) -> Set<String> {
        var tags = Set<String>()
        for log in logs {
            tags.formUnion(log.tags)
            if let style = MealTagCatalog.styleTag(for: log.type) {
                tags.insert(style)
            }
        }
        return tags
    }

    private static func orderByMatchScoresWithRandomTies(_ scored: [ScoredDish]) -> [ScoredDish] {
        let grouped = Dictionary(grouping: scored) { dish in
            "\(dish.prefixScore)|\(dish.substringScore)|\(dish.freqScore)"
        }

        let sortedKeys = grouped.keys.sorted { lhs, rhs in
            let lp = lhs.split(separator: "|").compactMap { Int($0) }
            let rp = rhs.split(separator: "|").compactMap { Int($0) }
            guard lp.count == 3, rp.count == 3 else { return lhs > rhs }
            if lp[0] != rp[0] { return lp[0] > rp[0] }
            if lp[1] != rp[1] { return lp[1] > rp[1] }
            return lp[2] > rp[2]
        }

        return sortedKeys.flatMap { key in
            (grouped[key] ?? []).shuffled()
        }
    }
}
