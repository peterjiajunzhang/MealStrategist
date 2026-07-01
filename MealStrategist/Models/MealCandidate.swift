import Foundation

/// 今晚候选餐项（推荐池 / 抽签池）
struct MealCandidate: Identifiable, Equatable {
    let id: UUID
    var name: String
    var rating: Int
    var mealType: MealType
    var emoji: String?
    var photoData: Data?
    var sourceLogID: UUID?
    var isSelectedForDraw: Bool
    var tagScore: Int
    var prefixMatchCount: Int
    var substringMatchCount: Int
    var freqScore: Int

    init(
        id: UUID = UUID(),
        name: String,
        rating: Int,
        mealType: MealType,
        emoji: String? = nil,
        photoData: Data? = nil,
        sourceLogID: UUID? = nil,
        isSelectedForDraw: Bool = true,
        tagScore: Int = 0,
        prefixMatchCount: Int = 0,
        substringMatchCount: Int = 0,
        freqScore: Int = 0
    ) {
        self.id = id
        self.name = name
        self.rating = rating
        self.mealType = mealType
        self.emoji = emoji
        self.photoData = photoData
        self.sourceLogID = sourceLogID
        self.isSelectedForDraw = isSelectedForDraw
        self.tagScore = tagScore
        self.prefixMatchCount = prefixMatchCount
        self.substringMatchCount = substringMatchCount
        self.freqScore = freqScore
    }

    init(log: MealLog) {
        id = UUID()
        name = log.name
        rating = log.rating
        mealType = log.type
        emoji = log.emoji
        photoData = log.photoData
        sourceLogID = log.id
        isSelectedForDraw = true
        tagScore = 0
        prefixMatchCount = 0
        substringMatchCount = 0
        freqScore = 0
    }
}
