import SwiftUI
import SwiftData

struct MealLogListView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \MealLog.date, order: .reverse) private var logs: [MealLog]

    @State private var showAddForm = false
    @State private var editingLog: MealLog?

    var body: some View {
        NavigationStack {
            Group {
                if logs.isEmpty {
                    ContentUnavailableView {
                        Label("还没有饮食记录", systemImage: "fork.knife")
                    } description: {
                        Text("记下吃过的外卖和自己做的菜，军师才能帮你避开吃腻。")
                    } actions: {
                        Button("记一笔") { showAddForm = true }
                    }
                } else {
                    List {
                        ForEach(logs) { log in
                            Button {
                                editingLog = log
                            } label: {
                                MealLogRowView(log: log)
                            }
                            .buttonStyle(.plain)
                        }
                        .onDelete(perform: deleteLogs)
                    }
                    .listStyle(.insetGrouped)
                }
            }
            .navigationTitle("饮食记录")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showAddForm = true
                    } label: {
                        Image(systemName: "plus.circle.fill")
                    }
                }
            }
            .sheet(isPresented: $showAddForm) {
                MealLogFormView(log: nil) { log in
                    modelContext.insert(log)
                }
            }
            .sheet(item: $editingLog) { log in
                MealLogFormView(log: log) { _ in }
            }
        }
    }

    private func deleteLogs(at offsets: IndexSet) {
        for index in offsets {
            modelContext.delete(logs[index])
        }
    }
}

struct MealLogRowView: View {
    let log: MealLog

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            ItemAvatarView(emoji: log.emoji, photoData: log.photoData, size: 44)
            VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(log.name)
                    .font(.headline)
                Spacer()
                Text(log.type.displayName)
                    .font(.caption)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(AppTheme.accent.opacity(0.12))
                    .foregroundStyle(AppTheme.accent)
                    .clipShape(Capsule())
            }

            HStack(spacing: 8) {
                Text(log.date, style: .date)
                Text("·")
                Text(String(repeating: "★", count: log.rating))
                    .foregroundStyle(.yellow)
            }
            .font(.caption)
            .foregroundStyle(.secondary)

            if !log.tags.isEmpty {
                Text(log.tags.joined(separator: " · "))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            if let items = log.consumedIngredients, !items.isEmpty {
                Text("用了：\(items.map(\.name).joined(separator: "、"))")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }
            }
        }
        .padding(.vertical, 4)
    }
}

#Preview {
    MealLogListView()
        .modelContainer(try! MockData.inMemoryContainer())
}
