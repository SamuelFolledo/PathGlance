import CoreGraphics
import Foundation

/// How much room a lock screen widget really has on a phone: its **slot**, the **room**
/// inside the slot that the widget's own view is laid out in, and how wide **the line
/// above the clock** may run, from a table of the phones measured (the owner, 2026-12-15,
/// C1a, in place of Apple's published sizes and the margins of one phone).
///
/// - **The table** (`table`) is what the iOS 27 simulators drew on 2026-12-15, one row per
///   screen size; every number is in docs/shared/lock-screen-metrics.md. The owner's
///   iPhone 17 Pro Max agrees with its row wherever both were measured. Xcode's widget
///   previews are not a source (the owner, 2026-12-15, A1b): simulators are.
/// - **A screen with no row** takes the **nearest smaller** row: the widest row no wider
///   than it and, among rows of that width, the tallest no taller (a 393 × 852 phone takes
///   the 390 × 844 row). A screen smaller than every row takes the smallest. **One
///   exception** (the owner, 2026-12-15, A-Q1b): a screen 428 points wide or more and
///   narrower than 430 takes the 430-point row (`roundsUpFrom`), so the 428 × 926 phones
///   get the 430 phones' room; until then they took the iPhone Air's.
/// - **What the widget itself measured on this phone** (`MeasuredRoom`, handed over through
///   the App Group) still wins over the table for the Rectangle and the Round, when it
///   can be believed for the row's slot.
///
/// Until 2026-12-15 the slots were Apple's table (HIG, Widgets, Specifications), which the
/// simulators showed wrong on the 430-, 440- and 414 × 896-point phones, and the room was
/// the slot less the 7 and 8 points measured on the one phone (146 × 56 in every 72-point
/// slot, where the phones draw 148 or 146 × 58).
enum LockScreenRoom {
    /// One measured screen: its two slots, the rooms inside them, and the Inline line.
    struct Row: Equatable, Sendable {
        /// The phones this row was measured on, for the tests and the docs.
        var name: String
        /// The screen in points, held upright.
        var screen: CGSize
        /// The Rectangle's slot, and the room its view is laid out in.
        var rectangle: CGSize
        var rectangleRoom: CGSize
        /// The Round's slot, across, and the circle its view is laid out in.
        var circle: CGFloat
        var circleRoom: CGFloat
        /// The room measured for the Inline widget's text after a leading sign, with the
        /// date "Tue 15" in front: the most text that was seen to fit (the low end of the
        /// measured range, so a preview never shows what the lock screen cuts).
        var inlineTextAfterSign: CGFloat

        /// How wide the whole line above the clock may run, date included, in the system
        /// font's advance widths: the text measured after a sign, the sign and its gap,
        /// the gap after the date, and the date it was measured with. The text's room on
        /// any other day is this less that day's date and the gap (`InlineRoom`).
        var inlineLine: CGFloat {
            inlineTextAfterSign + LockScreenRoom.inlineSign + LockScreenRoom.inlineDateGap + LockScreenRoom.measuredDateWidth
        }
    }

    /// The lock screen's gap after the date, and the room a leading sign and its gap
    /// take (an 18 × 16 triangle at the small scale in a 23-point frame, 4.5 points from
    /// the text): the same on every phone measured.
    static let inlineDateGap: CGFloat = 10.5
    static let inlineSign: CGFloat = 27.5
    /// "Tue 15", the date the line's room was measured with, in the system font at 22.5
    /// points, regular (`InlineRoomTests` checks that the font still draws it so).
    static let measuredDateWidth: CGFloat = 63.7

    /// Every screen measured on 2026-12-15, widest first, and of one width the tallest first.
    static let table: [Row] = [
        Row(
            name: "iPhone 17 Pro Max, 16 Pro Max",
            screen: CGSize(width: 440, height: 956),
            rectangle: CGSize(width: 174, height: 76),
            rectangleRoom: CGSize(width: 158, height: 60),
            circle: 76,
            circleRoom: 60,
            inlineTextAfterSign: 268.5
        ),
        Row(
            name: "iPhone 16 Plus, 15 Plus, 14 Pro Max",
            screen: CGSize(width: 430, height: 932),
            rectangle: CGSize(width: 174, height: 76),
            rectangleRoom: CGSize(width: 158, height: 60),
            circle: 76,
            circleRoom: 60,
            inlineTextAfterSign: 259.6
        ),
        Row(
            name: "iPhone Air",
            screen: CGSize(width: 420, height: 912),
            rectangle: CGSize(width: 169, height: 73.3),
            rectangleRoom: CGSize(width: 153, height: 57.5),
            circle: 73.3,
            circleRoom: 57.5,
            inlineTextAfterSign: 249.9
        ),
        Row(
            name: "iPhone 11",
            screen: CGSize(width: 414, height: 896),
            rectangle: CGSize(width: 170, height: 76),
            rectangleRoom: CGSize(width: 154, height: 60),
            circle: 76,
            circleRoom: 60,
            inlineTextAfterSign: 249.9
        ),
        Row(
            name: "iPhone 17 Pro, 17, 16 Pro",
            screen: CGSize(width: 402, height: 874),
            rectangle: CGSize(width: 162, height: 72),
            rectangleRoom: CGSize(width: 148, height: 58),
            circle: 72,
            circleRoom: 58,
            inlineTextAfterSign: 239.8
        ),
        Row(
            name: "iPhone 17e, 16e",
            screen: CGSize(width: 390, height: 844),
            rectangle: CGSize(width: 160, height: 72),
            rectangleRoom: CGSize(width: 146, height: 58),
            circle: 72,
            circleRoom: 58,
            inlineTextAfterSign: 230.6
        ),
        Row(
            name: "iPhone 13 mini",
            screen: CGSize(width: 375, height: 812),
            rectangle: CGSize(width: 157, height: 72),
            rectangleRoom: CGSize(width: 143, height: 58),
            circle: 72,
            circleRoom: 58,
            inlineTextAfterSign: 225.8
        ),
        Row(
            name: "iPhone SE (3rd generation)",
            screen: CGSize(width: 375, height: 667),
            rectangle: CGSize(width: 153, height: 68),
            rectangleRoom: CGSize(width: 141, height: 56),
            circle: 68,
            circleRoom: 56,
            inlineTextAfterSign: 216.1
        ),
    ]

    /// The row for a screen `width` by `height` points held upright: its own, or the
    /// 430 row from 428 points up (`roundsUpFrom`), or the nearest smaller (the widest
    /// row no wider and, of those, the tallest no taller), or the smallest row. `height`
    /// nil takes the tallest row of the width.
    static func row(width: CGFloat, height: CGFloat? = nil) -> Row {
        if width + 0.5 >= roundsUpFrom, width < 430 - 0.5, let up = table.first(
            where: { $0.screen.width == 430 }
        ) {
            return up
        }
        return table.first {
            $0.screen.width <= width + 0.5 && $0.screen.height <= (height ?? .infinity) + 0.5
        } ?? table[table.count - 1]
    }

    /// Screens this wide and up to 430 take the 430-point row, not the nearest smaller
    /// (the owner, 2026-12-15, A-Q1b): the 428 × 926 phones (iPhone 14 Plus, 13 and 12 Pro
    /// Max) are the 430 phones' size class, two points narrower, where the nearest smaller
    /// row is the iPhone Air's fractional 153 × 57.5.
    static let roundsUpFrom: CGFloat = 428

    /// Whether the screen has a row of its own (else it borrows a smaller one's).
    static func hasOwnRow(width: CGFloat, height: CGFloat? = nil) -> Bool {
        let found = row(width: width, height: height).screen
        return abs(
            found.width - width
        ) < 0.5 && (height.map { abs(found.height - $0) < 0.5 } ?? true)
    }

    /// The room the Rectangle widget's view is laid out in: what the widget measured on
    /// this phone, when it can be believed, else the row's.
    static func rectangleRoom(
        width: CGFloat,
        height: CGFloat? = nil,
        measured: MeasuredRoom? = nil
    ) -> CGSize {
        let row = row(width: width, height: height)
        return measured?.room(inSlot: row.rectangle, screenWidth: width) ?? row.rectangleRoom
    }

    /// The circle the Round widget draws in, across: measured on this phone, else the row's.
    static func circleRoom(
        width: CGFloat,
        height: CGFloat? = nil,
        measured: MeasuredRoom? = nil
    ) -> CGFloat {
        let row = row(width: width, height: height)
        if let room = measured?.room(
            inSlot: CGSize(width: row.circle, height: row.circle),
            screenWidth: width
        ) { return min(room.width, room.height) }
        return row.circleRoom
    }

    /// Where a shape's room comes from on this phone, for the debug row in Settings.
    enum Source: Equatable, Sendable {
        /// The widget's own measurement, believed.
        case measured
        /// A measurement is kept, but it was taken on another screen or cannot be the
        /// lock screen's: the table's room is used.
        case notBelieved
        /// The widget has not been drawn on this phone yet: the table's room is used.
        case table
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
    static func report(
        _ shape: WidgetShape,
        width: CGFloat,
        height: CGFloat? = nil,
        measured: MeasuredRoom?
    ) -> Report? {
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
        return Report(
            slot: slot,
            measured: measured,
            used: used,
            source: measured == nil ? .table : (believed ? .measured : .notBelieved)
        )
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
    static func noting(
        size: CGSize,
        screenWidth: CGFloat,
        previous: MeasuredRoom?
    ) -> MeasuredRoom? {
        guard size.width >= 1, size.height >= 1, screenWidth >= 1 else { return nil }
        let found = MeasuredRoom(
            width: Double(size.width.rounded()),
            height: Double(size.height.rounded()),
            screenWidth: Double(screenWidth.rounded())
        )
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
