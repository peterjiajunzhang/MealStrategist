import Foundation
import Observation

/// 自定义标签变更时通知 SwiftUI 刷新标签列表
@Observable
final class UserTagChangeTrigger {
    static let shared = UserTagChangeTrigger()
    private init() {}

    private(set) var generation = 0

    fileprivate func notifyTagsDidChange() {
        generation += 1
    }
}

/// 用户自定义标签（按分类持久化到 UserDefaults）
enum UserTagStorage {
    private static func key(for category: MealTagCategory) -> String {
        "userTags.\(category.rawValue)"
    }

    static func customTags(for category: MealTagCategory) -> [String] {
        UserDefaults.standard.stringArray(forKey: key(for: category)) ?? []
    }

    static func add(_ tag: String, category: MealTagCategory) {
        let trimmed = tag.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        var list = customTags(for: category)
        guard !list.contains(trimmed) else { return }
        list.append(trimmed)
        UserDefaults.standard.set(list, forKey: key(for: category))
        UserTagChangeTrigger.shared.notifyTagsDidChange()
    }

    static func ensureSaved(_ tags: some Sequence<String>, category: MealTagCategory) {
        for tag in tags {
            add(tag, category: category)
        }
    }
}
