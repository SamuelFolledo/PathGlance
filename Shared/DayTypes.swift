import Foundation

/// The three timetables PATH publishes. Raw values are the indexes into `ScheduleData.services`.
enum DayType: Int, Codable, CaseIterable, Sendable {
    case weekday, saturday, sunday

    var name: String {
        switch self {
        case .weekday: return "Weekday"
        case .saturday: return "Saturday"
        case .sunday: return "Sunday"
        }
    }

    /// The timetable a date gets from the calendar alone.
    static func normal(forYMD ymd: Int) -> DayType {
        guard let date = PathTime.date(fromYMD: ymd) else { return .weekday }
        switch PathTime.calendar.component(.weekday, from: date) {
        case 1: return .sunday
        case 7: return .saturday
        default: return .weekday
        }
    }
}

/// Days on which PATH may not run the timetable the calendar suggests.
enum Holiday: String, Codable, CaseIterable, Sendable {
    case newYearsDay, mlkDay, presidentsDay, memorialDay, juneteenth, independenceDay, laborDay
    case columbusDay, veteransDay
    case thanksgiving, dayAfterThanksgiving, christmasEve, christmas, newYearsEve

    /// The major US holidays. On one the app has learned nothing about, PATH is taken to
    /// run its weekend schedule, and no warning sign is shown (the owner, 2026-12-02;
    /// whether PATH really does is a question still to put to PATH). The days around
    /// them (the day after Thanksgiving, Christmas Eve, New Year's Eve) are not major:
    /// they keep the calendar's schedule and are flagged as a guess.
    var isMajor: Bool {
        switch self {
        case .newYearsDay, .mlkDay, .presidentsDay, .memorialDay, .juneteenth, .independenceDay, .laborDay,
             .columbusDay, .veteransDay, .thanksgiving, .christmas:
            return true
        case .dayAfterThanksgiving, .christmasEve, .newYearsEve:
            return false
        }
    }

    var name: String {
        switch self {
        case .newYearsDay: return "New Year's Day"
        case .mlkDay: return "Martin Luther King Jr. Day"
        case .presidentsDay: return "Presidents' Day"
        case .memorialDay: return "Memorial Day"
        case .juneteenth: return "Juneteenth"
        case .independenceDay: return "Independence Day"
        case .laborDay: return "Labor Day"
        case .columbusDay: return "Columbus Day"
        case .veteransDay: return "Veterans Day"
        case .thanksgiving: return "Thanksgiving"
        case .dayAfterThanksgiving: return "Day after Thanksgiving"
        case .christmasEve: return "Christmas Eve"
        case .christmas: return "Christmas"
        case .newYearsEve: return "New Year's Eve"
        }
    }

    func ymd(in year: Int) -> Int {
        func fixed(_ month: Int, _ day: Int) -> Int { year * 10_000 + month * 100 + day }
        /// The `ordinal`th `weekday` of `month` (Calendar weekday numbers; -1 for the last).
        func nth(_ ordinal: Int, _ weekday: Int, _ month: Int) -> Int {
            var parts = DateComponents(
                year: year,
                month: month,
                weekday: weekday,
                weekdayOrdinal: ordinal
            )
            parts.timeZone = PathTime.calendar.timeZone
            guard let date = PathTime.calendar.date(from: parts) else { return fixed(month, 1) }
            return PathTime.ymd(of: date)
        }
        switch self {
        case .newYearsDay: return fixed(1, 1)
        case .mlkDay: return nth(3, 2, 1)
        case .presidentsDay: return nth(3, 2, 2)
        case .memorialDay: return nth(-1, 2, 5)
        case .juneteenth: return fixed(6, 19)
        case .independenceDay: return fixed(7, 4)
        case .laborDay: return nth(1, 2, 9)
        case .columbusDay: return nth(2, 2, 10)
        case .veteransDay: return fixed(11, 11)
        case .thanksgiving: return nth(4, 5, 11)
        case .dayAfterThanksgiving:
            let thanksgiving = PathTime.date(fromYMD: nth(4, 5, 11)) ?? Date()
            return PathTime.ymd(
                of: PathTime.calendar.date(
                    byAdding: .day,
                    value: 1,
                    to: thanksgiving
                ) ?? thanksgiving
            )
        case .christmasEve: return fixed(12, 24)
        case .christmas: return fixed(12, 25)
        case .newYearsEve: return fixed(12, 31)
        }
    }

    static func on(ymd: Int) -> Holiday? {
        allCases.first { $0.ymd(in: ymd / 10_000) == ymd }
    }
}

/// How well one day's live arrivals matched each of the three timetables.
struct DayObservation: Codable, Hashable, Sendable {
    var ymd: Int
    var samples = 0
    /// Summed gap in minutes between each live arrival and the nearest scheduled train,
    /// per `DayType`. The gap is capped so one stray prediction cannot swing the result.
    var errorSum: [Double] = [0, 0, 0]
    /// How many separate looks at the live feed the samples came from, and when the
    /// first and last were. `nil` in a day recorded by an older build.
    var looks: Int?
    var firstLook: Date?
    var lastLook: Date?
    /// The trains already counted today, so one seen in several looks counts once.
    /// Only kept for the day being recorded.
    var seen: [String]?

    init(ymd: Int, samples: Int = 0, errorSum: [Double] = [0, 0, 0]) {
        self.ymd = ymd
        self.samples = samples
        self.errorSum = errorSum
    }

    private enum CodingKeys: String, CodingKey {
        case ymd, samples, errorSum, looks, firstLook, lastLook, seen
    }

    /// A day whose numbers are not in the shape this build expects starts again from
    /// nothing, so a damaged or older file can never stop the app or a widget.
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        ymd = try container.decode(Int.self, forKey: .ymd)
        let sums = (try? container.decode([Double].self, forKey: .errorSum)) ?? []
        let count = (try? container.decode(Int.self, forKey: .samples)) ?? 0
        if sums.count == DayType.allCases.count, sums.allSatisfy(\.isFinite), count >= 0 {
            errorSum = sums
            samples = count
        }
        looks = try? container.decodeIfPresent(Int.self, forKey: .looks)
        firstLook = try? container.decodeIfPresent(Date.self, forKey: .firstLook)
        lastLook = try? container.decodeIfPresent(Date.self, forKey: .lastLook)
        seen = try? container.decodeIfPresent([String].self, forKey: .seen)
    }

    func meanError(_ type: DayType) -> Double {
        guard samples > 0, errorSum.indices.contains(type.rawValue) else { return 0 }
        return errorSum[type.rawValue] / Double(samples)
    }

    /// Whether the samples are spread over enough looks and enough time to trust. A day
    /// recorded before looks were counted is taken as it was.
    var isSpreadOut: Bool {
        guard let looks, let firstLook, let lastLook else { return true }
        return looks >= DayTypeLog.minimumLooks && lastLook.timeIntervalSince(firstLook) >= DayTypeLog.minimumSpan
    }

    /// The timetable PATH evidently ran, once there is enough evidence to say.
    var matched: DayType? {
        guard samples >= DayTypeLog.minimumSamples, isSpreadOut else { return nil }
        let normal = DayType.normal(forYMD: ymd)
        guard let best = DayType.allCases.min(
            by: { meanError($0) < meanError($1) }
        ) else { return nil }
        // Only leave the calendar's answer when another timetable fits clearly better.
        if best != normal, meanError(best) <= 2.5, meanError(normal) - meanError(best) >= 1.5 {
            return best
        }
        return normal
    }
}

/// Which timetable to use on a date and why, for the dates where that is not obvious.
struct DayResolution: Sendable {
    enum Source: Sendable {
        /// Today's live arrivals match this timetable.
        case observed
        /// No data for the date yet; this is what ran on the same holiday in `year`.
        case earlierYear(Int)
        /// A holiday with nothing to go on.
        case unknownHoliday
        /// A major holiday with nothing learned about it, taken to run the weekend schedule.
        case assumedWeekend
    }

    /// The schedule a major holiday is taken to run on a weekday. PATH publishes a
    /// Saturday and a Sunday schedule; Sunday is the lighter of the two and the usual
    /// choice of a transit agency for a holiday, so it is the one assumed.
    static let holidaySchedule = DayType.sunday

    /// Whether the widgets flag the day as a guess. Seen live trains are not a guess, and
    /// a major holiday on the weekend schedule is the owner's rule, shown without a sign.
    var isUnsure: Bool {
        switch source {
        case .observed, .assumedWeekend: return false
        case .earlierYear, .unknownHoliday: return true
        }
    }

    var type: DayType
    var source: Source
    var holiday: Holiday?

    /// Shown as a warning beside the day in the app. `nil` when there is nothing to flag.
    var note: String? {
        let label = holiday?.name ?? "Today"
        switch source {
        case .observed:
            return "\(label): live trains match the \(type.name) schedule"
        case .earlierYear(let year):
            return "\(label): using \(year)'s schedule (\(type.name)) until live trains are seen"
        case .unknownHoliday:
            return "\(label): holiday schedule not known yet, showing \(type.name)"
        case .assumedWeekend:
            return "\(label): showing the \(type.name) schedule, as on most major holidays"
        }
    }
}

/// What the app has learned about which timetable PATH runs on which dates.
struct DayTypeLog: Codable, Sendable {
    static let fileName = "daytypes.json"
    static let minimumSamples = 40
    /// One look at the feed covers every station, so forty samples can come from a single
    /// disrupted moment. A day is only decided from several looks spread over time.
    static let minimumLooks = 3
    static let minimumSpan: TimeInterval = 30 * 60
    /// Looks closer together than this are the same look, as far as spread goes.
    static let lookSpacing: TimeInterval = 5 * 60
    private static let gapCap = 10.0

    /// Keyed by `yyyymmdd`.
    var days: [String: DayObservation] = [:]

    init(days: [String: DayObservation] = [:]) {
        self.days = days
    }

    /// A day that cannot be read is left out; the others still load.
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let stored = (try? container.decode([String: LossyDay].self, forKey: .days)) ?? [:]
        days = stored.compactMapValues(\.value)
    }

    private enum CodingKeys: String, CodingKey { case days }

    private struct LossyDay: Decodable {
        let value: DayObservation?
        init(from decoder: Decoder) throws { value = try? DayObservation(from: decoder) }
    }

    static func load() -> DayTypeLog {
        SharedStore.read(DayTypeLog.self, from: fileName) ?? DayTypeLog()
    }

    func save() {
        SharedStore.write(self, to: DayTypeLog.fileName)
    }

    /// Reads the log, scores `arrivals` into it and writes it back as one step, so the
    /// app and a widget doing this at once do not undo each other.
    @discardableResult
    static func learn(
        arrivals: [RealtimeArrival],
        schedule: ScheduleData,
        now: Date
    ) -> DayTypeLog {
        var result = DayTypeLog()
        SharedStore.coordinate(fileName) {
            var log = load()
            log.record(arrivals: arrivals, schedule: schedule, now: now)
            log.save()
            result = log
        }
        return result
    }

    var observations: [DayObservation] {
        days.values.sorted { $0.ymd > $1.ymd }
    }

    /// Scores the current live arrivals against each timetable.
    mutating func record(arrivals: [RealtimeArrival], schedule: ScheduleData, now: Date) {
        guard schedule.services.count == DayType.allCases.count else { return }
        let ymd = PathTime.ymd(of: now)
        var day = days[String(ymd)] ?? DayObservation(ymd: ymd)
        var seen = Set(day.seen ?? [])
        var counted = false

        for arrival in arrivals {
            // Only today's trains: the clock minute of one after midnight would read as early morning.
            guard PathTime.ymd(of: arrival.arrival) == ymd else { continue }
            let minute = PathTime.clockMinute(of: arrival.arrival)
            // Overnight the three timetables are nearly the same and trains from the
            // previous service day are still running, so those hours say little.
            guard minute >= 5 * 60, minute < 24 * 60 else { continue }
            var targets = 0
            for target in Station.allCases where target != arrival.station
                && RealtimeFeed.serves(
                    headSign: arrival.headSign,
                    from: arrival.station,
                    to: target
                ) {
                targets |= target.bit
            }
            guard targets != 0, let list = schedule.departures[arrival.station.rawValue] else { continue }
            // The same train shows in look after look, its time drifting a little: once is enough.
            guard seen.insert(
                "\(arrival.station.rawValue)|\(arrival.headSign)|\(minute / 10)"
            ).inserted else { continue }
            counted = true

            var gaps = Array(repeating: DayTypeLog.gapCap, count: DayType.allCases.count)
            for departure in list where departure.downstream & targets != 0 && gaps.indices.contains(departure.service) {
                gaps[departure.service] = min(
                    gaps[departure.service],
                    Double(abs(departure.minute - minute))
                )
            }
            day.samples += 1
            for index in gaps.indices { day.errorSum[index] += gaps[index] }
        }
        if counted {
            if let last = day.lastLook, now.timeIntervalSince(last) < DayTypeLog.lookSpacing, day.looks != nil {
                // Still the same look.
            } else {
                day.looks = (day.looks ?? 0) + 1
                day.firstLook = day.firstLook ?? now
                day.lastLook = now
            }
        }
        day.seen = seen.sorted()
        days[String(ymd)] = day

        // Two years is enough to carry every holiday forward. Only today needs its list of trains.
        let oldest = (ymd / 10_000 - 2) * 10_000
        days = days.filter { $0.value.ymd >= oldest }
        for key in days.keys where key != String(ymd) { days[key]?.seen = nil }
    }

    /// `nil` when the date simply runs the calendar's timetable.
    func resolution(forYMD ymd: Int) -> DayResolution? {
        let normal = DayType.normal(forYMD: ymd)
        let holiday = Holiday.on(ymd: ymd)
        if let matched = days[String(ymd)]?.matched {
            if matched != normal {
                return DayResolution(type: matched, source: .observed, holiday: holiday)
            }
            return nil
        }
        guard let holiday else { return nil }
        for yearsBack in 1...2 {
            let year = ymd / 10_000 - yearsBack
            let then = holiday.ymd(in: year)
            // A year the holiday ran its ordinary schedule says nothing about this year's,
            // and a weekday answer never belongs on a Saturday or Sunday.
            if let earlier = days[String(then)]?.matched, earlier != DayType.normal(forYMD: then),
               !(earlier == .weekday && normal != .weekday) {
                return DayResolution(type: earlier, source: .earlierYear(year), holiday: holiday)
            }
        }
        // A major holiday nothing has been learned about: the weekend schedule, and no
        // sign. One that falls on a Saturday or Sunday already runs it.
        if holiday.isMajor {
            return normal == .weekday ? DayResolution(
                type: DayResolution.holidaySchedule,
                source: .assumedWeekend,
                holiday: holiday
            ) : nil
        }
        return DayResolution(type: normal, source: .unknownHoliday, holiday: holiday)
    }

    /// Timetable overrides for the days around `date`, in the form `ScheduleData` takes.
    func overrides(around date: Date) -> [Int: Int] {
        var result: [Int: Int] = [:]
        for offset in -1...2 {
            guard let day = PathTime.calendar.date(
                byAdding: .day,
                value: offset,
                to: date
            ) else { continue }
            let ymd = PathTime.ymd(of: day)
            if let resolution = resolution(
                forYMD: ymd
            ), resolution.type != DayType.normal(forYMD: ymd) {
                result[ymd] = resolution.type.rawValue
            }
        }
        return result
    }
}
