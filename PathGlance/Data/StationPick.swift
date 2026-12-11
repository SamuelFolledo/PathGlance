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

    /// Something that happens to the Trains view while a pick waits. Each is reported by
    /// whoever causes it (the tab bar, a cover, the app's life cycle); none is guessed
    /// from a view appearing or disappearing.
    enum Event: Equatable, CaseIterable, Sendable {
        /// Another of the app's main tabs came forward.
        case anotherTab
        /// Another view took the whole screen from the Trains view.
        case fullScreenCover
        /// A sheet rose over it: a train's stops, an issue, Settings.
        case sheet
        /// An alert or a guide's question stood over it.
        case alert
        /// A menu opened over it, the station menu itself among them.
        case menu
        /// Another destination's list was turned to (33rd, WTC, NWK).
        case destination
        /// The app went to the background and came back.
        case background
        /// The app was closed and opened again.
        case relaunch
    }

    /// Whether the Trains view has truly gone away, so a pick that was not saved is
    /// let go and the last saved station shows when it is back (the owner,
    /// 2026-12-11). Another main tab or a view over the whole screen is going away,
    /// and a relaunch starts from what is stored. Whatever only lies over the Trains
    /// view, or turns its lists, or sends the app to the background, is not.
    static func leaves(_ event: Event) -> Bool {
        switch event {
        case .anotherTab, .fullScreenCover, .relaunch: return true
        case .sheet, .alert, .menu, .destination, .background: return false
        }
    }

    /// The pick still waiting after `event`.
    static func draft(_ draft: StationDraft?, after event: Event) -> StationDraft? {
        leaves(event) ? nil : draft
    }

    /// Cancel and Save are offered while a pick waits.
    static func showsButtons(draft: StationDraft?) -> Bool { draft != nil }
}
