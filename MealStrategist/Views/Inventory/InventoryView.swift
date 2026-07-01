import SwiftUI
import SwiftData

struct InventoryView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \FoodItem.expiryDate) private var allItems: [FoodItem]

    @State private var filter: InventoryFilter = .active
    @State private var showAddForm = false
    @State private var editingItem: FoodItem?

    enum InventoryFilter: String, CaseIterable {
        case active = "在库"
        case consumed = "已吃完"
        case discarded = "已扔掉"
    }

    private var filteredItems: [FoodItem] {
        switch filter {
        case .active:
            allItems.filter { !$0.isConsumed && !$0.isDiscarded }
        case .consumed:
            allItems.filter(\.isConsumed)
        case .discarded:
            allItems.filter(\.isDiscarded)
        }
    }

    private var urgentCount: Int {
        allItems.filter { !$0.isConsumed && !$0.isDiscarded && $0.isInventoryUrgent }.count
    }

    var body: some View {
        NavigationStack {
            Group {
                if allItems.isEmpty {
                    emptyState
                } else {
                    listContent
                }
            }
            .navigationTitle("冰箱")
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
                FoodItemFormView(item: nil) { item in
                    modelContext.insert(item)
                }
            }
            .sheet(item: $editingItem) { item in
                FoodItemFormView(item: item) { _ in }
            }
        }
    }

    private var listContent: some View {
        List {
            if filter == .active && urgentCount > 0 {
                Section {
                    Label("\(urgentCount) 项需要优先处理", systemImage: "exclamationmark.triangle.fill")
                        .foregroundStyle(AppTheme.urgent)
                        .font(.subheadline.weight(.medium))
                }
            }

            Section {
                Picker("筛选", selection: $filter) {
                    ForEach(InventoryFilter.allCases, id: \.self) { f in
                        Text(f.rawValue).tag(f)
                    }
                }
                .pickerStyle(.segmented)
                .listRowInsets(EdgeInsets(top: 8, leading: 0, bottom: 8, trailing: 0))
                .listRowBackground(Color.clear)
            }

            Section {
                ForEach(filteredItems) { item in
                    Button {
                        editingItem = item
                    } label: {
                        FoodItemRowView(item: item)
                    }
                    .buttonStyle(.plain)
                    .swipeActions(edge: .leading, allowsFullSwipe: true) {
                        if filter == .active {
                            Button {
                                markConsumed(item)
                            } label: {
                                Label("吃完了", systemImage: "checkmark.circle")
                            }
                            .tint(AppTheme.success)
                        }
                    }
                    .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                        if filter == .active {
                            Button(role: .destructive) {
                                markDiscarded(item)
                            } label: {
                                Label("扔掉了", systemImage: "trash")
                            }
                        }
                    }
                }
                .onDelete(perform: deleteItems)
            }
        }
        .listStyle(.insetGrouped)
    }

    private var emptyState: some View {
        ContentUnavailableView {
            Label("冰箱空空如也", systemImage: "refrigerator")
        } description: {
            Text("添加食材后，军师才能帮你清库存、少浪费。")
        } actions: {
            Button("添加食材") { showAddForm = true }
            Button("加载示例数据") {
                try? SampleDataSeeder.seed(context: modelContext)
            }
            .buttonStyle(.bordered)
        }
    }

    private func markConsumed(_ item: FoodItem) {
        item.isConsumed = true
    }

    private func markDiscarded(_ item: FoodItem) {
        item.isDiscarded = true
    }

    private func deleteItems(at offsets: IndexSet) {
        for index in offsets {
            modelContext.delete(filteredItems[index])
        }
    }
}

#Preview {
    InventoryView()
        .modelContainer(try! MockData.inMemoryContainer())
}
