import Foundation

enum PathTime {
    /// PATH runs on New York time regardless of the phone's time zone.
    static let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/New_York") ?? .current
        return calendar
    }()

    /// `yyyymmdd` in New York time.
    static func ymd(of date: Date) -> Int {
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        return (parts.year ?? 0) * 10_000 + (parts.month ?? 0) * 100 + (parts.day ?? 0)
    }

    /// Midnight in New York at the start of a `yyyymmdd` day.
    static func date(fromYMD ymd: Int) -> Date? {
        calendar.date(
            from: DateComponents(year: ymd / 10_000, month: ymd / 100 % 100, day: ymd % 100)
        )
    }

    /// Where a schedule's wall-clock minutes are counted from on one calendar day.
    ///
    /// A printed time such as "8:00 AM" is a time on the clock, not a number of minutes
    /// since midnight: on the two days a year the clocks change, midnight plus eight
    /// hours is 9:00 or 7:00. Times before 2 AM count from midnight; later ones count
    /// from noon less twelve hours, which is where the clock change is taken up.
    struct DayAnchor: Sendable {
        var midnight: Date
        var noonLess12: Date

        init(day: Date) {
            midnight = PathTime.calendar.startOfDay(for: day)
            let noon = PathTime.calendar.date(
                bySettingHour: 12,
                minute: 0,
                second: 0,
                of: midnight
            ) ?? midnight.addingTimeInterval(12 * 3600)
            noonLess12 = noon.addingTimeInterval(-12 * 3600)
        }

        /// The moment the clock reads `minute` minutes past midnight (under 1440).
        func time(atMinute minute: Int) -> Date {
            (minute < 120 ? midnight : noonLess12).addingTimeInterval(TimeInterval(minute * 60))
        }
    }

    /// Minutes past midnight on the New York clock, as a schedule prints them.
    static func clockMinute(of date: Date) -> Int {
        let parts = calendar.dateComponents([.hour, .minute], from: date)
        return (parts.hour ?? 0) * 60 + (parts.minute ?? 0)
    }
}

/// The service a scheduled train runs as, read from the header of the table PATH's
/// schedule page lists it in (`ScheduleLine.of(header:)`). The numbers are what is
/// stored with each departure: never renumber one, add at the end.
enum ScheduleLine: Int, CaseIterable, Hashable, Sendable {
    case newarkWorldTrade = 0
    case journalSquare33 = 1
    /// The combined night, weekend and holiday service: Journal Square – 33rd Street
    /// by way of Hoboken.
    case journalSquare33ViaHoboken = 2
    case hoboken33 = 3
    case hobokenWorldTrade = 4

    /// The line's code in PATH's alerts and in `PathLines.stations`. The combined
    /// service is "JSQ-33", which `PathLines` lists with Hoboken on it.
    var code: String {
        switch self {
        case .newarkWorldTrade: return "NWK-WTC"
        case .journalSquare33, .journalSquare33ViaHoboken: return "JSQ-33"
        case .hoboken33: return "HOB-33"
        case .hobokenWorldTrade: return "HOB-WTC"
        }
    }

    /// The line of a table whose header row is these stations, in either direction:
    /// - Newark … World Trade Center: Newark – World Trade Center
    /// - Journal Square … 33rd Street: Journal Square – 33rd Street, or the combined
    ///   service when the table has a Hoboken column
    /// - Hoboken … 33rd Street: Hoboken – 33rd Street
    /// - Hoboken … World Trade Center: Hoboken – World Trade Center
    ///
    /// `nil` for any other pair of ends, and for a table with a station the line does
    /// not call at: an unknown table gets no line, never a guessed one.
    static func of(header: [Station]) -> ScheduleLine? {
        guard let first = header.first, let last = header.last else { return nil }
        let line: ScheduleLine
        switch Set([first, last]) {
        case [.newark, .worldTradeCenter]: line = .newarkWorldTrade
        case [.journalSquare, .thirtyThirdStreet]: line = header.contains(.hoboken) ? .journalSquare33ViaHoboken : .journalSquare33
        case [.hoboken, .thirtyThirdStreet]: line = .hoboken33
        case [.hoboken, .worldTradeCenter]: line = .hobokenWorldTrade
        default: return nil
        }
        let stops = PathLines.stations[line.code] ?? []
        return header.allSatisfy(stops.contains) ? line : nil
    }
}

/// One scheduled departure from a station. Encoded as `[minute, service, downstream]`,
/// or `[minute, service, downstream, line]` when the line is known, to keep the shared
/// file small.
struct Departure: Codable, Sendable {
    /// Minutes after the service day's midnight. Can exceed 1440 for trips after midnight.
    var minute: Int
    /// Index into `ScheduleData.services`.
    var service: Int
    /// Bitmask of the stations this trip reaches after this stop (see `Station.bit`).
    var downstream: Int
    /// The service the train runs as, written when the schedule is imported. `nil` in a
    /// schedule stored by a build before 2026-12-12, for a table the importer did not
    /// know, and for a number a later build added.
    var line: ScheduleLine?

    init(
        minute: Int,
        service: Int,
        downstream: Int,
        line: ScheduleLine? = nil
    ) {
        self.minute = minute
        self.service = service
        self.downstream = downstream
        self.line = line
    }

    init(from decoder: Decoder) throws {
        var container = try decoder.unkeyedContainer()
        minute = try container.decode(Int.self)
        service = try container.decode(Int.self)
        downstream = try container.decode(Int.self)
        // The fourth number is missing in a file an older build saved.
        line = container.isAtEnd ? nil : ScheduleLine(rawValue: try container.decode(Int.self))
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.unkeyedContainer()
        try container.encode(minute)
        try container.encode(service)
        try container.encode(downstream)
        if let line { try container.encode(line.rawValue) }
    }

    /// By time, then by day type, routing and line: one order however the list was put
    /// together.
    static func inScheduleOrder(_ a: Departure, _ b: Departure) -> Bool {
        (a.minute, a.service, a.downstream, a.line?.rawValue ?? -1) < (b.minute, b.service, b.downstream, b.line?.rawValue ?? -1)
    }
}

/// A GTFS service (calendar.txt plus calendar_dates.txt). Dates are `yyyymmdd` integers.
struct ServiceCalendar: Codable, Sendable {
    /// Monday through Sunday.
    var weekdays: [Bool] = Array(repeating: false, count: 7)
    var start: Int = 0
    var end: Int = 0
    var added: [Int] = []
    var removed: [Int] = []

    /// `ignoringEnd` keeps the weekly pattern running after `end`, for a feed that has
    /// expired without a replacement being published.
    func isActive(on day: Int, weekdayIndex: Int, ignoringEnd: Bool = false) -> Bool {
        if removed.contains(day) { return false }
        if added.contains(day) { return true }
        guard day >= start, day <= end || ignoringEnd, weekdays.indices.contains(weekdayIndex) else { return false }
        return weekdays[weekdayIndex]
    }
}

/// A departure resolved to a real date.
struct TrainTime: Hashable, Sendable {
    var time: Date
    /// Stations the train reaches after this stop (see `Station.bit`).
    var downstream: Int
    /// A live prediction, not a timetable time.
    var isLive = false
    /// For a live train, the timetable time it is taken to be running in place of.
    var scheduled: Date?
    /// The service the train runs as, when the stored schedule says (`Departure.line`).
    var line: ScheduleLine?

    /// Whole minutes a live train is behind its timetable time. Zero when on time, early
    /// or not live.
    var delayMinutes: Int {
        guard isLive, let scheduled else { return 0 }
        return max(0, Int(time.timeIntervalSince(scheduled) / 60))
    }

    /// Late enough to say so: PATH's own tolerance is a few minutes either way.
    var isLate: Bool { delayMinutes >= TrainTime.lateAfter }
    static let lateAfter = 2

    /// "+3m", "+1h2m"
    static func delayText(_ minutes: Int) -> String {
        minutes >= 60 ? "+\(minutes / 60)h\(minutes % 60)m" : "+\(minutes)m"
    }

    func serves(_ station: Station) -> Bool {
        downstream & station.bit != 0
    }
}

struct ScheduleData: Codable, Sendable {
    var importedAt: Date
    var feedVersion: String?
    /// Last service date covered by the feed (`yyyymmdd`), when the feed states one.
    var feedEnd: Int?
    var services: [ServiceCalendar]
    /// Keyed by `Station.rawValue`, sorted by `minute`.
    var departures: [String: [Departure]]
    /// Dates (`yyyymmdd`) that run a different service than the calendar says, such as a
    /// holiday on the Sunday timetable. Values index `services`. Filled in after loading
    /// from what `DayTypeLog` has learned; not part of the stored file.
    var dayOverrides: [Int: Int] = [:]

    init(
        importedAt: Date,
        feedVersion: String?,
        feedEnd: Int?,
        services: [ServiceCalendar],
        departures: [String: [Departure]],
        travel: [String: Int]? = nil
    ) {
        self.importedAt = importedAt
        self.feedVersion = feedVersion
        self.feedEnd = feedEnd
        self.services = services
        self.departures = departures
        self.travel = travel
    }

    /// Typical ride time in minutes, keyed by `travelKey`. Missing in files saved by older builds.
    var travel: [String: Int]?

    private enum CodingKeys: String, CodingKey {
        case importedAt, feedVersion, feedEnd, services, departures, travel
    }

    /// `downstream` pins the routing (direct or via Hoboken); `nil` is the general figure.
    static func travelKey(from origin: Station, to target: Station, downstream: Int?) -> String {
        "\(origin.rawValue)>\(target.rawValue)" + (downstream.map { ">\($0)" } ?? "")
    }

    /// When `train`, boarded at `origin`, is due at `target`.
    func arrival(of train: TrainTime, from origin: Station, to target: Station) -> Date? {
        guard let travel else { return nil }
        let minutes = travel[ScheduleData.travelKey(
            from: origin,
            to: target,
            downstream: train.downstream
        )]
            ?? travel[ScheduleData.travelKey(from: origin, to: target, downstream: nil)]
        return minutes.map { train.time.addingTimeInterval(TimeInterval($0 * 60)) }
    }

    /// Typical minutes from `origin` to `stop` for a train with this routing.
    func rideMinutes(from origin: Station, to stop: Station, downstream: Int) -> Int? {
        guard let travel else { return nil }
        return travel[ScheduleData.travelKey(from: origin, to: stop, downstream: downstream)]
            ?? travel[ScheduleData.travelKey(from: origin, to: stop, downstream: nil)]
    }

    /// Every stop `train` makes after `origin`, in order, with its arrival time there.
    func stops(of train: TrainTime, from origin: Station) -> [(station: Station, time: Date)] {
        Station.allCases
            .filter { train.serves($0) && $0 != origin }
            .compactMap { stop -> (station: Station, time: Date)? in
                guard let minutes = rideMinutes(
                    from: origin,
                    to: stop,
                    downstream: train.downstream
                ) else { return nil }
                return (stop, train.time.addingTimeInterval(TimeInterval(minutes * 60)))
            }
            .sorted { $0.time < $1.time }
    }

    /// Where `train` ends its run.
    func terminal(of train: TrainTime, from origin: Station) -> Station? {
        stops(of: train, from: origin).last?.station
    }

    /// True for the Journal Square to 33rd Street trains that detour through Hoboken:
    /// the train calls at Hoboken and carries on.
    func runsViaHoboken(_ train: TrainTime, from origin: Station) -> Bool {
        guard origin != .hoboken, train.serves(.hoboken), let terminal = terminal(of: train, from: origin) else { return false }
        return terminal != .hoboken
    }

    /// "J Sq via Hob", "J Sq", "Hoboken": where the train is going, for list dividers.
    func routeName(of train: TrainTime, from origin: Station) -> String {
        guard let terminal = terminal(of: train, from: origin) else { return "" }
        return runsViaHoboken(
            train,
            from: origin
        ) ? "\(terminal.shortName) via Hob" : terminal.shortName
    }

    /// Minutes from `origin` to every later stop of a train with this routing. One lookup
    /// table per routing is much cheaper than a keyed lookup per stop per train.
    func rideTable(from origin: Station, downstream: Int) -> [Station: Int] {
        var table: [Station: Int] = [:]
        for stop in Station.allCases where stop != origin && downstream & stop.bit != 0 {
            table[stop] = rideMinutes(from: origin, to: stop, downstream: downstream)
        }
        return table
    }

    /// The stations where trains from `origin` end their runs. A stop a train only passes
    /// through on the way (Hoboken, for Journal Square's overnight trains) is not one.
    func terminals(from origin: Station) -> Set<Station> {
        var result = Set<Station>()
        for pattern in Set((departures[origin.rawValue] ?? []).map(\.downstream)) {
            let table = rideTable(from: origin, downstream: pattern)
            if let last = table.max(by: { $0.value < $1.value })?.key {
                result.insert(last)
            }
        }
        return result
    }

    /// Whether any train from `origin` later stops at `target`.
    func reaches(from origin: Station, to target: Station) -> Bool {
        origin != target && (departures[origin.rawValue] ?? []).contains { $0.downstream & target.bit != 0 }
    }

    /// Upcoming departures from `origin` on trips that later stop at `target`.
    func departures(
        from origin: Station,
        to target: Station,
        after date: Date,
        limit: Int
    ) -> [TrainTime] {
        guard let list = departures[origin.rawValue], !list.isEmpty else { return [] }
        let calendar = PathTime.calendar
        let today = calendar.startOfDay(for: date)
        var results: [TrainTime] = []

        // Yesterday's service day covers trips after midnight; tomorrow fills the list late at night.
        for offset in -1...1 {
            guard let day = calendar.date(
                byAdding: .day,
                value: offset,
                to: today
            ) else { continue }
            let parts = calendar.dateComponents([.year, .month, .day, .weekday], from: day)
            guard let year = parts.year, let month = parts.month, let dayOfMonth = parts.day,
                  let weekday = parts.weekday else { continue }
            let ymd = year * 10_000 + month * 100 + dayOfMonth
            let weekdayIndex = (weekday + 5) % 7 // Calendar: Sunday = 1. GTFS order: Monday first.

            var active = Set<Int>()
            // PATH has left its published feed in place past its end date before, so an
            // expired feed keeps its regular weekly timetable rather than going blank.
            let expired = feedEnd.map { ymd > $0 } ?? false
            for index in services.indices
            where services[index].isActive(
                on: ymd,
                weekdayIndex: weekdayIndex,
                ignoringEnd: expired
            ) {
                active.insert(index)
            }
            if let override = dayOverrides[ymd], services.indices.contains(override) {
                active = [override]
            }
            if active.isEmpty { continue }

            // A trip after midnight belongs to the next calendar day's clock.
            let anchor = PathTime.DayAnchor(day: day)
            let nextAnchor = calendar.date(
                byAdding: .day,
                value: 1,
                to: day
            ).map(PathTime.DayAnchor.init(day:)) ?? anchor
            for departure in list where departure.downstream & target.bit != 0 && active.contains(
                departure.service
            ) {
                let when = departure.minute < 1440 ? anchor.time(atMinute: departure.minute)
                    : nextAnchor.time(atMinute: departure.minute - 1440)
                if when > date { results.append(
                    TrainTime(time: when, downstream: departure.downstream, line: departure.line)
                ) }
            }
        }

        results.sort { $0.time < $1.time }
        var unique: [TrainTime] = []
        for train in results where unique.last?.time != train.time {
            unique.append(train)
            if unique.count == limit { break }
        }
        return unique
    }

    /// True when the feed's stated end date has passed.
    func isExpired(on date: Date = Date()) -> Bool {
        guard let feedEnd else { return false }
        let parts = PathTime.calendar.dateComponents([.year, .month, .day], from: date)
        guard let year = parts.year, let month = parts.month, let day = parts.day else { return false }
        return year * 10_000 + month * 100 + day > feedEnd
    }
}
