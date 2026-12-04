import CoreGraphics
import Foundation

/// How the Trains tab draws its list. Every look shows the same trains with the same
/// information and the same things to tap; they differ in how a row is laid out and what
/// it adds. Adding a look is one case here and one row view (`TrainsLook.row` in
/// `TrainLookRows.swift`); removing one is taking both out.
///
/// What a row shows is worked out once, in `TrainList` (`slots`, `waitText`, the ride and
/// the route on each row), not in the looks.
enum TrainsLook: String, CaseIterable, Identifiable, Sendable {
    /// The list as it has always been: rows on one grey card.
    case standard
    /// The same rows straight on the page, with no card behind them.
    case plain
    /// A rail down the left with a dot for each train.
    case timeline
    /// The departure large, with the minutes left under it and each ride's length.
    case countdown
    /// Small rows, so more trains are on screen at once.
    case compact
    /// A heading for each hour, saying how many trains it has.
    case hourly
    /// A card for each train: its times, then where it goes and how long it takes.
    case cards

    var id: String { rawValue }

    /// The look in the menu.
    var name: String {
        switch self {
        case .standard: return "Default"
        case .plain: return "Plain"
        case .timeline: return "Timeline"
        case .countdown: return "Countdown"
        case .compact: return "Compact"
        case .hourly: return "By hour"
        case .cards: return "Cards"
        }
    }

    /// A few words beside the name.
    var detail: String {
        switch self {
        case .standard: return "as it was"
        case .plain: return "no card"
        case .timeline: return "rail and dots"
        case .countdown: return "big times"
        case .compact: return "more trains"
        case .hourly: return "hour headings"
        case .cards: return "one per train"
        }
    }

    /// The height of every child of the list (a train, a day's heading, a route note),
    /// before the text size scales it. One height for all, as the lazy list needs.
    var rowHeight: CGFloat {
        switch self {
        case .standard, .plain, .timeline, .hourly: return 44
        case .countdown: return 60
        case .compact: return 30
        case .cards: return 72
        }
    }

    /// The trains of each hour stand under a heading of their own.
    var groupsByHour: Bool { self == .hourly }

    /// All the rows lie on one grey card.
    var hasCard: Bool { self != .plain && self != .cards }

    /// From the screen's edge to the rows.
    var margin: CGFloat { self == .plain ? 4 : 16 }

    /// From a row's leading edge to its first time. The timeline keeps room for its rail.
    var leading: CGFloat { self == .timeline ? 34 : 16 }

    /// From a row's last time to its trailing edge.
    var trailing: CGFloat { 16 }

    /// A late train's two times stand side by side, not one over the other: the row has
    /// one line for them.
    var keepsTimesOnOneLine: Bool { self == .compact || self == .cards }

    /// Rows are parted by a hairline.
    var hasDividers: Bool { self != .cards }

    /// The key the choice is kept under.
    static let key = "trainsLook"

    /// The look a stored value stands for: one this build does not know is the default.
    static func stored(_ raw: String?) -> TrainsLook {
        raw.flatMap(TrainsLook.init(rawValue:)) ?? .standard
    }
}
