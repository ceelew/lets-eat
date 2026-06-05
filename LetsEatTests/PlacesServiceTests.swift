import XCTest
@testable import LetsEat

final class PlacesServiceTests: XCTestCase {

    // MARK: - JSON decoding

    func test_placeResult_decodesFromFullJSON() throws {
        let json = """
        {
            "id": "ChIJtest",
            "displayName": {"text": "Canlis", "languageCode": "en"},
            "formattedAddress": "2576 Aurora Ave N, Seattle, WA 98109",
            "internationalPhoneNumber": "+1 206-283-3313",
            "location": {"latitude": 47.6430, "longitude": -122.3490},
            "photos": [
                {"name": "places/ChIJtest/photos/AbCd", "widthPx": 4032, "heightPx": 3024}
            ],
            "addressComponents": [
                {"longText": "Queen Anne", "shortText": "Queen Anne", "types": ["neighborhood"]},
                {"longText": "Seattle",    "shortText": "Seattle",    "types": ["locality"]}
            ]
        }
        """.data(using: .utf8)!

        let place = try JSONDecoder().decode(PlaceResult.self, from: json)

        XCTAssertEqual(place.id, "ChIJtest")
        XCTAssertEqual(place.displayName.text, "Canlis")
        XCTAssertEqual(place.formattedAddress, "2576 Aurora Ave N, Seattle, WA 98109")
        XCTAssertEqual(place.internationalPhoneNumber, "+1 206-283-3313")
        XCTAssertEqual(place.location.latitude, 47.6430, accuracy: 0.0001)
        XCTAssertEqual(place.location.longitude, -122.3490, accuracy: 0.0001)
        XCTAssertEqual(place.photos?.first?.name, "places/ChIJtest/photos/AbCd")
    }

    func test_placeResult_decodesWithOptionalFieldsMissing() throws {
        let json = """
        {
            "id": "ChIJminimal",
            "displayName": {"text": "Minimal Place"},
            "location": {"latitude": 47.0, "longitude": -122.0}
        }
        """.data(using: .utf8)!

        let place = try JSONDecoder().decode(PlaceResult.self, from: json)
        XCTAssertEqual(place.id, "ChIJminimal")
        XCTAssertNil(place.formattedAddress)
        XCTAssertNil(place.internationalPhoneNumber)
        XCTAssertNil(place.photos)
        XCTAssertNil(place.addressComponents)
    }

    // MARK: - Neighborhood extraction

    func test_neighborhood_extractsFromNeighborhoodType() {
        let place = makePlaceResult(components: [
            .init(longText: "Ballard", shortText: "Ballard", types: ["neighborhood"]),
            .init(longText: "Seattle", shortText: "Seattle", types: ["locality"])
        ])
        XCTAssertEqual(place.neighborhood, "Ballard")
    }

    func test_neighborhood_fallsBackToSublocality() {
        let place = makePlaceResult(components: [
            .init(longText: "Capitol Hill", shortText: "Capitol Hill",
                  types: ["sublocality", "sublocality_level_1"]),
            .init(longText: "Seattle", shortText: "Seattle", types: ["locality"])
        ])
        XCTAssertEqual(place.neighborhood, "Capitol Hill")
    }

    func test_neighborhood_prefersNeighborhoodOverSublocality() {
        let place = makePlaceResult(components: [
            .init(longText: "Sub Area", shortText: "Sub Area", types: ["sublocality"]),
            .init(longText: "Fremont",  shortText: "Fremont",  types: ["neighborhood"])
        ])
        XCTAssertEqual(place.neighborhood, "Fremont")
    }

    func test_neighborhood_withNoMatchingComponent_returnsEmptyString() {
        let place = makePlaceResult(components: [
            .init(longText: "Seattle", shortText: "Seattle", types: ["locality"]),
            .init(longText: "WA",      shortText: "WA",      types: ["administrative_area_level_1"])
        ])
        XCTAssertEqual(place.neighborhood, "")
    }

    func test_neighborhood_withNoComponents_returnsEmptyString() {
        let place = makePlaceResult(components: nil)
        XCTAssertEqual(place.neighborhood, "")
    }

    // MARK: - Photo URL construction

    func test_photoURL_constructsCorrectURL() {
        let service = PlacesService(apiKey: "TEST_KEY")
        let url = service.photoURL(for: "places/ChIJtest/photos/AbCd", maxWidth: 800)
        XCTAssertNotNil(url)
        XCTAssertEqual(url?.host(), "places.googleapis.com")
        XCTAssertTrue(url?.path().contains("places/ChIJtest/photos/AbCd") == true)
        XCTAssertTrue(url?.query()?.contains("maxWidthPx=800") == true)
        XCTAssertTrue(url?.query()?.contains("key=TEST_KEY") == true)
    }

    func test_photoURL_defaultWidthIs1200() {
        let service = PlacesService(apiKey: "TEST_KEY")
        let url = service.photoURL(for: "places/abc/photos/xyz")
        XCTAssertTrue(url?.query()?.contains("maxWidthPx=1200") == true)
    }

    // MARK: - Helpers

    private func makePlaceResult(
        components: [PlaceResult.AddressComponent]?
    ) -> PlaceResult {
        PlaceResult(
            id: "test",
            displayName: .init(text: "Test Restaurant", languageCode: "en"),
            formattedAddress: "123 Main St",
            internationalPhoneNumber: nil,
            location: .init(latitude: 47.6, longitude: -122.3),
            photos: nil,
            addressComponents: components
        )
    }
}
