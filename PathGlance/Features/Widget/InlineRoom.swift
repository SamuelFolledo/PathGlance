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
/// The rule is one for every phone: the screen's width less a margin each side. Nothing
/// documents the true limit, so the margin is an estimate; a wider line than this may fit.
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

    /// What is left for the widget's own text after the date.
    static func textRoom(screenWidth: CGFloat, dateWidth: CGFloat) -> CGFloat {
        max(lineWidth(screenWidth: screenWidth) - dateWidth - dateGap, 0)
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
