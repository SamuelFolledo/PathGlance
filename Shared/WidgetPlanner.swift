import Foundation

/// What every widget draws from: the trains from one station with live times and issues
/// applied. It is here, not in the widget target, so it can be tested.
enum WidgetPlanner {
    /// A location fix, as much of it as choosing a station needs.
    struct Fix {
        var latitude: Double
        var longitude: Double
        var timestamp: Date
        /// Metres; negative when the phone could not say.
        var accuracy: Double = 0
    }

    /// The station a widget starts from: the one picked by hand first, then whichever is
    /// newer of the widget's own location fix and the station the app last saved, then
    /// Journal Square.
    static func station(
        manual: Station?,
        saved: Station?,
        savedAt: Date?,
        fix: Fix?
    ) -> Station {
        if let manual { return manual }
        // A fix too rough or too far from PATH to name a station is no fix at all.
        if let fix, fix.timestamp > (savedAt ?? .distantPast),
           let near = Station.near(
               latitude: fix.latitude,
               longitude: fix.longitude,
               accuracy: fix.accuracy
           ) {
            return near
        }
        return saved ?? .journalSquare
    }

    /// Fetches live times and issues, then builds the plan. `nil` until the app has
    /// downloaded a schedule. The three widgets share one look at PATH's feeds, and only
    /// the one that made it writes down what it taught.
    static func plan(now: Date, style: WidgetStyle, station: Station) async -> BoardPlan? {
        guard let schedule = SharedStore.loadSchedule(now: now) else { return nil }
        let useRealtime = SharedStore.useRealtime
        let look = await SharedFeed.look(
            now: now,
            maxAge: SharedFeed.widgetAge,
            usesRealtime: useRealtime
        )
        var plan = plan(
            now: now,
            style: style,
            station: station,
            schedule: schedule,
            arrivals: look.arrivals,
            alerts: look.alerts,
            usesRealtime: useRealtime,
            learns: look.isFresh
        )
        plan.liveAt = look.liveAt
        plan.liveMissing = look.liveMissing
        return plan
    }

    /// The same with the answers in hand. With `learns` it writes what it learns: which
    /// schedule today is running, and the issue log. Without, it only reads them.
    static func plan(
        now: Date,
        style: WidgetStyle,
        station: Station,
        schedule: ScheduleData,
        arrivals: [RealtimeArrival],
        alerts: [PathAlert]?,
        usesRealtime: Bool = true,
        learns: Bool = true
    ) -> BoardPlan {
        var schedule = schedule
        // Learn which schedule today is running before the board is built from it.
        if learns, !arrivals.isEmpty {
            schedule.dayOverrides = DayTypeLog.learn(
                arrivals: arrivals,
                schedule: schedule,
                now: now
            ).overrides(around: now)
        }

        let targets = BoardRules.widgetTargets(
            from: station,
            hidden: SharedStore.hiddenTargets,
            order: SharedStore.lineOrder,
            schedule: schedule,
            count: style.lineCount
        )
        var plan = BoardPlan(
            station: station,
            targets: targets,
            schedule: schedule,
            now: now
        )
        plan.style = style
        plan.apply(realtime: arrivals, now: now)
        plan.liveAt = arrivals.isEmpty ? nil : now
        if usesRealtime, !arrivals.isEmpty {
            let quiet = LiveGapLog.targets(
                station: station,
                targets: plan.groups.map(\.target),
                arrivals: arrivals,
                scheduled: { target in plan.groups.first { $0.target == target }?.timetable ?? [] },
                now: now,
                learns: learns
            )
            for index in plan.groups.indices where quiet.contains(plan.groups[index].target) {
                plan.groups[index].hasNoLive = true
            }
        }
        // A holiday the app has not seen run yet: the schedule shown is a guess. A major
        // holiday taken to run the weekend schedule is not flagged.
        plan.dayIsUnsure = DayTypeLog.load().resolution(
            forYMD: PathTime.ymd(of: now)
        )?.isUnsure ?? false

        let active: [Issue]
        if learns {
            active = IssueLog.update(now: now) { issues in
                if let alerts {
                    issues.merge(alerts: alerts, now: now)
                }
                if usesRealtime, !arrivals.isEmpty {
                    let late = plan.groups
                        .filter { $0.delay != .none }
                        .map { (origin: station, target: $0.target, minutes: $0.delayMinutes) }
                    issues.noteDetectedDelays(
                        late,
                        at: station,
                        checked: plan.groups.map(\.target),
                        now: now
                    )
                }
            }.active
        } else {
            active = IssueLog.loadActive(now: now)
        }
        plan.apply(issues: active, muted: SharedStore.mutedKinds)
        return plan
    }
}

/// When each widget redraws, and what it may still claim at that moment.
///
/// iOS decides when a widget is rebuilt and often does it late, so a timeline has to
/// stay true long after it was made. Up to the horizon it has an entry for every change
/// (every minute, for a widget counting minutes). After that the entries are marked
/// stale and write clock times, which never go wrong by being read late. The last entry
/// says to open the app.
enum WidgetTimeline {
    /// How far ahead a timeline is exact.
    static let horizon: TimeInterval = 2 * 60 * 60
    /// How much further it carries on with clock times.
    static let tail: TimeInterval = 2 * 60 * 60
    /// Counts drawn this long after the plan was made get the schedule-only mark: a
    /// reload was due and has not come.
    static let trusted: TimeInterval = 45 * 60

    struct Moment: Hashable, Sendable {
        var date: Date
        /// Past the horizon: clock times only.
        var isStale = false
        /// Past the point a reload was due: counts are the schedule's alone.
        var isEstimate = false
        /// The end of the timeline: nothing more is known.
        var isLast = false
    }

    /// Ask iOS for a rebuild this often. Each widget has its own daily allowance (Apple
    /// says 40 to 70), so half an hour is the most that is reliably granted.
    static func reloadDate(from now: Date, usesRealtime: Bool) -> Date {
        now.addingTimeInterval(usesRealtime ? 30 * 60 : 60 * 60)
    }

    static func moments(plan: BoardPlan, now: Date, everyMinute: Bool) -> [Moment] {
        let end = now.addingTimeInterval(horizon)
        var exact = Set(plan.refreshDates(from: now, horizon: horizon))
        if everyMinute {
            exact.formUnion(RoundFace.minuteDates(from: now, until: end))
        }
        var moments = exact.sorted().map { Moment(
            date: $0,
            isEstimate: $0.timeIntervalSince(now) > trusted
        ) }
        moments += plan.refreshDates(from: end, horizon: tail, maxCount: 80).map { Moment(
            date: $0,
            isStale: true,
            isEstimate: true
        ) }
        moments.append(
            Moment(
                date: end.addingTimeInterval(tail),
                isStale: true,
                isEstimate: true,
                isLast: true
            )
        )
        return moments
    }

    static let openApp = "Open PathGlance to refresh"
    static let noSchedule = "Open PathGlance to download the schedule"
    /// The same for the circle and for the line above the clock, which have little room.
    static let openAppShort = "Open app"
    static let openAppInline = "Open PathGlance"
}

/// What the three widgets' timelines have in common, so the widget extension only wraps
/// the answers in its own entry types: the unit tests run inside the app and never load
/// the extension, so anything it decided for itself could not be tested.
extension WidgetTimeline {
    /// One drawing of a widget: when, and the trains it has then.
    struct Frame: Sendable {
        var date: Date
        /// `nil` at the end of the timeline, which says to open the app.
        var board: Board?
        /// Past the horizon: clock times only, and no "updated" time in the header.
        var isStale = false
        var isLast = false
    }

    /// The plan drawn at each of its `moments`.
    static func frames(plan: BoardPlan, now: Date, everyMinute: Bool) -> [Frame] {
        moments(plan: plan, now: now, everyMinute: everyMinute).map { moment in
            Frame(
                date: moment.date,
                board: moment.isLast ? nil : plan.board(
                    at: moment.date,
                    stale: moment.isStale,
                    estimate: moment.isEstimate
                ),
                isStale: moment.isStale,
                isLast: moment.isLast
            )
        }
    }

    /// With no schedule yet there is nothing to draw: look again this soon.
    static let retry: TimeInterval = 30 * 60

    static func retryDate(from now: Date) -> Date {
        now.addingTimeInterval(retry)
    }

    /// The time in the Rectangle's header: when PATH's live times were read, or with
    /// live times off when the widget was drawn. `nil` when live times were wanted and
    /// could not be read: the header then says the times are the schedule's.
    static func shownAt(usesRealtime: Bool, liveAt: Date?, now: Date) -> Date? {
        usesRealtime ? liveAt : now
    }

    /// The header's time in one frame: a stale frame has none.
    static func fetchedAt(_ frame: Frame, shownAt: Date?) -> Date? {
        frame.isStale && !frame.isLast ? nil : shownAt
    }
}

extension AppLink {
    /// What a tap on the round or the inline widget opens: the trains of the line it
    /// follows, or of the board's first line when it follows none or that line is not
    /// on the board. `nil` with no board or no lines.
    static func line(board: Board?, following line: Station?) -> URL? {
        guard let board else { return nil }
        let row = board.rows.first { $0.target == line } ?? board.rows.first
        return row.map { AppLink.line(from: board.station, to: $0.target) }
    }
}

extension BoardHeader {
    /// What VoiceOver says for the Rectangle's top row, which is its refresh button.
    static func spoken(station: Station, fetchedAt: Date?, sign: DelayLevel) -> String {
        "Trains from \(station.name), \(fetchedAt.map { "updated " + CompactTimes.clockWithPeriod($0) } ?? "from the schedule")"
            + "\(sign == .none ? "" : ", \(sign.spoken) at this station"). Refresh."
    }

    /// What the Rectangle says when it has no trains and no message of its own.
    static let noSchedule = "No schedule"
}

