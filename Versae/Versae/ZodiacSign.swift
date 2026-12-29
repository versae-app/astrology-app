import Foundation

nonisolated enum ZodiacSign: String, CaseIterable, Identifiable {
    case aries, taurus, gemini, cancer, leo, virgo
    case libra, scorpio, sagittarius, capricorn, aquarius, pisces

    enum Element: String {
        case fire, earth, air, water

        var name: String { rawValue.capitalized }
    }

    var id: Self { self }

    var name: String { rawValue.capitalized }

    var symbol: String {
        switch self {
        case .aries: "♈︎"
        case .taurus: "♉︎"
        case .gemini: "♊︎"
        case .cancer: "♋︎"
        case .leo: "♌︎"
        case .virgo: "♍︎"
        case .libra: "♎︎"
        case .scorpio: "♏︎"
        case .sagittarius: "♐︎"
        case .capricorn: "♑︎"
        case .aquarius: "♒︎"
        case .pisces: "♓︎"
        }
    }

    var element: Element {
        switch self {
        case .aries, .leo, .sagittarius: .fire
        case .taurus, .virgo, .capricorn: .earth
        case .gemini, .libra, .aquarius: .air
        case .cancer, .scorpio, .pisces: .water
        }
    }

    var dateRange: String {
        switch self {
        case .aries: "Mar 21 – Apr 19"
        case .taurus: "Apr 20 – May 20"
        case .gemini: "May 21 – Jun 20"
        case .cancer: "Jun 21 – Jul 22"
        case .leo: "Jul 23 – Aug 22"
        case .virgo: "Aug 23 – Sep 22"
        case .libra: "Sep 23 – Oct 22"
        case .scorpio: "Oct 23 – Nov 21"
        case .sagittarius: "Nov 22 – Dec 21"
        case .capricorn: "Dec 22 – Jan 19"
        case .aquarius: "Jan 20 – Feb 18"
        case .pisces: "Feb 19 – Mar 20"
        }
    }

    /// First day of each sign, in calendar order. Dates before Jan 20 fall in Capricorn.
    private static let starts: [(month: Int, day: Int, sign: ZodiacSign)] = [
        (1, 20, .aquarius), (2, 19, .pisces), (3, 21, .aries), (4, 20, .taurus),
        (5, 21, .gemini), (6, 21, .cancer), (7, 23, .leo), (8, 23, .virgo),
        (9, 23, .libra), (10, 23, .scorpio), (11, 22, .sagittarius), (12, 22, .capricorn),
    ]

    static func sign(month: Int, day: Int) -> ZodiacSign {
        starts.last { ($0.month, $0.day) <= (month, day) }?.sign ?? .capricorn
    }

    static func sign(for date: Date, calendar: Calendar = .current) -> ZodiacSign {
        let parts = calendar.dateComponents([.month, .day], from: date)
        return sign(month: parts.month ?? 1, day: parts.day ?? 1)
    }
}
