import Foundation
import CloudKit
import CoreLocation

struct Restaurant: Identifiable, Hashable, Sendable {
    let id: CKRecord.ID
    var name: String
    var address: String
    var neighborhood: String
    var phoneNumber: String
    var website: URL?
    var latitude: Double
    var longitude: Double
    var googlePlaceID: String
    var photoNames: [String]
    var addedBy: String
    var addedAt: Date

    static let recordType = "Restaurant"

    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }

    var heroPhotoName: String? { photoNames.first }

    // MARK: - Hashable
    static func == (lhs: Restaurant, rhs: Restaurant) -> Bool { lhs.id == rhs.id }
    func hash(into hasher: inout Hasher) { hasher.combine(id) }
}

// MARK: - CloudKit keys
extension Restaurant {
    enum Key {
        static let name          = "name"
        static let address       = "address"
        static let neighborhood  = "neighborhood"
        static let phoneNumber   = "phoneNumber"
        static let website       = "website"
        static let latitude      = "latitude"
        static let longitude     = "longitude"
        static let googlePlaceID = "googlePlaceID"
        static let photoNames    = "photoNames"
        static let addedBy       = "addedBy"
        static let addedAt       = "addedAt"
    }
}

// MARK: - CKRecord serialization
extension Restaurant {
    /// Failable init from a CloudKit record.
    init?(record: CKRecord) {
        guard
            let name          = record[Key.name]          as? String,
            let address       = record[Key.address]       as? String,
            let googlePlaceID = record[Key.googlePlaceID] as? String,
            let latitude      = record[Key.latitude]      as? Double,
            let longitude     = record[Key.longitude]     as? Double
        else { return nil }

        self.id           = record.recordID
        self.name         = name
        self.address      = address
        self.neighborhood = record[Key.neighborhood] as? String ?? ""
        self.phoneNumber  = record[Key.phoneNumber]  as? String ?? ""
        self.latitude     = latitude
        self.longitude    = longitude
        self.googlePlaceID = googlePlaceID
        self.photoNames   = record[Key.photoNames]   as? [String] ?? []
        self.addedBy      = record[Key.addedBy]      as? String ?? ""
        self.addedAt      = record[Key.addedAt]      as? Date   ?? Date()
        self.website      = (record[Key.website] as? String).flatMap(URL.init(string:))
    }

    /// Serialize the restaurant back to a CKRecord using the stored record ID
    /// (which already embeds the correct zone ID).
    func toRecord() -> CKRecord {
        let record = CKRecord(recordType: Restaurant.recordType, recordID: id)
        record[Key.name]          = name
        record[Key.address]       = address
        record[Key.neighborhood]  = neighborhood
        record[Key.phoneNumber]   = phoneNumber
        record[Key.website]       = website?.absoluteString
        record[Key.latitude]      = latitude
        record[Key.longitude]     = longitude
        record[Key.googlePlaceID] = googlePlaceID
        record[Key.photoNames]    = photoNames as CKRecordValue
        record[Key.addedBy]       = addedBy
        record[Key.addedAt]       = addedAt
        return record
    }

    /// Convenience factory — creates a new Restaurant from a Places API result.
    static func from(place: PlaceResult, zoneID: CKRecordZone.ID, addedBy: String) -> Restaurant {
        let recordID = CKRecord.ID(recordName: UUID().uuidString, zoneID: zoneID)
        return Restaurant(
            id: recordID,
            name: place.displayName.text,
            address: place.formattedAddress ?? "",
            neighborhood: place.neighborhood,
            phoneNumber: place.internationalPhoneNumber ?? "",
            website: nil,
            latitude: place.location.latitude,
            longitude: place.location.longitude,
            googlePlaceID: place.id,
            photoNames: place.photos?.prefix(10).map(\.name) ?? [],
            addedBy: addedBy,
            addedAt: Date()
        )
    }
}
