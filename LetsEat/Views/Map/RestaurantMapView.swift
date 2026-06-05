import SwiftUI
import MapKit
import CoreLocation

struct RestaurantMapView: View {
    @Environment(RestaurantStore.self) private var store
    @State private var selectedRestaurant: Restaurant?
    @State private var cameraPosition: MapCameraPosition = .automatic

    var body: some View {
        Map(position: $cameraPosition) {
            ForEach(store.restaurants) { restaurant in
                Annotation(
                    restaurant.name,
                    coordinate: restaurant.coordinate,
                    anchor: .bottom
                ) {
                    MapPin(isSelected: selectedRestaurant?.id == restaurant.id)
                        .onTapGesture {
                            withAnimation(.spring(duration: 0.28)) {
                                selectedRestaurant = (selectedRestaurant?.id == restaurant.id)
                                    ? nil
                                    : restaurant
                            }
                        }
                }
            }
        }
        .mapStyle(.standard(elevation: .realistic, pointsOfInterest: .including([.restaurant])))
        .sheet(item: $selectedRestaurant) { restaurant in
            RestaurantDetailView(restaurant: restaurant)
                .environment(store)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
        .onAppear { fitCamera() }
        .onChange(of: store.restaurants) { _, _ in fitCamera() }
    }

    // MARK: - Camera

    private func fitCamera() {
        guard !store.restaurants.isEmpty else { return }

        if store.restaurants.count == 1, let only = store.restaurants.first {
            cameraPosition = .region(MKCoordinateRegion(
                center: only.coordinate,
                latitudinalMeters: 1_000,
                longitudinalMeters: 1_000
            ))
            return
        }

        let lats = store.restaurants.map(\.latitude)
        let lngs = store.restaurants.map(\.longitude)
        let center = CLLocationCoordinate2D(
            latitude:  (lats.min()! + lats.max()!) / 2,
            longitude: (lngs.min()! + lngs.max()!) / 2
        )
        let span = MKCoordinateSpan(
            latitudeDelta:  max((lats.max()! - lats.min()!) * 1.4, 0.02),
            longitudeDelta: max((lngs.max()! - lngs.min()!) * 1.4, 0.02)
        )
        withAnimation {
            cameraPosition = .region(MKCoordinateRegion(center: center, span: span))
        }
    }
}

// MARK: - Custom pin

private struct MapPin: View {
    let isSelected: Bool

    var body: some View {
        ZStack {
            Circle()
                .fill(isSelected ? Color.accentColor : .white)
                .frame(width: isSelected ? 46 : 36, height: isSelected ? 46 : 36)
                .shadow(color: .black.opacity(0.22), radius: 5, x: 0, y: 2)

            Image(systemName: "fork.knife")
                .font(.system(size: isSelected ? 19 : 15, weight: .semibold))
                .foregroundStyle(isSelected ? .white : Color.accentColor)
        }
        .animation(.spring(duration: 0.25), value: isSelected)
    }
}
