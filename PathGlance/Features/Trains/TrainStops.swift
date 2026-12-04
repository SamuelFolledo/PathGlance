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
    static func title(train: TrainTime, origin: Station, target: Station, now: Date) -> String {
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
            return .late("Running \(TrainTime.delayText(train.delayMinutes)) late. Later stops are moved by the same amount.")
        }
        return hasLeft ? .left : nil
    }

    /// The schedule's time for a stop a late train reaches at `time`: what is struck
    /// through beside the live time. `nil` for a train on time.
    static func scheduled(_ time: Date, lateBy: TimeInterval) -> Date? {
        lateBy > 0 ? time.addingTimeInterval(-lateBy) : nil
    }

    /// The menu's line for a stop: adds it to the favorite stops or takes it out.
    static func favoriteAction(_ station: Station, isFavorite: Bool) -> (title: String, symbol: String) {
        isFavorite ? ("Unfavorite \(station.name)", "star.slash") : ("Favorite \(station.name)", "star")
    }

    /// The menu's line for AM and PM.
    static func periodAction(showsPeriod: Bool) -> String {
        showsPeriod ? "Hide AM and PM" : "Show AM and PM"
    }
}
