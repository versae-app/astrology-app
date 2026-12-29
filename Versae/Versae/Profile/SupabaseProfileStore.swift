import Foundation
import Supabase

/// A row in the `profiles` table (see supabase/migrations).
nonisolated struct ProfileRow: Codable, Equatable {
    var id: UUID
    var name: String
    var birthDate: String
    var birthTime: String?
    var birthPlaceName: String
    var birthLatitude: Double
    var birthLongitude: Double
    var birthTimeZone: String

    enum CodingKeys: String, CodingKey {
        case id, name
        case birthDate = "birth_date"
        case birthTime = "birth_time"
        case birthPlaceName = "birth_place_name"
        case birthLatitude = "birth_latitude"
        case birthLongitude = "birth_longitude"
        case birthTimeZone = "birth_time_zone"
    }

    struct InvalidRow: LocalizedError {
        var errorDescription: String? { "Your saved profile couldn't be read." }
    }

    init(_ profile: Profile) {
        id = profile.userID
        name = profile.name
        birthDate = profile.birthDate.string
        birthTime = profile.birthTime?.string
        birthPlaceName = profile.birthPlace.name
        birthLatitude = profile.birthPlace.latitude
        birthLongitude = profile.birthPlace.longitude
        birthTimeZone = profile.birthPlace.timeZoneID
    }

    func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(name, forKey: .name)
        try container.encode(birthDate, forKey: .birthDate)
        // Always send birth_time, as null when unknown, so saving can clear an earlier value.
        try container.encode(birthTime, forKey: .birthTime)
        try container.encode(birthPlaceName, forKey: .birthPlaceName)
        try container.encode(birthLatitude, forKey: .birthLatitude)
        try container.encode(birthLongitude, forKey: .birthLongitude)
        try container.encode(birthTimeZone, forKey: .birthTimeZone)
    }

    func profile() throws -> Profile {
        guard let date = LocalDate(birthDate) else { throw InvalidRow() }
        var time: LocalTime?
        if let birthTime {
            guard let parsed = LocalTime(birthTime) else { throw InvalidRow() }
            time = parsed
        }
        return Profile(
            userID: id,
            name: name,
            birthDate: date,
            birthTime: time,
            birthPlace: BirthPlace(
                name: birthPlaceName,
                latitude: birthLatitude,
                longitude: birthLongitude,
                timeZoneID: birthTimeZone
            )
        )
    }
}

final class SupabaseProfileStore: ProfileStore {
    private let client: SupabaseClient

    init(client: SupabaseClient) {
        self.client = client
    }

    func profile(for userID: UUID) async throws -> Profile? {
        let row: ProfileRow? = try await client.from("profiles")
            .select()
            .eq("id", value: userID)
            .maybeSingle()
            .execute()
            .value
        return try row?.profile()
    }

    func save(_ profile: Profile) async throws {
        try await client.from("profiles")
            .upsert(ProfileRow(profile), returning: .minimal)
            .execute()
    }
}
