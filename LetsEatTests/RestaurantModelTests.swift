import XCTest
import CloudKit
@testable import LetsEat

final class RestaurantModelTests: XCTestCase {

    private let zoneID = CKRecordZone.ID(zoneName: "test", ownerName: CKCurrentUserDefaultName)

    // MARK: - init(record:)

    func test_initFromRecord_withAllRequiredFields_succeeds() {
        let record = makeRecord()
        record[Restaurant.Key.name]          = "Canlis"
        record[Restaurant.Key.address]       = "2576 Aurora Ave N, Seattle, WA 98109"
        record[Restaurant.Key.neighborhood]  = "Queen Anne"
        record[Restaurant.Key.phoneNumber]   = "+1 206-283-3313"
        record[Restaurant.Key.latitude]      = 47.6430 as Double
        record[Restaurant.Key.longitude]     = -122.3490 as Double
        record[Restaurant.Key.googlePlaceID] = "ChIJtest"
        record[Restaurant.Key.photoNames]    = ["places/abc/photos/1"] as CKRecordValue
        record[Restaurant.Key.addedBy]       = "_record123"
        record[Restaurant.Key.addedAt]       = Date()

        let restaurant = Restaurant(record: record)

        XCTAssertNotNil(restaurant)
        XCTAssertEqual(restaurant?.name, "Canlis")
        XCTAssertEqual(restaurant?.neighborhood, "Queen Anne")
        XCTAssertEqual(restaurant?.phoneNumber, "+1 206-283-3313")
        XCTAssertEqual(restaurant?.googlePlaceID, "ChIJtest")
        XCTAssertEqual(restaurant?.photoNames, ["places/abc/photos/1"])
        XCTAssertEqual(restaurant?.latitude, 47.6430, accuracy: 0.0001)
        XCTAssertEqual(restaurant?.longitude, -122.3490, accuracy: 0.0001)
    }

    func test_initFromRecord_missingName_returnsNil() {
        let record = makeRecord()
        record[Restaurant.Key.address]       = "123 Main St"
        record[Restaurant.Key.latitude]      = 47.0 as Double
        record[Restaurant.Key.longitude]     = -122.0 as Double
        record[Restaurant.Key.googlePlaceID] = "abc"

        XCTAssertNil(Restaurant(record: record))
    }

    func test_initFromRecord_missingLatLng_returnsNil() {
        let record = makeRecord()
        record[Restaurant.Key.name]          = "Test"
        record[Restaurant.Key.address]       = "123 Main St"
        record[Restaurant.Key.googlePlaceID] = "abc"
        // latitude and longitude intentionally omitted

        XCTAssertNil(Restaurant(record: record))
    }

    func test_initFromRecord_missingOptionalFields_usesDefaults() {
        let record = makeRecord()
        record[Restaurant.Key.name]          = "Minimal"
        record[Restaurant.Key.address]       = "1 Test Ave"
        record[Restaurant.Key.latitude]      = 47.0 as Double
        record[Restaurant.Key.longitude]     = -122.0 as Double
        record[Restaurant.Key.googlePlaceID] = "abc"
        // neighborhood, phoneNumber, photoNames omitted

        let restaurant = Restaurant(record: record)
        XCTAssertNotNil(restaurant)
        XCTAssertEqual(restaurant?.neighborhood, "")
        XCTAssertEqual(restaurant?.phoneNumber, "")
        XCTAssertEqual(restaurant?.photoNames, [])
    }

    // MARK: - toRecord() round-trip

    func test_toRecord_roundTrip_preservesAllFields() {
        let original = makeRestaurant(
            name: "The Walrus and the Carpenter",
            address: "4743 Ballard Ave NW, Seattle, WA 98107",
            neighborhood: "Ballard",
            phoneNumber: "+1 206-395-9227",
            website: URL(string: "https://thewalrusbar.com"),
            latitude: 47.6643,
            longitude: -122.3834,
            photoNames: ["places/abc/photos/1", "places/abc/photos/2"]
        )

        let record = original.toRecord()
        let restored = Restaurant(record: record)

        XCTAssertNotNil(restored)
        XCTAssertEqual(restored?.name, original.name)
        XCTAssertEqual(restored?.address, original.address)
        XCTAssertEqual(restored?.neighborhood, original.neighborhood)
        XCTAssertEqual(restored?.phoneNumber, original.phoneNumber)
        XCTAssertEqual(restored?.latitude, original.latitude, accuracy: 0.0001)
        XCTAssertEqual(restored?.longitude, original.longitude, accuracy: 0.0001)
        XCTAssertEqual(restored?.googlePlaceID, original.googlePlaceID)
        XCTAssertEqual(restored?.photoNames, original.photoNames)
        XCTAssertEqual(restored?.website?.absoluteString, original.website?.absoluteString)
    }

    // MARK: - heroPhotoName

    func test_heroPhotoName_returnsFirstPhoto() {
        let restaurant = makeRestaurant(photoNames: ["photo_a", "photo_b", "photo_c"])
        XCTAssertEqual(restaurant.heroPhotoName, "photo_a")
    }

    func test_heroPhotoName_withNoPhotos_returnsNil() {
        let restaurant = makeRestaurant(photoNames: [])
        XCTAssertNil(restaurant.heroPhotoName)
    }

    // MARK: - coordinate

    func test_coordinate_reflectsLatLng() {
        let restaurant = makeRestaurant(latitude: 47.6097, longitude: -122.3331)
        XCTAssertEqual(restaurant.coordinate.latitude, 47.6097, accuracy: 0.0001)
        XCTAssertEqual(restaurant.coordinate.longitude, -122.3331, accuracy: 0.0001)
    }

    // MARK: - Helpers

    private func makeRecord() -> CKRecord {
        let id = CKRecord.ID(recordName: UUID().uuidString, zoneID: zoneID)
        return CKRecord(recordType: Restaurant.recordType, recordID: id)
    }

    private func makeRestaurant(
        name: String = "Test Restaurant",
        address: String = "123 Main St, Seattle, WA",
        neighborhood: String = "Capitol Hill",
        phoneNumber: String = "+1 206-555-0000",
        website: URL? = nil,
        latitude: Double = 47.6,
        longitude: Double = -122.3,
        photoNames: [String] = []
    ) -> Restaurant {
        let id = CKRecord.ID(recordName: UUID().uuidString, zoneID: zoneID)
        return Restaurant(
            id: id,
            name: name,
            address: address,
            neighborhood: neighborhood,
            phoneNumber: phoneNumber,
            website: website,
            latitude: latitude,
            longitude: longitude,
            googlePlaceID: "ChIJtest",
            photoNames: photoNames,
            addedBy: "_tester",
            addedAt: Date()
        )
    }
}
