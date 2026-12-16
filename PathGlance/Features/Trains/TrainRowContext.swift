import Foundation

/// What a look is given to draw one train. Everything a row shows or says is worked out
/// here, once: no look works out a time, a wait or a ride for itself.
struct TrainRowContext {
    let look: TrainsLook
    let train: TrainTime
    /// The arrival at each column's stop after the first, `nil` where the train does not call.
    let cells: [Date?]
    /// Those columns' stops.
    let stops: [Station]
    let origin: Station
    /// The widest a time gets, for sizing the columns.
    let sample: String
    let clock: (Date) -> String
    /// "in 4 min" or "Now", while the train is under an hour away.
    let wait: String?
    /// Minutes to the destination, by the schedule.
    let ride: Int?
    /// Where the train ends: "33rd", "J Sq via Hob".
    let route: String
    /// Its stops were the last opened: the row is marked.
    let isChosen: Bool

    /// How far behind the schedule the train runs, in seconds.
    var delay: TimeInterval { train.lateBy }

    /// The column's name over cell `index`.
    func header(at index: Int) -> String {
        index < stops.count ? stops[index].shortName : ""
    }

    /// The last column is pushed to the right edge.
    func isLast(_ index: Int) -> Bool {
        index == cells.count - 1
    }

    // MARK: Countdown

    /// The schedule's time for `time`, struck through beside a late train's own.
    func scheduled(_ time: Date) -> Date? {
        TrainStops.scheduled(time, lateBy: delay)
    }

    /// Under the large departure, when there is no wait to show and the train is on
    /// time: where it goes. A space keeps the line's height when the route has no name.
    var countdownRoute: String? {
        guard wait == nil, delay <= 0 else { return nil }
        return route.isEmpty ? " " : "To \(route)"
    }

    /// Under an arrival of a train on time: how long the ride there takes.
    func rideNote(to arrival: Date) -> String {
        TrainList.rideText(TrainList.rideMinutes(from: train.time, to: arrival)) ?? " "
    }

    // MARK: Cards

    /// "To 33rd · 22 min ride · +3m late": the card's second line.
    var cardDetail: String {
        var parts: [String] = []
        if !route.isEmpty { parts.append("To \(route)") }
        if let ride = TrainList.rideText(ride) { parts.append("\(ride) ride") }
        if train.isLate { parts.append("\(TrainTime.delayText(train.delayMinutes)) late") }
        return parts.joined(separator: " · ")
    }
}

/// What a train row's long-press menu can ask for.
enum TrainRowAction: Equatable {
    case hideColumn(Station)
    case unfavorite(Station)
    case showHiddenColumns
    case togglePeriod
    case editFavorites
    case report(TrainTime)
}

/// What a train's row is besides its times: how it is marked and what it says.
enum TrainRowWords {
    /// A train that has gone is still there to look at, a little greyed; so is a
    /// scheduled one while the line is suspended or has no live trains.
    static func isDimmed(isPast: Bool, dims: TrainDim, isLive: Bool) -> Bool {
        switch dims {
        case .none: return isPast
        case .scheduled: return isPast || !isLive
        case .all: return true
        }
    }

    /// A train's dot on the Timeline look's rail.
    enum RailMark: Equatable {
        /// The live dot: green, or yellow when late.
        case live(isLate: Bool)
        /// Left already: small and grey.
        case past
        /// Still to come: a ring in the brand color.
        case upcoming
    }

    static func railMark(train: TrainTime, isPast: Bool) -> RailMark {
        if train.isLive { return .live(isLate: train.isLate) }
        return isPast ? .past : .upcoming
    }

    /// What VoiceOver says for a row: when it leaves or left, whether the time is live
    /// and late, then each stop it calls at with its arrival.
    static func spoken(
        _ train: TrainTime,
        columns: [Station],
        cells: [Date?],
        isPast: Bool
    ) -> String {
        var parts = [(isPast ? "Departed " : "Departs ") + CompactTimes.clockWithPeriod(train.time)
                     + (train.isLive ? (train.isLate ? ", live, \(train.delayMinutes) minutes late" : ", live") : "")]
        for (stop, arrival) in zip(columns, cells) {
            if let arrival { parts.append("\(stop.name) \(CompactTimes.clockWithPeriod(arrival))") }
        }
        return parts.joined(separator: ", ")
    }

    /// "From here: to 33rd via Hob", and the same for VoiceOver.
    static func routeNote(_ name: String) -> (text: String, spoken: String) {
        ("From here: to \(name)", "From here, trains run to \(name)")
    }

    /// The email that reports a wrong time: its subject and the lines that say which
    /// train it is about.
    static func report(
        train: TrainTime,
        origin: Station,
        target: Station,
        feedVersion: String?
    ) -> (subject: String, details: [String]) {
        let when = "\(PathFormat.dayWithYear(train.time)) \(CompactTimes.clockWithPeriod(train.time))"
        return ("\(AppInfo.name): wrong time, \(origin.name) to \(target.name)",
                ["Train: \(when) from \(origin.name) to \(target.name)\(train.isLive ? " (live time)" : "")",
                 "Schedule: \(feedVersion ?? "unknown")"])
    }
}

/// Which of a list's trains are greyed beyond the ones that have left.
enum TrainDim: Equatable, Sendable {
    case none
    /// The line is suspended or quiet: the scheduled trains are not to be counted on.
    /// A live train is running, whatever the line says.
    case scheduled
    /// The station they leave from is closed: no train stops here for the rider, the
    /// live ones included (the owner, 2026-12-11).
    case all
}
