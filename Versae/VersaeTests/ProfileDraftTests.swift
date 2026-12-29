import Foundation
import Testing
@testable import Versae

@MainActor
struct ProfileDraftTests {
    let userID = UUID()
    let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/New_York")!
        return calendar
    }()

    @Test func buildsProfileWithTrimmedName() throws {
        let profile = try #require(draft().profile(for: userID, calendar: calendar))
        #expect(profile.name == "Luke")
        #expect(profile.birthDate == LocalDate(year: 1995, month: 7, day: 23))
        #expect(profile.birthTime == LocalTime(hour: 14, minute: 45))
        #expect(profile.sunSign == .leo)
    }

    @Test func unknownBirthTimeIsNil() throws {
        var draft = draft()
        draft.knowsBirthTime = false
        #expect(try #require(draft.profile(for: userID, calendar: calendar)).birthTime == nil)
    }

    @Test(arguments: ["", "   ", String(repeating: "a", count: ProfileDraft.maxNameLength + 1)])
    func rejectsInvalidNames(name: String) {
        var draft = draft()
        draft.name = name
        #expect(draft.profile(for: userID, calendar: calendar) == nil)
    }

    @Test func requiresBirthPlace() {
        var draft = draft()
        draft.birthPlace = nil
        #expect(draft.profile(for: userID, calendar: calendar) == nil)
    }

    @Test func rejectsFutureBirthDate() {
        let draft = draft()
        let before = draft.birthDate.addingTimeInterval(-86_400)
        #expect(draft.profile(for: userID, calendar: calendar, now: before) == nil)
    }

    private func draft() -> ProfileDraft {
        var draft = ProfileDraft()
        draft.name = " Luke  "
        draft.birthDate = calendar.date(from: DateComponents(year: 1995, month: 7, day: 23, hour: 12))!
        draft.birthTime = calendar.date(from: DateComponents(year: 2000, month: 1, day: 1, hour: 14, minute: 45))!
        draft.birthPlace = BirthPlace(name: "New York, NY", latitude: 40.71, longitude: -74.01, timeZoneID: "America/New_York")
        return draft
    }
}
