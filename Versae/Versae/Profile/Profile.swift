import Foundation

/// A calendar date with no time or time zone, like a birthday.
nonisolated struct LocalDate: Hashable {
    var year: Int
    var month: Int
    var day: Int

    /// Parses `yyyy-MM-dd`, the format Postgres uses for `date` columns.
    init?(_ string: String) {
        let parts = string.split(separator: "-", omittingEmptySubsequences: false)
        guard parts.count == 3, let year = Int(parts[0]), let month = Int(parts[1]), let day = Int(parts[2]),
              (1...12).contains(month), (1...31).contains(day)
        else { return nil }
        self.init(year: year, month: month, day: day)
    }

    init(year: Int, month: Int, day: Int) {
        self.year = year
        self.month = month
        self.day = day
    }

    init(_ date: Date, calendar: Calendar) {
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        self.init(year: parts.year ?? 1, month: parts.month ?? 1, day: parts.day ?? 1)
    }

    var string: String { String(format: "%04d-%02d-%02d", year, month, day) }

    func date(in calendar: Calendar) -> Date? {
        calendar.date(from: DateComponents(year: year, month: month, day: day))
    }
}

/// A time of day with no date or time zone, like a birth time.
nonisolated struct LocalTime: Hashable {
    var hour: Int
    var minute: Int

    /// Parses `HH:mm` or `HH:mm:ss`, the formats Postgres uses for `time` columns.
    init?(_ string: String) {
        let parts = string.split(separator: ":", omittingEmptySubsequences: false)
        guard (2...3).contains(parts.count), let hour = Int(parts[0]), let minute = Int(parts[1]),
              (0...23).contains(hour), (0...59).contains(minute)
        else { return nil }
        self.init(hour: hour, minute: minute)
    }

    init(hour: Int, minute: Int) {
        self.hour = hour
        self.minute = minute
    }

    init(_ date: Date, calendar: Calendar) {
        let parts = calendar.dateComponents([.hour, .minute], from: date)
        self.init(hour: parts.hour ?? 0, minute: parts.minute ?? 0)
    }

    var string: String { String(format: "%02d:%02d:00", hour, minute) }
}

nonisolated struct BirthPlace: Hashable {
    var name: String
    var latitude: Double
    var longitude: Double
    /// IANA time zone identifier, e.g. "America/New_York".
    var timeZoneID: String
}

nonisolated struct Profile: Hashable {
    let userID: UUID
    var name: String
    var birthDate: LocalDate
    /// `nil` when the user doesn't know their birth time.
    var birthTime: LocalTime?
    var birthPlace: BirthPlace

    var sunSign: ZodiacSign { ZodiacSign.sign(month: birthDate.month, day: birthDate.day) }
}
