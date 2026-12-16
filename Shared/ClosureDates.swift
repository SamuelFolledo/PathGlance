import Foundation

/// When a closure PATH has announced with a date holds: read from the alert's own words
/// and the time it was posted. A closure told days ahead ("9 St Station closed Sun,
/// Dec 6, 3-9 AM") is planned until its window opens, closed during it, and planned
/// (over) after it. A date that cannot be read with confidence gives no window at all:
/// the station is then never shown closed by a guess.
///
/// Time is New York's (`PathTime.calendar`); a day without hours is the whole calendar
/// day, midnight to midnight (`docs/shared/time-and-days.md`: there is no separate
/// service day). The rule is written out in `docs/shared/rules-issues.md`.
enum ClosureDates {
    private static let months = ["jan", "feb", "mar", "apr", "may", "jun", "jul", "aug", "sep", "oct", "nov", "dec"]
    private static let weekdays = ["sun", "mon", "tue", "wed", "thu", "fri", "sat"]

    /// A calendar day as written: "Sun, Dec 6", "December 6, 2026", "Thu 11/26", "12/6",
    /// and with hyphens when both parts have two digits, "12-05-2026", "12-01" (PATH
    /// writes both; "3-9 AM" and "10-12 PM" are hours, not days).
    /// Groups: weekday, month name, day, year, m/d month, m/d day, mm-dd month, mm-dd day, year.
    private static let day = "(?<![a-z0-9/])(?:(sun|mon|tue|wed|thu|fri|sat)(?:day|sday|nesday|rsday|urday)?\\.?,?\\s+)?(?:(jan(?:uary)?|feb(?:ruary)?|mar(?:ch)?|apr(?:il)?|may|june?|july?|aug(?:ust)?|sep(?:t(?:ember)?)?|oct(?:ober)?|nov(?:ember)?|dec(?:ember)?)\\.?\\s+(\\d{1,2})(?!\\d|:)(?:,?\\s+(\\d{4}))?|(?:(1[0-2]|0?[1-9])/(3[01]|[12]\\d|0?[1-9])|(1[0-2]|0[1-9])-(3[01]|[12]\\d|0[1-9])(?!\\s*[ap]\\.?m|:))(?:[/-](\\d{4}))?(?![\\d/]))"
    /// A time of day: "3 AM", "11:59pm", "9a".
    private static let time = "(\\d{1,2})(?::(\\d{2}))?\\s*([ap])\\.?m?\\.?(?![a-z])"
    private static let joins = "\\s*(?:-|\u{2013}|\u{2014}|to|until|through|thru)\\s*"

    /// One written day, read: its month and day, the year and weekday when written.
    struct Day: Equatable {
        var month: Int
        var day: Int
        var year: Int?
        var weekday: Int?
    }

    /// Every day `text` writes, in order.
    static func days(in text: String) -> [Day] {
        matches(day, in: text.lowercased()).map { day(from: $0, at: 1) }
    }

    /// The windows during which the closure `text` announces holds, for an alert posted
    /// at `posted`; `nil` when the text has no date that can be read with confidence.
    ///
    /// Read, the first that fits:
    /// 1. a time and a day to a time and a day ("from 11:59 PM Fri, Dec 11 until 5 AM
    ///    Mon, Dec 14", "9am Thu 11/26-7am Fri 11/27");
    /// 2. a day to a day ("Saturday, Dec 12 through Sunday, Dec 13"): from the start of
    ///    the first to the end of the last;
    /// 3. a day and hours ("Sun, Dec 6, 3-9 AM"); the first hour takes the second's AM
    ///    or PM when it has none of its own;
    /// 4. a day alone: the whole day.
    /// (Form 1 is also read with each day before its time: "from 12-01, 11:00pm to
    /// 12-02, 1:00am".)
    /// The text must write no other day than the ones that reading uses (the same day
    /// twice is one day); a written weekday must be that date's; the window must end
    /// after it begins. Anything else is `nil`.
    static func windows(in text: String, posted: Date) -> [DateInterval]? {
        let lowered = text.lowercased()
        let all = days(in: lowered)
        guard let only = all.first else { return nil }
        let written = Set(all.map { [$0.month, $0.day] })
        func window(_ from: Date?, _ to: Date?, uses count: Int) -> [DateInterval]? {
            guard written.count == count, let from, let to, to > from else { return nil }
            return [DateInterval(start: from, end: to)]
        }
        if let m = matches(
            "(?:from\\s+)?" + time + "\\s+" + day + joins + time + "\\s+" + day,
            in: lowered
        ).first {
            let first = day(from: m, at: 4), second = day(from: m, at: 16)
            return window(
                date(first, posted: posted, minutes: minutes(m, at: 1)),
                date(second, posted: posted, minutes: minutes(m, at: 13)),
                uses: [first.month, first.day] == [second.month, second.day] ? 1 : 2
            )
        }
        // The same with each day before its time: "from 12-01, 11:00pm to 12-02, 1:00am".
        if let m = matches(
            day + ",?\\s+" + time + joins + day + ",?\\s+" + time,
            in: lowered
        ).first {
            let first = day(from: m, at: 1), second = day(from: m, at: 13)
            return window(
                date(first, posted: posted, minutes: minutes(m, at: 10)),
                date(second, posted: posted, minutes: minutes(m, at: 22)),
                uses: [first.month, first.day] == [second.month, second.day] ? 1 : 2
            )
        }
        if let m = matches(day + joins + day, in: lowered).first {
            let first = day(from: m, at: 1), second = day(from: m, at: 10)
            guard [first.month, first.day] != [second.month, second.day] else { return nil }
            return window(
                date(first, posted: posted, minutes: 0),
                date(second, posted: posted, minutes: 24 * 60),
                uses: 2
            )
        }
        let hours = "(\\d{1,2})(?::(\\d{2}))?\\s*(?:([ap])\\.?m?\\.?)?" + joins + time
        if let m = matches(day + ",?\\s+(?:from\\s+)?" + hours, in: lowered).first {
            let first = day(from: m, at: 1)
            let end = minutes(m, at: 13)
            let begin = minutes(hour: m[10], minute: m[11], meridiem: m[12].isEmpty ? m[15] : m[12])
            return window(
                date(first, posted: posted, minutes: begin),
                date(first, posted: posted, minutes: end),
                uses: 1
            )
        }
        return window(
            date(only, posted: posted, minutes: 0),
            date(only, posted: posted, minutes: 24 * 60),
            uses: 1
        )
    }

    /// Whether a closure announced by `text`, posted at `posted`, holds at `now`.
    static func isOn(_ text: String, posted: Date, now: Date) -> Bool {
        windows(in: text, posted: posted)?.contains { $0.start <= now && now < $0.end } ?? false
    }

    // MARK: Pieces

    /// The capture groups of every match of `pattern`, the whole match first; a group
    /// that took no part is empty.
    private static func matches(_ pattern: String, in text: String) -> [[String]] {
        IssueEffect.regex(pattern).matches(
            in: text,
            range: NSRange(text.startIndex..., in: text)
        ).map { match in
            (0..<match.numberOfRanges).map { Range(
                match.range(at: $0),
                in: text
            ).map { String(text[$0]) } ?? "" }
        }
    }

    /// A group as a number; an empty group is 0.
    private static func number(_ group: String) -> Int { Int(group) ?? 0 }

    /// The day whose nine groups begin at `index` (see `day`).
    private static func day(from groups: [String], at index: Int) -> Day {
        let weekday = weekdays.firstIndex(of: groups[index]).map { $0 + 1 }
        let year = number(groups[index + 3]) + number(groups[index + 8])
        if let month = months.firstIndex(of: String(groups[index + 1].prefix(3))) {
            return Day(
                month: month + 1,
                day: number(groups[index + 2]),
                year: year == 0 ? nil : year,
                weekday: weekday
            )
        }
        return Day(
            month: number(groups[index + 4]) + number(groups[index + 6]),
            day: number(groups[index + 5]) + number(groups[index + 7]),
            year: year == 0 ? nil : year,
            weekday: weekday
        )
    }

    /// Minutes after midnight of the time whose groups begin at `index`; `nil` for an hour no clock has.
    private static func minutes(_ groups: [String], at index: Int) -> Int? {
        minutes(hour: groups[index], minute: groups[index + 1], meridiem: groups[index + 2])
    }

    private static func minutes(hour: String, minute: String, meridiem: String) -> Int? {
        let hour = number(hour), minute = number(minute)
        guard (1...12).contains(hour), minute < 60 else { return nil }
        return (hour % 12 + (meridiem == "p" ? 12 : 0)) * 60 + minute
    }

    /// `day` at `minutes` after its midnight, in New York. The year is the written one,
    /// else the one that puts the day nearest after the posting: an alert posted in
    /// December about "Jan 3" means next January, and one about "Dec 6" posted on
    /// Dec 8 means the 6th just gone, not next year's. `nil` for a day no calendar has
    /// or whose written weekday is another day's.
    static func date(_ day: Day, posted: Date, minutes: Int?) -> Date? {
        guard let minutes else { return nil }
        let calendar = PathTime.calendar
        func midnight(year: Int) -> Date? {
            let parts = DateComponents(year: year, month: day.month, day: day.day)
            guard let date = calendar.date(from: parts), calendar.component(.day, from: date) == day.day, calendar.component(.month, from: date) == day.month else { return nil }
            return date
        }
        let postedYear = calendar.component(.year, from: posted)
        var found = midnight(year: day.year ?? postedYear)
        // More than two months before the posting: it is next year's.
        if day.year == nil, let this = found, this < posted.addingTimeInterval(-60 * 86400) { found = midnight(year: postedYear + 1) }
        guard let start = found else { return nil }
        if let weekday = day.weekday, calendar.component(
            .weekday,
            from: start
        ) != weekday { return nil }
        return calendar.date(byAdding: .minute, value: minutes, to: start)
    }
}
