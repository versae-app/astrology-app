import Foundation
import Testing
@testable import Versae

@MainActor
struct ZodiacSignTests {
    @Test(arguments: [
        (1, 1, ZodiacSign.capricorn), (1, 19, .capricorn), (1, 20, .aquarius),
        (2, 18, .aquarius), (2, 19, .pisces), (2, 29, .pisces),
        (3, 20, .pisces), (3, 21, .aries), (4, 19, .aries),
        (4, 20, .taurus), (5, 20, .taurus), (5, 21, .gemini),
        (6, 20, .gemini), (6, 21, .cancer), (7, 22, .cancer),
        (7, 23, .leo), (8, 22, .leo), (8, 23, .virgo),
        (9, 22, .virgo), (9, 23, .libra), (10, 22, .libra),
        (10, 23, .scorpio), (11, 21, .scorpio), (11, 22, .sagittarius),
        (12, 21, .sagittarius), (12, 22, .capricorn), (12, 31, .capricorn),
    ])
    func signForMonthAndDay(month: Int, day: Int, expected: ZodiacSign) {
        #expect(ZodiacSign.sign(month: month, day: day) == expected)
    }

    @Test func signForDate() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "UTC"))
        let date = try #require(calendar.date(from: DateComponents(year: 1995, month: 7, day: 23)))
        #expect(ZodiacSign.sign(for: date, calendar: calendar) == .leo)
    }

    @Test func everyDayOfTheYearHasASign() {
        let daysInMonth = [31, 29, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31]
        var seen = Set<ZodiacSign>()
        for (index, days) in daysInMonth.enumerated() {
            for day in 1...days {
                seen.insert(ZodiacSign.sign(month: index + 1, day: day))
            }
        }
        #expect(seen == Set(ZodiacSign.allCases))
    }

    @Test func eachElementHasThreeSigns() {
        let counts = Dictionary(grouping: ZodiacSign.allCases, by: \.element).mapValues(\.count)
        #expect(counts.count == 4)
        #expect(counts.values.allSatisfy { $0 == 3 })
    }
}
