import Foundation
import CloudKit

// MARK: - CloudKit Service

/// Manages the CloudKit shared zone for Let's Eat.
///
/// **Sharing model**
/// - The first user (owner) runs `setup()`, which creates a custom zone
///   ("LetsEat-v1") in their private iCloud database.
/// - Call `prepareShare()` to get a `CKShare`; present it via
///   `UICloudSharingController` so the other person can accept.
/// - Once accepted, the partner's app reads the same records from the
///   shared CloudKit database.
final class CloudKitService {

    let container: CKContainer
    private(set) var zoneID: CKRecordZone.ID?

    private let zoneName = "LetsEat-v1"

    init() {
        container = CKContainer(identifier: "iCloud.com.coreylewis.letseat")
    }

    // MARK: - Setup

    /// Verify iCloud availability and ensure the custom zone exists.
    func setup() async throws {
        let status = try await container.accountStatus()
        guard status == .available else { throw CloudKitError.iCloudUnavailable }
        try await ensureZone()
    }

    private func ensureZone() async throws {
        let privateDB = container.privateCloudDatabase

        // Check whether the zone already exists
        let existing = try await privateDB.allRecordZones()
        if let found = existing.first(where: { $0.zoneID.zoneName == zoneName }) {
            zoneID = found.zoneID
            return
        }

        // Create it
        let zone = CKRecordZone(zoneName: zoneName)
        let (saveResults, _) = try await privateDB.modifyRecordZones(
            saving: [zone], deleting: []
        )
        let saved = try saveResults[zone.zoneID]?.get()
        zoneID = saved?.zoneID ?? zone.zoneID
    }

    // MARK: - Fetch

    func fetchRestaurants() async throws -> [Restaurant] {
        var results: [Restaurant] = []

        if let zoneID {
            results += try await fetchFromDB(container.privateCloudDatabase, zoneID: zoneID)
        }

        // Also look in the shared database (partner's records)
        if let shared = try? await fetchFromSharedDatabase() {
            results += shared
        }

        return results.sorted { $0.addedAt > $1.addedAt }
    }

    private func fetchFromDB(_ db: CKDatabase, zoneID: CKRecordZone.ID) async throws -> [Restaurant] {
        let query = CKQuery(recordType: Restaurant.recordType, predicate: NSPredicate(value: true))
        let (matchResults, _) = try await db.records(matching: query, inZoneWith: zoneID)
        return matchResults.compactMap { _, result in
            (try? result.get()).flatMap { Restaurant(record: $0) }
        }
    }

    private func fetchFromSharedDatabase() async throws -> [Restaurant] {
        let sharedDB = container.sharedCloudDatabase
        let zones = try await sharedDB.allRecordZones()
        let matching = zones.filter { $0.zoneID.zoneName == zoneName }

        var restaurants: [Restaurant] = []
        for zone in matching {
            let batch = try await fetchFromDB(sharedDB, zoneID: zone.zoneID)
            restaurants += batch
        }
        return restaurants
    }

    // MARK: - Save / Delete

    func save(_ restaurant: Restaurant) async throws {
        let record = restaurant.toRecord()
        try await container.privateCloudDatabase.save(record)
    }

    func delete(_ restaurant: Restaurant) async throws {
        // Attempt private first; fall back to shared (partner-added record)
        do {
            _ = try await container.privateCloudDatabase.deleteRecord(withID: restaurant.id)
        } catch {
            _ = try await container.sharedCloudDatabase.deleteRecord(withID: restaurant.id)
        }
    }

    // MARK: - Sharing

    /// Returns an existing `CKShare` for the zone, or creates a new one.
    /// Present the result with `UICloudSharingController`.
    func prepareShare() async throws -> (CKShare, CKContainer) {
        guard let zoneID else { throw CloudKitError.notSetUp }
        let privateDB = container.privateCloudDatabase

        // Look for an existing zone-level share
        let query = CKQuery(recordType: "cloudkit.share", predicate: NSPredicate(value: true))
        if let (existing, _) = try? await privateDB.records(matching: query, inZoneWith: zoneID),
           let (_, result) = existing.first,
           let share = try? result.get() as? CKShare {
            return (share, container)
        }

        // Create a fresh share for the whole zone
        let share = CKShare(recordZoneID: zoneID)
        share[CKShare.SystemFieldKey.title] = "Let's Eat" as CKRecordValue
        share.publicPermission = .none

        let (saveResults, _) = try await privateDB.modifyRecords(
            saving: [share], deleting: []
        )
        guard let savedShare = try saveResults[share.recordID]?.get() as? CKShare else {
            throw CloudKitError.sharingFailed
        }
        return (savedShare, container)
    }

    // MARK: - User info

    func currentUserDisplayName() async -> String {
        guard let id = try? await container.userRecordID() else { return "Unknown" }
        return id.recordName
    }

    // MARK: - Errors

    enum CloudKitError: LocalizedError {
        case iCloudUnavailable, notSetUp, sharingFailed

        var errorDescription: String? {
            switch self {
            case .iCloudUnavailable:
                return "iCloud isn't available. Sign in to iCloud in Settings and try again."
            case .notSetUp:
                return "CloudKit hasn't finished setting up. Please wait a moment."
            case .sharingFailed:
                return "Couldn't create the sharing link."
            }
        }
    }
}
