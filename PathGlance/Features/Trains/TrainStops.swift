import Foundation

/// The stops sheet's arithmetic: which train is before and after the one showing.
struct TrainStepper: Equatable {
    /// The list the train came from, in order.
    let trains: [TrainTime]
    let current: TrainTime

    /// A train's page in the sideways scroll: its time.
    static func id(_ train: TrainTime) -> Double { train.time.timeIntervalSince1970 }

    private var index: Int? { trains.firstIndex(of: current) }

    /// The train `offset` places on (-1 the one before, 1 the one after), if there is one.
    func train(by offset: Int) -> TrainTime? {
        guard let index, trains.indices.contains(index + offset) else { return nil }
        return trains[index + offset]
    }

    func canStep(_ offset: Int) -> Bool {
        train(by: offset) != nil
    }

    /// The train a swipe came to rest on, when it is another than the one showing.
    func landed(page: Double?) -> TrainTime? {
        guard let page, page != TrainStepper.id(current) else { return nil }
        return trains.first { TrainStepper.id($0) == page }
    }
}

extension TrainTime {
    /// How far behind the schedule a late train runs, in seconds. Zero unless it is late
    /// enough to say so (`isLate`).
    var lateBy: TimeInterval { TimeInterval(isLate ? delayMinutes * 60 : 0) }

    /// A scheduled train whose time passed more than the board's grace ago. A live train
    /// has not left until PATH's feed stops listing it.
    func hasLeft(now: Date) -> Bool {
        !isLive && time <= now.addingTimeInterval(-BoardPlan.grace)
    }

    /// What the live dot says to VoiceOver.
    var liveLabel: String { isLate ? "Live, running late" : "Live" }
}

enum TrainStops {
    /// "Today · J Sq to 33rd": the day, then where from and to. The time is in the sheet,
    /// between the arrows, since that is what changes from train to train.
    static func title(
        train: TrainTime,
        origin: Station,
        target: Station,
        now: Date
    ) -> String {
        "\(PathFormat.relativeDay(train.time, now: now)) · \(origin.shortName) to \(target.shortName)"
    }

    /// What stands over a train's stops.
    enum Notice: Equatable {
        case late(String)
        case left
    }

    /// A late train says by how much; one that has gone says so; any other says nothing.
    static func notice(train: TrainTime, hasLeft: Bool) -> Notice? {
        if train.isLate {
            return .late(
                "Running \(TrainTime.delayText(train.delayMinutes)) late. Later stops are moved by the same amount."
            )
        }
        return hasLeft ? .left : nil
    }

    /// The schedule's time for a stop a late train reaches at `time`: what is struck
    /// through beside the live time. `nil` for a train on time.
    static func scheduled(_ time: Date, lateBy: TimeInterval) -> Date? {
        lateBy > 0 ? time.addingTimeInterval(-lateBy) : nil
    }

    /// One row of a train's stops, the station it leaves from first.
    struct Row: Identifiable, Equatable {
        let station: Station
        /// When the train is there, late trains already moved.
        let time: Date
        /// The first and the last row are set in heavier type.
        var isEnd = false
        /// The stop is closed or its line suspended (`IssueEffect.status`): a red tag
        /// with the word, and the time struck through.
        var status: IssueEffect.StopStatus?
        /// It comes after a closed stop and the train is not a live one: its time is
        /// the schedule's and is marked so. A train passing a closed stop may reach
        /// the later ones sooner; the app does not make such a time up.
        var isScheduleOnly = false

        var id: Station { station }
    }

    /// The word beside a time that is only the schedule's.
    static let scheduledWord = "Scheduled"

    /// A train's stops as rows, with what the open issues do at each
    /// (`effects`, already those that matter to the trip from `origin` to `target`).
    /// - A stop an issue closes, or every stop when the line is suspended, carries the
    ///   status. The line is the train's own (`line`) when the schedule recorded it,
    ///   else any line that runs from `origin` to `target`.
    /// - The stops after the first **closed** one are schedule-only unless the train is
    ///   live. A suspended line marks every stop, so nothing is "after".
    static func rows(
        origin: Station,
        departs: Date,
        stops: [(station: Station, time: Date)],
        target: Station,
        effects: [IssueEffect],
        isLive: Bool,
        line: ScheduleLine? = nil
    ) -> [Row] {
        let codes = Set(IssueMatcher.lines(from: origin, to: target, of: line))
        var rows = [Row(
            station: origin,
            time: departs,
            isEnd: true,
            status: effects.status(at: origin, on: codes)
        )]
        var passedClosed = rows[0].status == .closed
        for stop in stops {
            let status = effects.status(at: stop.station, on: codes)
            rows.append(
                Row(
                    station: stop.station,
                    time: stop.time,
                    isEnd: stop.station == target,
                    status: status,
                    isScheduleOnly: status == nil && passedClosed && !isLive
                )
            )
            if status == .closed { passedClosed = true }
        }
        return rows
    }

    /// What VoiceOver reads for a row: "Christopher Street, Closed, scheduled 6:12 PM".
    static func spoken(_ row: Row, time: String) -> String {
        if let status = row.status { return "\(row.station.name), \(status.word), scheduled \(time)" }
        return row.isScheduleOnly ? "\(row.station.name), \(time), scheduled" : "\(row.station.name), \(time)"
    }

    /// The menu's line for a stop: adds it to the favorite stops or takes it out.
    static func favoriteAction(
        _ station: Station,
        isFavorite: Bool
    ) -> (title: String, symbol: String) {
        isFavorite ? ("Unfavorite \(station.name)", "star.slash") : ("Favorite \(station.name)", "star")
    }

    /// The menu's line for AM and PM.
    static func periodAction(showsPeriod: Bool) -> String {
        showsPeriod ? "Hide AM and PM" : "Show AM and PM"
    }

    /// Whether a stop's time is drawn as the first and last stops' are, in the primary
    /// color, rather than dimmed: the ends of the trip and the favorite stops on the way
    /// (the owner, 2026-12-10: a favorite stop's time reads as the ends' do).
    static func timeStandsOut(isEnd: Bool, isFavorite: Bool) -> Bool {
        isEnd || isFavorite
    }
}
