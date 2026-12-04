import CoreGraphics
import Foundation

/// What the Trains header shows for the list on screen.
struct TrainListHeader: Equatable {
    /// "Today · Sun, Nov 22"
    var title: String
    /// Scrolled on past the next train: the station title makes way for the date.
    var isAhead: Bool
    /// `yyyymmdd` of that day.
    var day: Int
    /// A holiday or learned-timetable warning about it, shown as a banner.
    var note: String?
}

extension TrainListHeader {
    /// The header before any list has reported: the day the lists stand at.
    static func resting(anchor: Date, now: Date) -> TrainListHeader {
        TrainListHeader(title: TrainList.dayTitle(anchor, now: now), isAhead: false, day: PathTime.ymd(of: anchor))
    }
}

/// Where a train list stands: what its header says, and where it goes when its rows are
/// rebuilt or the marked train has to come into view.
extension TrainList {
    /// What the tab's header should show while the row `top` leads this list.
    func header(top: Double?, now: Date) -> TrainListHeader? {
        guard let day = day(containing: top) else { return nil }
        return TrainListHeader(title: day.title, isAhead: isAhead(top: top, now: now), day: day.id, note: day.note)
    }

    /// The time a rebuilt list has to be moved to, or `nil` when it stays where it is.
    ///
    /// Live times arriving change which rows there are. The first list goes to where the
    /// other lists stand (`anchor`). A list resting at the present stays at the present,
    /// and one whose top row has gone takes the row that stands where it was; otherwise
    /// the next train could end up above the top of the list and the header would say it
    /// had been scrolled past. By the hour, an hour's heading can lead the list, and
    /// that is no missing row.
    static func move(from old: TrainList?, to built: TrainList, top: Double?, anchor: Date, now: Date, byHour: Bool) -> Date? {
        guard let old else { return anchor }
        if old.rowID(for: now) == top {
            return built.rowID(for: now) != top ? now : nil
        }
        if let top, !built.hasRow(top), !(byHour && built.hasSlot(top, byHour: true)) {
            return Date(timeIntervalSince1970: top)
        }
        return nil
    }

    /// The child to put at the top so that the marked train comes into view, or `nil`
    /// when it is in view already or not in this list (`ListWindow.reveal`).
    func reveal(chosen: Double?, byHour: Bool, window: ListWindow, rowHeight: CGFloat) -> Double? {
        guard let chosen else { return nil }
        let slots = slots(byHour: byHour)
        guard let index = slots.firstIndex(where: { slot in
            if case .train(let train, _, _, _) = slot.kind { return TrainChoice.key(train) == chosen }
            return false
        }),
              let top = window.reveal(index: index, rowHeight: rowHeight), slots.indices.contains(top) else { return nil }
        return slots[top].id
    }
}

extension TrainsLook {
    /// Every child of the list is this high at the text size in use: `scale` is how much
    /// the size scales a row, in hundredths.
    func rowHeight(scale: CGFloat) -> CGFloat {
        (rowHeight * scale / 100).rounded()
    }
}
