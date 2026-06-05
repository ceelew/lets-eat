import Foundation
import Observation
import CloudKit

/// Central observable store — owns all app state and bridges the service
/// layer to SwiftUI views.
@Observable
@MainActor
final class RestaurantStore {

    // MARK: - Published state

    var restaurants: [Restaurant] = []
    var isLoading = false
    var setupError: Error?

    // MARK: - Services

    let cloudKit = CloudKitService()
    private let places: PlacesService
    private let urlResolver = URLResolverService()

    init() {
        places = PlacesService(apiKey: Config.googlePlacesAPIKey)
    }

    // MARK: - Lifecycle

    func setup() async {
        do {
            try await cloudKit.setup()
            await fetchRestaurants()
        } catch {
            setupError = error
        }
    }

    // MARK: - Fetch

    func fetchRestaurants() async {
        isLoading = true
        defer { isLoading = false }
        do {
            restaurants = try await cloudKit.fetchRestaurants()
        } catch {
            setupError = error
        }
    }

    // MARK: - Resolve URL → PlaceResult

    /// Fetches OG metadata from the URL, then runs a Places text search.
    func resolveURL(_ urlString: String) async throws -> PlaceResult {
        let metadata = try await urlResolver.resolve(urlString)
        // Use OG title as the search query; fall back to the raw URL string
        let query = metadata.title ?? urlString
        let results = try await places.searchPlace(query: query)
        guard let first = results.first else {
            throw PlacesService.PlacesError.noResults
        }
        return first
    }

    // MARK: - Add

    func addRestaurant(from place: PlaceResult) async throws {
        guard let zoneID = cloudKit.zoneID else {
            throw CloudKitService.CloudKitError.notSetUp
        }
        let userName = await cloudKit.currentUserDisplayName()
        let restaurant = Restaurant.from(place: place, zoneID: zoneID, addedBy: userName)
        try await cloudKit.save(restaurant)
        restaurants.insert(restaurant, at: 0)
    }

    // MARK: - Delete

    func deleteRestaurant(_ restaurant: Restaurant) async throws {
        try await cloudKit.delete(restaurant)
        restaurants.removeAll { $0.id == restaurant.id }
    }

    // MARK: - Photo URLs

    func photoURL(for photoName: String, width: Int = 1200) -> URL? {
        guard !photoName.isEmpty else { return nil }
        return places.photoURL(for: photoName, maxWidth: width)
    }

    // MARK: - Sharing

    func prepareShare() async throws -> (CKShare, CKContainer) {
        try await cloudKit.prepareShare()
    }
}
