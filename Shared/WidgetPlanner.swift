import Foundation

/// What every widget draws from: the trains from one station with live times and issues
/// applied. It is here, not in the widget target, so it can be tested.
enum WidgetPlanner {
    /// A location fix, as much of it as choosing a station needs.
    struct Fix {
        var latitude: Double
        var longitude: Double
        var timestamp: Date
    }

    /// The station a widget starts from: the one picked by hand first, then whichever is
    /// newer of the widget's own location fix and the station the app last saved, then
    /// Journal Square.
    static func station(manual: Station?, saved: Station?, savedAt: Date?, fix: Fix?) -> Station {
        if let manual { return manual }
        if let fix, fix.timestamp > (savedAt ?? .distantPast) {
            return Station.nearest(latitude: fix.latitude, longitude: fix.longitude)
        }
        return saved ?? .journalSquare
    }

    /// Fetches live times and issues, then builds the plan. `nil` until the app has
    /// downloaded a schedule.
    static func plan(now: Date, style: WidgetStyle, station: Station) async -> BoardPlan? {
        guard let schedule = SharedStore.loadSchedule(now: now) else { return nil }
        let useRealtime = SharedStore.useRealtime
        async let alertFetch = PathAlertFeed.fetch()
        let arrivals = useRealtime ? await RealtimeFeed.fetch() : []
        let alerts = await alertFetch
        return plan(now: now, style: style, station: station, schedule: schedule, arrivals: arrivals, alerts: alerts, usesRealtime: useRealtime)
    }

    /// The same with the answers in hand. It writes what it learns: which schedule today
    /// is running, and the issue log.
    static func plan(now: Date, style: WidgetStyle, station: Station, schedule: ScheduleData,
                     arrivals: [RealtimeArrival], alerts: [PathAlert]?, usesRealtime: Bool = true) -> BoardPlan {
        var schedule = schedule
        // Learn which schedule today is running before the board is built from it.
        if !arrivals.isEmpty {
            var dayTypes = DayTypeLog.load()
            dayTypes.record(arrivals: arrivals, schedule: schedule, now: now)
            dayTypes.save()
            schedule.dayOverrides = dayTypes.overrides(around: now)
        }

        let targets = BoardRules.widgetTargets(from: station, hidden: SharedStore.hiddenTargets, order: SharedStore.lineOrder,
                                               schedule: schedule, count: style.lineCount)
        var plan = BoardPlan(station: station, targets: targets, schedule: schedule, now: now)
        plan.style = style
        plan.apply(realtime: arrivals, now: now)

        var issues = IssueLog.load()
        if let alerts {
            issues.merge(alerts: alerts, now: now)
        }
        if usesRealtime, !arrivals.isEmpty {
            let late = plan.groups
                .filter { $0.delay == .major }
                .map { (origin: station, target: $0.target, minutes: $0.delayMinutes) }
            issues.noteDetectedDelays(late, at: station, now: now)
        }
        issues.save()
        plan.apply(issues: issues.active, muted: SharedStore.mutedKinds)
        return plan
    }
}
