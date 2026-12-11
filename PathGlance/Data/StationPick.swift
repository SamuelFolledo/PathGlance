import Foundation

/// A station picked by hand and not saved yet. With location on, a pick shows in the
/// app at once and waits for Save before it is stored and reaches the widgets.
struct StationDraft: Equatable, Sendable {
    /// The station picked; `nil` is "the nearest to you".
    var station: Station?
}

/// What picking the "from" station does (the owner, 2026-12-11).
///
/// - **Without location access** nothing changes from before: the pick is stored at
///   once, and the widgets follow.
/// - **With location access** a pick is a draft: the app shows it at once, the stored
///   station (and so the widgets) stays as it was, and Cancel and Save slide up above
///   the tab bar. Save stores the pick; Cancel goes back to the stored station, or the
///   nearest when none is stored. A draft lives while the app lives.
enum StationPick {
    /// What a pick turns into.
    enum Outcome: Equatable {
        /// Stored at once.
        case save(Station?)
        /// Held as a draft; `nil` when the pick is the stored station itself, which
        /// leaves nothing to save.
        case draft(StationDraft?)
    }

    static func outcome(picking station: Station?, saved: Station?, hasLocation: Bool) -> Outcome {
        guard hasLocation else { return .save(station) }
        return .draft(station == saved ? nil : StationDraft(station: station))
    }

    /// The station picked by hand as the app shows it: the draft's when there is one,
    /// else the stored one. `nil` follows the nearest.
    static func shown(saved: Station?, draft: StationDraft?) -> Station? {
        draft.map(\.station) ?? saved
    }

    /// Cancel and Save are offered while a pick waits.
    static func showsButtons(draft: StationDraft?) -> Bool { draft != nil }
}
