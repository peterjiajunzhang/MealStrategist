import SwiftUI

struct LotteryDrawView: View {
    let candidates: [MealCandidate]
    let onComplete: (MealCandidate) -> Void

    @State private var highlightIndex = 0
    @State private var isAnimating = false
    @State private var winner: MealCandidate?

    var body: some View {
        VStack(spacing: 16) {
            if let winner {
                winnerCard(winner)
            } else if isAnimating {
                cyclingCard
            } else {
                Text("从 \(candidates.count) 个选项中抽签")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Button {
                startDraw()
            } label: {
                Label(winner == nil ? "开始抽签" : "再抽一次", systemImage: "dice.fill")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .tint(AppTheme.accent)
            .disabled(candidates.isEmpty || isAnimating)
        }
    }

    private var cyclingCard: some View {
        let item = candidates[highlightIndex % candidates.count]
        return VStack(spacing: 12) {
            ItemAvatarView(emoji: item.emoji, photoData: item.photoData, size: 72)
                .scaleEffect(1.08)
                .animation(.easeInOut(duration: 0.12), value: highlightIndex)
            Text(item.name)
                .font(.title2.bold())
            Text(String(repeating: "★", count: item.rating))
                .foregroundStyle(.yellow)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(AppTheme.accent.opacity(0.12))
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.cardRadius))
    }

    private func winnerCard(_ item: MealCandidate) -> some View {
        VStack(spacing: 12) {
            Text("就它了！")
                .font(.caption.weight(.semibold))
                .foregroundStyle(AppTheme.accent)
            ItemAvatarView(emoji: item.emoji, photoData: item.photoData, size: 80)
            Text(item.name)
                .font(.title.bold())
            Text(item.mealType.displayName)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(
            RoundedRectangle(cornerRadius: AppTheme.cardRadius)
                .stroke(AppTheme.accent, lineWidth: 2)
                .background(AppTheme.accent.opacity(0.08))
        )
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.cardRadius))
    }

    private func startDraw() {
        guard !candidates.isEmpty else { return }
        winner = nil
        isAnimating = true
        let finalIndex = Int.random(in: 0..<candidates.count)
        let totalSteps = candidates.count * 4 + finalIndex

        for step in 0..<totalSteps {
            let delay = 0.08 + Double(step) * 0.04
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
                highlightIndex = step % candidates.count
                if step == totalSteps - 1 {
                    isAnimating = false
                    let picked = candidates[finalIndex]
                    winner = picked
                    onComplete(picked)
                }
            }
        }
    }
}
