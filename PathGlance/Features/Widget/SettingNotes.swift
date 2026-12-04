import Foundation

/// The grey note under a setting's name when the widget shows less than the setting
/// says, or when the setting has nothing to change as the others stand.
///
/// Every preset of a shape shows the same rows with the same ranges (the owner,
/// 2026-12-03): a preset is only a saved set of values. So a row is never taken away or
/// narrowed because of another setting. It keeps what the user chose, the widget shows
/// what fits, and the note here says why.
enum SettingNotes {
    static let clockOnly = "Used with clock times."
    static let minutesOnly = "Used with minutes left."
    static let unitsOff = "Used while Show min and hr is on."
    static let periodOff = "Used while Show AM and PM is on."
    static let twoLinesHide = "Not shown with two lines: there is no room beside a line's name."

    /// Under an option that belongs to clock times (`true`) or to minutes left (`false`).
    static func timeFormat(needsClock: Bool, countsMinutes: Bool) -> String? {
        needsClock == countsMinutes ? (needsClock ? clockOnly : minutesOnly) : nil
    }

    /// Under "hr min" and "h m".
    static func unitStyle(countsMinutes: Bool, showsUnits: Bool) -> String? {
        countsMinutes ? (showsUnits ? nil : unitsOff) : minutesOnly
    }

    // MARK: Rectangle

    /// Under the Rectangle's "Number of lines to show": why fewer are drawn than set.
    static func lines(_ style: WidgetStyle) -> String {
        switch style.linesLimit {
        case .station: return "Showing \(style.lineCount): the station takes a row."
        case .size: return "Showing \(style.lineCount): Extra large text has room for \(style.mostLinesNow) rows."
        case nil: return "Each on its own row, in the order under Lines preferred."
        }
    }

    /// Under "Fill the room with more trains": which rows it fills as things stand.
    static func fill(_ style: WidgetStyle) -> String {
        style.lineCount == 1
            ? "Your one line carries on over the \(style.fillRows) rows there are."
            : "Used where your station has fewer than \(style.lineCount) lines: the first carries on over the free rows."
    }

    /// Under the Rectangle's "Number of trains to show".
    static func trains(_ style: WidgetStyle) -> String {
        style.fillsOneLine ? "In all, over the rows the one line fills. Fewer show when fewer fit."
                           : "On each line. Fewer show when fewer fit."
    }

    /// Under "Show AM and PM after every time".
    static func periodOnEvery(_ style: WidgetStyle) -> String? {
        style.showsMinutes ? clockOnly : (style.showsPeriod ? nil : periodOff)
    }

    // MARK: Round

    /// Under Round's "Number of lines to show": why one is drawn although two are set.
    static func lines(_ look: RoundLook) -> String {
        switch look.linesLimit {
        case .station: return "Showing 1: the station takes a row."
        case .arrival: return "Showing 1: the arrival takes a row."
        case .ride: return "Showing 1: the ride takes a row."
        case nil: return "The circle holds two at most."
        }
    }

    /// Under Round's "Number of trains to show".
    static func trains(_ look: RoundLook) -> String {
        switch look.trainsLimit {
        case .twoLines: return "Showing 1 on each line: two lines leave room for one."
        case .arrival: return "Showing 1: the arrival follows one train."
        case nil: return "The circle holds two at most."
        }
    }

    static func period(_ look: RoundLook) -> String? {
        look.showsMinutes ? clockOnly : (look.lineCount == 2 ? twoLinesHide : nil)
    }

    static func arrival(_ look: RoundLook) -> String? {
        look.showsMinutes ? clockOnly : nil
    }

    static func unitStyle(_ look: RoundLook) -> String? {
        unitStyle(countsMinutes: look.showsMinutes, showsUnits: look.showsUnit)
            ?? (look.lineCount == 2 ? "Two lines always write one letter: 4m." : nil)
    }

    static func ride(_ look: RoundLook) -> String? {
        if !look.showsMinutes { return minutesOnly }
        if look.showsFrom { return "Not shown while the station is shown: the line takes that row." }
        if look.lineBelow { return "Not shown while the line is under the number." }
        return look.trains == 2 ? "Not shown with two trains." : nil
    }

    static func lineBelow(_ look: RoundLook) -> String? {
        if look.showsFrom { return "The station already puts the line under the number." }
        if look.drawsArrival { return "Not used while the arrival is shown." }
        return look.lineCount == 2 ? "Not used with two lines." : nil
    }

    // MARK: Inline

    /// Under Inline's "Number of lines to show". `stationLines` is how many lines the
    /// station has trains on now; `bothFit` whether the two-line form fits the preview.
    static func lines(_ look: InlineLook, stationLines: Int, bothFit: Bool) -> String {
        guard look.showsTwoLines else { return "Two reads 33rd 4m · WTC 7m, when both fit." }
        if stationLines < 2 { return "Showing 1: your station has one line now." }
        if !bothFit { return look.showsFrom ? "Showing 1: with the station there is no room for both." : "Showing 1: there is no room for both." }
        return "The line you follow first, then your station's other line."
    }

    /// Under Inline's "Number of trains to show" while two lines are drawn.
    static let inlineTrainsWithTwoLines = "Showing 1 on each line: two lines leave room for one."
    static let inlineTwoLinesHide = "Not shown with two lines."

    /// Under an Inline option of one time format while two lines may be drawn.
    static func inline(needsClock: Bool, look: InlineLook, showsBoth: Bool) -> String? {
        timeFormat(needsClock: needsClock, countsMinutes: look.showsMinutes) ?? (showsBoth ? inlineTwoLinesHide : nil)
    }
}
