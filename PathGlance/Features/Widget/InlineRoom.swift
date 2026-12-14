import UIKit

/// How much room the lock screen gives the line above the clock, worked out from the
/// phone's screen instead of assumed. The real widget needs none of this: it hands iOS
/// the line with fewer and fewer trains and iOS draws the first that fits. This is only
/// for the in-app preview and its "room for N" note, so they agree with the lock screen.
///
/// What it rests on (the owner's lock screen photo of 2026-11-29, a 440-point-wide phone):
/// - the line is centered, in the system font at regular weight, about 22 points;
/// - iOS keeps a short date in front ("Sun 29") with about 12 points before the widget's text;
/// - a line 309 points long fit, and three trains were seen to fit where a fixed
///   320-point guess had room for two.
///
/// **The room for the widget's own text is Apple's** (the owner, 2026-12-14): the Human
/// Interface Guidelines give an inline widget's width by screen, 26 points high, and the
/// preview offers its text exactly that (`appleWidth`). Apple lists 430 and 428 (257),
/// 414 (248), 393 and 390 (234), 375 and 360 (225); a screen it does not list takes the
/// nearest smaller listed screen's width (440 takes 257, 402 takes 234), and one smaller
/// than any takes the smallest. Read as the widget's own text after the date, which
/// Apple does not say (docs/shared/rules-widgets.md, "The room, for a preview";
/// docs/watchlist.md). Until 2026-12-14 the room was the app's own estimate: the
/// screen's width less 28 points each side, less the date and its gap.
///
/// The whole line, date included, is still drawn in the screen's width less a margin
/// each side (`lineWidth`), which only places it.
/// The lock screen's date was not seen to follow the phone's text size, so the text size
/// changes nothing here yet: `fontSize(for:)` is the one place to teach it if it does.
enum InlineRoom {
    /// Left clear at each side of the screen.
    static let sideMargin: CGFloat = 28
    /// The space iOS leaves between the date and the widget's text.
    static let dateGap: CGFloat = 12
    /// Room a leading symbol (the warning triangle) and its gap take from the text.
    static let symbolWidth: CGFloat = 30

    /// The size iOS sets the line in.
    static func fontSize(for textSize: UIContentSizeCategory = .large) -> CGFloat { 22 }

    /// The whole line's room, date included, on a screen `screenWidth` points wide.
    static func lineWidth(screenWidth: CGFloat) -> CGFloat {
        max(screenWidth - 2 * sideMargin, 200)
    }

    /// Apple's inline widget widths, by the screen's width held upright (HIG, Widgets,
    /// Specifications, read 2026-12-13), widest first.
    static let appleTable: [(screen: CGFloat, width: CGFloat)] = [
        (430, 257), (428, 257), (414, 248), (393, 234), (390, 234), (375, 225), (360, 225),
    ]

    /// Apple's height of an inline widget.
    static let appleHeight: CGFloat = 26

    /// The room for the widget's own text on a screen `screenWidth` points wide: Apple's
    /// width for that screen, or for the nearest smaller screen Apple lists, or the
    /// smallest listed when the screen is smaller than all of them.
    static func appleWidth(screenWidth: CGFloat) -> CGFloat {
        let screen = screenWidth.rounded()
        return (appleTable.first { $0.screen <= screen } ?? appleTable[appleTable.count - 1]).width
    }

    /// What the widget's own text is offered after the date: Apple's width.
    static func textRoom(screenWidth: CGFloat) -> CGFloat {
        appleWidth(screenWidth: screenWidth)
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
