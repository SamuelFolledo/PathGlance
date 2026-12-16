import Foundation

/// The rows of one destination's train list: a block per day, a week back to two weeks
/// ahead. Building it is pure work on values, so it runs off the main thread, and every
/// day but today is cached (`TrainListCache`).
struct TrainList: Sendable {
    struct Row: Identifiable, Sendable {
        enum Kind: Sendable {
            /// `cells` are the arrival times for each of the list's columns; `nil` where
            /// this train does not call.
            case train(TrainTime, cells: [Date?])
            /// The routing changes here, for example to "J Sq via Hob": a `trainDivider`
            /// stands in the list before the first train of the new routing.
            case trainDivider(String)
        }

        /// Seconds since 1970, so rows sort and compare as times. A divider sits just
        /// before the train it introduces.
        var id: Double
        var kind: Kind
        /// Already gone: drawn dimmed.
        var isPast = false
        /// Minutes this train takes from the station to the destination, by the schedule.
        var ride: Int?
        /// Where this train ends, as the stops sheet names it: "33rd", "J Sq via Hob".
        var route = ""
        /// The lines whose colours the train's service is drawn in (`PathService.lines`):
        /// one for a plain line, two for the combined service, the line being looked at
        /// first. For a divider, those of the trains that follow it.
        var lines: [PathLine] = []

        var train: TrainTime? {
            if case .train(let train, _) = kind { return train }
            return nil
        }
    }

    struct Day: Identifiable, Sendable {
        /// `yyyymmdd`
        var id: Int
        var date: Date
        var title: String
        var isToday = false
        /// A holiday or learned-timetable warning.
        var note: String?
        var rows: [Row]

        /// The id of the day's heading row in the list, just before its first train.
        var headerID: Double { date.timeIntervalSince1970 - 1 }
    }

    /// What a list is built from. Two lists with equal keys have the same rows on every
    /// day but today, which is what makes caching by it safe.
    struct Key: Hashable, Sendable {
        var origin: Station
        var target: Station
        var favorites: [Station]
        var imported: Date
        var overrides: [Int: Int]
        /// `yyyymmdd` of today: past rows are dimmed relative to it.
        var today: Int
    }

    /// Favourite stops trains to this destination call at on the way, in travel order,
    /// then the destination itself.
    var columns: [Station] = []
    var days: [Day] = []
    /// How late the next train is running, today only.
    var delay: DelayLevel = .none
    var delayMinutes = 0
    /// Changes whenever the rows do, so views can skip redrawing an unchanged list.
    var version = UUID()
    /// The moment the list was built for: waits are counted from it.
    var now = Date()

    /// Every train in the list, in order.
    var trains: [TrainTime] { days.flatMap { $0.rows.compactMap(\.train) } }

    // MARK: Building

    /// Everything needed to turn the timetable into rows for one origin and destination.
    struct Builder: Sendable {
        let schedule: ScheduleData
        let origin: Station
        let target: Station
        let columns: [Station]
        let dayTypes: DayTypeLog
        let now: Date

        private var today: Date { PathTime.calendar.startOfDay(for: now) }

        init(
            schedule base: ScheduleData,
            origin: Station,
            target: Station,
            favorites: [Station],
            dayTypes: DayTypeLog,
            now: Date
        ) {
            var schedule = base
            for date in Builder.dates(around: now) {
                schedule.dayOverrides.merge(
                    dayTypes.overrides(around: date)
                ) { current, _ in current }
            }
            self.schedule = schedule
            self.origin = origin
            self.target = target
            self.dayTypes = dayTypes
            self.now = now
            self.columns = TrainList.columns(
                schedule: schedule,
                origin: origin,
                target: target,
                favorites: favorites
            )
        }

        static func dates(around now: Date) -> [Date] {
            let today = PathTime.calendar.startOfDay(for: now)
            return (-AppModel.daysBack...AppModel.daysAhead).compactMap { PathTime.calendar.date(
                byAdding: .day,
                value: $0,
                to: today
            ) }
        }

        var key: Key {
            Key(
                origin: origin,
                target: target,
                favorites: columns,
                imported: schedule.importedAt,
                overrides: schedule.dayOverrides,
                today: PathTime.ymd(of: now)
            )
        }

        /// One day's rows. `live` replaces today's upcoming trains with live times.
        func day(_ date: Date, live: BoardPlan.Group? = nil) -> Day {
            let ymd = PathTime.ymd(of: date)
            let isToday = date == today
            let cutoff = now.addingTimeInterval(-BoardPlan.grace)
            var trains = schedule.departures(
                from: origin,
                to: target,
                after: date.addingTimeInterval(-1),
                limit: 1000
            )
            .filter { PathTime.ymd(of: $0.time) == ymd }
            if isToday, let live {
                trains = trains.filter { $0.time <= cutoff } + live.trains.filter { PathTime.ymd(of: $0.time) == ymd }
            }

            // Routing and ride times depend only on which stops a train makes, and its
            // colours on those and its line: once per pattern.
            struct Pattern: Hashable {
                var downstream: Int
                var line: ScheduleLine?
            }
            var patterns: [Pattern: (via: Bool, name: String, rides: [Station: Int], lines: [PathLine])] = [:]
            func pattern(
                _ train: TrainTime
            ) -> (via: Bool, name: String, rides: [Station: Int], lines: [PathLine]) {
                let key = Pattern(downstream: train.downstream, line: train.line)
                if let known = patterns[key] { return known }
                let via = schedule.runsViaHoboken(train, from: origin)
                let value = (via, schedule.routeName(of: train, from: origin),
                             schedule.rideTable(from: origin, downstream: train.downstream),
                             PathService.lines(
                                 origin: origin,
                                 target: target,
                                 terminal: schedule.terminal(of: train, from: origin),
                                 viaHoboken: via,
                                 line: train.line
                             ))
                patterns[key] = value
                return value
            }

            var rows: [Row] = []
            rows.reserveCapacity(trains.count + 2)
            var previousVia: Bool?
            for train in trains {
                let info = pattern(train)
                if let previousVia, previousVia != info.via {
                    rows.append(
                        Row(
                            id: train.time.timeIntervalSince1970 - 0.5,
                            kind: .trainDivider(info.name),
                            lines: info.lines
                        )
                    )
                }
                previousVia = info.via
                let toTarget = info.rides[target]
                let cells: [Date?] = columns.map { stop in
                    guard let minutes = info.rides[stop] else { return nil }
                    // A favourite the train only reaches after the destination is not on the way.
                    if stop != target, let toTarget, minutes >= toTarget { return nil }
                    return train.time.addingTimeInterval(TimeInterval(minutes * 60))
                }
                rows.append(
                    Row(
                        id: train.time.timeIntervalSince1970,
                        kind: .train(train, cells: cells),
                        isPast: !train.isLive && train.time <= cutoff,
                        ride: toTarget,
                        route: info.name,
                        lines: info.lines
                    )
                )
            }

            return Day(
                id: ymd,
                date: date,
                title: TrainList.dayTitle(date, now: now),
                isToday: isToday,
                note: dayTypes.resolution(forYMD: ymd)?.note,
                rows: rows
            )
        }

        /// The whole list. `cached` supplies days already built for the same `key`.
        func list(
            arrivals: [RealtimeArrival],
            issues: [Issue],
            cached: [Int: Day] = [:]
        ) -> TrainList {
            var list = TrainList()
            list.columns = columns
            list.now = now

            var plan = BoardPlan(
                station: origin,
                targets: [target],
                schedule: schedule,
                now: now,
                limit: 600
            )
            plan.apply(realtime: arrivals, now: now)
            plan.apply(issues: issues, muted: [])
            let live = plan.groups.first
            list.delay = live?.delay ?? .none
            list.delayMinutes = live?.delayMinutes ?? 0

            for date in Builder.dates(around: now) {
                if date == today {
                    list.days.append(day(date, live: live))
                } else {
                    list.days.append(cached[PathTime.ymd(of: date)] ?? day(date))
                }
            }
            return list
        }
    }

    /// Builds the list without a cache. Used by tests and anywhere a one-off is enough.
    static func build(
        schedule: ScheduleData,
        origin: Station,
        target: Station,
        favorites: [Station],
        arrivals: [RealtimeArrival],
        issues: [Issue],
        dayTypes: DayTypeLog,
        now: Date
    ) -> TrainList {
        Builder(
            schedule: schedule,
            origin: origin,
            target: target,
            favorites: favorites,
            dayTypes: dayTypes,
            now: now
        )
        .list(arrivals: arrivals, issues: issues)
    }

    /// A favourite gets a column when some train from `origin` calls there before reaching `target`.
    static func columns(
        schedule: ScheduleData,
        origin: Station,
        target: Station,
        favorites: [Station]
    ) -> [Station] {
        let patterns = Set(
            (schedule.departures[origin.rawValue] ?? []).map(
                \.downstream
            ).filter { $0 & target.bit != 0 }
        )
        var onTheWay: [(station: Station, minutes: Int)] = []
        for stop in favorites where stop != origin && stop != target {
            let rides = patterns.compactMap { pattern -> Int? in
                guard pattern & stop.bit != 0,
                      let toStop = schedule.rideMinutes(
                          from: origin,
                          to: stop,
                          downstream: pattern
                      ),
                      let toTarget = schedule.rideMinutes(
                          from: origin,
                          to: target,
                          downstream: pattern
                      ),
                      toStop < toTarget else { return nil }
                return toStop
            }
            if let shortest = rides.min() {
                onTheWay.append((stop, shortest))
            }
        }
        return onTheWay.sorted { $0.minutes < $1.minutes }.map(\.station) + [target]
    }

    /// "Today · Sun, Nov 22": a day's name in the header and in the list.
    static func dayTitle(_ date: Date, now: Date) -> String {
        let calendar = PathTime.calendar
        let offset = calendar.dateComponents(
            [.day],
            from: calendar.startOfDay(for: now),
            to: calendar.startOfDay(for: date)
        ).day ?? 0
        let name: String
        switch offset {
        case 0: name = "Today · "
        case 1: name = "Tomorrow · "
        case -1: name = "Yesterday · "
        default: name = ""
        }
        return name + PathFormat.day(date)
    }

    /// How long until a train, for the line tabs: "Now", "4 min", or the clock time once
    /// it is an hour or more away.
    static func waitText(until time: Date, now: Date) -> String {
        let seconds = time.timeIntervalSince(now)
        if seconds < 60 { return "Now" }
        if seconds < 60 * 60 { return "\(Int(seconds / 60)) min" }
        return CompactTimes.clockWithPeriod(time)
    }

    /// How long until a train, for a row that says so: "Now", "in 4 min". Nothing for a
    /// train that has left, and nothing from an hour on, where the clock time says it better.
    static func waitChip(until time: Date, now: Date) -> String? {
        let seconds = time.timeIntervalSince(now)
        if seconds < -BoardPlan.grace || seconds >= 60 * 60 { return nil }
        return seconds < 60 ? "Now" : "in \(Int(seconds / 60)) min"
    }

    /// "22 min": how long a ride of `minutes` takes, for a row that says so.
    static func rideText(_ minutes: Int?) -> String? {
        guard let minutes, minutes > 0 else { return nil }
        return minutes < 60 ? "\(minutes) min" : "\(minutes / 60) hr \(minutes % 60) min"
    }

    /// Minutes from a train's departure to its arrival at a later stop.
    static func rideMinutes(from departure: Date, to arrival: Date?) -> Int? {
        guard let arrival, arrival > departure else { return nil }
        return Int((arrival.timeIntervalSince(departure) / 60).rounded())
    }

    /// "9 AM": the heading over an hour's trains.
    static func hourTitle(_ hour: Int) -> String {
        let hour = ((hour % 24) + 24) % 24
        return "\(hour % 12 == 0 ? 12 : hour % 12) \(hour < 12 ? "AM" : "PM")"
    }

    /// "6 trains", "1 train".
    static func trainCount(_ count: Int) -> String {
        count == 1 ? "1 train" : "\(count) trains"
    }

    // MARK: Slots

    /// One child of the list as it is drawn: every look draws the same slots, each at
    /// the look's one height, so a slot's place in the list follows from its number.
    struct Slot: Identifiable, Equatable, Sendable {
        enum Kind: Equatable, Sendable {
            /// "Today · Sun, Nov 22": where a day begins, the day's words between two lines.
            case dayDivider(title: String, isToday: Bool)
            /// A day with no trains to this destination says so.
            case noTrains
            /// "9 AM", over that hour's trains, with how many there are. Only in a look
            /// that groups by hour.
            case hour(title: String, trains: Int)
            /// The routing changes here, "J Sq via Hob": the words between two lines in
            /// the colours of the service that runs from here on (`Slot.lines`).
            case trainDivider(String)
            /// A train: when it leaves, when it reaches each column's stop, how long it
            /// rides to the destination and where it ends.
            case train(
                TrainTime,
                cells: [Date?],
                ride: Int?,
                route: String
            )
        }

        /// Seconds since 1970, in the order drawn: a row's own id, a day's `headerID`.
        var id: Double
        var kind: Kind
        /// A train already gone: drawn dimmed.
        var isPast = false
        /// The lines whose colours a train's service, or a `trainDivider`, is drawn in.
        var lines: [PathLine] = []

        var isTrain: Bool {
            if case .train = kind { return true }
            return false
        }
    }

    /// Everything the list draws, top to bottom. With `byHour`, each hour's trains come
    /// under a heading of their own.
    func slots(byHour: Bool) -> [Slot] {
        var slots: [Slot] = []
        slots.reserveCapacity(
            days.reduce(days.count) { $0 + $1.rows.count } + (byHour ? days.count * 24 : 0)
        )
        let calendar = PathTime.calendar
        for day in days {
            slots.append(
                Slot(id: day.headerID, kind: .dayDivider(title: day.title, isToday: day.isToday))
            )
            if day.rows.isEmpty {
                slots.append(Slot(id: day.headerID + 0.5, kind: .noTrains))
                continue
            }
            // How many trains each hour of the day has.
            var perHour: [Int: Int] = [:]
            if byHour {
                for row in day.rows where row.train != nil {
                    perHour[calendar.component(
                        .hour,
                        from: Date(timeIntervalSince1970: row.id)
                    ), default: 0] += 1
                }
            }
            var hourShown: Int?
            for row in day.rows {
                if byHour {
                    // A route note stands half a second before the train it introduces.
                    let hour = calendar.component(
                        .hour,
                        from: Date(timeIntervalSince1970: row.train == nil ? row.id + 0.5 : row.id)
                    )
                    if hour != hourShown {
                        hourShown = hour
                        slots.append(
                            Slot(
                                id: row.id - 0.25,
                                kind: .hour(
                                    title: TrainList.hourTitle(hour),
                                    trains: perHour[hour] ?? 0
                                )
                            )
                        )
                    }
                }
                switch row.kind {
                case .trainDivider(let name):
                    slots.append(Slot(id: row.id, kind: .trainDivider(name), lines: row.lines))
                case .train(let train, let cells):
                    slots.append(
                        Slot(
                            id: row.id,
                            kind: .train(
                                train,
                                cells: cells,
                                ride: row.ride,
                                route: row.route
                            ),
                            isPast: row.isPast,
                            lines: row.lines
                        )
                    )
                }
            }
        }
        return slots
    }

    /// Whether the list draws something with this id: a train, a heading, a note.
    func hasSlot(_ id: Double, byHour: Bool) -> Bool {
        hasRow(id) || days.contains { $0.headerID == id || ($0.rows.isEmpty && $0.headerID + 0.5 == id) }
            || (byHour && slots(byHour: true).contains { $0.id == id })
    }

    /// Whether the list has been scrolled on past the next train. A minute and a half of
    /// slack, since "now" is only refreshed every minute.
    func isAhead(top id: Double?, now: Date) -> Bool {
        guard let id, let next = rowID(for: now.addingTimeInterval(90)) else { return false }
        return id > next
    }

    // MARK: Finding rows

    /// The row to put at the top of the list to show the first train at or after `time`.
    func rowID(for time: Date) -> Double? {
        let stamp = time.timeIntervalSince1970
        for day in days {
            if let row = day.rows.first(where: { $0.id >= stamp }) { return row.id }
        }
        return days.last?.rows.last?.id
    }

    /// Whether the list still has the row with this id.
    func hasRow(_ id: Double) -> Bool {
        days.contains { day in day.rows.contains { $0.id == id } }
    }

    /// The day a row id falls on.
    func day(containing id: Double?) -> Day? {
        guard let id else { return days.first }
        return days.last { $0.headerID <= id } ?? days.first
    }

    /// The time a row id stands for.
    static func time(of id: Double) -> Date {
        Date(timeIntervalSince1970: id)
    }
}

/// Days already built, by what they were built from. Switching destination, station or
/// day and coming back reuses them instead of working the timetable out again.
@MainActor
final class TrainListCache {
    private var days: [TrainList.Key: [Int: TrainList.Day]] = [:]
    /// Keys in the order they were last used, oldest first.
    private var recent: [TrainList.Key] = []
    private let limit = 24

    /// The list for these inputs. Only today, and any day not seen before, is worked out,
    /// and that happens off the main thread.
    func list(
        schedule: ScheduleData,
        origin: Station,
        target: Station,
        favorites: [Station],
        arrivals: [RealtimeArrival],
        issues: [Issue],
        dayTypes: DayTypeLog,
        now: Date
    ) async -> TrainList {
        let cached = days
        let (list, key) = await Task.detached(priority: .userInitiated) {
            let builder = TrainList.Builder(
                schedule: schedule,
                origin: origin,
                target: target,
                favorites: favorites,
                dayTypes: dayTypes,
                now: now
            )
            return (builder.list(
                arrivals: arrivals,
                issues: issues,
                cached: cached[builder.key] ?? [:]
            ), builder.key)
        }.value

        var stored: [Int: TrainList.Day] = [:]
        for day in list.days where !day.isToday { stored[day.id] = day }
        days[key] = stored
        recent.removeAll { $0 == key }
        recent.append(key)
        while recent.count > limit {
            days[recent.removeFirst()] = nil
        }
        return list
    }

    func removeAll() {
        days = [:]
        recent = []
    }
}
