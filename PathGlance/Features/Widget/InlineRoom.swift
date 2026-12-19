import UIKit

/// How the lock screen draws the line above the clock, from the table of phones measured
/// (`LockScreenRoom`). The real widget needs none of this: it hands iOS the line with
/// fewer and fewer trains and iOS draws the first that fits, in its own font. This is
/// only for the in-app preview and its "room for N" note, so they agree with the lock
/// screen.
///
/// **The same on every phone measured** (nine screens, 2026-12-15, and the owner's
/// iPhone 17 Pro Max, 2026-12-14; docs/shared/lock-screen-metrics.md):
/// - the text is the system font at **regular weight, 22.5 points**, whatever the phone's
///   text size;
/// - the date ("Tue 15") and the widget's text are **10.5 points apart**;
/// - a leading sign is the symbol at the text's size and the **small** image scale (18
///   by 16 points of ink for the warning triangle), **4.5 points from the text**, and
///   takes **27.5 points** of the text's room;
/// - the line, date and text together, is centred on the screen.
///
/// **The room for the widget's own text** (`textRoom`, decided 2026-12-15, the owner's C1a):
/// the phone's widest line (`LockScreenRoom.Row.inlineLine`) less **today's date as iOS
/// writes it**, measured in that font, less the 10.5-point gap. A sign takes its 27.5 from
/// that. So a short date leaves the text more room, as the lock screen does. Until
/// 2026-12-15: Apple's inline width for the screen (HIG), and 281 on the 440-point phone,
/// 15 to 35 points less than the lock screen gives.
enum InlineRoom {
    /// What the lock screen's line above the clock is drawn with on one screen, on one day.
    struct Metrics: Equatable, Sendable {
        /// The row of the table this screen takes.
        var row: LockScreenRoom.Row
        /// The size of the system font, at regular weight.
        var fontSize: CGFloat
        /// Between the date and the widget's content.
        var dateGap: CGFloat
        /// Between a leading sign and the text after it.
        var signGap: CGFloat
        /// The room for the widget's own text, after the date.
        var textRoom: CGFloat
    }

    /// The text's size and the two gaps, measured on every phone (2026-12-14 and 2026-12-15).
    static let measuredFont: CGFloat = 22.5
    static let measuredDateGap: CGFloat = LockScreenRoom.inlineDateGap
    static let measuredSignGap: CGFloat = 4.5

    /// The line on a screen `screenWidth` by `screenHeight` on the day of `date`.
    static func metrics(
        screenWidth: CGFloat,
        screenHeight: CGFloat? = nil,
        date: Date = AppClock.now()
    ) -> Metrics {
        Metrics(
            row: LockScreenRoom.row(width: screenWidth, height: screenHeight),
            fontSize: measuredFont,
            dateGap: measuredDateGap,
            signGap: measuredSignGap,
            textRoom: textRoom(screenWidth: screenWidth, screenHeight: screenHeight, date: date)
        )
    }

    /// Left clear at each side of the screen, where the preview places the line.
    static let sideMargin: CGFloat = 28
    /// The space iOS leaves between the date and the widget's text.
    static let dateGap: CGFloat = measuredDateGap
    /// Room a leading sign (the warning triangle, at the small scale) and its gap take
    /// from the text: the symbol's frame, 23 points at 22.5, and the gap. 30 until
    /// 2026-12-14, for the larger sign.
    static let symbolWidth: CGFloat = LockScreenRoom.inlineSign

    /// The size iOS sets the line in.
    static func fontSize(for textSize: UIContentSizeCategory = .large) -> CGFloat { measuredFont }

    /// Where the preview places the whole line, date included, on a screen `screenWidth`
    /// points wide. It only centres the line: the text's room is `textRoom`.
    static func lineWidth(screenWidth: CGFloat) -> CGFloat {
        max(screenWidth - 2 * sideMargin, 200)
    }

    /// What the widget's own text is offered after `date` on a screen `screenWidth` by
    /// `screenHeight`: the row's widest line less the date as iOS writes it and the gap.
    static func textRoom(
        screenWidth: CGFloat,
        screenHeight: CGFloat? = nil,
        date: Date = AppClock.now()
    ) -> CGFloat {
        let line = LockScreenRoom.row(width: screenWidth, height: screenHeight).inlineLine
        return textRoom(line: line, date: datePrefix(date))
    }

    /// The room `line` leaves the text after the date `date` and the gap.
    static func textRoom(line: CGFloat, date: String) -> CGFloat {
        max(line - width(of: date) - dateGap, 0)
    }

    /// How many trains fit: `widths` are the line's widths from the fullest (the most
    /// trains) down to one train. The first that fits `room` wins; when none does, one
    /// train is drawn and iOS cuts it short. `nil` when there is nothing to draw.
    static func fittedTrains(widths: [CGFloat], room: CGFloat) -> Int? {
        guard !widths.isEmpty else { return nil }
        let index = widths.firstIndex { $0 <= room } ?? widths.count - 1
        return widths.count - index
    }

    /// The width of `text` as the lock screen draws it.
    static func width(of text: String, textSize: UIContentSizeCategory = .large) -> CGFloat {
        let font = UIFont.systemFont(ofSize: fontSize(for: textSize), weight: .regular)
        return (text as NSString).size(withAttributes: [.font: font]).width
    }

    /// The phone's width held upright, whichever way it is turned now.
    static var screenWidth: CGFloat {
        let bounds = PhoneScreen.bounds
        return min(bounds.width, bounds.height)
    }

    /// And its height held upright.
    static var screenHeight: CGFloat {
        let bounds = PhoneScreen.bounds
        return max(bounds.width, bounds.height)
    }
}

extension InlineRoom {
    /// "Sun 29": the date iOS keeps in front of an inline widget.
    static func datePrefix(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.setLocalizedDateFormatFromTemplate("EEEd")
        return formatter.string(from: date).replacingOccurrences(of: ",", with: "")
    }

    /// The room for the widget's own text on this phone after the date of `date`.
    static func textRoom(date: Date = AppClock.now()) -> CGFloat {
        textRoom(screenWidth: screenWidth, screenHeight: screenHeight, date: date)
    }

    /// How many trains the preview has room to name for `face`: the first of its lines,
    /// fullest first, that fits the width. `nil` when there is nothing to draw.
    static func fittedTrains(_ face: InlineFace?, date: Date = AppClock.now()) -> Int? {
        guard let face else { return nil }
        // The two-line form is not a count of trains: when one of it fits there is nothing to note.
        if showsBothLines(face, date: date) { return nil }
        let sign = face.leadSymbol(at: face.leading) == nil ? 0 : InlineRoom.symbolWidth
        let widths = face.candidates.dropFirst(face.leading).map { InlineRoom.width(of: $0) }
        return InlineRoom.fittedTrains(widths: widths, room: textRoom(date: date) - sign)
    }

    /// Whether the preview has room for one of the two-line forms of `face`, and so draws it.
    static func showsBothLines(_ face: InlineFace?, date: Date = AppClock.now()) -> Bool {
        guard let face, face.leading > 0 else { return false }
        let room = textRoom(date: date)
        return (0..<min(
            face.leading,
            face.candidates.count
        )).contains { width(of: face, at: $0) <= room }
    }

    /// The width of candidate `index` with the signs it carries.
    static func width(of face: InlineFace, at index: Int) -> CGFloat {
        let signs = (face.leadSymbol(at: index) == nil ? 0 : 1) + (face.middleSymbol(at: index) == nil ? 0 : 1)
        return width(of: face.candidates[index]) + CGFloat(signs) * symbolWidth
    }
}

/// The screen the app is drawn on, asked of the app's own scene, as iOS 26 wants it,
/// in place of `UIScreen.main`. An iPhone has the one screen, so every scene names it.
enum PhoneScreen {
    /// The whole screen in points, as it is turned now. Empty before the app has a scene.
    static var bounds: CGRect {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        return (scenes.first { $0.activationState == .foregroundActive } ?? scenes.first)?.screen.bounds ?? .zero
    }
}
