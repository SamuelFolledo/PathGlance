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

/// The header's fade: where it ends, how its blurs are stacked, how its tint runs.
@Suite("The header fade")
struct HeaderFadeStyleTests {
    let style = HeaderFadeStyle.standard

    @Test func theFadeEndsALittleBelowTheLastPinnedThing() {
        // A page with a pinned bar: header, bar, then the reach.
        #expect(style.height(header: 150, headerPadding: 8, bar: 120) == 150 + 120 + style.reach)
        // A page with none: the room kept under the header is not counted twice.
        #expect(style.height(header: 150, headerPadding: 8, bar: 0) == 150 - 8 + style.reach)
        #expect(style.height(header: 0, headerPadding: 8, bar: 0) >= 0)
        #expect(style.reach >= 12 && style.reach <= 16, "About 12 to 16 points below the pinned part")
    }

    @Test(arguments: [40.0, 120.0, 180.0, 290.0, 400.0])
    func theBlursStackFromTheLowerEdgeToTheTop(points: Double) {
        let height = CGFloat(points)
        let layers = style.layers(height: height)
        #expect(layers.count == style.steps)
        // The lowest starts at the very edge, with nothing: no line where the fade begins.
        #expect(layers[0].clearBelow == 0)
        let rise: CGFloat = min(style.rise, height)
        #expect(layers[0].fullAbove == rise, "\(layers[0].fullAbove) against \(rise)")
        for (lower, upper) in zip(layers, layers.dropFirst()) {
            #expect(upper.clearBelow >= lower.clearBelow, "Each blur starts no lower than the one under it")
            #expect(upper.fullAbove >= lower.fullAbove)
        }
        for layer in layers {
            #expect(layer.clearBelow < layer.fullAbove, "Every blur comes in over a ramp, never at a line")
            #expect(layer.fullAbove <= height && layer.clearBelow >= 0)
            #expect(layer.blur > 0 && layer.blur <= 1)
        }
        // Every blur is fully on by the top of the screen.
        #expect((layers.last?.fullAbove ?? .infinity) <= height)
    }

    @Test func theBlursAddUpToTheMostAtTheTop() {
        // Blurs laid over each other add like the sides of a right triangle.
        let layers = style.layers(height: 300)
        let total = layers.map { Double($0.blur * $0.blur) }.reduce(0, +).squareRoot()
        #expect(abs(total - Double(style.maxBlur)) < 0.0001)
        // Every step blurs alike, so the lowest is already half of the most with four.
        #expect(Set(layers.map(\.blur)).count == 1)
        #expect(abs(Double(layers[0].blur) - Double(style.maxBlur) / Double(style.steps).squareRoot()) < 0.0001)
    }

    @Test func aStrongerSettingBlursMoreAndNoneBlursNothing() {
        var strong = style
        strong.maxBlur = 1
        #expect(strong.layers(height: 300).last!.blur > style.layers(height: 300).last!.blur)
        strong.maxBlur = 4
        #expect(strong.layers(height: 300).allSatisfy { $0.blur <= 1 })
        var none = style
        none.maxBlur = 0
        #expect(none.layers(height: 300).isEmpty)
        #expect(style.layers(height: 0).isEmpty)
        var single = style
        single.steps = 1
        #expect(single.layers(height: 300) == [HeaderFadeStyle.Layer(clearBelow: 0, fullAbove: single.rise, blur: single.maxBlur)])
    }

    @Test func theTintIsNothingAtTheEdgeAndStrongestAtTheTopButNeverSolid() {
        let height: CGFloat = 300
        #expect(style.tintOpacity(up: 0, height: height) == 0)
        #expect(style.tintOpacity(up: -20, height: height) == 0)
        #expect(abs(style.tintOpacity(up: style.rise, height: height) - style.tintAtRise) < 0.0001)
        #expect(abs(style.tintOpacity(up: height, height: height) - style.tint) < 0.0001)
        #expect(style.tintOpacity(up: height + 50, height: height) <= style.tint)
        #expect(style.tint < 1, "Never a solid block: what scrolls still shows at the very top")
        let steps = stride(from: CGFloat(0), through: height, by: 5).map { style.tintOpacity(up: $0, height: height) }
        #expect(steps == steps.sorted(), "It only grows with height")
    }

    @Test func theRampHasNoEdgeAtEitherEnd() {
        #expect(HeaderFadeStyle.ease(0) == 0 && HeaderFadeStyle.ease(1) == 1)
        #expect(HeaderFadeStyle.ease(0.5) == 0.5)
        #expect(HeaderFadeStyle.ease(-1) == 0 && HeaderFadeStyle.ease(2) == 1)
        #expect(HeaderFadeStyle.ease(0.1) < 0.1 && HeaderFadeStyle.ease(0.9) > 0.9, "Slow at both ends")
    }

    @Test func aFadeShorterThanItsRiseStillRampsAndNeverPassesItsTop() {
        // 10 points high, under the 24 the first blur usually takes to come in.
        let layers = style.layers(height: 10)
        #expect(layers.count == style.steps && layers[0].fullAbove == 10)
        #expect(layers.allSatisfy { $0.fullAbove == 10 && $0.clearBelow < 10 }, "Every blur is whole at the top, none before the lowest")
        #expect(style.tintOpacity(up: 10, height: 10) == style.tintAtRise, "With no room above the rise the tint stops at its lower value")
        #expect(style.tintOpacity(up: 5, height: 10) < style.tintAtRise && style.tintOpacity(up: 5, height: 10) > 0)
        #expect(style.tintOpacity(up: 5, height: 0) == 0 && style.tintOpacity(up: 5, height: -4) == 0)
    }

    @Test func settingsThatMakeNoSenseAreHeldToOnesThatDo() {
        var none = style
        none.steps = 0
        #expect(none.layers(height: 300).count == 1, "No steps counts as one")
        none.steps = -3
        #expect(none.layers(height: 300).count == 1)
        var sharp = style
        sharp.rise = 0
        #expect(sharp.layers(height: 300)[0].fullAbove == 1, "A rise of nothing is held to a point: still a ramp")
        var high = style
        high.reach = -500
        #expect(high.height(header: 150, headerPadding: 8, bar: 120) == 0, "A fade never has less than no height")
    }
}
