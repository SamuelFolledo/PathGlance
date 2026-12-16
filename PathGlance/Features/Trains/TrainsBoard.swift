import Foundation

/// What the Trains tab decides before it draws anything: which destination is showing,
/// what stands under each tab, and
/// what the line says beyond its times. Plain values in and out; `TrainsView` only draws
/// the answers.
enum TrainsBoard {
    /// What makes the sideways pager of lists the one it is: the station the trains
    /// leave from, and nothing else. A change of station makes a new pager (standing on
    /// the page its tabs underline); another destination, date, look or issue never does.
    static func pagerID(origin: Station) -> Station { origin }

    /// The destination whose list shows: the one last chosen while it is still offered,
    /// otherwise the first.
    static func selected(_ chosen: Station?, in destinations: [Station]) -> Station? {
        if let chosen, destinations.contains(chosen) { return chosen }
        return destinations.first
    }

    /// How a tab's wait is colored.
    enum WaitTone: Equatable {
        /// No train to count down to.
        case none
        case onTime
        case late
        /// PATH has the line suspended: there is no wait to offer.
        case suspended
    }

    /// The line under a destination's name on its tab: the wait for its next train, or
    /// "Suspended" when the line's `status` (the one the banner over its list is made
    /// from, `status(of:origin:arrivals:issues:quiet:now:)`) says PATH has suspended it.
    /// "No live trains" is the app's guess and keeps the schedule's wait.
    ///
    /// A station PATH has closed at either end of the trip reads "Closed" the same way
    /// (`closure`, from `closure(origin:target:issues:)`): no train stops there for
    /// this rider, whatever the schedule lists.
    static func tabWait(
        next: TrainTime?,
        now: Date,
        status: LineStatus? = nil,
        closure: IssueEffect.Answer = .nothing
    ) -> (text: String, tone: WaitTone) {
        if status == .suspended { return (LineStatus.suspendedText, .suspended) }
        if closure == .originClosed || closure == .destinationClosed, let word = closure.statusWord { return (word, .suspended) }
        guard let next else { return ("No trains", .none) }
        return (TrainList.waitText(until: next.time, now: now), next.isLate ? .late : .onTime)
    }

    /// The next train to each destination, live where the feed has it. `overrides` is
    /// what has been learned about today's day type since the app came to the front.
    static func nextTrains(
        station: Station,
        targets: [Station],
        schedule: ScheduleData,
        overrides: [Int: Int],
        arrivals: [RealtimeArrival],
        usesRealtime: Bool,
        now: Date
    ) -> [Station: TrainTime] {
        var schedule = schedule
        schedule.dayOverrides = overrides
        var plan = BoardPlan(
            station: station,
            targets: targets,
            schedule: schedule,
            now: now,
            limit: 1
        )
        if usesRealtime { plan.apply(realtime: arrivals, now: now) }
        var next: [Station: TrainTime] = [:]
        for group in plan.groups {
            next[group.target] = group.trains.first
        }
        return next
    }

    /// A live train counts for a line's status until this long after it was due.
    static let liveGrace: TimeInterval = 30

    /// What the line to `target` says beyond its times: PATH has it suspended and no
    /// live train says otherwise, or the live feed has nothing for it. `issues` are the
    /// open, unmuted ones that name the station or the line.
    static func status(
        of target: Station?,
        origin: Station,
        arrivals: [RealtimeArrival],
        issues: [Issue],
        quiet: Set<Station>,
        now: Date
    ) -> LineStatus? {
        guard let target else { return nil }
        let hasLive = arrivals.contains {
            $0.station == origin && $0.arrival > now.addingTimeInterval(-liveGrace) && RealtimeFeed.serves(headSign: $0.headSign, from: origin, to: target)
        }
        let suspended = issues.map(IssueEffect.init).answer(
            from: origin,
            to: target
        ) == .lineSuspended
        if suspended, !hasLive { return .suspended }
        return quiet.contains(target) ? .noLive : nil
    }

    /// What PATH's open issues mean for the trip from `origin` to `target`, the
    /// heaviest of them (`IssueEffect.Answer`). `issues` are the open, unmuted ones.
    static func answer(origin: Station, target: Station?, issues: [Issue]) -> IssueEffect.Answer {
        guard let target else { return .nothing }
        return issues.map(IssueEffect.init).answer(from: origin, to: target)
    }

    /// Which of the trains listed to `target` are greyed: every one, live trains
    /// included, when the station they leave from is closed; the scheduled ones when
    /// the line is suspended or quiet (`status`); none otherwise.
    static func dimsTrains(status: LineStatus?, answer: IssueEffect.Answer) -> TrainDim {
        if answer == .originClosed { return .all }
        return status != nil || answer.dimsTrains ? .scheduled : .none
    }

    /// The issue behind a line's "Suspended": the open suspension that names the line
    /// from `origin` to `target`, the one PATH spoke about last when there are several.
    /// `issues` are the open, unmuted ones that name the station or the line.
    static func suspension(origin: Station, target: Station, issues: [Issue]) -> Issue? {
        issues.filter { IssueEffect($0).answer(from: origin, to: target) == .lineSuspended }
            .max { ($0.updates.last?.date ?? $0.startedAt) < ($1.updates.last?.date ?? $1.startedAt) }
    }

    /// A look at PATH's feeds may teach the app which schedule today runs: only one just
    /// made, with trains in it.
    static func learnsDayType(from look: SharedFeed.Look?) -> Bool {
        guard let look else { return false }
        return look.isFresh && !look.arrivals.isEmpty
    }

    /// Only a look the live feed answered says anything about a line being quiet.
    static func saysQuiet(_ look: SharedFeed.Look?) -> Bool {
        guard let look else { return false }
        return !look.liveMissing && !look.arrivals.isEmpty
    }
}
