import SwiftUI

/// What one banner says. Built by the screen that shows it; the banner itself knows
/// nothing about issues.
struct IssueBannerItem: Identifiable, Equatable {
    let id: String
    var symbol: String
    var color: Color
    var title: String
    var subtitle: String
    /// When it was last heard about: "8:40 PM".
    var time: String
}

/// What a banner is drawn on (decided 2026-12-12: "make banners have a solid
/// background"). The fill is two layers: the colour of what the banner stands on,
/// opaque, and the banner's own colour over it at `tint`. Over a plain page that is
/// the picture a see-through fill gave; over rows, a blur or glass, nothing shows
/// through.
// TODO: iOS-69 A candidate default for FolledoUI's banner: solid, tinted over its surface.
enum BannerSurface {
    /// The banner's colour over the surface.
    static let tint: Double = 0.14
    /// The banner's colour in its one-point outline.
    static let border: Double = 0.45
    /// The surface itself: nothing behind a banner shows through it.
    static let base: Double = 1

    /// The fill's layers, bottom first, as the share of each colour drawn.
    static let layers: [(isSurface: Bool, opacity: Double)] = [(true, base), (false, tint)]
}

/// Whether the banners of a header leave with the header's title. **They never do,
/// unless the screen asks**: a banner says something is up and stays in view. A screen
/// whose header is tall for the room it has may ask for `withTitleOnACompactPhone`
/// (the owner, 2026-12-12: "the same logic to hide/show the from station title on the
/// banner, but only in landscape. This shouldnt be the default behavior for banners"):
/// then, on a phone in compact height (a phone on its side) and nowhere else, the
/// banners show while the title shows and go when the title gives way. Upright, on an
/// iPad and in any regular height they stay, whatever the title does.
// TODO: iOS-65 A parameter of FolledoUI's banner stack and header, off by default: banners leave with the title in compact height on a phone.
enum BannerHiding: Equatable, Sendable {
    case never
    case withTitleOnACompactPhone

    /// Whether the banners are hidden now. `titleIsShown` is the header's own rule for
    /// its title, whatever that is; the banners only follow it.
    func hides(titleIsShown: Bool, compactHeight: Bool, isPhone: Bool) -> Bool {
        self == .withTitleOnACompactPhone && !titleIsShown && compactHeight && isPhone
    }
}

/// Which banner of a stack shows when the banners change, and the room its dots take.
enum BannerPaging {
    /// From a banner's bottom edge to the top of the dots under it.
    static let dotsGap: CGFloat = 6

    /// The height under the banners that the page dots stand in: the gap and a dot when
    /// there are dots (two banners or more), nothing otherwise. With `reserves`, a
    /// single banner keeps that room too, empty.
    static func dotsRoom(count: Int, reserves: Bool) -> CGFloat {
        count > 1 || (reserves && count == 1) ? dotsGap + PageDotMetrics.dot : 0
    }

    /// A banner was put away: the one after it takes its place, or the one before when
    /// it was the last. `nil` when it was the only one, or is not among them.
    static func page(afterDismissing id: String, in ids: [String]) -> String? {
        guard let at = ids.firstIndex(of: id) else { return nil }
        return ids.indices.contains(at + 1) ? ids[at + 1] : (at > 0 ? ids[at - 1] : nil)
    }

    /// The banners changed under the stack: it stays on its page while that is still
    /// there, and otherwise goes to the first.
    static func page(keeping current: String?, in ids: [String]) -> String? {
        if let current, !ids.contains(current) { return ids.first }
        return current
    }
}
