import SwiftUI

/// 详情页大图；有照片时展示，可点击全屏查看
struct LargeItemPhotoView: View {
    let photoData: Data?
    var maxHeight: CGFloat = 280

    @State private var showFullscreen = false

    var body: some View {
        if let uiImage = photoImage {
            Button {
                showFullscreen = true
            } label: {
                Image(uiImage: uiImage)
                    .resizable()
                    .scaledToFit()
                    .frame(maxWidth: .infinity)
                    .frame(maxHeight: maxHeight)
                    .clipShape(RoundedRectangle(cornerRadius: AppTheme.cardRadius))
            }
            .buttonStyle(.plain)
            .fullScreenCover(isPresented: $showFullscreen) {
                photoFullscreen(uiImage)
            }
        }
    }

    private var photoImage: UIImage? {
        guard let photoData else { return nil }
        return UIImage(data: photoData)
    }

    @ViewBuilder
    private func photoFullscreen(_ image: UIImage) -> some View {
        ZStack {
            Color.black.ignoresSafeArea()
            Image(uiImage: image)
                .resizable()
                .scaledToFit()
                .padding()
            VStack {
                HStack {
                    Spacer()
                    Button("关闭") {
                        showFullscreen = false
                    }
                    .font(.headline)
                    .foregroundStyle(.white)
                    .padding()
                }
                Spacer()
            }
        }
    }
}
