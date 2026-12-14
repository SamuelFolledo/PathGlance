import CoreGraphics

// TODO: iOS-65 FolledoUI's one rule for the room under scrolling content (the owner, 2026-12-13): the top padding above whatever
// is highest at the bottom of the screen: the home indicator's safe edge, the tab bar's row, the pinned footer, the accessories
// lifted above them. Its full screen container (`FullScreenView`) applies it to every scroll view under it.

/// The room kept under a screen's scrolling content (the owner, 2026-12-13: "if a phone has
/// a home button bar (then it should be the home button's bar + topPadding), if view has a
/// tabbar showing, then content should be topPadding on top of the tabbar, if footer
/// buttons, then content's bottom padding will be footer button + topPadding, and if a view
/// has accessory buttons … on top of the footer views then it should be accessory button's
/// top + topPadding").
///
/// Everything is in the screen's own points, from its top edge down (global frames). The
/// content's last line rests `padding` above the highest of: the bottom safe edge (the home
/// indicator's area on a phone without a home button, nothing on one with), the tab bar's
/// row, the footer while it shows, and the accessories lifted above the bar.
///
/// **The room never follows the scrolling**: an accessory that comes and goes as a list
/// moves ("Now") counts by its resting place whether it shows or not, as a header's inset
/// counts its resting height (`HeaderRoom`). Otherwise the room would move the list's end,
/// which moves the list, which shows or hides the accessory.
struct BottomRoom: Equatable, Sendable {
    /// The screen's bottom edge.
    var screenBottom: CGFloat
    /// What the screen keeps clear at its bottom: the home indicator's area.
    var safeBottom: CGFloat
    /// The tab bar's row, if the screen has one.
    var barRow: CGRect?
    /// The pinned footer while it shows.
    var footer: CGRect?
    /// The accessories standing above the bar's row (shown or not: their resting place).
    var lifted: [CGRect] = []

    /// The highest thing at the bottom: the line the content's room is measured from.
    var highest: CGFloat {
        ([screenBottom - max(0, safeBottom)] + [barRow, footer].compactMap { $0?.minY } + lifted.map(\.minY)).min() ?? screenBottom
    }

    /// Where the content's last line may end: `padding` above the highest thing.
    func contentEnd(padding: CGFloat) -> CGFloat {
        highest - max(0, padding)
    }

    /// The room under the content, from the screen's bottom edge.
    func inset(padding: CGFloat) -> CGFloat {
        max(0, screenBottom - contentEnd(padding: padding))
    }

    /// The margin a full screen's scroll view adds at its end so its content keeps `room`
    /// (`inset`) under it. A full screen's scroll view reaches the screen's bottom edge, and
    /// the system already keeps `scrollSafeBottom` clear there (the bar's region laid in the
    /// safe area, a keyboard; none for a list that ignores the bottom safe area): only the
    /// rest is added. With no room known (no screen around it said one), the padding above
    /// what the system keeps clear. (Measured from the scroll view's own frame on screen
    /// first: inside a pager its frames came out unreliable, 2026-12-13.)
    static func margin(room: CGFloat?, scrollSafeBottom: CGFloat, padding: CGFloat) -> CGFloat {
        guard let room else { return max(0, padding) }
        return max(0, (room - max(0, scrollSafeBottom)).rounded())
    }
}
