import SwiftUI
import SwiftData

struct ContentView: View {
    @Environment(\.modelContext) private var modelContext

    var body: some View {
        MainTabView()
            .task {
                try? SampleDataSeeder.seedIfEmpty(context: modelContext)
            }
    }
}

#Preview {
    ContentView()
        .modelContainer(try! MockData.inMemoryContainer())
}
