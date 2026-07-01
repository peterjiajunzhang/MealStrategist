import SwiftUI
import SwiftData

struct MealLogFormView: View {
    @Bindable private var userTagChanges = UserTagChangeTrigger.shared

    @Environment(\.dismiss) private var dismiss
    @Query(filter: #Predicate<FoodItem> { !$0.isConsumed && !$0.isDiscarded })
    private var activeFoodItems: [FoodItem]

    @Query(sort: \MealLog.date, order: .reverse)
    private var allLogs: [MealLog]

    let log: MealLog?
    let onSave: (MealLog) -> Void

    @State private var name = ""
    @State private var type: MealType = .delivery
    @State private var date = Date.now
    @State private var rating = 4
    @State private var emoji = ""
    @State private var photoData: Data?
    @State private var selectedStyle: Set<String> = []
    @State private var selectedCuisine: Set<String> = []
    @State private var selectedFlavor: Set<String> = []
    @State private var selectedIngredientIDs: Set<UUID> = []

    private var isEditing: Bool { log != nil }

    var body: some View {
        NavigationStack {
            Form {
                Section("吃了啥") {
                    TextField("菜名或店名", text: $name)
                    Picker("方式", selection: $type) {
                        ForEach(MealType.allCases, id: \.self) { t in
                            Text(t.displayName).tag(t)
                        }
                    }
                    .onChange(of: type) { _, newType in
                        if let style = MealTagCatalog.styleTag(for: newType) {
                            selectedStyle = [style]
                        }
                    }
                    DatePicker("时间", selection: $date)
                    Stepper(value: $rating, in: 1...5) {
                        HStack {
                            Text("评分")
                            Spacer()
                            Text(String(repeating: "★", count: rating))
                                .foregroundStyle(.yellow)
                        }
                    }
                }

                EmojiPhotoPickerSection(emoji: $emoji, photoData: $photoData)

                Section("标签") {
                    tagRow(category: .style)
                    tagRow(category: .cuisine)
                    tagRow(category: .flavor)
                }

                if type == .homeCooked {
                    Section("消耗的食材") {
                        if activeFoodItems.isEmpty {
                            Text("没有在库食材可选")
                                .foregroundStyle(.secondary)
                        } else {
                            ForEach(activeFoodItems) { item in
                                Toggle(isOn: binding(for: item.id)) {
                                    HStack {
                                        ItemAvatarView(emoji: item.emoji, photoData: item.photoData, size: 32)
                                        Text(item.name)
                                    }
                                }
                            }
                        }
                    }
                }
            }
            .dismissKeyboardOnInteraction()
            .navigationTitle(isEditing ? "编辑记录" : "记一笔")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") { save() }
                        .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .onAppear(perform: loadExisting)
        }
    }

    private func tagsForCategory(_ category: MealTagCategory) -> [String] {
        _ = userTagChanges.generation
        return MealTagCatalog.searchTags(category: category, logs: allLogs, keyword: "")
    }

    @ViewBuilder
    private func tagRow(category: MealTagCategory) -> some View {
        TagCategoryScrollRow(
            title: category.title,
            tags: tagsForCategory(category),
            selected: binding(for: category),
            onAddTag: { newTag in
                UserTagStorage.add(newTag, category: category)
            }
        )
        .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
    }

    private func binding(for category: MealTagCategory) -> Binding<Set<String>> {
        switch category {
        case .style: $selectedStyle
        case .cuisine: $selectedCuisine
        case .flavor: $selectedFlavor
        }
    }

    private func binding(for id: UUID) -> Binding<Bool> {
        Binding(
            get: { selectedIngredientIDs.contains(id) },
            set: { isOn in
                if isOn { selectedIngredientIDs.insert(id) }
                else { selectedIngredientIDs.remove(id) }
            }
        )
    }

    private func loadExisting() {
        guard let log else {
            if let style = MealTagCatalog.styleTag(for: type) {
                selectedStyle = [style]
            }
            return
        }
        name = log.name
        type = log.type
        date = log.date
        rating = log.rating
        emoji = log.emoji ?? ""
        photoData = log.photoData
        selectedStyle = Set(MealTagCatalog.tags(in: .style, from: log.tags, logs: allLogs))
        if selectedStyle.isEmpty, let style = MealTagCatalog.styleTag(for: log.type) {
            selectedStyle = [style]
        }
        selectedCuisine = Set(MealTagCatalog.tags(in: .cuisine, from: log.tags, logs: allLogs))
        selectedFlavor = Set(MealTagCatalog.tags(in: .flavor, from: log.tags, logs: allLogs))
        selectedIngredientIDs = Set(log.consumedIngredients?.map(\.id) ?? [])
    }

    private func save() {
        let trimmed = name.trimmingCharacters(in: .whitespaces)
        var style = selectedStyle
        if style.isEmpty, let tag = MealTagCatalog.styleTag(for: type) {
            style = [tag]
        }

        UserTagStorage.ensureSaved(style, category: .style)
        UserTagStorage.ensureSaved(selectedCuisine, category: .cuisine)
        UserTagStorage.ensureSaved(selectedFlavor, category: .flavor)

        let mergedTags = MealTagCatalog.mergeSelected(
            style: style,
            cuisine: selectedCuisine,
            flavor: selectedFlavor
        )
        let ingredients = activeFoodItems.filter { selectedIngredientIDs.contains($0.id) }
        let ingredientList = type == .homeCooked && !ingredients.isEmpty ? ingredients : nil
        let emojiValue = emoji.isEmpty ? nil : emoji
        let photo = photoData

        if let log {
            log.name = trimmed
            log.type = type
            log.date = date
            log.rating = rating
            log.tags = mergedTags
            log.emoji = emojiValue
            log.photoData = photo
            log.consumedIngredients = ingredientList
            onSave(log)
        } else {
            let newLog = MealLog(
                name: trimmed,
                type: type,
                date: date,
                rating: rating,
                tags: mergedTags,
                consumedIngredients: ingredientList,
                emoji: emojiValue,
                photoData: photo
            )
            markIngredientsConsumed(ingredients)
            onSave(newLog)
        }
        dismiss()
    }

    private func markIngredientsConsumed(_ ingredients: [FoodItem]) {
        for item in ingredients {
            item.isConsumed = true
        }
    }
}
