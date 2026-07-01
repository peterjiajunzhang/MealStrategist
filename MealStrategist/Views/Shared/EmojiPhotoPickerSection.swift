import PhotosUI
import SwiftUI

struct EmojiPhotoPickerSection: View {
    @Binding var emoji: String
    @Binding var photoData: Data?

    @State private var photoItem: PhotosPickerItem?

    private let quickEmojis = ["🍜", "🍕", "🍔", "🥗", "🍲", "🥡", "🌮", "🍱", "🥬", "🥩", "🍞", "🍗"]

    var body: some View {
        Section("图标 / 照片") {
            if photoData != nil {
                LargeItemPhotoView(photoData: photoData)
                    .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
                    .listRowBackground(Color.clear)
            }

            HStack(spacing: 12) {
                ItemAvatarView(emoji: emoji.isEmpty ? nil : emoji, photoData: photoData, size: 56)
                VStack(alignment: .leading, spacing: 8) {
                    TextField("输入 Emoji", text: $emoji)
                    PhotosPicker(selection: $photoItem, matching: .images) {
                        Label("选择照片", systemImage: "photo")
                    }
                    if photoData != nil {
                        Button("移除照片", role: .destructive) {
                            photoData = nil
                            photoItem = nil
                        }
                        .font(.caption)
                    }
                }
            }
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(quickEmojis, id: \.self) { e in
                        Button(e) {
                            emoji = e
                            photoData = nil
                            photoItem = nil
                        }
                        .font(.title2)
                        .padding(6)
                        .background(emoji == e ? AppTheme.accent.opacity(0.2) : Color.clear)
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                    }
                }
            }
        }
        .onChange(of: photoItem) { _, newItem in
            Task {
                if let data = try? await newItem?.loadTransferable(type: Data.self) {
                    photoData = data
                }
            }
        }
    }
}
