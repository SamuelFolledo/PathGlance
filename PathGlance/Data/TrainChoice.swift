import CoreGraphics
import Foundation

/// The train whose stops were opened last: its row stays marked in the list, and follows
/// the stops sheet as its arrows step from train to train.
struct TrainChoice: Equatable, Sendable {
    var origin: Station
    var target: Station
    /// Which train it is (`TrainChoice.key`): the time the schedule gives it, in seconds
    /// since 1970.
    var id: Double

    /// What tells one train of a list from the others for as long as it is listed: the
    /// time the schedule gives it. A live train's own time moves with every look at
    /// PATH's feed, and a mark kept by that would be lost a minute after it was made
    /// (seen 2026-12-04, in a UI test that opened a live train).
    static func key(_ train: TrainTime) -> Double {
        (train.scheduled ?? train.time).timeIntervalSince1970
    }

    init(origin: Station, target: Station, id: Double) {
        self.origin = origin
        self.target = target
        self.id = id
    }

    init(origin: Station, target: Station, train: TrainTime) {
        self.init(origin: origin, target: target, id: TrainChoice.key(train))
    }

    /// Everything that can change which train is marked.
    enum Event: Equatable, Sendable {
        /// A row was tapped: its stops open.
        case opened(TrainTime, origin: Station, target: Station)
        /// The sheet's arrows, or a swipe in it, went to another train of the same list.
        case stepped(TrainTime)
        /// The sheet was closed. The train it showed last stays marked.
        case closed
        /// The destination tab on screen is now this one.
        case destination(Station?)
        /// The station the trains leave from is now this one.
        case station(Station)
        /// A day was picked in the calendar.
        case wentToDate
        /// "Back to now".
        case backToNow
    }

    /// Which train is marked after `event`. The mark stays until another train is
    /// tapped, or the list it is in is left behind: another destination, another
    /// station, a jump to a date or back to now. Closing the sheet and plain scrolling
    /// leave it.
    static func after(_ event: Event, current: TrainChoice?) -> TrainChoice? {
        switch event {
        case .opened(let train, let origin, let target):
            return TrainChoice(origin: origin, target: target, train: train)
        case .stepped(let train):
            guard var current else { return nil }
            current.id = TrainChoice.key(train)
            return current
        case .closed:
            return current
        case .destination(let target):
            return current?.target == target ? current : nil
        case .station(let origin):
            return current?.origin == origin ? current : nil
        case .wentToDate, .backToNow:
            return nil
        }
    }

    /// The train to mark in the list from `origin` to `target` (by its `key`), if the
    /// marked train is in it.
    func row(origin: Station, target: Station) -> Double? {
        self.origin == origin && self.target == target ? id : nil
    }
}

/// What of a train list is on screen: where it is scrolled to and what lies over it.
/// Every child of the list is the same height, so a row's place follows from its number.
struct ListWindow: Equatable, Sendable {
    /// How far the list is scrolled: its content offset. At rest at the very top this
    /// is minus `topInset`.
    var offset: CGFloat = 0
    /// The list's whole height on screen, what lies over it included. (A scroll view
    /// reports its size less its insets; `TrainRows` adds them back.)
    var height: CGFloat = 0
    /// What the tab's header and the pinned column names cover at the top.
    var topInset: CGFloat = 0
    /// What the scroll view keeps clear at the bottom: its bottom inset. The Trains
    /// lists run on under the tab bar, so for them this is zero.
    var bottomInset: CGFloat = 0
    /// What lies over the bottom of the list without being an inset of it: the tab bar,
    /// where the list runs on under it. Not part of how far the list can scroll, only
    /// of what can be seen (`BackToTop`).
    var bottomCover: CGFloat = 0
}
