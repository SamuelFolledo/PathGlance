import Foundation

/// The calendar that jumps the train list to another day: which days it offers and where
/// a pick lands.
enum DateJump {
    /// From `AppModel.daysBack` days ago to the last second of the day `daysAhead` on.
    static func range(now: Date, calendar: Calendar = PathTime.calendar) -> ClosedRange<Date> {
        let today = calendar.startOfDay(for: now)
        let first = calendar.date(byAdding: .day, value: -AppModel.daysBack, to: today) ?? today
        let last = calendar.date(
            byAdding: .day,
            value: AppModel.daysAhead + 1,
            to: today
        )?.addingTimeInterval(-1) ?? today
        return first...last
    }

    /// Today lands on the next train (`moment`, the time it is); any other day on its first.
    static func landing(picked: Date, now: Date, moment: Date) -> Date {
        PathTime.ymd(of: picked) == PathTime.ymd(of: now) ? moment : PathTime.calendar.startOfDay(
            for: picked
        )
    }

    /// "Stay on Dec 4": the button for the day the calendar already shows.
    static func stayTitle(_ date: Date) -> String {
        "Stay on \(PathFormat.monthDay(date))"
    }
}
