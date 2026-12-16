import Foundation
import CryptoKit

/// Every distinct schedule the app has downloaded, kept so the history can be viewed
/// and an older one is still on the phone if PATH's page ever becomes unreadable.
enum TimetableArchive {
    struct Entry: Codable, Identifiable, Hashable {
        /// Fingerprint of the train times, so a re-download of the same schedule is not a new entry.
        var id: String
        /// PATH's own label, such as "Effective November 16, 2026".
        var label: String
        var firstSeen: Date
        var lastSeen: Date
        /// Station departures across the weekday, Saturday and Sunday schedules.
        var departureCount: Int
    }

    private static let indexName = "timetables/index.json"

    private static func fileName(_ id: String) -> String { "timetables/\(id).json" }

    /// Newest first.
    static func entries() -> [Entry] {
        (SharedStore.read([Entry].self, from: indexName) ?? []).sorted { $0.lastSeen > $1.lastSeen }
    }

    static func schedule(for entry: Entry) -> ScheduleData? {
        SharedStore.read(ScheduleData.self, from: fileName(entry.id))
    }

    /// The same train times give the same fingerprint, whatever order they were read in.
    /// The line recorded with each train is left out: the schedule an older build
    /// stored without it is the same schedule, not a new entry.
    static func fingerprint(of schedule: ScheduleData) -> String? {
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        let ordered = schedule.departures.mapValues { list in
            list.map { Departure(
                minute: $0.minute,
                service: $0.service,
                downstream: $0.downstream
            ) }.sorted(by: Departure.inScheduleOrder)
        }
        guard let content = try? encoder.encode(ordered) else { return nil }
        return SHA256.hash(data: content).prefix(8).map { String(format: "%02x", $0) }.joined()
    }

    static func record(_ schedule: ScheduleData) {
        guard let id = fingerprint(of: schedule) else { return }
        var all = SharedStore.read([Entry].self, from: indexName) ?? []
        if let index = all.firstIndex(where: { $0.id == id }) {
            all[index].lastSeen = max(all[index].lastSeen, schedule.importedAt)
        } else {
            all.append(
                Entry(
                    id: id,
                    label: schedule.feedVersion ?? "Schedule",
                    firstSeen: schedule.importedAt,
                    lastSeen: schedule.importedAt,
                    departureCount: schedule.departures.values.reduce(0) { $0 + $1.count }
                )
            )
            SharedStore.write(schedule, to: fileName(id))
        }
        SharedStore.write(all, to: indexName)
    }

    /// Builds before 1.0 (3) read PATH's page in no fixed order, so one schedule could be
    /// filed several times over. Entries that hold the same train times become one, with
    /// the first and last day of them all. Returns how many were folded away.
    @discardableResult
    static func removeDuplicates() -> Int {
        let all = SharedStore.read([Entry].self, from: indexName) ?? []
        guard !all.isEmpty else { return 0 }
        var kept: [Entry] = []
        var changed = false
        for entry in all.sorted(by: { $0.firstSeen < $1.firstSeen }) {
            guard let schedule = schedule(for: entry), let id = fingerprint(of: schedule) else {
                kept.append(entry)
                continue
            }
            if let index = kept.firstIndex(where: { $0.id == id }) {
                kept[index].firstSeen = min(kept[index].firstSeen, entry.firstSeen)
                kept[index].lastSeen = max(kept[index].lastSeen, entry.lastSeen)
                if entry.id != id { SharedStore.remove(fileName(entry.id)) }
                changed = true
            } else if entry.id != id {
                var renamed = entry
                renamed.id = id
                SharedStore.write(schedule, to: fileName(id))
                SharedStore.remove(fileName(entry.id))
                kept.append(renamed)
                changed = true
            } else {
                kept.append(entry)
            }
        }
        if changed { SharedStore.write(kept, to: indexName) }
        return all.count - kept.count
    }
}

/// A schedule put into words, for reading it over: per line and day type, the first and
/// last train and how many run.
enum ScheduleSummary {
    struct Line: Identifiable, Hashable {
        var origin: Station
        var target: Station
        var day: DayType
        var first: Int
        var last: Int
        var trains: Int
        /// Trains leaving in the busiest hour of the day.
        var peakPerHour: Int

        var id: String { "\(origin.rawValue)>\(target.rawValue)-\(day.rawValue)" }
        var title: String { "\(origin.shortName) to \(target.shortName)" }

        /// "5:05 AM to 1:35 AM · 96 trains · up to 12 an hour"
        var detail: String {
            "\(ScheduleSummary.clock(first)) to \(ScheduleSummary.clock(last)) · \(trains) trains · up to \(peakPerHour) an hour"
        }
    }

    /// "5:05 AM" from minutes after midnight; past midnight wraps to the small hours.
    static func clock(_ minute: Int) -> String {
        let wrapped = ((minute % 1440) + 1440) % 1440
        let hour = wrapped / 60
        return "\(hour % 12 == 0 ? 12 : hour % 12):\(String(format: "%02d", wrapped % 60)) \(hour < 12 ? "AM" : "PM")"
    }

    /// The pairs of ends worth listing: each line, in both directions.
    static let pairs: [(Station, Station)] = [
        (.journalSquare, .thirtyThirdStreet), (.thirtyThirdStreet, .journalSquare),
        (.newark, .worldTradeCenter), (.worldTradeCenter, .newark),
        (.hoboken, .thirtyThirdStreet), (.thirtyThirdStreet, .hoboken),
        (.hoboken, .worldTradeCenter), (.worldTradeCenter, .hoboken),
    ]

    static func line(
        _ schedule: ScheduleData,
        from origin: Station,
        to target: Station,
        day: DayType
    ) -> Line? {
        let minutes = (schedule.departures[origin.rawValue] ?? [])
            .filter { $0.service == day.rawValue && $0.downstream & target.bit != 0 }
            .map(\.minute)
            .sorted()
        guard let first = minutes.first, let last = minutes.last else { return nil }
        var perHour: [Int: Int] = [:]
        for minute in minutes { perHour[minute / 60, default: 0] += 1 }
        return Line(
            origin: origin,
            target: target,
            day: day,
            first: first,
            last: last,
            trains: minutes.count,
            peakPerHour: perHour.values.max() ?? 0
        )
    }

    static func lines(_ schedule: ScheduleData, day: DayType) -> [Line] {
        pairs.compactMap { line(
            schedule,
            from: $0.0,
            to: $0.1,
            day: day
        ) }
    }

    /// How `ran` differs from `normal` on one line, in a sentence. `nil` when it does not.
    static func difference(
        _ schedule: ScheduleData,
        from origin: Station,
        to target: Station,
        ran: DayType,
        normal: DayType
    ) -> String? {
        guard ran != normal, let a = line(
            schedule,
            from: origin,
            to: target,
            day: ran
        ) else { return nil }
        guard let b = line(
            schedule,
            from: origin,
            to: target,
            day: normal
        ) else {
            return "\(a.title): \(a.trains) trains, where the \(normal.name) schedule has none"
        }
        var parts: [String] = []
        if a.trains != b.trains { parts.append("\(a.trains) trains, not \(b.trains)") }
        if a.first != b.first { parts.append("first at \(clock(a.first)), not \(clock(b.first))") }
        if a.last != b.last { parts.append("last at \(clock(a.last)), not \(clock(b.last))") }
        if a.peakPerHour != b.peakPerHour { parts.append(
            "up to \(a.peakPerHour) an hour, not \(b.peakPerHour)"
        ) }
        return parts.isEmpty ? nil : "\(a.title): " + parts.joined(separator: ", ")
    }
}
