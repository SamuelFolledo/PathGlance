import Foundation

/// Dates and times as the app writes them, always in PATH's own time zone.
enum PathFormat {
    private static func style() -> Date.FormatStyle {
        var style = Date.FormatStyle()
        style.timeZone = PathTime.calendar.timeZone
        return style
    }

    /// "Sat, Nov 21"
    static func day(_ date: Date) -> String {
        date.formatted(style().weekday(.abbreviated).month(.abbreviated).day())
    }

    /// "Nov 21": short enough for a button.
    static func monthDay(_ date: Date) -> String {
        date.formatted(style().month(.abbreviated).day())
    }

    /// "Today", "Tomorrow", "Yesterday", or "Sat, Nov 21".
    static func relativeDay(_ date: Date, now: Date) -> String {
        let calendar = PathTime.calendar
        let days = calendar.dateComponents(
            [.day],
            from: calendar.startOfDay(for: now),
            to: calendar.startOfDay(for: date)
        ).day ?? 0
        switch days {
        case 0: return "Today"
        case 1: return "Tomorrow"
        case -1: return "Yesterday"
        default: return day(date)
        }
    }

    /// "Sat, Nov 21, 2026"
    static func dayWithYear(_ date: Date) -> String {
        date.formatted(style().weekday(.abbreviated).month(.abbreviated).day().year())
    }

    /// When an update was sent, a line at a time: the time alone for today, the date
    /// and under it the time for any other day.
    static func stampLines(_ date: Date, now: Date) -> [String] {
        let time = CompactTimes.clockWithPeriod(date)
        return PathTime.ymd(of: date) == PathTime.ymd(of: now) ? [time] : [monthDay(date), time]
    }

    /// "Nov 21 at 4:12 PM"
    static func dayTime(_ date: Date) -> String {
        date.formatted(style().month(.abbreviated).day().hour().minute())
    }

    /// "4:12 PM – 6:13 PM", with the day added to the end when it differs.
    static func span(_ issue: Issue) -> String {
        let start = CompactTimes.clockWithPeriod(issue.startedAt)
        guard let end = issue.endedAt else { return "Since \(dayTime(issue.startedAt))" }
        if PathTime.ymd(of: issue.startedAt) == PathTime.ymd(of: end) {
            return "\(start) – \(CompactTimes.clockWithPeriod(end))"
        }
        return "\(dayTime(issue.startedAt)) – \(dayTime(end))"
    }

    /// Under an update's time on an issue's rail: the day, only when it is not today's.
    static func railDay(_ date: Date, now: Date) -> String? {
        PathTime.ymd(of: date) == PathTime.ymd(of: now) ? nil : relativeDay(date, now: now)
    }
}
