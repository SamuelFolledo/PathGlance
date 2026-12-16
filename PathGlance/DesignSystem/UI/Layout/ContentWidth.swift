import CoreGraphics

// TODO: iOS-65 FolledoUI's one rule for how wide content that spans the page may be (a footer's buttons, a sheet's card, a
// lone wide button): the page's width between its sides and margins, capped at the width iOS gives a sheet on a phone on its
// side, and never under the tab bar's row. Decided by the owner 2026-12-13 ("Maybe this logic can also be used elsewhere so
// extract it out"). UsualSpots has no such cap: its sheets are the system's, which apply it themselves.

/// How wide content that spans a page may be: **all of the page between its sides and
/// margins**, up to a **cap**, and never under a **floor** (where the page has room for
/// the floor at all). No orientation is asked: on a phone held upright the page is
/// narrower than the cap, so the content fills it; on its side, or on a wide screen, it
/// stops at the cap, the width of the app's sheets (`Theme.Size.readableWidth`, 560). iOS
/// itself has no narrower width there: on a 402-point phone on its side it shows a system
/// sheet over the whole 874 points, and its readable content guide is the safe area less
/// the margins (718), measured 2026-12-13.
struct ContentWidth: Equatable, Sendable {
    /// The widest content may be.
    var cap: CGFloat
    /// The narrowest it may be where the page has room: the tab bar's row, so a footer
    /// over the bar is never narrower than the bar and its round buttons.
    var floor: CGFloat = 0

    /// A footer's buttons over the tab bar: capped at a sheet's width, and never
    /// narrower than the bar with a round accessory at each side.
    static let footer = ContentWidth(
        cap: Theme.Size.readableWidth,
        floor: Theme.Size.tabBarPill + 2 * (Theme.Size.tabBar + Theme.Spacing.sm)
    )

    /// The width between a page's sides and its margins: what the content would have
    /// with no cap.
    static func room(page: CGFloat, sides: PageSides, margin: CGFloat) -> CGFloat {
        max(0, sides.inner(page) - 2 * max(0, margin))
    }

    /// The content's width in a page `page` wide.
    func width(page: CGFloat, sides: PageSides, margin: CGFloat) -> CGFloat {
        min(Self.room(page: page, sides: sides, margin: margin), max(cap, floor))
    }

    /// Where content `width` wide starts, from the page's left edge: centred on the
    /// screen, like the tab bar under it, and moved only as far as it must to stay
    /// inside the page's sides and margins.
    func minX(
        width: CGFloat,
        page: CGFloat,
        sides: PageSides,
        margin: CGFloat
    ) -> CGFloat {
        let edges = sides.edges(width: page, margin: margin)
        let centred = (page - width) / 2
        return min(max(centred, edges.leading), max(edges.leading, edges.trailing - width))
    }
}
