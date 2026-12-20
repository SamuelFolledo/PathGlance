import CoreGraphics
import Testing
@testable import PathGlance

/// The tab bar's leading and trailing accessories: where they stand, when they fit the
/// bar's row, what stands over what, and when they show.
@Suite("The tab bar's accessories")
struct TabBarAccessoryTests {
    /// PathGlance's row: a 250-point pill of three tabs, the 54-point station button
    /// inner at the leading side, a 54-point "Now" outer at the trailing side.
    static func row(
        width: CGFloat,
        left: CGFloat = 0,
        right: CGFloat = 0,
        housing: SensorHousing = .none,
        now: CGFloat = 54,
        nowPlacement: TabBarAccessoryPlacement = .outer,
        followsBar: Bool = false
    ) -> TabBarRowLayout {
        TabBarRowLayout(
            width: width,
            safeLeft: left,
            safeRight: right,
            sides: PageSides(left: left, right: right, housing: housing),
            margin: 16,
            barWidth: 250,
            spacing: 8,
            edgeRoom: 4,
            leading: .init(placement: .inner, width: 54),
            trailing: .init(placement: nowPlacement, width: now),
            outerFollowsBar: followsBar
        )
    }

    @Test(
        arguments: [(true, false, true), (true, true, false), (false, true, false), (false, false, false)] as [(Bool, Bool, Bool)]
    )
    func anOuterAccessoryFollowsTheBarOnlyWithACompactWidthAndARegularHeight(
        compactWidth: Bool,
        compactHeight: Bool,
        follows: Bool
    ) {
        // Upright on a phone (compact, regular): beside the bar. On its side the height is
        // compact on every phone, the Max's regular width or a smaller phone's compact one
        // alike: at the screen's edge. An iPad (regular, regular): at the edge.
        #expect(
            TabBarRowLayout.outerFollowsBar(
                horizontalCompact: compactWidth,
                verticalCompact: compactHeight
            ) == follows
        )
    }

    @Test func uprightOnA402PointPhoneNowStandsBesideTheBarAndSlidesFromIt() {
        let row = Self.row(width: 402, followsBar: true)
        #expect(row.placement(.trailing) == .inner, "Outer, but upright it follows the bar")
        #expect(
            row.spot(.trailing) == .init(minX: 334, width: 54, isInRow: true),
            "326 + 8; it ends at 388, 14 from the edge like the station button"
        )
        #expect(
            row.spot(.leading) == .init(minX: 14, width: 54, isInRow: true),
            "Symmetric with the station button"
        )
        #expect(!row.hasLifted)
        #expect(
            row.hiddenOffset(.trailing) == CGSize(width: -62, height: 0),
            "Tucked behind the bar: its width and the gap"
        )
        // Too wide for the row beside the bar: it rises, and comes and goes by the screen's edge.
        let wide = Self.row(width: 402, now: 80, followsBar: true)
        #expect(
            wide.spot(.trailing) == .init(minX: 246, width: 80, isInRow: false),
            "Over the pill's trailing end: 326 - 80"
        )
        #expect(
            wide.hiddenOffset(.trailing) == CGSize(width: 156, height: 0),
            "402 - 246: out by the right edge, not into the bar"
        )
    }

    @Test func uprightOnA402PointPhoneTheStationButtonFitsAndNowRisesAboveTheBar() {
        let row = Self.row(width: 402)
        #expect(row.barMinX == 76 && row.barMaxX == 326, "The pill is centred: (402 - 250) / 2")
        #expect(
            row.spot(.leading) == .init(minX: 14, width: 54, isInRow: true),
            "76 - 8 - 54: 14 from the edge, 4 at least"
        )
        // Now at the page margin: 402 - 16 - 54 = 332, but it has to start 8 past the pill's 326.
        #expect(
            row.spot(.trailing) == .init(minX: 332, width: 54, isInRow: false),
            "Two points short: it rises, keeping its place at the margin"
        )
        #expect(row.hasLifted)
    }

    @Test func uprightOnA440PointPhoneBothFitTheRow() {
        let row = Self.row(width: 440)
        #expect(row.spot(.leading)?.isInRow == true)
        #expect(
            row.spot(.trailing) == .init(minX: 370, width: 54, isInRow: true),
            "440 - 16 - 54 = 370, past 345 + 8"
        )
        #expect(
            Self.row(width: 440, now: 71).spot(.trailing)?.isInRow == true,
            "Up to 71 points wide it fits"
        )
        #expect(Self.row(width: 440, now: 72).spot(.trailing)?.isInRow == false)
        #expect(!row.hasLifted)
    }

    @Test func onItsSideNowStandsAtThePageMarginFromTheHousingOrTheEdge() {
        // 874 wide, 62 kept clear at both sides; the housing at the right (interface landscape left).
        let right = Self.row(
            width: 874,
            left: 62,
            right: 62,
            housing: .right
        )
        #expect(
            right.spot(.trailing) == .init(minX: 742, width: 54, isInRow: true),
            "874 - 62 - 16 - 54"
        )
        #expect(
            right.spot(.leading) == .init(minX: 250, width: 54, isInRow: true),
            "Beside the pill, which starts at 312"
        )
        // The housing at the left: Now still stands where the header's right button does,
        // inside the screen's own inset (2026-12-13; at 804, the page's side, until then).
        let left = Self.row(
            width: 874,
            left: 62,
            right: 62,
            housing: .left
        )
        #expect(
            left.spot(.trailing) == .init(minX: 742, width: 54, isInRow: true),
            "874 - 62 - 16 - 54, level with the header's end button"
        )
        var pageSides = left
        pageSides.alignsWithHeader = false
        #expect(
            pageSides.spot(.trailing) == .init(minX: 804, width: 54, isInRow: true),
            "Off, it keeps to the page's side: 874 - 16 - 54"
        )
    }

    @Test func anInnerAccessoryThatDoesNotFitRisesAboveTheBarsEnd() {
        // A narrow screen: 300 wide, the pill from 25 to 275.
        let row = Self.row(width: 300, nowPlacement: .inner)
        #expect(
            row.spot(.leading) == .init(minX: 25, width: 54, isInRow: false),
            "Above the pill's leading end"
        )
        #expect(
            row.spot(.trailing) == .init(minX: 221, width: 54, isInRow: false),
            "Above the pill's trailing end: 275 - 54"
        )
        // Inner at the trailing side on a wide screen: beside the pill.
        #expect(
            Self.row(width: 874, nowPlacement: .inner).spot(.trailing) == .init(
                minX: 570,
                width: 54,
                isInRow: true
            )
        )
        // An outer accessory at the leading side stands at the margin.
        var outer = Self.row(width: 874)
        outer.leading = .init(placement: .outer, width: 54)
        #expect(outer.spot(.leading) == .init(minX: 16, width: 54, isInRow: true))
        outer.width = 402
        #expect(
            outer.spot(.leading) == .init(minX: 16, width: 54, isInRow: false),
            "16 + 54 + 8 = 78 runs past the pill's 76: it rises"
        )
    }

    @Test func withoutAnAccessoryThereIsNoSpot() {
        var row = Self.row(width: 402)
        row.trailing = nil
        #expect(row.spot(.trailing) == nil && !row.hasLifted)
        #expect(row.hiddenOffset(.trailing) == .zero)
    }

    @Test func hiddenAnInnerOneTucksBehindTheBarAndAnOuterOneLeavesByItsEdge() {
        let wide = Self.row(
            width: 874,
            left: 62,
            right: 62,
            housing: .left
        )
        #expect(
            wide.hiddenOffset(.leading) == CGSize(width: 62, height: 0),
            "Its width and the gap, towards the pill"
        )
        #expect(
            wide.hiddenOffset(.trailing) == CGSize(width: 132, height: 0),
            "874 - 742: wholly past the right edge"
        )
        var leadingOuter = wide
        leadingOuter.leading = .init(placement: .outer, width: 54)
        #expect(
            leadingOuter.hiddenOffset(.leading) == CGSize(width: -132, height: 0),
            "62 + 16 + 54: wholly past the left edge"
        )
        let inner = Self.row(width: 874, nowPlacement: .inner)
        #expect(inner.hiddenOffset(.trailing) == CGSize(width: -62, height: 0))
        // Lifted, even an inner one leaves by its edge of the screen (2026-12-13; it went
        // down into the bar until then).
        #expect(
            Self.row(width: 300).hiddenOffset(.leading) == CGSize(width: -79, height: 0),
            "25 + 54"
        )
        // With Reduce Motion nothing moves: it fades.
        #expect(wide.hiddenOffset(.trailing, reduceMotion: true) == .zero)
    }

    @Test func fromTheBottomUpTheBarRowThenTheFooterThenWhatDidNotFit() {
        #expect(TabBarStack.order(hasFooter: false, hasLifted: false) == [.barRow])
        #expect(
            TabBarStack.order(hasFooter: true, hasLifted: false) == [.barRow, .footer],
            "What fits stays in the row under a footer"
        )
        #expect(TabBarStack.order(hasFooter: true, hasLifted: true) == [.barRow, .footer, .lifted])
        #expect(TabBarStack.order(hasFooter: false, hasLifted: true) == [.barRow, .lifted])
        // 12 over the row; over a 40-point footer that stands 12 over the row: 64.
        #expect(TabBarStack.liftedBottom(footerHeight: nil, footerGap: 12, gap: 12) == 12)
        #expect(TabBarStack.liftedBottom(footerHeight: 40, footerGap: 12, gap: 12) == 64)
        #expect(
            TabBarStack.liftedBottom(footerHeight: -5, footerGap: -1, gap: -3) == 0,
            "Nothing is ever negative"
        )
    }

    @Test func anAccessoryHidesWhileASheetIsUpUnlessAskedToStay() {
        #expect(
            TabBarStack.showsAccessory(isHidden: false, isSheetUp: false, showsOverSheets: false)
        )
        #expect(
            !TabBarStack.showsAccessory(isHidden: false, isSheetUp: true, showsOverSheets: false),
            "The default: hidden under a sheet"
        )
        #expect(TabBarStack.showsAccessory(isHidden: false, isSheetUp: true, showsOverSheets: true))
        #expect(
            !TabBarStack.showsAccessory(isHidden: true, isSheetUp: false, showsOverSheets: true),
            "Its owner's word comes first"
        )
    }

    /// Hidden behind the bar it is taken out of the hierarchy, so VoiceOver cannot read
    /// it; it stays, hidden, only until its width has been measured once.
    @Test func aHiddenAccessoryIsNotThereOnceItsWidthIsKnown() {
        #expect(TabBarStack.isPresent(shows: true, isMeasured: true))
        #expect(TabBarStack.isPresent(shows: true, isMeasured: false))
        #expect(
            TabBarStack.isPresent(shows: false, isMeasured: false),
            "Drawn hidden once, for its width"
        )
        #expect(
            !TabBarStack.isPresent(shows: false, isMeasured: true),
            "Hidden and measured: gone"
        )
    }
}
