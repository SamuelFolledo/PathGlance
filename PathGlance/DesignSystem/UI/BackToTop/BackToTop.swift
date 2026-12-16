import CoreGraphics

/// When a scrolling list offers a way back to where it begins: its "home".
///
/// The home is the content the list rests at: the top of what scrolls, or, in a list
/// that opens somewhere in its middle, the item it opens on (the next train). The room
/// is what of the scroll view nothing lies over: its height less the header, any pinned
/// bar, the tab bar and the keyboard.
///
/// The way back is offered when the home is no longer in the room **and** the list has
/// been moved from home by at least the smaller of six items and three fifths of the
/// room. It goes again as soon as the list is back inside that distance. Nothing is
/// remembered from one answer to the next, so the same place always gives the same
/// answer, whichever way the list came to it: by a finger, a jump or another item height.
struct BackToTop: Equatable, Sendable {
    /// How far the list has been moved from home, in points: above zero when scrolled
    /// on past it (the home has gone up), below zero when scrolled back before it (the
    /// home has gone down).
    var distance: CGFloat
    /// The height of the room: the scroll view's, less everything that lies over it.
    var room: CGFloat
    /// The height of the home itself: an item's, or zero when home is the content's top.
    var homeHeight: CGFloat = 0
    /// The height of one item, for a list of items of one height; `nil` for content
    /// that has no rows, where only the room counts.
    var itemHeight: CGFloat?

    /// How many items the list may be moved before the way back is offered.
    static let items = 6
    /// The share of the room it may be moved, when that is less than the items.
    static let share: CGFloat = 3.0 / 5.0
    /// Positions are rounded to pixels: half a point either way is the same place.
    static let slack: CGFloat = 0.5

    /// A scroll view as it reports itself: `top` is how far down the content the top of
    /// the room lies (the content offset plus what covers the top), `home` the same
    /// figure with the list at home, `height` the scroll view's own height and `covered`
    /// what lies over it at the top and the bottom together.
    init(
        top: CGFloat,
        home: CGFloat = 0,
        height: CGFloat,
        covered: CGFloat,
        homeHeight: CGFloat = 0,
        itemHeight: CGFloat? = nil
    ) {
        self.init(
            distance: top - home,
            room: max(height - covered, 0),
            homeHeight: homeHeight,
            itemHeight: itemHeight
        )
    }

    init(
        distance: CGFloat,
        room: CGFloat,
        homeHeight: CGFloat = 0,
        itemHeight: CGFloat? = nil
    ) {
        self.distance = distance
        self.room = room
        self.homeHeight = max(homeHeight, 0)
        self.itemHeight = itemHeight
    }

    /// How far from home the list has to be: six items or three fifths of the room,
    /// whichever is less. Without an item height, three fifths of the room.
    var threshold: CGFloat {
        let byRoom = BackToTop.share * room
        guard let itemHeight, itemHeight > 0 else { return byRoom }
        return min(CGFloat(BackToTop.items) * itemHeight, byRoom)
    }

    /// Whether any of the home is still in the room. A home with no height (the
    /// content's top) is in the room while the list has not been scrolled on past it.
    var homeIsInView: Bool {
        // Where the home's top lies, counted down from the top of the room.
        let top = -distance
        guard top < room - BackToTop.slack else { return false }
        return homeHeight > 0 ? top + homeHeight > BackToTop.slack : top > -BackToTop.slack
    }

    /// Whether the way back is offered.
    var isShown: Bool {
        room > 0 && !homeIsInView && abs(distance) >= threshold - BackToTop.slack
    }
}
