import SwiftUI
import SwiftData

struct EatCountEntry: Identifiable {
    let id: String
    let name: String
    let count: Int
    let averageRating: Double
    let emoji: String?
    let photoData: Data?
}

struct WasteStatsView: View {
    @Query private var allItems: [FoodItem]
    @Query(sort: \MealLog.date, order: .reverse) private var mealLogs: [MealLog]

    private var discardedCount: Int {
        allItems.filter(\.isDiscarded).count
    }

    private var consumedCount: Int {
        allItems.filter(\.isConsumed).count
    }

    private var inFridgeCount: Int {
        allItems.filter { !$0.isConsumed && !$0.isDiscarded }.count
    }

    private var dishEntries: [EatCountEntry] {
        Dictionary(grouping: mealLogs, by: \.name)
            .map { name, logs -> EatCountEntry in
                let best = logs.max(by: { $0.rating < $1.rating }) ?? logs[0]
                let avg = Double(logs.map(\.rating).reduce(0, +)) / Double(logs.count)
                return EatCountEntry(
                    id: name,
                    name: name,
                    count: logs.count,
                    averageRating: avg,
                    emoji: best.emoji,
                    photoData: best.photoData
                )
            }
    }

    private var topEaten: [EatCountEntry] {
        dishEntries
            .sorted { $0.count > $1.count }
            .prefix(10)
            .map { $0 }
    }

    private var topByAverageRating: [EatCountEntry] {
        dishEntries
            .sorted { lhs, rhs in
                if lhs.averageRating != rhs.averageRating {
                    return lhs.averageRating > rhs.averageRating
                }
                return lhs.count > rhs.count
            }
            .prefix(10)
            .map { $0 }
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    fridgeStatsRow
                } header: {
                    Text("冰箱统计")
                }

                if dishEntries.isEmpty {
                    Section {
                        ContentUnavailableView {
                            Label("还没有饮食记录", systemImage: "fork.knife")
                        } description: {
                            Text("在「记录」里记一笔后，这里会统计排行。")
                        }
                        .listRowBackground(Color.clear)
                    }
                } else {
                    Section {
                        ForEach(Array(topEaten.enumerated()), id: \.element.id) { index, entry in
                            statsRow(rank: index + 1, entry: entry, highlight: .count)
                        }
                    } header: {
                        Text("吃过次数 Top 10")
                    }

                    Section {
                        ForEach(Array(topByAverageRating.enumerated()), id: \.element.id) { index, entry in
                            statsRow(rank: index + 1, entry: entry, highlight: .rating)
                        }
                    } header: {
                        Text("平均得分 Top 10")
                    }
                }
            }
            .navigationTitle("统计")
        }
    }

    private var fridgeStatsRow: some View {
        HStack(spacing: 12) {
            statBlock(value: discardedCount, label: "扔掉", color: AppTheme.waste)
            statBlock(value: consumedCount, label: "吃完", color: AppTheme.success)
            statBlock(value: inFridgeCount, label: "还在冰箱", color: AppTheme.accent)
        }
        .listRowBackground(Color.clear)
        .listRowInsets(EdgeInsets(top: 8, leading: 0, bottom: 8, trailing: 0))
    }

    private func statBlock(value: Int, label: String, color: Color) -> some View {
        VStack(spacing: 6) {
            Text("\(value)")
                .font(.title.bold())
                .foregroundStyle(color)
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
        .background(color.opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.cardRadius))
    }

    private enum StatsRowHighlight {
        case count
        case rating
    }

    private func statsRow(rank: Int, entry: EatCountEntry, highlight: StatsRowHighlight) -> some View {
        HStack(spacing: 12) {
            Text("\(rank)")
                .font(.headline)
                .foregroundStyle(rank <= 3 ? AppTheme.accent : .secondary)
                .frame(width: 24, alignment: .trailing)

            ItemAvatarView(emoji: entry.emoji, photoData: entry.photoData, size: 40)

            VStack(alignment: .leading, spacing: 4) {
                Text(entry.name)
                    .font(.headline)
                HStack(spacing: 8) {
                    Text("吃过 \(entry.count) 次")
                        .font(.caption)
                        .foregroundStyle(highlight == .count ? AppTheme.accent : .secondary)
                        .fontWeight(highlight == .count ? .semibold : .regular)
                    Text("均分 \(String(format: "%.1f", entry.averageRating))")
                        .font(.caption)
                        .fontWeight(highlight == .rating ? .semibold : .regular)
                        .foregroundStyle(highlight == .rating ? AppTheme.accent : Color.secondary)
                }
            }

            Spacer()

            Text(String(repeating: "★", count: Int(entry.averageRating.rounded())))
                .font(.caption)
                .foregroundStyle(.yellow)
        }
        .padding(.vertical, 4)
    }
}

#Preview {
    WasteStatsView()
        .modelContainer(try! MockData.inMemoryContainer())
}
