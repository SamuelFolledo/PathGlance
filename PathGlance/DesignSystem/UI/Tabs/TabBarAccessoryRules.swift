import CoreGraphics

// TODO: iOS-65 FolledoUI's tab container owns its accessories: a leading and a trailing one, each pinned inner (beside the bar)
// or outer (at the page's side), the same height as the bar and level with it, in the bar's row where they fit and lifted above
// the bar (and above a footer) where they do not; hidden while a sheet is up unless asked. Decided by the owner 2026-12-13.
// UsualSpots has one, the checked-in spot button, placed by hand beside its system tab bar (`CheckedInSpotButtonViewModel.center`):
// its 8-point gap and its hiding while a sheet is up are the same rules as here.

/// Where an accessory of the tab bar is pinned, and where it comes from and goes to.
enum TabBarAccessoryPlacement: Equatable, Sendable {
    /// Pinned to the bar, `spacing` from its side; slides out from behind the bar and back.
    case inner
    /// Pinned to the screen's edge, inside the page's sides (`PageSides`) and margin;
    /// slides in from that edge and out to it.
    case outer
}

/// Which end of the tab bar an accessory belongs to.
enum TabBarAccessorySide: Equatable, Sendable, CaseIterable {
    case leading
    case trailing
}

/// Where a tab bar and its accessories stand in their row: the bar centred on the
/// screen, each accessory beside it (inner) or at the page's side (outer), **in the bar's
/// row when it fits there**, and lifted above the bar (and above a footer) when it does
/// not (the owner, 2026-12-13: "If possible (if it fits, looks good on 3 items on tabbar),
/// try to fit, if not these accessory buttons can be on top of the tabbar").
///
/// It fits when it stays `spacing` clear of the bar and inside the screen: an inner one
/// at least `edgeRoom` from the screen's own inset, an outer one at the page's side plus
/// its margin by construction. Each accessory is judged alone, so a leading one can stay
/// in the row while the trailing one rises. Positions are from the screen's left edge;
/// the app is laid out left to right.
struct TabBarRowLayout: Equatable, Sendable {
    struct Accessory: Equatable, Sendable {
        var placement: TabBarAccessoryPlacement
        var width: CGFloat
    }

    /// Where one accessory stands.
    struct Spot: Equatable, Sendable {
        var minX: CGFloat
        var width: CGFloat
        /// In the bar's row; otherwise lifted above it.
        var isInRow: Bool
        var maxX: CGFloat { minX + width }
    }

    /// The row's width, from screen edge to screen edge.
    var width: CGFloat
    /// What the screen keeps clear at its left and right.
    var safeLeft: CGFloat = 0
    var safeRight: CGFloat = 0
    /// The page's sides (the housing's inset on its side only).
    var sides = PageSides.none
    /// The page margin an outer accessory keeps from the page's side.
    var margin: CGFloat
    var barWidth: CGFloat
    /// Between the bar and an accessory: the least gap in the row.
    var spacing: CGFloat
    /// The least room between an inner accessory and the screen's own inset.
    var edgeRoom: CGFloat
    var leading: Accessory?
    var trailing: Accessory?
    /// An outer accessory stands beside the bar and slides from it, as an inner one does:
    /// on a phone held upright (`outerFollowsBar(horizontalCompact:verticalCompact:)`).
    var outerFollowsBar = false
    /// An outer accessory at the screen's edge stands where the header's end buttons do:
    /// the margin inside the screen's own inset on each side, the same at both sides (the
    /// header's row keeps both insets). Off, it keeps to the page's sides (`PageSides`).
    var alignsWithHeader = true

    /// Whether an outer accessory follows the bar (the owner, 2026-12-13: "on a iphone
    /// portrait mode with compact width, to make outer accessory … still be pinned to
    /// tabbar … but on landscape … pinned … to the screen's edge … let's make this the
    /// default behavior"): with a compact width and a regular height, which is a phone held
    /// upright (and a narrow iPad window). A phone on its side has a compact height whatever
    /// its width (the Max and Plus phones report a regular width there, the others a
    /// compact one), so "landscape" is read from the height, not the width.
    static func outerFollowsBar(horizontalCompact: Bool, verticalCompact: Bool) -> Bool {
        horizontalCompact && !verticalCompact
    }

    /// Where the accessory at `side` is pinned now: an outer one is inner while it follows
    /// the bar.
    func placement(_ side: TabBarAccessorySide) -> TabBarAccessoryPlacement? {
        guard let accessory = accessory(side) else { return nil }
        return accessory.placement == .outer && outerFollowsBar ? .inner : accessory.placement
    }

    /// The bar's left edge: centred on the screen.
    var barMinX: CGFloat { (width - barWidth) / 2 }
    var barMaxX: CGFloat { barMinX + barWidth }

    func accessory(_ side: TabBarAccessorySide) -> Accessory? {
        side == .leading ? leading : trailing
    }

    /// Where the accessory at `side` stands, or `nil` without one.
    func spot(_ side: TabBarAccessorySide) -> Spot? {
        guard let accessory = accessory(side), let placement = placement(side) else { return nil }
        let w = max(0, accessory.width)
        // An outer one at the header's edges, or at the page's sides.
        let left = alignsWithHeader ? safeLeft : sides.leading
        let right = alignsWithHeader ? safeRight : sides.trailing
        switch (side, placement) {
        case (.leading, .inner):
            let x = barMinX - spacing - w
            return x >= safeLeft + edgeRoom ? Spot(minX: x, width: w, isInRow: true) : Spot(
                minX: barMinX,
                width: w,
                isInRow: false
            )
        case (.trailing, .inner):
            let x = barMaxX + spacing
            return x + w <= width - safeRight - edgeRoom ? Spot(minX: x, width: w, isInRow: true) : Spot(minX: barMaxX - w, width: w, isInRow: false)
        case (.leading, .outer):
            let x = left + margin
            return Spot(minX: x, width: w, isInRow: x + w + spacing <= barMinX)
        case (.trailing, .outer):
            let x = width - right - margin - w
            return Spot(minX: x, width: w, isInRow: x >= barMaxX + spacing)
        }
    }

    /// Whether any accessory stands above the bar.
    var hasLifted: Bool {
        TabBarAccessorySide.allCases.contains { spot($0)?.isInRow == false }
    }

    /// How far sideways an accessory stands while hidden, from where it is shown: one
    /// pinned to the bar and in its row tucked behind the bar (by its width and the gap);
    /// every other one wholly past its edge of the screen, **a lifted one too, whatever it
    /// is pinned to** (the owner, 2026-12-13: when they sit above the tab bar or the footer
    /// "pin rules stay the same, but animate from and to from the screen's edge"). With
    /// Reduce Motion nothing moves and it only fades.
    func hiddenOffset(_ side: TabBarAccessorySide, reduceMotion: Bool = false) -> CGSize {
        guard !reduceMotion, let placement = placement(
            side
        ), let spot = spot(side) else { return .zero }
        if placement == .inner, spot.isInRow {
            let dx = spot.width + spacing
            return CGSize(width: side == .leading ? dx : -dx, height: 0)
        }
        return CGSize(width: side == .leading ? -spot.maxX : width - spot.minX, height: 0)
    }
}

/// What stands over what at the bottom of a screen with tabs, from the bottom up, and how
/// high the lifted accessories stand (the owner, 2026-12-13: "if there is a footer view
/// (e.g. save/cancel buttons in path glance), then these accessory buttons should be on
/// top of the footer view").
///
/// - The bar's row: the tab bar, and every accessory that fits beside it. An accessory
///   in the row stays there whether or not a footer shows.
/// - The page's footer, when one shows (Cancel and Save), `footerGap` above the row.
/// - The accessories that did not fit the row, `gap` above whatever is highest of those.
enum TabBarStack {
    enum Part: Equatable, Sendable {
        case barRow
        case footer
        case lifted
    }

    /// The parts that show, from the bottom up.
    static func order(hasFooter: Bool, hasLifted: Bool) -> [Part] {
        [.barRow] + (hasFooter ? [.footer] : []) + (hasLifted ? [.lifted] : [])
    }

    /// How far above the bar row's top the lifted accessories' lower edge stands: `gap`
    /// over the row, or over the footer when one shows (`footerHeight`, standing
    /// `footerGap` over the row).
    static func liftedBottom(footerHeight: CGFloat?, footerGap: CGFloat, gap: CGFloat) -> CGFloat {
        let footer = footerHeight.map { max(0, $0) + max(0, footerGap) } ?? 0
        return footer + max(0, gap)
    }

    /// Whether an accessory shows: its owner has not hidden it, and no sheet or popup is
    /// up unless it is asked to stay over them (the owner, 2026-12-13: "These accessory
    /// buttons should all be hidden by default when a sheet shows up unlike tabbar who
    /// can still be visible (however, it can be toggled to always show as well)").
    static func showsAccessory(isHidden: Bool, isSheetUp: Bool, showsOverSheets: Bool) -> Bool {
        !isHidden && (!isSheetUp || showsOverSheets)
    }

    /// Whether an accessory is in the view hierarchy at all: while it shows (and while
    /// it slides out, which its transition keeps), and, hidden, only until its width has
    /// been measured once (`isMeasured`), so its first slide in starts from where its
    /// width puts it. Hidden and measured, it is not there, so VoiceOver and XCTest
    /// cannot find it (2026-12-20: hidden behind the bar with `accessibilityHidden`, it
    /// was still found).
    static func isPresent(shows: Bool, isMeasured: Bool) -> Bool {
        shows || !isMeasured
    }
}
