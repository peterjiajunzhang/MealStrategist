import SwiftUI

struct TagCategoryScrollRow: View {
    let title: String
    let tags: [String]
    @Binding var selected: Set<String>
    var allowsMultiple: Bool = true
    var onAddTag: ((String) -> Void)?
    var emptySearchHint: String?

    @State private var showAddAlert = false
    @State private var newTagName = ""

    /// 已选中的自定义标签可能尚未出现在 `tags` 里，合并后立刻显示芯片
    private var visibleTags: [String] {
        guard !selected.isEmpty else { return tags }
        var seen = Set(tags)
        var result = tags
        for tag in selected.sorted() where !seen.contains(tag) {
            result.append(tag)
            seen.insert(tag)
        }
        return result
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(title)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.secondary)
                Spacer()
                if onAddTag != nil {
                    Button {
                        newTagName = ""
                        showAddAlert = true
                    } label: {
                        Label("添加", systemImage: "plus.circle")
                            .font(.caption)
                    }
                }
            }

            if visibleTags.isEmpty, let emptySearchHint {
                Text(emptySearchHint)
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(visibleTags, id: \.self) { tag in
                            TagChip(
                                title: tag,
                                isSelected: selected.contains(tag)
                            ) {
                                toggle(tag)
                            }
                        }
                    }
                    .padding(.vertical, 2)
                }
            }
        }
        .alert("新建标签", isPresented: $showAddAlert) {
            TextField("标签名称", text: $newTagName)
            Button("取消", role: .cancel) { newTagName = "" }
            Button("添加") { commitNewTag() }
        }
    }

    private func toggle(_ tag: String) {
        if selected.contains(tag) {
            selected.remove(tag)
        } else if allowsMultiple {
            selected.insert(tag)
        } else {
            selected = [tag]
        }
    }

    private func commitNewTag() {
        let trimmed = newTagName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        onAddTag?(trimmed)
        selected.insert(trimmed)
        newTagName = ""
    }
}

struct TagChip: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline)
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(isSelected ? AppTheme.accent : AppTheme.accent.opacity(0.1))
                .foregroundStyle(isSelected ? Color.white : AppTheme.accent)
                .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}
