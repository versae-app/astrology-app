import Foundation
import Testing
@testable import Versae

@MainActor
struct ProfileTests {
    @Test(arguments: [
        ("2000-01-01", LocalDate(year: 2000, month: 1, day: 1)),
        ("1995-12-31", LocalDate(year: 1995, month: 12, day: 31)),
    ])
    func parsesDates(text: String, expected: LocalDate) {
        #expect(LocalDate(text) == expected)
        #expect(expected.string == text)
    }

    @Test(arguments: ["", "2000-01", "2000-13-01", "2000-01-32", "abcd-01-01", "2000/01/01"])
    func rejectsInvalidDates(text: String) {
        #expect(LocalDate(text) == nil)
    }

    @Test(arguments: [
        ("08:30", LocalTime(hour: 8, minute: 30)),
        ("23:59:00", LocalTime(hour: 23, minute: 59)),
        ("00:00:00", LocalTime(hour: 0, minute: 0)),
    ])
    func parsesTimes(text: String, expected: LocalTime) {
        #expect(LocalTime(text) == expected)
    }

    @Test(arguments: ["", "8", "24:00", "12:60", "aa:bb", "12:30:00:00"])
    func rejectsInvalidTimes(text: String) {
        #expect(LocalTime(text) == nil)
    }

    @Test func formatsTimeForPostgres() {
        #expect(LocalTime(hour: 7, minute: 5).string == "07:05:00")
    }

    @Test func sunSignComesFromBirthDate() {
        #expect(Self.profile().sunSign == .capricorn)
    }

    @Test func rowRoundTripsThroughJSON() throws {
        let profile = Self.profile()
        let data = try JSONEncoder().encode(ProfileRow(profile))
        let decoded = try JSONDecoder().decode(ProfileRow.self, from: data)
        #expect(try decoded.profile() == profile)
    }

    @Test func rowUsesDatabaseColumnNames() throws {
        let json = try Self.json(ProfileRow(Self.profile()))
        #expect(Set(json.keys) == [
            "id", "name", "birth_date", "birth_time", "birth_place_name",
            "birth_latitude", "birth_longitude", "birth_time_zone",
        ])
        #expect(json["birth_date"] as? String == "2000-01-01")
        #expect(json["birth_time"] as? String == "08:30:00")
    }

    @Test func unknownBirthTimeIsSentAsNull() throws {
        var profile = Self.profile()
        profile.birthTime = nil
        let json = try Self.json(ProfileRow(profile))
        #expect(json.keys.contains("birth_time"))
        #expect(json["birth_time"] is NSNull)
    }

    @Test func decodesRowFromDatabase() throws {
        let data = Data("""
        {"id": "6F9619FF-8B86-D011-B42D-00C04FC964FF", "name": "Luke", "birth_date": "2000-01-01",
         "birth_time": null, "birth_place_name": "New York, NY", "birth_latitude": 40.71,
         "birth_longitude": -74.01, "birth_time_zone": "America/New_York",
         "created_at": "2026-12-28T00:00:00Z", "updated_at": "2026-12-28T00:00:00Z"}
        """.utf8)
        let profile = try JSONDecoder().decode(ProfileRow.self, from: data).profile()
        #expect(profile.name == "Luke")
        #expect(profile.birthTime == nil)
        #expect(profile.birthPlace.timeZoneID == "America/New_York")
    }

    @Test func invalidRowFails() {
        var row = ProfileRow(Self.profile())
        row.birthDate = "not a date"
        #expect(throws: ProfileRow.InvalidRow.self) { try row.profile() }
    }

    static func profile(userID: UUID = UUID()) -> Profile {
        Profile(
            userID: userID,
            name: "Luke",
            birthDate: LocalDate(year: 2000, month: 1, day: 1),
            birthTime: LocalTime(hour: 8, minute: 30),
            birthPlace: BirthPlace(name: "New York, NY", latitude: 40.71, longitude: -74.01, timeZoneID: "America/New_York")
        )
    }

    private static func json(_ row: ProfileRow) throws -> [String: Any] {
        try #require(try JSONSerialization.jsonObject(with: JSONEncoder().encode(row)) as? [String: Any])
    }
}
