import SwiftUI

struct MainTabView: View {
    @State private var selectedTab = 0

    var body: some View {
        TabView(selection: $selectedTab) {
            TonightView()
                .tabItem {
                    Label("今晚", systemImage: "moon.stars.fill")
                }
                .tag(0)

            InventoryView()
                .tabItem {
                    Label("冰箱", systemImage: "refrigerator.fill")
                }
                .tag(1)

            MealLogListView()
                .tabItem {
                    Label("记录", systemImage: "book.fill")
                }
                .tag(2)

            WasteStatsView()
                .tabItem {
                    Label("统计", systemImage: "chart.bar.fill")
                }
                .tag(3)
        }
        .tint(AppTheme.accent)
    }
}

#Preview {
    MainTabView()
        .modelContainer(try! MockData.inMemoryContainer())
}
