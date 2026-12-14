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
    /// **The default since 2026-12-13**, named "Default" (the owner: "make Plain the default
    /// look"): the rows straight on the page, with no card behind them. "Plain" until then.
    case plain
    /// The rows on grey cards, a card a day, named "Grouped": the list as it was until
    /// 2026-12-13, when it was "Default". Stored as "standard", its word since 2026-12-04,
    /// so a rider who chose it keeps it.
    case grouped = "standard"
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

    /// The look of a new install, of a rider who never chose one, and of Restore defaults.
    static let defaultLook = TrainsLook.plain

    /// The look in the menu.
    var name: String {
        switch self {
        case .plain: return "Default"
        case .grouped: return "Grouped"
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
        case .plain: return "no card"
        case .grouped: return "a card a day"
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
        case .plain, .grouped, .timeline, .hourly: return 44
        case .countdown: return 60
        case .compact: return 30
        case .cards: return 72
        }
    }

    /// The trains of each hour stand under a heading of their own.
    var groupsByHour: Bool { self == .hourly }

    /// The rows lie on grey cards.
    var hasCard: Bool { self != .plain && self != .cards }

    /// Where a new date starts the card ends, and the next day's starts after its heading,
    /// so the new date reads as a new section and not a line inside one card (the owner,
    /// 2026-12-13: "if it's a new date (for … Timeline, Countdown, Compact, and By Hour),
    /// end the section so it is obvious that it is a new date"). Every look with a card;
    /// the default keeps its divider, and Cards are a card each already.
    var endsSectionAtNewDay: Bool { hasCard }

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

    /// The look a stored value stands for: nothing stored, or one this build does not
    /// know, is the default. "standard" is Grouped (chosen when it was the default).
    static func stored(_ raw: String?) -> TrainsLook {
        raw.flatMap(TrainsLook.init(rawValue:)) ?? defaultLook
    }

    /// Which of a list's children carry the ends of a card where a new date starts
    /// (`endsSectionAtNewDay`): the child just before a day's heading ends a card, the one
    /// just after starts one. `kinds` says, in order, whether each child is a day's
    /// heading. Empty for a look that keeps one card.
    func sectionEdges(isDayHeading kinds: [Bool]) -> (ends: Set<Int>, starts: Set<Int>) {
        guard endsSectionAtNewDay else { return ([], []) }
        var ends = Set<Int>(), starts = Set<Int>()
        for (index, isDay) in kinds.enumerated() where isDay {
            if index > 0, !kinds[index - 1] { ends.insert(index - 1) }
            if index + 1 < kinds.count, !kinds[index + 1] { starts.insert(index + 1) }
        }
        return (ends, starts)
    }
}
