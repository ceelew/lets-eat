import SwiftUI

struct RestaurantDetailView: View {
    let restaurant: Restaurant

    @Environment(RestaurantStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var showDeleteConfirm = false

    private var photoURLs: [URL] {
        restaurant.photoNames.compactMap { store.photoURL(for: $0, width: 1200) }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                // Photo carousel — extends under the navigation bar
                PhotoCarouselView(photoURLs: photoURLs)
                    .frame(height: 320)

                // Content
                VStack(alignment: .leading, spacing: 22) {
                    // Name + neighborhood badge
                    VStack(alignment: .leading, spacing: 6) {
                        if !restaurant.neighborhood.isEmpty {
                            Text(restaurant.neighborhood)
                                .font(.subheadline)
                                .fontWeight(.medium)
                                .foregroundStyle(.secondary)
                        }
                        Text(restaurant.name)
                            .font(.largeTitle)
                            .fontWeight(.bold)
                            .lineLimit(3)
                    }

                    Divider()

                    // Info rows
                    VStack(spacing: 0) {
                        InfoRow(icon: "mappin.circle.fill", label: "Address") {
                            Button { openInMaps() } label: {
                                Text(restaurant.address)
                                    .foregroundStyle(.primary)
                                    .multilineTextAlignment(.leading)
                            }
                        }

                        if !restaurant.phoneNumber.isEmpty {
                            Divider().padding(.leading, 44)
                            InfoRow(icon: "phone.circle.fill", label: "Phone") {
                                Button { callPhone() } label: {
                                    Text(restaurant.phoneNumber)
                                        .foregroundStyle(.accentColor)
                                }
                            }
                        }

                        if let site = restaurant.website {
                            Divider().padding(.leading, 44)
                            InfoRow(icon: "safari.fill", label: "Website") {
                                Button { UIApplication.shared.open(site) } label: {
                                    Text(site.host() ?? site.absoluteString)
                                        .foregroundStyle(.accentColor)
                                        .lineLimit(1)
                                }
                            }
                        }
                    }

                    if !restaurant.addedBy.isEmpty {
                        Text("Added \(restaurant.addedAt.formatted(date: .abbreviated, time: .omitted))")
                            .font(.caption)
                            .foregroundStyle(.tertiary)
                    }

                    Spacer(minLength: 40)
                }
                .padding(20)
            }
        }
        .ignoresSafeArea(edges: .top)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button(role: .destructive) { showDeleteConfirm = true } label: {
                    Image(systemName: "trash")
                }
            }
        }
        .confirmationDialog(
            "Remove \"\(restaurant.name)\" from your list?",
            isPresented: $showDeleteConfirm,
            titleVisibility: .visible
        ) {
            Button("Remove", role: .destructive) {
                Task {
                    try? await store.deleteRestaurant(restaurant)
                    dismiss()
                }
            }
        }
    }

    // MARK: - Actions

    private func openInMaps() {
        let encoded = restaurant.address
            .addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        if let url = URL(string: "maps://?address=\(encoded)") {
            UIApplication.shared.open(url)
        }
    }

    private func callPhone() {
        let digits = restaurant.phoneNumber.filter { $0.isNumber || $0 == "+" }
        if let url = URL(string: "tel://\(digits)") {
            UIApplication.shared.open(url)
        }
    }
}

// MARK: - InfoRow

private struct InfoRow<Content: View>: View {
    let icon: String
    let label: String
    let content: Content

    init(icon: String, label: String, @ViewBuilder content: () -> Content) {
        self.icon = icon
        self.label = label
        self.content = content()
    }

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(.accentColor)
                .frame(width: 28)

            VStack(alignment: .leading, spacing: 3) {
                Text(label)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                content
                    .font(.callout)
            }

            Spacer()
        }
        .padding(.vertical, 12)
    }
}
