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
    static func indicator(
        position: CGFloat,
        count: Int,
        width: CGFloat
    ) -> (x: CGFloat, width: CGFloat) {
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

/// What a pager does when its size changes (the phone turned, a window resized): the
/// selection is the one thing that says which page is chosen; the pager is put back at
/// it, at once and without an animation, and nothing the pager reports while its size
/// changes chooses another page or moves the tabs (the owner, 2026-12-13: "dragging the
/// inline in landscape and going back to portrait mode switched the selected tab from
/// inline to rectangle, but it was still showing the inline as selected … make sure this
/// wont be an issue at all").
///
/// A swipe held while the size changed is not a choice: when it ends the pager goes
/// back to the selection.
// TODO: iOS-65 FolledoUI's pager (and its carousel) keep the selection as their one source of truth across a size change.
struct PagerTurn: Equatable, Sendable {
    /// How long after a change of size the pager is put back at its selection once
    /// more, and listened to again: past a turn's own animation (about 0.4 s).
    static let settleDelay: Double = 0.45

    /// The size changed and the pager has not been put back at its selection yet.
    private(set) var needsRealign = false
    /// A finger has the pages, or they coast after it.
    private(set) var isSwiping = false

    /// The pager's size changed.
    mutating func sizeChanged() { needsRealign = true }

    /// A finger took the pages, or they came to rest.
    mutating func swiping(_ swiping: Bool) { isSwiping = swiping }

    /// Whether to put the pager at its selection now: its size changed, and no finger
    /// holds it (one that does is waited for).
    var realignsNow: Bool { needsRealign && !isSwiping }

    /// The pager stands at its selection again.
    mutating func realigned() { needsRealign = false }

    /// A finger moved the pages since they last came to rest: only then may where they
    /// rest choose (a strip that came to rest after a scroll made by code, or a strip
    /// drawn anew, chooses nothing).
    private(set) var fingerMoved = false

    /// The scroll view's phase changed: `isFinger` while a finger has the pages,
    /// `isMoving` while anything moves them.
    mutating func phase(isFinger: Bool, isMoving: Bool) {
        if isFinger { fingerMoved = true }
        if isSwiping != isMoving { isSwiping = isMoving }
    }

    /// Whether a strip that came to rest may hand its choice on: a finger moved it,
    /// and its size is not changing. Asked once a rest: it forgets the finger.
    mutating func choosesOnRest() -> Bool {
        defer { fingerMoved = false }
        return fingerMoved && !needsRealign
    }

    /// Whether what the pager says of where it is means nothing just now.
    var ignoresPlace: Bool { needsRealign }

    /// The selection a pager that came to rest showing `page` makes, or `nil` to keep
    /// `selection`: nothing while its size is changing or it has to be put back.
    func landed<ID: Equatable>(page: ID?, selection: ID?) -> ID? {
        guard !needsRealign, let page, page != selection else { return nil }
        return page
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
    /// Where the pager stands with its size and its selection (`PagerTurn`).
    private(set) var turn = PagerTurn()
    private var last: CGFloat?

    nonisolated init() {}

    /// The pager moved: it is `offset` along, each page `pageWidth` wide, of `count`.
    /// Not heard while its size changes.
    func moved(offset: CGFloat, pageWidth: CGFloat, count: Int) {
        guard !turn.ignoresPlace else { return }
        last = TabSlide.position(offset: offset, pageWidth: pageWidth, count: count)
        if turn.isSwiping { publish(count: count) }
    }

    /// A finger took the pages, or they came to rest. `count` is how many pages there are.
    func swiping(_ swiping: Bool, count: Int) {
        if turn.isSwiping != swiping { turn.swiping(swiping) }
        if swiping, !turn.ignoresPlace { publish(count: count) } else { clear() }
    }

    /// The pager's size changed: the tabs stand at the selection until it is put back there.
    func sizeChanged() {
        turn.sizeChanged()
        clear()
    }

    /// The pager stands at its selection again.
    func realigned() {
        if turn.needsRealign { turn.realigned() }
        last = nil
    }

    /// The selection a pager that came to rest showing `page` makes, or `nil` to keep it.
    func landed<ID: Equatable>(page: ID?, selection: ID?) -> ID? {
        turn.landed(page: page, selection: selection)
    }

    /// Nothing is in flight: the pager went away, or is another pager now.
    func reset() {
        if turn.isSwiping { turn.swiping(false) }
        clear()
    }

    private func clear() {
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
