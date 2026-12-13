import CoreGraphics
import Testing
@testable import PathGlance

/// The tab bar's leading and trailing accessories: where they stand, when they fit the
/// bar's row, what stands over what, and when they show.
@Suite("The tab bar's accessories")
struct TabBarAccessoryTests {
    /// PathGlance's row: a 250-point pill of three tabs, the 54-point station button
    /// inner at the leading side, a 54-point "Now" outer at the trailing side.
    static func row(width: CGFloat, left: CGFloat = 0, right: CGFloat = 0, housing: SensorHousing = .none,
                    now: CGFloat = 54, nowPlacement: TabBarAccessoryPlacement = .outer) -> TabBarRowLayout {
        TabBarRowLayout(width: width, safeLeft: left, safeRight: right, sides: PageSides(left: left, right: right, housing: housing),
                        margin: 16, barWidth: 250, spacing: 8, edgeRoom: 4,
                        leading: .init(placement: .inner, width: 54), trailing: .init(placement: nowPlacement, width: now))
    }

    @Test func uprightOnA402PointPhoneTheStationButtonFitsAndNowRisesAboveTheBar() {
        let row = Self.row(width: 402)
        #expect(row.barMinX == 76 && row.barMaxX == 326, "The pill is centred: (402 - 250) / 2")
        #expect(row.spot(.leading) == .init(minX: 14, width: 54, isInRow: true), "76 - 8 - 54: 14 from the edge, 4 at least")
        // Now at the page margin: 402 - 16 - 54 = 332, but it has to start 8 past the pill's 326.
        #expect(row.spot(.trailing) == .init(minX: 332, width: 54, isInRow: false), "Two points short: it rises, keeping its place at the margin")
        #expect(row.hasLifted)
    }

    @Test func uprightOnA440PointPhoneBothFitTheRow() {
        let row = Self.row(width: 440)
        #expect(row.spot(.leading)?.isInRow == true)
        #expect(row.spot(.trailing) == .init(minX: 370, width: 54, isInRow: true), "440 - 16 - 54 = 370, past 345 + 8")
        #expect(Self.row(width: 440, now: 71).spot(.trailing)?.isInRow == true, "Up to 71 points wide it fits")
        #expect(Self.row(width: 440, now: 72).spot(.trailing)?.isInRow == false)
        #expect(!row.hasLifted)
    }

    @Test func onItsSideNowStandsAtThePageMarginFromTheHousingOrTheEdge() {
        // 874 wide, 62 kept clear at both sides; the housing at the right (interface landscape left).
        let right = Self.row(width: 874, left: 62, right: 62, housing: .right)
        #expect(right.spot(.trailing) == .init(minX: 742, width: 54, isInRow: true), "874 - 62 - 16 - 54")
        #expect(right.spot(.leading) == .init(minX: 250, width: 54, isInRow: true), "Beside the pill, which starts at 312")
        // The housing at the left: the right side has only the margin.
        let left = Self.row(width: 874, left: 62, right: 62, housing: .left)
        #expect(left.spot(.trailing) == .init(minX: 804, width: 54, isInRow: true), "874 - 16 - 54")
    }

    @Test func anInnerAccessoryThatDoesNotFitRisesAboveTheBarsEnd() {
        // A narrow screen: 300 wide, the pill from 25 to 275.
        let row = Self.row(width: 300, nowPlacement: .inner)
        #expect(row.spot(.leading) == .init(minX: 25, width: 54, isInRow: false), "Above the pill's leading end")
        #expect(row.spot(.trailing) == .init(minX: 221, width: 54, isInRow: false), "Above the pill's trailing end: 275 - 54")
        // Inner at the trailing side on a wide screen: beside the pill.
        #expect(Self.row(width: 874, nowPlacement: .inner).spot(.trailing) == .init(minX: 570, width: 54, isInRow: true))
        // An outer accessory at the leading side stands at the margin.
        var outer = Self.row(width: 874)
        outer.leading = .init(placement: .outer, width: 54)
        #expect(outer.spot(.leading) == .init(minX: 16, width: 54, isInRow: true))
        outer.width = 402
        #expect(outer.spot(.leading) == .init(minX: 16, width: 54, isInRow: false), "16 + 54 + 8 = 78 runs past the pill's 76: it rises")
    }

    @Test func withoutAnAccessoryThereIsNoSpot() {
        var row = Self.row(width: 402)
        row.trailing = nil
        #expect(row.spot(.trailing) == nil && !row.hasLifted)
        #expect(row.hiddenOffset(.trailing, rise: 100) == .zero)
    }

    @Test func hiddenAnInnerOneTucksBehindTheBarAndAnOuterOneLeavesByItsEdge() {
        let wide = Self.row(width: 874, left: 62, right: 62, housing: .left)
        #expect(wide.hiddenOffset(.leading, rise: 0) == CGSize(width: 62, height: 0), "Its width and the gap, towards the pill")
        #expect(wide.hiddenOffset(.trailing, rise: 0) == CGSize(width: 70, height: 0), "874 - 804: wholly past the right edge")
        var leadingOuter = wide
        leadingOuter.leading = .init(placement: .outer, width: 54)
        #expect(leadingOuter.hiddenOffset(.leading, rise: 0) == CGSize(width: -132, height: 0), "62 + 16 + 54, the housing at the left: wholly past the left edge")
        let inner = Self.row(width: 874, nowPlacement: .inner)
        #expect(inner.hiddenOffset(.trailing, rise: 0) == CGSize(width: -62, height: 0))
        // Lifted, an inner one goes down into the bar.
        #expect(Self.row(width: 300).hiddenOffset(.leading, rise: 66) == CGSize(width: 0, height: 66))
        // With Reduce Motion nothing moves: it fades.
        #expect(wide.hiddenOffset(.trailing, rise: 0, reduceMotion: true) == .zero)
    }

    @Test func fromTheBottomUpTheBarRowThenTheFooterThenWhatDidNotFit() {
        #expect(TabBarStack.order(hasFooter: false, hasLifted: false) == [.barRow])
        #expect(TabBarStack.order(hasFooter: true, hasLifted: false) == [.barRow, .footer], "What fits stays in the row under a footer")
        #expect(TabBarStack.order(hasFooter: true, hasLifted: true) == [.barRow, .footer, .lifted])
        #expect(TabBarStack.order(hasFooter: false, hasLifted: true) == [.barRow, .lifted])
        // 12 over the row; over a 40-point footer that stands 12 over the row: 64.
        #expect(TabBarStack.liftedBottom(footerHeight: nil, footerGap: 12, gap: 12) == 12)
        #expect(TabBarStack.liftedBottom(footerHeight: 40, footerGap: 12, gap: 12) == 64)
        #expect(TabBarStack.liftedBottom(footerHeight: -5, footerGap: -1, gap: -3) == 0, "Nothing is ever negative")
    }

    @Test func anAccessoryHidesWhileASheetIsUpUnlessAskedToStay() {
        #expect(TabBarStack.showsAccessory(isHidden: false, isSheetUp: false, showsOverSheets: false))
        #expect(!TabBarStack.showsAccessory(isHidden: false, isSheetUp: true, showsOverSheets: false), "The default: hidden under a sheet")
        #expect(TabBarStack.showsAccessory(isHidden: false, isSheetUp: true, showsOverSheets: true))
        #expect(!TabBarStack.showsAccessory(isHidden: true, isSheetUp: false, showsOverSheets: true), "Its owner's word comes first")
    }
}
