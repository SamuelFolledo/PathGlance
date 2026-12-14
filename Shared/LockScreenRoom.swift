import CoreGraphics
import Foundation

/// How much room a lock screen widget really has on a phone: its **slot**, which Apple
/// publishes, and the **room** inside the slot that the widget's own view is laid out
/// in, which Apple does not.
///
/// - **The slot** is Apple's table (Human Interface Guidelines, Widgets, Specifications,
///   "iOS dimensions", read 2026-12-11), by the screen's size in points held upright. A
///   screen the table does not list takes the row of the nearest width.
/// - **The room** is the slot less the margin iOS keeps inside it. Apple gives no number
///   for accessory widgets ("widgets use smaller margins ... on the Lock Screen"; the
///   margins "depend on the context" and are read at run time). So, in order:
///   1. what **the widget itself measured** on this phone the last time it was drawn
///      (`MeasuredRoom`, noted by the widget and handed over through the App Group);
///   2. failing that, **the slot less the margins iOS keeps inside it**, as the widget
///      measured them on the owner's iPhone 17 Pro Max (440 × 956, 2026-12-14): the
///      Rectangle's 172 by 76 slot gave its view 158 by 60, 7 points at each side and 8
///      above and below, and the Round's 76-point slot a 60-point circle, 8 at every side
///      (`margins`, `circleMargin`). They are the system's content margins, not ours: the
///      widget's view (`BoardView`, `RoundView`) lays its note of the room (`RoomNote`)
///      at its root with no padding or frame of its own, and does not turn the system's
///      margins off (`contentMarginsDisabled`). The same margins on other phones are an
///      assumption nobody has measured. (Until 2026-12-14 the fallback was the slot's
///      share from a photo, 156 of 172 by 60 of 76.)
enum LockScreenRoom {
    /// One row of Apple's table: a screen in points, upright, and its two slots.
    struct Row: Equatable {
        var screen: CGSize
        var rectangle: CGSize
        var circle: CGFloat
    }

    /// Apple's published sizes for iPhone, widest first. 320 by 568 has no lock screen widgets.
    static let table: [Row] = [
        Row(screen: CGSize(width: 430, height: 932), rectangle: CGSize(width: 172, height: 76), circle: 76),
        Row(screen: CGSize(width: 428, height: 926), rectangle: CGSize(width: 172, height: 76), circle: 76),
        Row(screen: CGSize(width: 414, height: 896), rectangle: CGSize(width: 160, height: 72), circle: 76),
        Row(screen: CGSize(width: 414, height: 736), rectangle: CGSize(width: 170, height: 76), circle: 76),
        Row(screen: CGSize(width: 393, height: 852), rectangle: CGSize(width: 160, height: 72), circle: 72),
        Row(screen: CGSize(width: 390, height: 844), rectangle: CGSize(width: 160, height: 72), circle: 72),
        Row(screen: CGSize(width: 375, height: 812), rectangle: CGSize(width: 157, height: 72), circle: 72),
        Row(screen: CGSize(width: 375, height: 667), rectangle: CGSize(width: 153, height: 68), circle: 68),
        Row(screen: CGSize(width: 360, height: 780), rectangle: CGSize(width: 157, height: 72), circle: 72),
    ]

    /// The table's row for a screen: the same size when it is listed; otherwise the
    /// nearest width, and among rows of that width the nearest height. A screen wider
    /// than any listed takes the widest row (the owner's 440-point phone measured the
    /// 430 row's 172 by 76). `height` nil is a phone of today's tall shape.
    static func row(width: CGFloat, height: CGFloat? = nil) -> Row {
        let tall = height ?? width * 2.17
        return table.min { first, second in
            let a = (abs(first.screen.width - width), abs(first.screen.height - tall))
            let b = (abs(second.screen.width - width), abs(second.screen.height - tall))
            return a < b
        } ?? table[0]
    }

    /// The margins iOS keeps inside a Rectangle's slot, both sides together: 14 across, 16
    /// down (measured on a 440 × 956 phone, 2026-12-14: 158 × 60 in 172 × 76).
    static let margins = CGSize(width: 14, height: 16)

    /// The room assumed inside `slot`: the slot less the system's margins.
    static func assumedRoom(slot: CGSize) -> CGSize {
        CGSize(width: max(slot.width - margins.width, 0), height: max(slot.height - margins.height, 0))
    }

    /// The room the Rectangle widget's view is laid out in.
    static func rectangleRoom(width: CGFloat, height: CGFloat? = nil, measured: MeasuredRoom? = nil) -> CGSize {
        let slot = row(width: width, height: height).rectangle
        return measured?.room(inSlot: slot, screenWidth: width) ?? assumedRoom(slot: slot)
    }

    /// The circle the Round widget draws in, across: measured, or the slot less the margin.
    static func circleRoom(width: CGFloat, height: CGFloat? = nil, measured: MeasuredRoom? = nil) -> CGFloat {
        let slot = row(width: width, height: height).circle
        if let room = measured?.room(inSlot: CGSize(width: slot, height: slot), screenWidth: width) { return min(room.width, room.height) }
        return max(slot - circleMargin, 0)
    }

    /// The margin iOS keeps inside a Round's slot, both sides together: a 60-point circle
    /// in a 76-point slot (measured on a 440 × 956 phone, 2026-12-14).
    static let circleMargin: CGFloat = 16

    /// Where a shape's room comes from on this phone, for the debug row in Settings.
    enum Source: Equatable, Sendable {
        /// The widget's own measurement, believed.
        case measured
        /// A measurement is kept, but it was taken on another screen or cannot be the
        /// lock screen's: the slot less the system's margins is used.
        case notBelieved
        /// The widget has not been drawn on this phone yet: the slot less the system's
        /// margins is used. (Named when that was a share of the slot.)
        case share
    }

    /// Everything about one shape's room: the slot, what was measured, and what is used.
    struct Report: Equatable, Sendable {
        var slot: CGSize
        var measured: MeasuredRoom?
        var used: CGSize
        var source: Source
    }

    /// The room of the Rectangle or the Round on a screen `width` by `height`, with why.
    /// Inline has no slot of its own: iOS lays it out in the line above the clock.
    static func report(_ shape: WidgetShape, width: CGFloat, height: CGFloat? = nil, measured: MeasuredRoom?) -> Report? {
        let row = row(width: width, height: height)
        let slot: CGSize, used: CGSize
        switch shape {
        case .rectangle:
            slot = row.rectangle
            used = rectangleRoom(width: width, height: height, measured: measured)
        case .round:
            slot = CGSize(width: row.circle, height: row.circle)
            let across = circleRoom(width: width, height: height, measured: measured)
            used = CGSize(width: across, height: across)
        case .inline:
            return nil
        }
        let believed = measured?.room(inSlot: slot, screenWidth: width) != nil
        return Report(slot: slot, measured: measured, used: used, source: measured == nil ? .share : (believed ? .measured : .notBelieved))
    }
}

/// The room a lock screen widget's view was really given, as the widget found it when
/// iOS last drew it, with the screen it was on. Kept in the App Group for the app's
/// previews.
struct MeasuredRoom: Codable, Equatable, Sendable {
    var width: Double
    var height: Double
    /// The screen's shorter side, in points: a measurement from another phone (a backup
    /// restored to a new one) is not used.
    var screenWidth: Double

    /// The measurement to keep for a view given `size` on a screen `screenWidth` wide, or
    /// `nil` when there is nothing to keep: no size yet, or the same as `previous`.
    static func noting(size: CGSize, screenWidth: CGFloat, previous: MeasuredRoom?) -> MeasuredRoom? {
        guard size.width >= 1, size.height >= 1, screenWidth >= 1 else { return nil }
        let found = MeasuredRoom(width: Double(size.width.rounded()), height: Double(size.height.rounded()), screenWidth: Double(screenWidth.rounded()))
        return found == previous ? nil : found
    }

    /// The measured room, when it can be believed for `slot` on this screen: taken on a
    /// screen of the same width, no larger than the slot and no smaller than two thirds
    /// of it each way (the widget gallery and other places draw the same view at other
    /// sizes; those are not the lock screen's).
    func room(inSlot slot: CGSize, screenWidth: CGFloat) -> CGSize? {
        guard abs(self.screenWidth - Double(screenWidth)) < 1 else { return nil }
        let size = CGSize(width: width, height: height)
        guard size.width <= slot.width, size.height <= slot.height,
              size.width >= slot.width * MeasuredRoom.least, size.height >= slot.height * MeasuredRoom.least else { return nil }
        return size
    }

    static let least: CGFloat = 2.0 / 3
}
