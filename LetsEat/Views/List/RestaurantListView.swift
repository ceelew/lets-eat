import SwiftUI

struct RestaurantListView: View {
    @Environment(RestaurantStore.self) private var store

    var body: some View {
        Group {
            if store.isLoading && store.restaurants.isEmpty {
                loadingView
            } else if store.restaurants.isEmpty {
                emptyState
            } else {
                list
            }
        }
    }

    // MARK: - List

    private var list: some View {
        ScrollView {
            LazyVStack(spacing: 16) {
                ForEach(store.restaurants) { restaurant in
                    NavigationLink {
                        RestaurantDetailView(restaurant: restaurant)
                            .environment(store)
                    } label: {
                        RestaurantCard(
                            restaurant: restaurant,
                            heroURL: store.photoURL(for: restaurant.heroPhotoName ?? "", width: 600)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
        }
        .refreshable { await store.fetchRestaurants() }
    }

    // MARK: - States

    private var loadingView: some View {
        VStack(spacing: 12) {
            ProgressView()
            Text("Loading your spots…")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "fork.knife.circle")
                .font(.system(size: 64))
                .foregroundStyle(.tertiary)
            Text("Nothing on the list yet")
                .font(.title3)
                .fontWeight(.semibold)
            Text("Tap + to add the first restaurant")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
