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
    /// The owner, 2026-12-12: "when the camera notch is on the left, then the right
    /// constraints should go further since there is no notch there… the content's left
    /// padding from the notch should be the same as the right side's padding to the
    /// edge of the screen." Width, the two insets, the housing's side and the margin
    /// in; where content begins and ends out.
    @Test(
        arguments: [
            // A phone on its side, the island at the left: 62 + 16 in, and 16 from the right edge.
            (874, 62, 62, SensorHousing.left, 78, 858),
            // The other way round: 16 from the left edge, 62 + 16 from the right.
            (874, 62, 62, .right, 16, 796),
            // Upright: the margin at both sides.
            (402, 0, 0, .none, 16, 386),
            // An iPad, or a phone with a home button on its side: no insets, no housing.
            (1024, 0, 0, .none, 16, 1008), (667, 0, 0, .none, 16, 651),
            // Insets, but nobody knows which side the housing is at: both stand.
            (874, 62, 62, .none, 78, 796),
            // A page narrower than its sides has no room, not a negative one.
            (60, 62, 62, .left, 78, 78),
        ] as [(CGFloat, CGFloat, CGFloat, SensorHousing, CGFloat, CGFloat)]
    )
    func contentStartsAMarginInsideTheHousingAndEndsAMarginFromTheOtherEdge(
        width: CGFloat,
        left: CGFloat,
        right: CGFloat,
        housing: SensorHousing,
        leading: CGFloat,
        trailing: CGFloat
    ) {
        let edges = PageSides(
            left: left,
            right: right,
            housing: housing
        ).edges(width: width, margin: 16)
        #expect(edges.leading == leading && edges.trailing == trailing)
    }

    @Test func theRoomFromTheHousingToContentIsTheRoomFromContentToTheOtherEdge() {
        let edges = PageSides(left: 62, right: 62, housing: .left).edges(width: 874, margin: 16)
        #expect(edges.leading - 62 == 874 - edges.trailing, "16 and 16")
        let sides = PageSides(left: 62, right: 62, housing: .right)
        #expect(
            sides == PageSides(
                leading: 0,
                trailing: 62
            ) && sides.total == 62 && sides.inner(874) == 812,
            "The columns are fitted in the 812 points between the sides"
        )
        #expect(PageSides.none.inner(402) == 402, "Upright nothing changes")
        #expect(
            PageSides(
                leading: 59.6,
                trailing: 0
            ).leading == 60 && PageSides(leading: -4, trailing: -1) == .none,
            "Whole points, never under zero"
        )
        #expect(PageSides(leading: 62, trailing: 62).inner(100) == 0)
        #expect(
            PageSides(leading: 62, trailing: 0).edges(width: 874, margin: -5).leading == 62,
            "A margin under zero is none"
        )
    }

    /// The system's "landscape right" has the device's top at the left. A side the
    /// screen keeps nothing clear at has no housing, however the interface is turned.
    @Test(
        arguments: [(ScreenTurn.landscapeRight, 62, 62, SensorHousing.left), (.landscapeLeft, 62, 62, .right), (.upright, 0, 0, .none), (.upsideDown, 0, 0, .none),
                    (.landscapeRight, 0, 0, .none), (.landscapeLeft, 0, 0, .none), (.upright, 62, 62, .none), (.landscapeRight, 0, 62, .none)]
        as [(ScreenTurn, CGFloat, CGFloat, SensorHousing)]
    )
    func theHousingIsAtTheSideTheDevicesTopIsTurnedToAndOnlyWhereTheScreenKeepsClear(
        turn: ScreenTurn,
        left: CGFloat,
        right: CGFloat,
        housing: SensorHousing
    ) {
        #expect(SensorHousing(turn: turn, left: left, right: right) == housing)
    }

    /// A header's own row keeps both of the screen's insets; what of it follows the
    /// page's sides (a banner) reaches out by the difference, and never moves further in.
    @Test func whatStandsInsideTheScreensInsetsReachesOutToThePagesSides() {
        let screen = PageSides(leading: 62, trailing: 62)
        #expect(
            PageSides(
                left: 62,
                right: 62,
                housing: .left
            ).slack(inside: screen) == PageSides(leading: 0, trailing: 62)
        )
        #expect(
            PageSides(
                left: 62,
                right: 62,
                housing: .right
            ).slack(inside: screen) == PageSides(leading: 62, trailing: 0)
        )
        #expect(
            PageSides(left: 62, right: 62, housing: .none).slack(inside: screen) == .none && PageSides.none.slack(inside: .none) == .none
        )
        #expect(screen.slack(inside: .none) == .none, "Never further in")
    }

    /// The owner, 2026-12-13: one top padding, the same in every orientation, and the
    /// paddings near the top worked out from it as shares a client sets.
    @Test func oneTopPaddingAndThePaddingsNearTheTopAreSharesOfIt() {
        let theme = Theme.Spacing.top
        #expect(theme.base == 12 && theme.content == 12, "Over a full-screen page's first content")
        #expect(theme.header == 12, "All of it over a header's first row, upright and on its side")
        #expect(theme.underHeader == 14, "Seven sixths of 12 under a header")
        #expect(
            Theme.Spacing.headerTop == theme.header && Theme.Spacing.underHeader == theme.underHeader
        )
        #expect(
            HeaderFadeStyle.standard.padding == theme.underHeader,
            "The fade is measured from it"
        )
        // A client that sets another base moves every derived padding with it.
        let larger = TopPadding(base: 18, headerShare: 2.0 / 3, underHeaderShare: 7.0 / 6)
        #expect(
            TopPadding(base: 12, headerShare: 2.0 / 3, underHeaderShare: 1).header == 8,
            "The owner's example: two thirds of 12"
        )
        #expect(larger.header == 12 && larger.underHeader == 21 && larger.content == 18)
        #expect(
            TopPadding(base: 10, headerShare: 0.5, underHeaderShare: 1).header == 5,
            "Decimal shares"
        )
    }

    /// The list's inset is the header at rest; only what is drawn follows a part that
    /// comes and goes with the scrolling. (A banner of 80 leaving moved the inset by
    /// 80, the list's first row with it, and the banner came back: 2026-12-12.)
    @Test(
        arguments: [(80, 80, 228, 0, 228), (80, 0, 228, 80, 148), (80, 92, 228, -12, 240), (0, 80, 148, -80, 228), (0, 0, 148, 0, 148), (300, 0, 228, 300, 0)]
        as [(CGFloat, CGFloat, CGFloat, CGFloat, CGFloat)]
    )
    func aPartThatFollowsTheScrollingGivesItsRoomBackToWhatIsDrawnAndNeverToTheInset(
        rest: CGFloat,
        shown: CGFloat,
        inset: CGFloat,
        back: CGFloat,
        drawn: CGFloat
    ) {
        let room = HeaderRoom(rest: rest, shown: shown)
        #expect(room.givesBack == back)
        #expect(
            HeaderRoom.drawn(inset: inset, givesBack: room.givesBack) == drawn,
            "Never above the top of the screen"
        )
        #expect(
            HeaderRoom(rest: -3, shown: 79.6) == HeaderRoom(rest: 0, shown: 80),
            "Whole points, never under zero"
        )
    }

    /// A blur held part-way cannot be held again in place (it came out as the system's
    /// whole blur after a change between light and dark, 2026-12-12): it is made new.
    @Test func theBlursAreMadeNewOnceATurnAndFromTheFirstThatIsToChange() {
        var gate = BlurRebuild()
        #expect(
            gate.ask() && !gate.ask() && !gate.ask() && gate.isPending,
            "Asked three times in one turn (light to dark, then the app coming forward): one rebuild"
        )
        gate.done()
        #expect(!gate.isPending && gate.ask(), "The next change is another rebuild")
        let now = [CGFloat](repeating: 0.1237, count: 8)
        #expect(
            BlurRebuild.kept(parts: now, wanted: now) == 8,
            "Nothing changed: every blur stays, a swipe makes none new"
        )
        #expect(
            BlurRebuild.kept(parts: now, wanted: [CGFloat](repeating: 0.2121, count: 8)) == 0,
            "Another setting: all new"
        )
        #expect(
            BlurRebuild.kept(
                parts: [],
                wanted: now
            ) == 0 && BlurRebuild.kept(parts: now, wanted: []) == 0
        )
        #expect(
            BlurRebuild.kept(parts: [0.1, 0.1, 0.3], wanted: [0.1, 0.2, 0.3]) == 1,
            "From the first that differs, so the order holds"
        )
        #expect(BlurRebuild.kept(parts: now, wanted: Array(now.prefix(5))) == 5)
    }

    /// Stopped before its animation is on the layers, a held blur keeps nothing.
    @Test func aBlurIsHeldOnceItHasASizeOnScreenAndStoppedAfterTheSecondCommit() {
        #expect(
            !BlurRebuild.stops(
                afterCommits: 0,
                elapsed: 1
            ) && !BlurRebuild.stops(afterCommits: 1, elapsed: 1),
            "The first commit may be the one whose layout made the hold"
        )
        #expect(
            BlurRebuild.stops(
                afterCommits: 2,
                elapsed: 0.1
            ) && BlurRebuild.stops(afterCommits: 9, elapsed: 3)
        )
        #expect(
            !BlurRebuild.stops(
                afterCommits: 2,
                elapsed: 0.007
            ) && !BlurRebuild.stops(afterCommits: 40, elapsed: 0.09),
            "Two commits within 7 ms kept nothing"
        )
        #expect(BlurRebuild.leastHold == 0.1 && BlurRebuild.wait < BlurRebuild.leastHold)
        #expect(BlurRebuild.afterCommit == 2_000_001, "Right behind the system's own commit")
        let size = CGSize(width: 402, height: 228)
        #expect(BlurRebuild.holdsNow(isHeld: false, inWindow: true, size: size))
        #expect(
            !BlurRebuild.holdsNow(isHeld: true, inWindow: true, size: size),
            "Once: a swipe that brings its page back holds nothing again"
        )
        #expect(
            !BlurRebuild.holdsNow(isHeld: false, inWindow: false, size: size) && !BlurRebuild.holdsNow(isHeld: false, inWindow: true, size: .zero)
        )
        #expect(
            !BlurRebuild.holdsNow(
                isHeld: false,
                inWindow: true,
                size: CGSize(width: 402, height: 0)
            )
        )
    }

    @Test(
        arguments: [(PinnedPart.regular, false, true), (.regular, true, true), (.tall, false, true), (.tall, true, false)] as [(PinnedPart, Bool, Bool)]
    )
    func aTallPinnedPartIsReleasedInCompactHeightAndNothingElseIs(
        part: PinnedPart,
        compactHeight: Bool,
        pinned: Bool
    ) {
        // The owner, 2026-12-12: not pinned "on landscape mode on compact iPhones only since
        // I want it to still be pinned on iPhone duo". Compact height is an iPhone on its
        // side; an iPad and a wide foldable have regular height either way up.
        #expect(part.isPinned(compactHeight: compactHeight) == pinned)
    }
}

@Suite("The header fade")
struct HeaderFadeStyleTests {
    @Test func oneSwitchPicksAppleSEdgeOrTheCustomFadeAndReduceTransparencyMakesEitherSolid() {
        #expect(
            HeaderEffect.packageDefault == .system && HeaderEffect.fallback == .custom,
            "The owner, 2026-12-13: Apple's first, ours if needed"
        )
        #expect(HeaderEffect.system.drawing(reduceTransparency: false) == .init(systemEdge: true))
        #expect(
            HeaderEffect.custom.drawing(reduceTransparency: false) == .init(customFade: true),
            "Never both at once"
        )
        for effect in HeaderEffect.allCases {
            #expect(
                effect.drawing(reduceTransparency: true) == .init(solid: true),
                "Reduce Transparency: the page's colour, nothing shows through"
            )
        }
        #expect(
            HeaderEffect.custom.takesBlur && !HeaderEffect.system.takesBlur,
            "Only the custom fade takes a strength"
        )
        #expect(
            HeaderEffect.stored("system", standard: .custom) == .system && HeaderEffect.stored("custom", standard: .system) == .custom
        )
        #expect(
            HeaderEffect.stored(nil, standard: .custom) == .custom && HeaderEffect.stored("soft", standard: .system) == .system
        )
        #expect(HeaderEffect.system.id == "system")
    }

    /// The shape's own rules, on its own defaults (the ramp a third of the pinned height,
    /// the blurs along it). The app's look, Apple's matched, is `standard`, tested apart.
    let style = HeaderFadeStyle(padding: Theme.Spacing.underHeader)
    typealias Extent = HeaderFadeStyle.Extent

    @Test func oneVerticalPaddingSetsItAndTheFadeEndsThreeQuartersOfItUnderTheHeader() {
        #expect(style.padding == Theme.Spacing.underHeader && Theme.Spacing.underHeader == 14)
        #expect(style.reach == 10.5)
        // A page with a pinned bar: header, bar, then the reach.
        #expect(style.extent(header: 150, headerPadding: 8, bar: 120).height == 280.5)
        // A page with none: the room kept under the header is not counted.
        #expect(style.extent(header: 150, headerPadding: 8, bar: 0).height == 152.5)
        #expect(
            style.pinned(header: 150, headerPadding: 8, bar: 0) == 142 && style.pinned(
                header: 150,
                headerPadding: 8,
                bar: 120
            ) == 270
        )
    }

    @Test func contentAtRestStartsHalfAPaddingClearOfWhereTheFadeEnds() {
        // The owner, 2026-12-13: "make sure there are always enough padding … between the
        // blurs and the content". The fade ends 10.5 under the pinned edge; content at 18.
        #expect(style.clearance == 7 && style.contentStart == 18)
        #expect(
            style.contentStart - style.reach >= Theme.Spacing.underHeader / 2,
            "At least half the padding under the header is clear"
        )
        // No bar: the header keeps 8 under itself, so the page adds the other 10 (6 until 2026-12-13).
        #expect(style.firstContentGap(headerPadding: 8, hasBar: false) == 10)
        // A bar: the whole start under it (14 until 2026-12-13).
        #expect(style.firstContentGap(headerPadding: 8, hasBar: true) == 18)
    }

    @Test(arguments: [HeaderFadeStyle.standard, StripMetrics.fade])
    func whateverIsPinnedTheFirstContentIsClearOfTheFade(style: HeaderFadeStyle) {
        for (header, headerPadding, bar) in [(CGFloat(150), CGFloat(8), CGFloat(0)), (150, 8, 120), (60, 8, 0), (60, 0, 0)] {
            let extent = style.extent(header: header, headerPadding: headerPadding, bar: bar)
            // The page's content starts at the inset (header and bar) plus its gap. The blurs
            // end clear of it; since 2026-12-15 only the light dimming tail lies over it.
            let content = header + bar + style.firstContentGap(headerPadding: headerPadding, hasBar: bar > 0)
            #expect(content - (extent.height - extent.tail) >= style.padding / 2, "header \(header), padding \(headerPadding), bar \(bar)")
            let edge = style.pinned(header: header, headerPadding: headerPadding, bar: bar)
            #expect(extent.height - edge == max(style.reach, style.tailReach), "The dimming ends 42 under the pinned edge")
        }
    }

    @Test(arguments: [90.0, 142.0, 186.0, 270.0, 420.0])
    func theTopTwoThirdsAreFullyOnAndTheRampTakesTheBottomThirdAndTheReach(points: Double) {
        let pinned = CGFloat(points)
        let extent = style.extent(header: pinned, headerPadding: 0, bar: 0)
        #expect(abs(extent.ramp - (pinned / 3 + 10.5)) < 0.0001)
        #expect(
            abs((extent.height - extent.ramp) - pinned * 2 / 3) < 0.0001,
            "Fully on over the top two thirds, measured from the top of the screen"
        )
        #expect(
            extent.ramp > 24,
            "Longer than the 24 points the fade came on over until 2026-12-11"
        )
    }

    @Test(arguments: [40.0, 120.0, 180.0, 290.0, 400.0])
    func theBlursBeginOneAfterAnotherAlongTheRamp(points: Double) {
        let extent = style.extent(header: CGFloat(points), headerPadding: 0, bar: 0)
        let layers = style.layers(extent)
        #expect(layers.count == style.steps && style.steps >= 8, "Enough steps that none shows")
        // The lowest starts at the very edge, with nothing: no line where the fade begins.
        #expect(layers[0].clearBelow == 0)
        for (lower, upper) in zip(layers, layers.dropFirst()) {
            #expect(
                upper.clearBelow > lower.clearBelow,
                "Each blur starts higher than the one under it"
            )
            #expect(upper.fullAbove >= lower.fullAbove)
            #expect(
                upper.clearBelow < lower.fullAbove,
                "and before the one under it has finished, so no step stands out"
            )
        }
        for layer in layers {
            #expect(
                layer.clearBelow < layer.fullAbove,
                "Every blur comes in over a ramp, never at a line"
            )
            #expect(layer.fullAbove <= extent.ramp + 0.0001 && layer.clearBelow >= 0)
            #expect(layer.blur > 0 && layer.blur <= 1)
        }
        #expect(
            abs((layers.last?.fullAbove ?? 0) - extent.ramp) < 0.0001,
            "Every blur is fully on where the ramp ends"
        )
    }

    @Test func theBlurComesInAlongTheWholeRampAndIsHalfWayAQuarterUp() {
        let extent = Extent(height: 300, ramp: 80)
        let layers = style.layers(extent)
        /// The blur at a point: the layers begun there, added like the sides of a right triangle.
        func begun(_ up: CGFloat, _ layers: [HeaderFadeStyle.Layer]) -> Double {
            Double(
                layers.filter { $0.clearBelow < up }.count
            ).squareRoot() / Double(layers.count).squareRoot()
        }
        #expect(begun(1, layers) < 0.4, "Barely blurred where the fade begins")
        #expect(
            abs(begun(21, layers) - 0.6) < 0.15,
            "About half its most a quarter of the way up: a label pinned low is not read through"
        )
        #expect(begun(80, layers) == 1)
        let starts = layers.map(\.clearBelow)
        #expect(starts == (0..<8).map { CGFloat($0) * 10 }, "The blurs begin at even distances")
        // The other setting: the blur itself grows evenly, and the low end stays sharper.
        var even = style
        even.spread = 0.5
        #expect(begun(21, even.layers(extent)) < begun(21, layers))
        even.spread = -3
        #expect(
            even.layers(extent).count == 8,
            "A spread that makes no sense is held to one that does"
        )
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
        own.maxBlur = 0.1
        #expect(own.bottom(headerBlur: 0.3, followsHeader: true).maxBlur == 0.3, "The setting, as the header draws with")
        #expect(own.bottom(headerBlur: 0.3, followsHeader: true) == own.with(blur: 0.3), "And nothing else of the style changes")
        #expect(own.bottom(headerBlur: 0.3, followsHeader: false) == own, "A caller that opts out keeps its own blur")
        #expect(HeaderFadeStyle.standard.bottom(headerBlur: 9, followsHeader: true).maxBlur == 0.35, "Held to the setting's range")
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
        #expect(
            single.layers(extent) == [HeaderFadeStyle.Layer(
                clearBelow: 0,
                fullAbove: 100,
                blur: single.maxBlur
            )]
        )
    }

    @Test func theTintFollowsTheSameCurveAndIsNeverSolid() {
        let extent = Extent(height: 300, ramp: 100)
        #expect(style.tintOpacity(up: 0, extent) == 0 && style.tintOpacity(up: -20, extent) == 0)
        #expect(abs(style.tintOpacity(up: 100, extent) - style.tintAtFull) < 0.0001)
        #expect(
            abs(style.tintOpacity(up: 50, extent) - style.tintAtFull / 2) < 0.0001,
            "Half way up the ramp, half of it: the eased curve of the blurs' masks"
        )
        #expect(style.tintOpacity(up: 10, extent) < style.tintAtFull * 0.1, "Slow to begin")
        #expect(abs(style.tintOpacity(up: 300, extent) - style.tint) < 0.0001)
        #expect(style.tintOpacity(up: 350, extent) <= style.tint)
        #expect(style.tint < 1, "Never a solid block: what scrolls still shows at the very top")
        let steps = stride(
            from: CGFloat(0),
            through: 300,
            by: 5
        ).map { style.tintOpacity(up: $0, extent) }
        #expect(steps == steps.sorted(), "It only grows with height")
        let stops = style.tintStops(extent)
        #expect(
            stops.first == 0 && stops.last == 300 && stops.count == HeaderFadeStyle.rampStops + 2 && stops == stops.sorted()
        )
        #expect(
            style.tintStops(
                Extent(height: 60, ramp: 60)
            ).last == 60 && style.tintStops(Extent(height: 0, ramp: 0)).isEmpty
        )
    }

    @Test func theAppsLookIsNeverSolid() {
        // Until 2026-12-13 the owner's glass of 2026-12-11 (blur 0.35, tint 0.2 to 0.5); now Apple's, matched.
        #expect(style.tint == 0.5 && style.tintAtFull == 0.2, "The shape's own defaults")
        #expect(
            HeaderFadeStyle.standard.tintOpacity(up: 300, Extent(height: 300, ramp: 100)) < 1,
            "At its strongest, what is under the header still shows"
        )
    }

    /// Measured against Apple's soft edge on 2026-12-14: the same blur and dimming at every
    /// height above the pinned bar, coming in quickly from below.
    @Test func theStandardFadeIsApplesSoftEdgeMatched() {
        let apple = HeaderFadeStyle.standard
        #expect(apple.maxBlur == 0.20 && apple.blurRampShare == nil && apple.rampShare == 0.14 && apple.tint == 0.85 && apple.tintAtFull == 0.85)
        #expect(apple.tintCurve == .quick && apple.blurScale == 0.375 && apple.tailReach == 42 && apple.tailPower == 1.8)
        let extent = apple.extent(header: 200, headerPadding: 0, bar: 0)
        #expect(extent.height == 242 && extent.tail == 31.5 && abs(extent.ramp - (0.14 * 200 + 10.5)) < 0.001, "42 under the edge, 31.5 past the reach")
        // The blurs are fully on where the ramp ends, and the same above it; none in the tail.
        #expect(apple.layers(extent).allSatisfy { $0.fullAbove <= extent.tail + extent.ramp + 0.0001 && $0.clearBelow >= extent.tail })
        let total = apple.layers(extent).reduce(0.0) { $0 + Double($1.blur * $1.blur) }.squareRoot()
        #expect(
            abs(total - 0.075) < 0.0001,
            "0.375 of the softness: 0.075 of the system's blur, a 1.8-point blur as Apple's 1.7 to 2.0"
        )
        // The dimming: 0.85 over everything above the ramp, half of it about a fifth of the way up.
        #expect(apple.tintOpacity(up: extent.tail + extent.ramp, extent) == 0.85 && apple.tintOpacity(up: extent.height, extent) == 0.85)
        #expect(abs(apple.tintOpacity(up: extent.tail + extent.ramp * 0.3, extent) - 0.85 * 0.51) < 0.001, "Quick from the reach")
    }

    /// The owner, 2026-12-15 (C1): "copy Apple's dimming tail". Measured under the pinned
    /// edge on the card's white (light, iPhone 17 Pro simulator): Apple's lays the page's
    /// colour 6.6 levels over it at the edge, 2.9 at 10 points, 1.4 at 20, 0.55 at 30 and
    /// nothing past 42, of 11.4 at full strength: 0.58, 0.25, 0.12, 0.05, 0.
    @Test(arguments: [(0.0, 0.39), (10.0, 0.24), (20.0, 0.12), (23.0, 0.10), (30.0, 0.04), (42.0, 0.0)] as [(Double, Double)])
    func underThePinnedEdgeTheDimmingThinsOutLikeApples(below: Double, dimming: Double) {
        let style = HeaderFadeStyle.standard
        // A header 212 points high to its pinned edge, as the Trains tab's on a 402-point phone.
        let extent = style.extent(header: 212, headerPadding: 0, bar: 0)
        let up = extent.height - 212 - CGFloat(below)
        #expect(abs(style.tintOpacity(up: up, extent) - dimming) < 0.02, "\(below) under the edge: \(style.tintOpacity(up: up, extent))")
    }

    @Test func theTailMeetsTheFadeAtThePinnedEdgeAndLeavesContentWhereItWas() {
        let style = HeaderFadeStyle.standard
        let extent = style.extent(header: 212, headerPadding: 0, bar: 0)
        let edge = extent.height - 212
        #expect(abs(style.tintOpacity(up: edge - 0.001, extent) - style.tintOpacity(up: edge + 0.001, extent)) < 0.001, "No step at the edge")
        #expect(style.contentStart == 18 && style.reach == 10.5, "Content at rest stays 18 under the edge: the tail lies over it")
        // The first row at rest, 23 points under the edge, keeps about 90% of its contrast.
        #expect((0.87...0.93).contains(1 - style.tintOpacity(up: edge - 23, extent)))
        // The gradient is pinned along the tail too, and in order.
        let stops = style.tintStops(extent)
        #expect(stops.first == 0 && stops.last == extent.height && stops == stops.sorted() && Set(stops).count == stops.count)
        #expect(stops.filter { $0 < edge }.count == HeaderFadeStyle.rampStops && stops.contains(edge))
        // With no tail, nothing changes.
        var none = style
        none.tailReach = 0
        #expect(none.extent(header: 212, headerPadding: 0, bar: 0) == Extent(height: 222.5, ramp: 0.14 * 212 + 10.5))
        #expect(none.dimTail == 0 && HeaderFadeStyle().tailReach == 0)
        // A tail shorter than the reach is no tail.
        none.tailReach = 5
        #expect(none.dimTail == 0)
    }

    @Test func theQuickCurveRisesFastAndEndsSlow() {
        #expect(
            HeaderFadeStyle.rise(0) == 0 && HeaderFadeStyle.rise(1) == 1 && HeaderFadeStyle.rise(0.5) == 0.75
        )
        #expect(HeaderFadeStyle.rise(-1) == 0 && HeaderFadeStyle.rise(2) == 1)
        #expect(HeaderFadeStyle.Curve.quick.value(0.3) > HeaderFadeStyle.Curve.smooth.value(0.3))
        #expect(HeaderFadeStyle.Curve.smooth.value(0.5) == 0.5)
        var unscaled = HeaderFadeStyle()
        unscaled.blurScale = -1
        #expect(
            unscaled.layers(Extent(height: 100, ramp: 40)).allSatisfy { $0.blur == 0 },
            "A scale under zero blurs nothing"
        )
    }

    @Test func theSoftnessIsAQuarterLessBlurryThanApplesOnAStopOfTheSlider() {
        // The owner, 2026-12-15 (C2): 25% less blurry than Apple's, whose look is 0.20.
        #expect(HeaderBlur.apple == 0.20 && HeaderBlur.packageDefault == 0.15 && abs(HeaderBlur.packageDefault - HeaderBlur.apple * 0.75) < 1e-9)
        #expect(Theme.Header.softness == HeaderBlur.packageDefault && HeaderBlur.standard == 0.15, "PathGlance sets none of its own")
        // C3: the stepped slider is back, 0.05 to 0.35 by 0.025.
        #expect(HeaderBlur.range == 0.05...0.35 && HeaderBlur.step == 0.025 && HeaderBlur.storedKey == "headerSoftness")
        #expect(HeaderBlur.clamped(nil) == 0.15 && HeaderBlur.clamped(.nan) == 0.15 && HeaderBlur.clamped(.infinity) == 0.15, "Nonsense: the default")
        #expect(HeaderBlur.clamped(0) == 0.05 && HeaderBlur.clamped(-3) == 0.05 && HeaderBlur.clamped(0.9) == 0.35)
        #expect(HeaderBlur.clamped(0.26) == 0.25 && HeaderBlur.clamped(0.27) == 0.275 && HeaderBlur.clamped(0.151) == 0.15, "Onto a stop")
        #expect(HeaderBlur.text(0.15) == "15%" && HeaderBlur.text(0.125) == "12.5%" && HeaderBlur.text(0.2) == "20%, Apple's" && HeaderBlur.text(2) == "35%")
        #expect(HeaderBlur.isApple(0.2) && !HeaderBlur.isApple(0.15) && HeaderBlur.isStandard(0.15) && HeaderBlur.isStandard(0.16) && !HeaderBlur.isStandard(0.2))
        #expect(HeaderBlur.lowerWord == "Sharper" && HeaderBlur.upperWord == "Softer")
        // The stacked blurs scale with it, the same share at every height: three quarters of Apple's.
        let extent = HeaderFadeStyle.standard.extent(header: 212, headerPadding: 0, bar: 0)
        let apple = HeaderFadeStyle.standard.with(blur: HeaderBlur.apple).layers(extent)
        let ours = HeaderFadeStyle.standard.with(blur: HeaderBlur.standard).layers(extent)
        #expect(apple.count == ours.count && !apple.isEmpty)
        #expect(zip(apple, ours).allSatisfy { abs($1.blur / $0.blur - 0.75) < 1e-6 && $0.clearBelow == $1.clearBelow && $0.fullAbove == $1.fullAbove })
    }

    @Test func anotherBlurChangesNothingElseOfAStyle() {
        #expect(style.with(blur: HeaderBlur.apple) == style, "A style is Apple's look until a header gives it the theme's softness")
        let soft = style.with(blur: 0.3)
        #expect(soft.maxBlur == 0.3)
        var back = soft
        back.maxBlur = style.maxBlur
        #expect(back == style, "Tint, ramp and reach are the same")
        #expect(style.with(blur: 9).maxBlur == 0.35 && style.with(blur: -1).maxBlur == 0.05, "Never outside the range")
        let extent = Extent(height: 219, ramp: 73)
        let total = soft.layers(extent).reduce(0.0) { $0 + Double($1.blur * $1.blur) }.squareRoot()
        #expect(abs(total - 0.3) < 0.001, "The stacked blurs add up to it")
        #expect(StripMetrics.fade.with(blur: 0.3).tail == StripMetrics.fade.tail, "The strip's own fade keeps its shape")
    }

    @Test func theRampHasNoEdgeAtEitherEnd() {
        #expect(HeaderFadeStyle.ease(0) == 0 && HeaderFadeStyle.ease(1) == 1)
        #expect(HeaderFadeStyle.ease(0.5) == 0.5)
        #expect(HeaderFadeStyle.ease(-1) == 0 && HeaderFadeStyle.ease(2) == 1)
        #expect(
            HeaderFadeStyle.ease(0.1) < 0.1 && HeaderFadeStyle.ease(0.9) > 0.9,
            "Slow at both ends"
        )
    }

    @Test func behindTheTabBarItIsTheSameFadeUpsideDown() {
        // The tab bar's top edge is 96 points above the bottom of the screen.
        let extent = style.bottomExtent(bar: 96)
        #expect(extent.height == 110, "The bar and one vertical padding above it")
        #expect(abs(extent.ramp - 110.0 / 3) < 0.0001, "The ramp is the top third of that")
        #expect(
            extent.height - extent.ramp > 54,
            "The pill itself, 54 high and 2 above the home indicator's room, lies wholly in the fully-on part"
        )
        #expect(style.bottomExtent(bar: 0) == Extent(height: 0, ramp: 0))
        #expect(style.layers(extent).count == style.steps)
    }

    @Test func settingsThatMakeNoSenseAreHeldToOnesThatDo() {
        var none = style
        none.steps = 0
        #expect(none.layers(Extent(height: 300, ramp: 100)).count == 1, "No steps counts as one")
        none.steps = -3
        #expect(none.layers(Extent(height: 300, ramp: 100)).count == 1)
        #expect(
            style.layers(Extent(height: 300, ramp: 0))[0].fullAbove >= 1,
            "A ramp of nothing is held to a point: still a ramp"
        )
        #expect(
            style.layers(Extent(height: 30, ramp: 500)).allSatisfy { $0.fullAbove <= 30 },
            "A ramp never passes the fade's own height"
        )
        var high = style
        high.padding = -500
        #expect(
            high.reach == 0 && high.extent(header: 150, headerPadding: 8, bar: 120).height == 270,
            "A fade never ends above the pinned edge"
        )
        #expect(
            style.extent(header: 0, headerPadding: 8, bar: 0) == Extent(height: 0, ramp: 0),
            "No header yet: no fade"
        )
        #expect(style.tintOpacity(up: 5, Extent(height: 0, ramp: 0)) == 0)
        #expect(
            style.tintOpacity(up: 10, Extent(height: 10, ramp: 10)) == style.tintAtFull,
            "With no room above the ramp the tint stops at its lower value"
        )
        var all = style
        all.rampShare = 7
        #expect(
            all.extent(header: 100, headerPadding: 0, bar: 0).ramp == 110.5,
            "The ramp is never more than the whole fade"
        )
    }
}
