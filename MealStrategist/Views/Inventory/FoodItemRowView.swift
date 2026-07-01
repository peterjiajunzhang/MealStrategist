import SwiftUI

struct FoodItemRowView: View {
    let item: FoodItem

    var body: some View {
        HStack(spacing: 12) {
            ItemAvatarView(emoji: item.emoji, photoData: item.photoData, size: 40)

            VStack(alignment: .leading, spacing: 4) {
                Text(item.name)
                    .font(.headline)
                HStack(spacing: 6) {
                    Text(item.location.displayName)
                    Text("·")
                    Text(item.kind.displayName)
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            }

            Spacer()

            if let badge = item.statusBadge {
                Text(badge)
                    .font(.caption.weight(.semibold))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(item.statusColor.opacity(0.15))
                    .foregroundStyle(item.statusColor)
                    .clipShape(Capsule())
            }
        }
        .padding(.vertical, 4)
    }
}
