import UIKit

/// How the lock screen draws the line above the clock, worked out from the phone's
/// screen instead of assumed. The real widget needs none of this: it hands iOS the line
/// with fewer and fewer trains and iOS draws the first that fits, in its own font. This
/// is only for the in-app preview and its "room for N" note, so they agree with the
/// lock screen.
///
/// **Measured** (2026-12-14) on the owner's three lock screen pictures of 2026-12-10, a
/// 440 × 956 iPhone 17 Pro Max at three pixels a point (`marketing/screens/2026-12-10`),
/// each word's ink against the system font's own glyphs:
/// - the text is the system font at **regular weight, 22.5 points** (the date's capitals
///   16 points high; "33rd 1:59 → 2:30, 2:40, 3:20" 277.7 points of ink where 22.5-point
///   regular draws 277.8; 22 points draws 271.7). Until 2026-12-14: 22;
/// - the date ("Thu 10") and the widget's text are **10.5 points apart** (12.7 to 13 of
///   clear space between their inks, less the glyphs' own side room), until 2026-12-14 12;
/// - a leading sign is the symbol at the text's size and the **small** image scale (18
///   by 16 points of ink for the warning triangle, as tall as a capital, standing on the
///   baseline): until 2026-12-14 the preview drew it at the default, medium, 24 by 21,
///   and so larger than the letters beside it. It is **4.5 points from the text** (7.7
///   to 8 of clear space between the inks);
/// - the line, date and text together, is centred on the screen.
///
/// **The room for the widget's own text** (`metrics(screenWidth:)`): Apple's inline width
/// for the screen (HIG, Widgets, Specifications: 430 and 428 get 257, 414 248, 393 and 390
/// 234, 375 and 360 225; a screen Apple does not list takes the nearest smaller listed
/// screen's), **except where a phone was seen to give more**: the 440-point phone drew
/// 280 points of the widget's text (that line above, whole) where Apple's 257 would
/// have dropped a train, so 440 gets 281 (decided 2026-12-14). So Apple's width is not
/// the text's limit there, and may not be anywhere (docs/shared/rules-widgets.md, "The
/// room, for a preview"; docs/watchlist.md).
///
/// **Every other value on other screens is assumed**: Apple gives an inline widget the
/// same height, 26 points, on every phone, so the font, gaps and sign are taken to be
/// the same; nobody has measured them on another phone.
///
/// The whole line, date included, is drawn in the screen's width less a margin each side
/// (`lineWidth`), which only places it. The lock screen's date was not seen to follow the
/// phone's text size, so the text size changes nothing here yet: `fontSize(for:)` is the
/// one place to teach it if it does.
enum InlineRoom {
    /// What the lock screen's line above the clock is drawn with on one screen.
    struct Metrics: Equatable, Sendable {
        /// The screen's width held upright, in points, that this row is for.
        var screen: CGFloat
        /// The size of the system font, at regular weight.
        var fontSize: CGFloat
        /// Between the date and the widget's content.
        var dateGap: CGFloat
        /// Between a leading sign and the text after it.
        var signGap: CGFloat
        /// The room for the widget's own text, after the date.
        var textRoom: CGFloat
        /// Whether these were measured on a phone of this width (else assumed).
        var measured: Bool
    }

    /// The text's size, the two gaps, as measured on the 440-point phone (2026-12-14).
    static let measuredFont: CGFloat = 22.5
    static let measuredDateGap: CGFloat = 10.5
    static let measuredSignGap: CGFloat = 4.5

    /// Every screen's row, widest first: the measured 440, then Apple's listed widths
    /// with the measured font and gaps assumed.
    static let table: [Metrics] = [
        Metrics(screen: 440, fontSize: measuredFont, dateGap: measuredDateGap, signGap: measuredSignGap, textRoom: 281, measured: true),
    ] + appleTable.map {
        Metrics(screen: $0.screen, fontSize: measuredFont, dateGap: measuredDateGap, signGap: measuredSignGap, textRoom: $0.width, measured: false)
    }

    /// The row for a screen `screenWidth` points wide: its own, or the nearest smaller
    /// listed screen's, or the smallest when it is smaller than all of them.
    static func metrics(screenWidth: CGFloat) -> Metrics {
        let screen = screenWidth.rounded()
        return table.first { $0.screen <= screen } ?? table[table.count - 1]
    }

    /// Left clear at each side of the screen.
    static let sideMargin: CGFloat = 28
    /// The space iOS leaves between the date and the widget's text (the measured row's).
    static let dateGap: CGFloat = measuredDateGap
    /// Room a leading sign (the warning triangle, at the small scale) and its gap take
    /// from the text: the symbol's frame, 23 points at 22.5, and the gap. 30 until
    /// 2026-12-14, for the larger sign.
    static let symbolWidth: CGFloat = 27.5

    /// The size iOS sets the line in.
    static func fontSize(for textSize: UIContentSizeCategory = .large) -> CGFloat { measuredFont }

    /// The whole line's room, date included, on a screen `screenWidth` points wide.
    static func lineWidth(screenWidth: CGFloat) -> CGFloat {
        max(screenWidth - 2 * sideMargin, 200)
    }

    /// Apple's inline widget widths, by the screen's width held upright (HIG, Widgets,
    /// Specifications, read 2026-12-13 and again 2026-12-14), widest first.
    static let appleTable: [(screen: CGFloat, width: CGFloat)] = [
        (430, 257), (428, 257), (414, 248), (393, 234), (390, 234), (375, 225), (360, 225),
    ]

    /// Apple's height of an inline widget.
    static let appleHeight: CGFloat = 26

    /// Apple's width for a screen `screenWidth` points wide, or for the nearest smaller
    /// screen Apple lists, or the smallest listed when the screen is smaller than all.
    static func appleWidth(screenWidth: CGFloat) -> CGFloat {
        let screen = screenWidth.rounded()
        return (appleTable.first { $0.screen <= screen } ?? appleTable[appleTable.count - 1]).width
    }

    /// What the widget's own text is offered after the date (`metrics`).
    static func textRoom(screenWidth: CGFloat) -> CGFloat {
        metrics(screenWidth: screenWidth).textRoom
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
        (text as NSString).size(withAttributes: [.font: UIFont.systemFont(ofSize: fontSize(for: textSize), weight: .regular)]).width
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

    /// The room for the widget's own text on this phone (Apple's width). `date` is kept
    /// for the callers: the date in front is not counted in it.
    static func textRoom(date: Date = Date()) -> CGFloat {
        textRoom(screenWidth: screenWidth)
    }

    /// How many trains the preview has room to name for `face`: the first of its lines,
    /// fullest first, that fits the width. `nil` when there is nothing to draw.
    static func fittedTrains(_ face: InlineFace?, date: Date = Date()) -> Int? {
        guard let face else { return nil }
        // The two-line form is not a count of trains: when one of it fits there is nothing to note.
        if showsBothLines(face, date: date) { return nil }
        let room = textRoom(date: date) - (face.leadSymbol(at: face.leading) == nil ? 0 : InlineRoom.symbolWidth)
        return InlineRoom.fittedTrains(widths: face.candidates.dropFirst(face.leading).map { InlineRoom.width(of: $0) }, room: room)
    }

    /// Whether the preview has room for one of the two-line forms of `face`, and so draws it.
    static func showsBothLines(_ face: InlineFace?, date: Date = Date()) -> Bool {
        guard let face, face.leading > 0 else { return false }
        return (0..<min(face.leading, face.candidates.count)).contains { width(of: face, at: $0) <= textRoom(date: date) }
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
