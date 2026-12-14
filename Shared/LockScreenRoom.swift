import CoreGraphics
import Foundation

/// How much room a lock screen widget really has on a phone: its **slot**, which Apple
/// publishes, and the **room** inside the slot that the widget's own view is laid out
/// in, which Apple does not.
///
/// - **The slot** is Apple's table (Human Interface Guidelines, Widgets, Specifications,
///   "iOS dimensions", read 2026-12-11 and again 2026-12-14), by the screen's size in
///   points held upright. A screen the table does not list (402 × 874, 420 × 912,
///   440 × 956) takes the row of the nearest width.
/// - **The room** is the slot less the margin iOS keeps inside it. Apple gives no number
///   for accessory widgets ("widgets use smaller margins on the desktop on Mac and on the
///   Lock Screen"; `contentMarginsDisabled()` only says the system "automatically adds"
///   them "for each context"). So, in order:
///   1. what **the widget itself measured** on this phone the last time it was drawn
///      (`MeasuredRoom`, noted by the widget and handed over through the App Group);
///   2. failing that, **the slot less the margins measured on a phone** (`measured`, one
///      row: the owner's iPhone 17 Pro Max, 440 × 956, 2026-12-14: the Rectangle's view
///      158 by 60, the Round's 60 by 60). Its slot, 172 by 76 and 76, is Apple's for
///      the nearest listed screen (430), not measured, so its margins, 7 at each side
///      and 8 above and below, are only as true as that slot. They are the system's,
///      not ours: the widget's view lays its note of the room (`RoomNote`) at its root
///      with no padding or frame of its own, and does not turn the margins off.
///
/// **Points or a share of the slot?** (2026-12-14, the owner asked whether iOS keeps a
/// share rather than points.) One phone cannot tell: 158 of 172 and 60 of 76 are both 14
/// and 16 points and a share. On every slot Apple lists the two rules differ by under 2
/// points (`shareRoom`; the most, 1.7, on the 375 × 667 phone's 68-point slots), so the
/// previews would differ by under a train's comma. **Points are kept** (`margins`,
/// `circleMargin`), as SwiftUI states content margins in points. No other phone has been
/// measured: no simulator draws a lock screen widget without someone placing it on the
/// lock screen by hand, which no script here does.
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

    /// What a phone gave the widgets' views, as the widget noted it: the screen, the slot
    /// taken for it (Apple's, or the nearest listed screen's) and the room.
    struct Measurement: Equatable {
        var screen: CGSize
        var rectangleSlot: CGSize
        var rectangleRoom: CGSize
        var circleSlot: CGFloat
        var circleRoom: CGFloat
    }

    /// Every phone measured (the owner's, from Settings › Widget room (debug), 2026-12-14).
    static let measured: [Measurement] = [
        Measurement(screen: CGSize(width: 440, height: 956), rectangleSlot: CGSize(width: 172, height: 76),
                    rectangleRoom: CGSize(width: 158, height: 60), circleSlot: 76, circleRoom: 60),
    ]

    /// The margins iOS keeps inside a Rectangle's slot, both sides together, from the
    /// measured phone: 14 across, 16 down (158 × 60 in 172 × 76).
    static let margins = CGSize(width: measured[0].rectangleSlot.width - measured[0].rectangleRoom.width,
                                height: measured[0].rectangleSlot.height - measured[0].rectangleRoom.height)

    /// The room inside `slot` if iOS kept the measured phone's **share** of the slot
    /// instead of its points: the other rule, kept to show how little it would change.
    static func shareRoom(slot: CGSize) -> CGSize {
        let phone = measured[0]
        return CGSize(width: slot.width * phone.rectangleRoom.width / phone.rectangleSlot.width,
                      height: slot.height * phone.rectangleRoom.height / phone.rectangleSlot.height)
    }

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

    /// The margin iOS keeps inside a Round's slot, both sides together, from the measured
    /// phone: a 60-point circle in a 76-point slot.
    static let circleMargin: CGFloat = measured[0].circleSlot - measured[0].circleRoom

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
