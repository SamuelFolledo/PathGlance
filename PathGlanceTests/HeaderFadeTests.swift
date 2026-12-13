import Foundation
import SwiftUI
import Testing
@testable import PathGlance

/// How long things take to move: between a quarter and half a second, by how much changes.
@Suite("Animation durations")
struct MotionDurationTests {
    @Test func oneChangeTakesAQuarterSecondAndEachFurtherOneALittleMore() {
        #expect(Theme.Motion.duration(changes: 1) == 0.25)
        #expect(abs(Theme.Motion.duration(changes: 2) - 0.30) < 0.0001)
        #expect(abs(Theme.Motion.duration(changes: 3) - 0.35) < 0.0001)
        #expect(abs(Theme.Motion.duration(changes: 4) - 0.40) < 0.0001)
    }

    @Test(arguments: [-3, 0, 1, 2, 5, 6, 7, 40, 1000])
    func noDurationLeavesTheRange(changes: Int) {
        let duration = Theme.Motion.duration(changes: changes)
        #expect(duration >= Theme.Motion.shortest && duration <= Theme.Motion.longest)
    }

    @Test func aWholeSectionTakesTheLongestAndNothingOrLessThanOneCountsAsOne() {
        #expect(Theme.Motion.duration(changes: 6) == 0.5)
        #expect(Theme.Motion.duration(changes: 60) == 0.5)
        #expect(Theme.Motion.duration(changes: 0) == Theme.Motion.duration(changes: 1))
        #expect(Theme.Motion.shortest == 0.25 && Theme.Motion.longest == 0.5)
    }

    @Test func moreChangesNeverTakeLess() {
        let durations = (1...12).map(Theme.Motion.duration(changes:))
        #expect(durations == durations.sorted())
    }

    @Test func thePreviewsKeepTheShortestTime() {
        #expect(PreviewMotion.duration == Theme.Motion.shortest)
    }
}

/// The header's fade: where it ends, where it is fully on, how its blurs are stacked,
/// how its tint runs, and the same fade behind the tab bar.
@Suite("A page's sides and what stays pinned")
struct PageSidesTests {
    @Test func aPagesWordsKeepInsideItsSidesAndItsBackgroundsReachOutAcrossThem() {
        // A phone on its side keeps 62 points clear at each end (measured 2026-12-12).
        let sides = PageSides(leading: 62, trailing: 62)
        #expect(sides.total == 124 && sides.inner(874) == 750, "The columns are fitted in the 750 points between the sides")
        #expect(sides.bleed.leading == -62 && sides.bleed.trailing == -62, "A card reaches back out by as much, to end where it does upright")
        #expect(PageSides.none.inner(402) == 402 && PageSides.none.bleed.leading == 0 && PageSides.none.bleed.trailing == 0, "Upright nothing changes")
        #expect(PageSides(leading: 59.6, trailing: 0).leading == 60 && PageSides(leading: -4, trailing: -1) == .none, "Whole points, never under zero")
        #expect(PageSides(leading: 62, trailing: 62).inner(100) == 0, "A page narrower than its sides has no room, not a negative one")
        #expect(PageSides(leading: 62, trailing: 0) != PageSides(leading: 0, trailing: 62))
    }

    /// The list's inset is the header at rest; only what is drawn follows a part that
    /// comes and goes with the scrolling. (A banner of 80 leaving moved the inset by
    /// 80, the list's first row with it, and the banner came back: 2026-12-12.)
    @Test(arguments: [(80, 80, 228, 0, 228), (80, 0, 228, 80, 148), (80, 92, 228, -12, 240), (0, 80, 148, -80, 228), (0, 0, 148, 0, 148), (300, 0, 228, 300, 0)]
          as [(CGFloat, CGFloat, CGFloat, CGFloat, CGFloat)])
    func aPartThatFollowsTheScrollingGivesItsRoomBackToWhatIsDrawnAndNeverToTheInset(rest: CGFloat, shown: CGFloat, inset: CGFloat, back: CGFloat, drawn: CGFloat) {
        let room = HeaderRoom(rest: rest, shown: shown)
        #expect(room.givesBack == back)
        #expect(HeaderRoom.drawn(inset: inset, givesBack: room.givesBack) == drawn, "Never above the top of the screen")
        #expect(HeaderRoom(rest: -3, shown: 79.6) == HeaderRoom(rest: 0, shown: 80), "Whole points, never under zero")
    }

    @Test(arguments: [(PinnedPart.regular, false, true), (.regular, true, true), (.tall, false, true), (.tall, true, false)] as [(PinnedPart, Bool, Bool)])
    func aTallPinnedPartIsReleasedInCompactHeightAndNothingElseIs(part: PinnedPart, compactHeight: Bool, pinned: Bool) {
        // The owner, 2026-12-12: not pinned "on landscape mode on compact iPhones only since
        // I want it to still be pinned on iPhone duo". Compact height is an iPhone on its
        // side; an iPad and a wide foldable have regular height either way up.
        #expect(part.isPinned(compactHeight: compactHeight) == pinned)
    }
}

@Suite("The header fade")
struct HeaderFadeStyleTests {
    let style = HeaderFadeStyle.standard
    typealias Extent = HeaderFadeStyle.Extent

    @Test func oneVerticalPaddingSetsItAndTheFadeEndsThreeQuartersOfItUnderTheHeader() {
        #expect(style.padding == Theme.Spacing.underHeader && Theme.Spacing.underHeader == 14)
        #expect(style.reach == 10.5)
        // A page with a pinned bar: header, bar, then the reach.
        #expect(style.extent(header: 150, headerPadding: 8, bar: 120).height == 280.5)
        // A page with none: the room kept under the header is not counted.
        #expect(style.extent(header: 150, headerPadding: 8, bar: 0).height == 152.5)
        #expect(style.pinned(header: 150, headerPadding: 8, bar: 0) == 142 && style.pinned(header: 150, headerPadding: 8, bar: 120) == 270)
    }

    @Test func contentAtRestStartsOnePaddingUnderThePinnedEdgeAndIsNotBlurred() {
        // No bar: the header keeps 8 under itself, so the page adds the other 6.
        #expect(style.firstContentGap(headerPadding: 8, hasBar: false) == 6)
        // A bar: the whole padding under it.
        #expect(style.firstContentGap(headerPadding: 8, hasBar: true) == 14)
        #expect(style.reach < style.padding, "The fade is gone before the first content begins")
    }

    @Test(arguments: [90.0, 142.0, 186.0, 270.0, 420.0])
    func theTopTwoThirdsAreFullyOnAndTheRampTakesTheBottomThirdAndTheReach(points: Double) {
        let pinned = CGFloat(points)
        let extent = style.extent(header: pinned, headerPadding: 0, bar: 0)
        #expect(abs(extent.ramp - (pinned / 3 + 10.5)) < 0.0001)
        #expect(abs((extent.height - extent.ramp) - pinned * 2 / 3) < 0.0001, "Fully on over the top two thirds, measured from the top of the screen")
        #expect(extent.ramp > 24, "Longer than the 24 points the fade came on over until 2026-12-11")
    }

    @Test(arguments: [40.0, 120.0, 180.0, 290.0, 400.0])
    func theBlursBeginOneAfterAnotherAlongTheRamp(points: Double) {
        let extent = style.extent(header: CGFloat(points), headerPadding: 0, bar: 0)
        let layers = style.layers(extent)
        #expect(layers.count == style.steps && style.steps >= 8, "Enough steps that none shows")
        // The lowest starts at the very edge, with nothing: no line where the fade begins.
        #expect(layers[0].clearBelow == 0)
        for (lower, upper) in zip(layers, layers.dropFirst()) {
            #expect(upper.clearBelow > lower.clearBelow, "Each blur starts higher than the one under it")
            #expect(upper.fullAbove >= lower.fullAbove)
            #expect(upper.clearBelow < lower.fullAbove, "and before the one under it has finished, so no step stands out")
        }
        for layer in layers {
            #expect(layer.clearBelow < layer.fullAbove, "Every blur comes in over a ramp, never at a line")
            #expect(layer.fullAbove <= extent.ramp + 0.0001 && layer.clearBelow >= 0)
            #expect(layer.blur > 0 && layer.blur <= 1)
        }
        #expect(abs((layers.last?.fullAbove ?? 0) - extent.ramp) < 0.0001, "Every blur is fully on where the ramp ends")
    }

    @Test func theBlurComesInAlongTheWholeRampAndIsHalfWayAQuarterUp() {
        let extent = Extent(height: 300, ramp: 80)
        let layers = style.layers(extent)
        /// The blur at a point: the layers begun there, added like the sides of a right triangle.
        func begun(_ up: CGFloat, _ layers: [HeaderFadeStyle.Layer]) -> Double {
            Double(layers.filter { $0.clearBelow < up }.count).squareRoot() / Double(layers.count).squareRoot()
        }
        #expect(begun(1, layers) < 0.4, "Barely blurred where the fade begins")
        #expect(abs(begun(21, layers) - 0.6) < 0.15, "About half its most a quarter of the way up: a label pinned low is not read through")
        #expect(begun(80, layers) == 1)
        let starts = layers.map(\.clearBelow)
        #expect(starts == (0..<8).map { CGFloat($0) * 10 }, "The blurs begin at even distances")
        // The other setting: the blur itself grows evenly, and the low end stays sharper.
        var even = style
        even.spread = 0.5
        #expect(begun(21, even.layers(extent)) < begun(21, layers))
        even.spread = -3
        #expect(even.layers(extent).count == 8, "A spread that makes no sense is held to one that does")
    }

    @Test func theBlursAddUpToTheMostWhereTheFadeIsFullyOn() {
        let layers = style.layers(Extent(height: 300, ramp: 100))
        let total = layers.map { Double($0.blur * $0.blur) }.reduce(0, +).squareRoot()
        #expect(abs(total - Double(style.maxBlur)) < 0.0001)
        #expect(Set(layers.map(\.blur)).count == 1, "Every step blurs alike")
    }

    @Test func aFadeAtTheBottomTakesTheHeadersBlurUnlessItKeepsItsOwn() {
        // The owner, 2026-12-12: "I want the default to be yes so they match".
        var own = HeaderFadeStyle.standard
        own.maxBlur = 0.2
        #expect(own.bottom(headerBlur: 0.6, followsHeader: true).maxBlur == 0.6, "The setting, as the header draws with")
        #expect(own.bottom(headerBlur: 0.6, followsHeader: true) == own.with(blur: 0.6), "And nothing else of the style changes")
        #expect(own.bottom(headerBlur: 0.6, followsHeader: false) == own, "A caller that opts out keeps its own blur")
        #expect(HeaderFadeStyle.standard.bottom(headerBlur: 9, followsHeader: true).maxBlur == 0.7, "Held to the setting's range")
    }

    @Test func aStrongerSettingBlursMoreAndNoneBlursNothing() {
        let extent = Extent(height: 300, ramp: 100)
        var strong = style
        strong.maxBlur = 1
        #expect(strong.layers(extent).last!.blur > style.layers(extent).last!.blur)
        strong.maxBlur = 4
        #expect(strong.layers(extent).allSatisfy { $0.blur <= 1 })
        var none = style
        none.maxBlur = 0
        #expect(none.layers(extent).isEmpty)
        #expect(style.layers(Extent(height: 0, ramp: 0)).isEmpty)
        var single = style
        single.steps = 1
        #expect(single.layers(extent) == [HeaderFadeStyle.Layer(clearBelow: 0, fullAbove: 100, blur: single.maxBlur)])
    }

    @Test func theTintFollowsTheSameCurveAndIsNeverSolid() {
        let extent = Extent(height: 300, ramp: 100)
        #expect(style.tintOpacity(up: 0, extent) == 0 && style.tintOpacity(up: -20, extent) == 0)
        #expect(abs(style.tintOpacity(up: 100, extent) - style.tintAtFull) < 0.0001)
        #expect(abs(style.tintOpacity(up: 50, extent) - style.tintAtFull / 2) < 0.0001, "Half way up the ramp, half of it: the eased curve of the blurs' masks")
        #expect(style.tintOpacity(up: 10, extent) < style.tintAtFull * 0.1, "Slow to begin")
        #expect(abs(style.tintOpacity(up: 300, extent) - style.tint) < 0.0001)
        #expect(style.tintOpacity(up: 350, extent) <= style.tint)
        #expect(style.tint < 1, "Never a solid block: what scrolls still shows at the very top")
        let steps = stride(from: CGFloat(0), through: 300, by: 5).map { style.tintOpacity(up: $0, extent) }
        #expect(steps == steps.sorted(), "It only grows with height")
        let stops = style.tintStops(extent)
        #expect(stops.first == 0 && stops.last == 300 && stops.count == HeaderFadeStyle.rampStops + 2 && stops == stops.sorted())
        #expect(style.tintStops(Extent(height: 60, ramp: 60)).last == 60 && style.tintStops(Extent(height: 0, ramp: 0)).isEmpty)
    }

    @Test func theGlassIsTheOwnersChoice() {
        // 2026-12-11, on the phone: blur 0.35, with the tint of 2026-12-03.
        #expect(style.maxBlur == 0.35 && style.tint == 0.5 && style.tintAtFull == 0.2)
        #expect(style.tintOpacity(up: 300, Extent(height: 300, ramp: 100)) <= 0.5, "At its strongest, half of what is under the header still shows")
    }

    @Test func theBlurIsASettingWithARangeAStepAndADefault() {
        #expect(HeaderBlur.range == 0.15...0.70 && HeaderBlur.step == 0.05 && HeaderBlur.standard == 0.35)
        #expect(HeaderBlur.clamped(nil) == 0.35 && HeaderBlur.clamped(.nan) == 0.35 && HeaderBlur.clamped(.infinity) == 0.35, "Nothing stored, or nonsense: the default")
        #expect(HeaderBlur.clamped(0) == 0.15 && HeaderBlur.clamped(-3) == 0.15 && HeaderBlur.clamped(0.9) == 0.7 && HeaderBlur.clamped(7) == 0.7)
        #expect(HeaderBlur.clamped(0.37) == 0.35 && HeaderBlur.clamped(0.38) == 0.4 && HeaderBlur.clamped(0.15) == 0.15 && HeaderBlur.clamped(0.7) == 0.7, "Onto a step")
        // Every stop of the slider is a clean number.
        let stops = stride(from: 0.15, through: 0.7001, by: 0.05).map(HeaderBlur.clamped)
        #expect(stops == [0.15, 0.2, 0.25, 0.3, 0.35, 0.4, 0.45, 0.5, 0.55, 0.6, 0.65, 0.7])
        #expect(HeaderBlur.text(0.35) == "35%" && HeaderBlur.text(0.15) == "15%" && HeaderBlur.text(2) == "70%")
        #expect(HeaderBlur.isStandard(0.35) && HeaderBlur.isStandard(0.36) && !HeaderBlur.isStandard(0.4))
        #expect(HeaderBlur.lowerWord == "Sharper" && HeaderBlur.upperWord == "Softer")
    }

    @Test func anotherBlurChangesNothingElseOfAStyle() {
        #expect(style.with(blur: 0.35) == style)
        let soft = style.with(blur: 0.6)
        #expect(soft.maxBlur == 0.6)
        var back = soft
        back.maxBlur = style.maxBlur
        #expect(back == style, "Tint, ramp and reach are the same")
        #expect(style.with(blur: 9).maxBlur == 0.7 && style.with(blur: -1).maxBlur == 0.15, "Never outside the range")
        let extent = Extent(height: 219, ramp: 73)
        let total = soft.layers(extent).reduce(0.0) { $0 + Double($1.blur * $1.blur) }.squareRoot()
        #expect(abs(total - 0.6) < 0.001, "The stacked blurs add up to it")
        #expect(StripMetrics.fade.with(blur: 0.6).tail == StripMetrics.fade.tail, "The strip's own fade keeps its shape")
    }

    @Test func theRampHasNoEdgeAtEitherEnd() {
        #expect(HeaderFadeStyle.ease(0) == 0 && HeaderFadeStyle.ease(1) == 1)
        #expect(HeaderFadeStyle.ease(0.5) == 0.5)
        #expect(HeaderFadeStyle.ease(-1) == 0 && HeaderFadeStyle.ease(2) == 1)
        #expect(HeaderFadeStyle.ease(0.1) < 0.1 && HeaderFadeStyle.ease(0.9) > 0.9, "Slow at both ends")
    }

    @Test func behindTheTabBarItIsTheSameFadeUpsideDown() {
        // The tab bar's top edge is 96 points above the bottom of the screen.
        let extent = style.bottomExtent(bar: 96)
        #expect(extent.height == 110, "The bar and one vertical padding above it")
        #expect(abs(extent.ramp - 110.0 / 3) < 0.0001, "The ramp is the top third of that")
        #expect(extent.height - extent.ramp > 54, "The pill itself, 54 high and 2 above the home indicator's room, lies wholly in the fully-on part")
        #expect(style.bottomExtent(bar: 0) == Extent(height: 0, ramp: 0))
        #expect(style.layers(extent).count == style.steps)
    }

    @Test func settingsThatMakeNoSenseAreHeldToOnesThatDo() {
        var none = style
        none.steps = 0
        #expect(none.layers(Extent(height: 300, ramp: 100)).count == 1, "No steps counts as one")
        none.steps = -3
        #expect(none.layers(Extent(height: 300, ramp: 100)).count == 1)
        #expect(style.layers(Extent(height: 300, ramp: 0))[0].fullAbove >= 1, "A ramp of nothing is held to a point: still a ramp")
        #expect(style.layers(Extent(height: 30, ramp: 500)).allSatisfy { $0.fullAbove <= 30 }, "A ramp never passes the fade's own height")
        var high = style
        high.padding = -500
        #expect(high.reach == 0 && high.extent(header: 150, headerPadding: 8, bar: 120).height == 270, "A fade never ends above the pinned edge")
        #expect(style.extent(header: 0, headerPadding: 8, bar: 0) == Extent(height: 0, ramp: 0), "No header yet: no fade")
        #expect(style.tintOpacity(up: 5, Extent(height: 0, ramp: 0)) == 0)
        #expect(style.tintOpacity(up: 10, Extent(height: 10, ramp: 10)) == style.tintAtFull, "With no room above the ramp the tint stops at its lower value")
        var all = style
        all.rampShare = 7
        #expect(all.extent(header: 100, headerPadding: 0, bar: 0).ramp == 110.5, "The ramp is never more than the whole fade")
    }
}
