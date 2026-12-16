import CoreGraphics
import Foundation

/// Which columns of a train list show: the departure column plus as many arrival columns
/// as fit, always keeping the destination (the last one). A hidden destination column is
/// simply not drawn; hidden favorites are already left out of the list's columns.
struct ColumnFit: Equatable {
    /// The destination's column was hidden with a tap on its name.
    let hidesTarget: Bool
    /// The arrival columns not hidden, the destination last.
    let visible: [Station]
    /// Leading columns left out because they do not fit.
    let skipped: Int

    /// `width` is the page's; `margin`, `leading` and `trailing` the look's; `columnWidth`
    /// one column at the text size in use.
    init(
        columns: [Station],
        hidesTarget: Bool,
        width: CGFloat,
        margin: CGFloat,
        leading: CGFloat,
        trailing: CGFloat,
        columnWidth: CGFloat
    ) {
        self.hidesTarget = hidesTarget
        visible = ColumnFit.visible(columns, hidesTarget: hidesTarget)
        // The page is the screen's width: a margin each side, then the card's own.
        let fit = max(1, Int((width - 2 * margin - leading - trailing) / columnWidth) - 1)
        skipped = max(0, visible.count - fit)
    }

    init(
        columns: [Station],
        hidesTarget: Bool,
        width: CGFloat,
        look: TrainsLook,
        columnWidth: CGFloat
    ) {
        self.init(
            columns: columns,
            hidesTarget: hidesTarget,
            width: width,
            margin: look.margin,
            leading: look.leading,
            trailing: look.trailing,
            columnWidth: columnWidth
        )
    }

    /// The columns drawn, after the departure column.
    var shown: [Station] { Array(visible.dropFirst(skipped)) }

    /// A tap on a column's name may hide it: not when that would leave your station's
    /// column on its own.
    var canHide: Bool { AppModel.canHideColumn(visible: visible.count) }

    static func visible<Value>(_ columns: [Value], hidesTarget: Bool) -> [Value] {
        hidesTarget ? Array(columns.dropLast()) : columns
    }

    /// One row's cells (or the columns' stops) cut down to the columns drawn.
    static func shown<Value>(_ all: [Value], hidesTarget: Bool, skipped: Int) -> [Value] {
        Array(visible(all, hidesTarget: hidesTarget).dropFirst(skipped))
    }

    /// Whether one more column can be hidden from a list of `columns`.
    static func canHide(columns: Int, hidesTarget: Bool) -> Bool {
        AppModel.canHideColumn(visible: columns - (hidesTarget ? 1 : 0))
    }
}

extension TrainList {
    /// "10:00 PM", or "10:00" without the period: no time is wider. It sizes the columns.
    static func sampleTime(showsPeriod: Bool) -> String {
        // 10:00 PM in New York.
        let late = Date(timeIntervalSinceReferenceDate: 3 * 60 * 60)
        return showsPeriod ? CompactTimes.clockWithPeriod(late) : CompactTimes.clock(late)
    }

    /// Columns hidden with a tap on their name that this list would otherwise show.
    static func hiddenColumns(
        schedule: ScheduleData?,
        origin: Station,
        target: Station,
        favorites: [Station],
        hidden: Set<Station>
    ) -> [Station] {
        guard !hidden.isEmpty, let schedule else { return [] }
        return columns(
            schedule: schedule,
            origin: origin,
            target: target,
            favorites: favorites
        ).filter(hidden.contains)
    }

    /// The stops the long-press menu offers to hide or unfavorite: every column but the
    /// destination's.
    static func menuColumns(_ columns: [Station], target: Station) -> [Station] {
        columns.filter { $0 != target }
    }
}
