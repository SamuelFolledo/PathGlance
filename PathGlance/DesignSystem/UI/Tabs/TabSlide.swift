import CoreGraphics
import Observation

// TODO: iOS-69 TabSlide and PagerProgress move to FolledoUI with UnderlineTabs and the pager: the pager reports, the tabs follow.
// UsualSpots' pager (`UI.TabView.pager`, looked 2026-12-12) moves its pages with the finger but changes its tabs' selection
// only when the swipe lands; an indicator that follows the swipe does not exist there. This is PathGlance's, offered as the default.
/// Where the underline of a row of tabs stands while their pages are swiped, and which
/// tab's name is emphasised (the owner, 2026-12-12: the indicator should "be more
/// responsive when doing our swipe to switch gesture, right now there is a pretty long
/// delay before it switches to our actual tab").
///
/// A pager's place is a number of pages: 0 is the first page at rest, 1 the second,
/// 0.5 half-way between them. The tabs are of one width, side by side.
enum TabSlide {
    /// The pager's place from how far it is scrolled sideways: `offset` over the width
    /// of one page, held between the first page and the last. `nil` when there is no
    /// page or no width to count in.
    static func position(offset: CGFloat, pageWidth: CGFloat, count: Int) -> CGFloat? {
        guard count > 0, pageWidth > 0, offset.isFinite else { return nil }
        return min(max(offset / pageWidth, 0), CGFloat(count - 1))
    }

    /// The underline in a row `width` wide of `count` tabs: as wide as one tab, and as
    /// far along as the pager is, in proportion.
    static func indicator(position: CGFloat, count: Int, width: CGFloat) -> (x: CGFloat, width: CGFloat) {
        guard count > 0, width > 0 else { return (0, 0) }
        let tab = width / CGFloat(count)
        return (min(max(position, 0), CGFloat(count - 1)) * tab, tab)
    }

    /// The tab whose name is emphasised: the one the pager is nearest. It changes the
    /// moment a swipe passes half-way, not when the page comes to rest.
    static func leading(position: CGFloat, count: Int) -> Int? {
        guard count > 0 else { return nil }
        return min(max(Int((position + 0.5).rounded(.down)), 0), count - 1)
    }
}

/// What a pager says of a swipe in flight, for its tabs to follow without the screen
/// around them being drawn again: only the views that read `position` or `leading` are.
///
/// It speaks only while a finger moves the pages or they coast to rest after it. A
/// page turned by a tap on a tab, and a pager at rest, say nothing (`position` is
/// `nil`): the tabs then stand at the selection and move as a tap moves them.
@Observable @MainActor
final class PagerProgress {
    /// Where the pager is, in pages, while a swipe is in flight.
    private(set) var position: CGFloat?
    /// The page the swipe is nearest: it changes at half-way.
    private(set) var leading: Int?
    private var isSwiping = false
    private var last: CGFloat?

    nonisolated init() {}

    /// The pager moved: it is `offset` along, each page `pageWidth` wide, of `count`.
    func moved(offset: CGFloat, pageWidth: CGFloat, count: Int) {
        last = TabSlide.position(offset: offset, pageWidth: pageWidth, count: count)
        if isSwiping { publish(count: count) }
    }

    /// A finger took the pages, or they came to rest. `count` is how many pages there are.
    func swiping(_ swiping: Bool, count: Int) {
        isSwiping = swiping
        if swiping { publish(count: count) } else { reset() }
    }

    /// Nothing is in flight: the pager went away, or is another pager now.
    func reset() {
        isSwiping = false
        if position != nil { position = nil }
        if leading != nil { leading = nil }
    }

    private func publish(count: Int) {
        guard let last else { return }
        if position != last { position = last }
        let lead = TabSlide.leading(position: last, count: count)
        if leading != lead { leading = lead }
    }
}
