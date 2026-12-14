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
/// The content's last line rests `padding` above the highest of: the bottom safe edge (the
/// home indicator's area on a phone without a home button, nothing on one with), the tab
/// bar's row, the footer while it shows, and the accessories lifted above them. Each of
/// those is given as **its top's height above the bottom safe edge**, worked out from the
/// theme's sizes and the footer's height, never read from where it stands on screen: read
/// from the screen, the bar's row moved every frame of a turn and the room followed it
/// frame by frame, and the app hung turning back upright (a probe, 2026-12-13).
///
/// **The room never follows the scrolling**: an accessory that comes and goes as a list
/// moves ("Now") counts by its resting place whether it shows or not, as a header's inset
/// counts its resting height (`HeaderRoom`). Otherwise the room would move the list's end,
/// which moves the list, which shows or hides the accessory.
struct BottomRoom: Equatable, Sendable {
    /// What the screen keeps clear at its bottom: the home indicator's area.
    var safeBottom: CGFloat
    /// The tops of what stands at the bottom (the bar's row, the footer, the lifted
    /// accessories), each as its height above the bottom safe edge.
    var tops: [CGFloat] = []

    /// The room under the content, from the screen's bottom edge.
    func inset(padding: CGFloat) -> CGFloat {
        max(0, safeBottom) + max(0, tops.max() ?? 0) + max(0, padding)
    }

    /// The margin a full screen's scroll view adds at its end so its content keeps `room`
    /// (`inset`) under it. A full screen's scroll view reaches the screen's bottom edge, and
    /// the system already keeps `scrollSafeBottom` clear there (the bar's region laid in the
    /// safe area, a keyboard; none for a list that ignores the bottom safe area): only the
    /// rest is added. With no room known (no screen around it said one), the padding above
    /// what the system keeps clear.
    static func margin(room: CGFloat?, scrollSafeBottom: CGFloat, padding: CGFloat) -> CGFloat {
        guard let room else { return max(0, padding) }
        return max(0, (room - max(0, scrollSafeBottom)).rounded())
    }
}
