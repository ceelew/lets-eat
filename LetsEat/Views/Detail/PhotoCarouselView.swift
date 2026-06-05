import SwiftUI

struct PhotoCarouselView: View {
    let photoURLs: [URL]

    var body: some View {
        if photoURLs.isEmpty {
            placeholderView
        } else {
            TabView {
                ForEach(Array(photoURLs.enumerated()), id: \.offset) { _, url in
                    AsyncImage(url: url) { phase in
                        switch phase {
                        case .success(let image):
                            image.resizable().aspectRatio(contentMode: .fill)
                        case .failure:
                            placeholderView
                        case .empty:
                            Color(.systemGray5)
                                .overlay(ProgressView())
                        @unknown default:
                            placeholderView
                        }
                    }
                    .clipped()
                }
            }
            .tabViewStyle(.page(indexDisplayMode: photoURLs.count > 1 ? .automatic : .never))
            .indexViewStyle(.page(backgroundDisplayMode: .always))
        }
    }

    private var placeholderView: some View {
        LinearGradient(
            colors: [
                Color(hue: 0.04, saturation: 0.65, brightness: 0.68),
                Color(hue: 0.07, saturation: 0.80, brightness: 0.48)
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
        .overlay(
            Image(systemName: "fork.knife")
                .font(.system(size: 56))
                .foregroundStyle(.white.opacity(0.35))
        )
    }
}
