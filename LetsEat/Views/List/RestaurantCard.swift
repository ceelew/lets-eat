import SwiftUI

struct RestaurantCard: View {
    let restaurant: Restaurant
    let heroURL: URL?

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            heroImage
                .frame(maxWidth: .infinity)
                .frame(height: 220)

            // Bottom gradient overlay
            LinearGradient(
                colors: [.clear, .black.opacity(0.72)],
                startPoint: UnitPoint(x: 0.5, y: 0.35),
                endPoint: .bottom
            )

            // Text
            VStack(alignment: .leading, spacing: 3) {
                if !restaurant.neighborhood.isEmpty {
                    Text(restaurant.neighborhood.uppercased())
                        .font(.caption2)
                        .fontWeight(.semibold)
                        .foregroundStyle(.white.opacity(0.75))
                        .kerning(0.8)
                }
                Text(restaurant.name)
                    .font(.title3)
                    .fontWeight(.bold)
                    .foregroundStyle(.white)
                    .lineLimit(2)
                    .shadow(color: .black.opacity(0.3), radius: 2, x: 0, y: 1)
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 16)
        }
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .shadow(color: .black.opacity(0.14), radius: 10, x: 0, y: 4)
    }

    // MARK: - Hero image

    @ViewBuilder
    private var heroImage: some View {
        if let url = heroURL {
            AsyncImage(url: url) { phase in
                switch phase {
                case .success(let image):
                    image.resizable().aspectRatio(contentMode: .fill)
                case .failure:
                    fallbackGradient
                case .empty:
                    Color(.systemGray5)
                        .overlay(ProgressView().tint(.white))
                @unknown default:
                    fallbackGradient
                }
            }
        } else {
            fallbackGradient
        }
    }

    private var fallbackGradient: some View {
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
                .font(.system(size: 42))
                .foregroundStyle(.white.opacity(0.28))
        )
    }
}
