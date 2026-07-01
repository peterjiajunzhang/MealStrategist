import SwiftUI
import SwiftData

struct TonightView: View {
    @Query(filter: #Predicate<FoodItem> { !$0.isConsumed && !$0.isDiscarded })
    private var activeItems: [FoodItem]

    @Query(sort: \MealLog.date, order: .reverse)
    private var mealLogs: [MealLog]

    @State private var selectedStyle: Set<String> = []
    @State private var selectedCuisine: Set<String> = []
    @State private var selectedFlavor: Set<String> = []
    @State private var tagSearchKeyword = ""

    @State private var decisionDisplay: MealDecisionDisplay?
    @State private var hasRequestedDecision = false

    @State private var candidates: [MealCandidate] = []
    @State private var showAddCandidate = false
    @State private var newCandidateName = ""
    @State private var lotteryWinner: MealCandidate?

    private var filter: TonightFilter {
        TonightFilter(styles: selectedStyle, cuisines: selectedCuisine, flavors: selectedFlavor)
    }

    private var allUserTags: Set<String> {
        Set(
            MealTagCatalog.mergeSelected(
                style: selectedStyle,
                cuisine: selectedCuisine,
                flavor: selectedFlavor
            )
        )
    }

    private var drawPool: [MealCandidate] {
        candidates.filter(\.isSelectedForDraw)
    }

    var body: some View {
        NavigationStack {
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: 24) {
                        tagFilterSection
                        refreshButton

                        if let decisionDisplay {
                            decisionCard(decisionDisplay)
                                .id("decisionCard")
                        } else if hasRequestedDecision {
                            emptyDecisionHint
                        }

                        recommendationSection
                        lotterySection

                        if lotteryWinner != nil {
                            Color.clear.frame(height: 1).id("lotteryResult")
                        }
                    }
                    .padding()
                }
                .dismissKeyboardOnInteraction()
                .onChange(of: decisionDisplay?.id) { _, _ in
                    withAnimation {
                        proxy.scrollTo("decisionCard", anchor: .top)
                    }
                }
                .onChange(of: lotteryWinner?.id) { _, _ in
                    withAnimation {
                        proxy.scrollTo("lotteryResult", anchor: .bottom)
                    }
                }
            }
            .navigationTitle("今晚吃啥")
            .alert("添加选项", isPresented: $showAddCandidate) {
                TextField("店名或菜名", text: $newCandidateName)
                Button("取消", role: .cancel) { newCandidateName = "" }
                Button("添加") { addManualCandidate() }
            } message: {
                Text("手动加入抽签候选列表")
            }
        }
    }

    // MARK: - 搜索标签

    private var isSearchingTags: Bool {
        !tagSearchKeyword.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private var tagFilterSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 6) {
                Text("搜索标签")
                    .font(.headline)
                Text(isSearchingTags ? "只显示匹配的标签，点选后加入筛选" : "可搜索或点选标签，再获取推荐")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            HStack {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(.secondary)
                TextField("搜索标签，如：川、外卖、酸辣", text: $tagSearchKeyword)
                    .textFieldStyle(.roundedBorder)
                    .autocorrectionDisabled()
                if isSearchingTags {
                    Button {
                        tagSearchKeyword = ""
                        UIApplication.shared.dismissKeyboard()
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(.secondary)
                    }
                }
            }

            tagSearchRow(
                category: .style,
                tags: MealTagCatalog.searchTags(category: .style, logs: mealLogs, keyword: tagSearchKeyword),
                selected: $selectedStyle
            )

            tagSearchRow(
                category: .cuisine,
                tags: MealTagCatalog.searchTags(category: .cuisine, logs: mealLogs, keyword: tagSearchKeyword),
                selected: $selectedCuisine
            )

            tagSearchRow(
                category: .flavor,
                tags: MealTagCatalog.searchTags(category: .flavor, logs: mealLogs, keyword: tagSearchKeyword),
                selected: $selectedFlavor
            )
        }
    }

    private func tagSearchRow(
        category: MealTagCategory,
        tags: [String],
        selected: Binding<Set<String>>
    ) -> some View {
        TagCategoryScrollRow(
            title: category.title,
            tags: tags,
            selected: selected,
            emptySearchHint: isSearchingTags ? "无匹配标签" : nil
        )
    }

    // MARK: - 军师建议

    private var refreshButton: some View {
        Button {
            refreshDecision()
        } label: {
            Label("帮我决定", systemImage: "wand.and.stars")
                .font(.headline)
                .frame(maxWidth: .infinity)
                .padding()
        }
        .buttonStyle(.borderedProminent)
        .tint(AppTheme.accent)
    }

    private func refreshDecision() {
        hasRequestedDecision = true
        let mood = MealTagCatalog.moodString(cuisines: selectedCuisine, flavors: selectedFlavor)
        let result = DecisionEngine.tonightDecision(
            items: activeItems,
            logs: mealLogs,
            mood: mood,
            filter: filter
        )
        withAnimation {
            decisionDisplay = MealDecisionDisplay(from: result)
        }
    }

    // MARK: - 推荐池

    private var recommendationSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("推荐列表")
                .font(.headline)

            HStack(spacing: 10) {
                Button {
                    loadTopRanked()
                } label: {
                    Label("推荐 Top 5", systemImage: "star.fill")
                        .font(.subheadline)
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)

                Button {
                    loadRandomFive()
                } label: {
                    Label("随机 5 个", systemImage: "shuffle")
                        .font(.subheadline)
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
            }

            if candidates.isEmpty {
                Text("点上方按钮生成候选，或手动添加")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                ForEach($candidates) { $candidate in
                    candidateRow($candidate)
                }
            }

            Button {
                showAddCandidate = true
            } label: {
                Label("手动添加选项", systemImage: "plus.circle")
                    .font(.subheadline)
            }
        }
    }

    private func candidateRow(_ candidate: Binding<MealCandidate>) -> some View {
        HStack(spacing: 12) {
            Button {
                candidate.wrappedValue.isSelectedForDraw.toggle()
            } label: {
                Image(systemName: candidate.wrappedValue.isSelectedForDraw ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(candidate.wrappedValue.isSelectedForDraw ? AppTheme.accent : .secondary)
            }
            .buttonStyle(.plain)

            ItemAvatarView(
                emoji: candidate.wrappedValue.emoji,
                photoData: candidate.wrappedValue.photoData,
                size: 44
            )

            VStack(alignment: .leading, spacing: 4) {
                Text(candidate.wrappedValue.name)
                    .font(.headline)
                HStack(spacing: 6) {
                    Text(candidate.wrappedValue.mealType.displayName)
                        .font(.caption)
                    if candidate.wrappedValue.prefixMatchCount > 0 {
                        Text("前缀 \(candidate.wrappedValue.prefixMatchCount)")
                            .font(.caption2)
                            .foregroundStyle(AppTheme.accent)
                    }
                    if candidate.wrappedValue.substringMatchCount > 0 {
                        Text("模糊 \(candidate.wrappedValue.substringMatchCount)")
                            .font(.caption2)
                            .foregroundStyle(.orange)
                    }
                    Text("吃过 \(candidate.wrappedValue.freqScore) 次")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }

            Spacer()

            Button(role: .destructive) {
                removeCandidate(id: candidate.wrappedValue.id)
            } label: {
                Image(systemName: "trash")
                    .font(.body)
            }
            .buttonStyle(.plain)
        }
        .padding(12)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private var lotterySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("抽签")
                .font(.headline)
            Text("勾选推荐列表中的项参与抽签，或手动添加后抽签")
                .font(.caption)
                .foregroundStyle(.secondary)

            LotteryDrawView(candidates: drawPool) { winner in
                lotteryWinner = winner
            }
        }
    }

    private func decisionCard(_ d: MealDecisionDisplay) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .top, spacing: 14) {
                Image(systemName: d.action.symbolName)
                    .font(.system(size: 36))
                    .foregroundStyle(AppTheme.accent)
                    .frame(width: 48)

                VStack(alignment: .leading, spacing: 6) {
                    Text(d.headline)
                        .font(.title2.bold())
                    Text(d.action.label)
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.accent)
                    Text(d.route.label)
                        .font(.caption)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Color.secondary.opacity(0.12))
                        .clipShape(Capsule())
                }
            }

            Text(d.detail)
                .font(.body)
                .fixedSize(horizontal: false, vertical: true)

            if let name = d.suggestedName {
                HStack {
                    Image(systemName: "star.fill")
                        .foregroundStyle(.yellow)
                    Text("推荐：\(name)")
                        .font(.headline)
                }
            }

            if !d.urgentItems.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("优先处理")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(AppTheme.urgent)
                    ForEach(d.urgentItems) { item in
                        HStack {
                            ItemAvatarView(emoji: item.emoji, photoData: item.photoData, size: 28)
                            Text(item.name)
                            Spacer()
                            if let badge = item.badge {
                                Text(badge)
                                    .font(.caption)
                                    .foregroundStyle(AppTheme.urgent)
                            }
                        }
                        .font(.subheadline)
                    }
                }
                .padding()
                .background(AppTheme.urgent.opacity(0.08))
                .clipShape(RoundedRectangle(cornerRadius: AppTheme.cardRadius))
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.cardRadius))
    }

    private var emptyDecisionHint: some View {
        VStack(spacing: 8) {
            Text("暂无足够数据生成建议")
                .font(.headline)
            Text("调整标签或先去「记录」添加饮食历史。")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.cardRadius))
    }

    private func loadTopRanked() {
        withAnimation {
            candidates = TonightRecommendationService.topRanked(
                logs: mealLogs,
                userTags: allUserTags,
                limit: 5
            )
        }
    }

    private func loadRandomFive() {
        withAnimation {
            candidates = TonightRecommendationService.randomPick(
                logs: mealLogs,
                userTags: allUserTags,
                limit: 5
            )
        }
    }

    private func addManualCandidate() {
        let name = newCandidateName.trimmingCharacters(in: .whitespaces)
        guard !name.isEmpty else { return }
        let mealType = selectedStyle.compactMap { MealTagCatalog.mealType(for: $0) }.first ?? .delivery
        candidates.append(MealCandidate(name: name, rating: 4, mealType: mealType, emoji: "🍽️"))
        newCandidateName = ""
    }

    private func removeCandidate(id: UUID) {
        candidates.removeAll { $0.id == id }
    }
}

#Preview {
    TonightView()
        .modelContainer(try! MockData.inMemoryContainer())
}
