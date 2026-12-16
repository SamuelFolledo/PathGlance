import Foundation

/// The words for a learned day: what ran, and how that differs from the usual schedule.
enum DayTypeText {
    static func summary(_ day: DayObservation) -> String {
        guard let matched = day.matched else { return "Not enough live trains seen to tell" }
        let normal = DayType.normal(forYMD: day.ymd)
        return matched == normal ? "Ran the \(matched.name) schedule, as usual" : "Ran the \(matched.name) schedule, not the usual \(normal.name)"
    }

    /// The lines shown when a day is opened.
    static func details(_ day: DayObservation, schedule: ScheduleData?) -> [String] {
        let normal = DayType.normal(forYMD: day.ymd)
        let fit = DayType.allCases
            .map { "\($0.name) \(String(format: "%.1f", day.meanError($0))) min" }
            .joined(separator: ", ")
        var lines = ["How far live trains were from each schedule, on average: \(fit). From \(day.samples) live arrivals."]
        guard let matched = day.matched else {
            lines.append(
                "At least \(DayTypeLog.minimumSamples) live arrivals are needed before the app decides."
            )
            return lines
        }
        guard matched != normal else {
            lines.append(
                "Nothing changed: the \(normal.name) schedule is the usual one for this day."
            )
            return lines
        }
        guard let schedule else { return lines }
        let differences = ScheduleSummary.pairs.compactMap {
            ScheduleSummary.difference(
                schedule,
                from: $0.0,
                to: $0.1,
                ran: matched,
                normal: normal
            )
        }
        lines.append("\(matched.name) schedule against the usual \(normal.name):")
        lines += differences.isEmpty ? ["The two schedules run the same trains on every line."] : differences
        return lines
    }

    /// A learned day's heading: its date, or the bare number where that names no day.
    static func title(ymd: Int) -> String {
        PathTime.date(fromYMD: ymd).map(PathFormat.dayWithYear) ?? "\(ymd)"
    }

    /// The day ran another schedule than its usual one: worth marking.
    static func isUnusual(_ day: DayObservation) -> Bool {
        !(day.matched == DayType.normal(forYMD: day.ymd) || day.matched == nil)
    }

    /// A tap on a row that opens in place: it opens, or closes when it was the one open.
    static func toggled<ID: Equatable>(_ id: ID, opened: ID?) -> ID? {
        opened == id ? nil : id
    }
}

/// The words for a schedule kept in the archive.
extension TimetableArchive.Entry {
    /// "In use Sat, Nov 21, 2026 – Fri, Dec 4, 2026"
    var useText: String {
        "In use \(PathFormat.dayWithYear(firstSeen)) – \(PathFormat.dayWithYear(lastSeen))"
    }

    var departuresText: String {
        "\(departureCount) station departures a week"
    }
}
