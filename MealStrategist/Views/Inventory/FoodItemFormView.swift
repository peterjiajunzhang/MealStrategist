import SwiftUI

struct FoodItemFormView: View {
    @Environment(\.dismiss) private var dismiss

    let item: FoodItem?
    let onSave: (FoodItem) -> Void

    @State private var name = ""
    @State private var location: StorageLocation = .refrigerated
    @State private var kind: FoodKind = .vegetable
    @State private var purchaseDate = Date.now
    @State private var expiryDate = Calendar.current.date(byAdding: .day, value: 7, to: .now) ?? .now
    @State private var emoji = ""
    @State private var photoData: Data?

    private var isEditing: Bool { item != nil }

    var body: some View {
        NavigationStack {
            Form {
                Section("食材") {
                    TextField("名称，如青菜、五花肉", text: $name)
                    Picker("存放位置", selection: $location) {
                        ForEach(StorageLocation.allCases, id: \.self) { loc in
                            Text(loc.displayName).tag(loc)
                        }
                    }
                    Picker("种类", selection: $kind) {
                        ForEach(FoodKind.allCases, id: \.self) { k in
                            Text(k.displayName).tag(k)
                        }
                    }
                }

                EmojiPhotoPickerSection(emoji: $emoji, photoData: $photoData)

                Section("日期") {
                    DatePicker("购买日期", selection: $purchaseDate, displayedComponents: .date)
                    DatePicker("过期日期", selection: $expiryDate, displayedComponents: .date)
                }
            }
            .dismissKeyboardOnInteraction()
            .navigationTitle(isEditing ? "编辑食材" : "添加食材")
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

    private func loadExisting() {
        guard let item else { return }
        name = item.name
        location = item.location
        kind = item.kind
        purchaseDate = item.purchaseDate
        expiryDate = item.expiryDate
        emoji = item.emoji ?? ""
        photoData = item.photoData
    }

    private func save() {
        let trimmed = name.trimmingCharacters(in: .whitespaces)
        let emojiValue = emoji.isEmpty ? nil : emoji
        if let item {
            item.name = trimmed
            item.location = location
            item.kind = kind
            item.purchaseDate = purchaseDate
            item.expiryDate = expiryDate
            item.emoji = emojiValue
            item.photoData = photoData
            onSave(item)
        } else {
            let newItem = FoodItem(
                name: trimmed,
                location: location,
                kind: kind,
                purchaseDate: purchaseDate,
                expiryDate: expiryDate,
                emoji: emojiValue,
                photoData: photoData
            )
            onSave(newItem)
        }
        dismiss()
    }
}
