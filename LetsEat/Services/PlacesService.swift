import Foundation
import CoreLocation

// MARK: - Domain model

struct PlaceResult: Sendable {
    let id: String
    let displayName: LocalizedText
    let formattedAddress: String?
    let internationalPhoneNumber: String?
    let location: LatLng
    let photos: [PhotoReference]?
    let addressComponents: [AddressComponent]?

    /// Best human-readable neighborhood for the place.
    var neighborhood: String {
        addressComponents?
            .first(where: { $0.types.contains("neighborhood") })?
            .longText
        ?? addressComponents?
            .first(where: { $0.types.contains("sublocality") })?
            .longText
        ?? ""
    }

    struct LocalizedText: Codable, Sendable {
        let text: String
        let languageCode: String?
    }

    struct LatLng: Codable, Sendable {
        let latitude: Double
        let longitude: Double
    }

    struct PhotoReference: Codable, Sendable {
        /// Resource name used to build a photo URL, e.g. "places/ChIJ.../photos/AbCd..."
        let name: String
        let widthPx: Int?
        let heightPx: Int?
    }

    struct AddressComponent: Codable, Sendable {
        let longText: String
        let shortText: String
        let types: [String]
    }
}

extension PlaceResult: Codable {
    enum CodingKeys: String, CodingKey {
        case id, displayName, formattedAddress
        case internationalPhoneNumber, location, photos, addressComponents
    }
}

// MARK: - Service

struct PlacesService {
    private let apiKey: String
    private let session: URLSession
    private let baseURL = "https://places.googleapis.com/v1"

    init(apiKey: String, session: URLSession = .shared) {
        self.apiKey = apiKey
        self.session = session
    }

    // MARK: - Text Search

    /// Search for a place by free-text query (e.g. a restaurant name or OG title).
    func searchPlace(query: String, near coordinate: CLLocationCoordinate2D? = nil) async throws -> [PlaceResult] {
        var body: [String: Any] = [
            "textQuery": query,
            "maxResultCount": 5
        ]

        if let coord = coordinate {
            body["locationBias"] = [
                "circle": [
                    "center": ["latitude": coord.latitude, "longitude": coord.longitude],
                    "radius": 50_000.0
                ]
            ]
        }

        let url = URL(string: "\(baseURL)/places:searchText")!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(apiKey, forHTTPHeaderField: "X-Goog-Api-Key")
        request.setValue(fieldMask, forHTTPHeaderField: "X-Goog-FieldMask")
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await session.data(for: request)
        try assertSuccess(response)

        let decoded = try JSONDecoder().decode(PlacesSearchResponse.self, from: data)
        guard let places = decoded.places, !places.isEmpty else {
            throw PlacesError.noResults
        }
        return places
    }

    // MARK: - Photo URL

    /// Construct a direct photo media URL (GET, no extra headers needed).
    func photoURL(for photoName: String, maxWidth: Int = 1200) -> URL? {
        var components = URLComponents(string: "\(baseURL)/\(photoName)/media")
        components?.queryItems = [
            URLQueryItem(name: "maxWidthPx", value: "\(maxWidth)"),
            URLQueryItem(name: "key",        value: apiKey)
        ]
        return components?.url
    }

    // MARK: - Private helpers

    private var fieldMask: String {
        [
            "places.id",
            "places.displayName",
            "places.formattedAddress",
            "places.internationalPhoneNumber",
            "places.location",
            "places.photos",
            "places.addressComponents"
        ].joined(separator: ",")
    }

    private func assertSuccess(_ response: URLResponse) throws {
        guard let http = response as? HTTPURLResponse,
              (200...299).contains(http.statusCode) else {
            let code = (response as? HTTPURLResponse)?.statusCode ?? 0
            throw PlacesError.apiError(code)
        }
    }

    // MARK: - Errors

    enum PlacesError: LocalizedError {
        case apiError(Int)
        case noResults

        var errorDescription: String? {
            switch self {
            case .apiError(let code):
                return "Places API error (HTTP \(code)). Check your API key."
            case .noResults:
                return "No restaurant found for that link. Try pasting the Google Maps or Yelp URL."
            }
        }
    }
}

// MARK: - Private response wrapper

private struct PlacesSearchResponse: Codable {
    let places: [PlaceResult]?
}
