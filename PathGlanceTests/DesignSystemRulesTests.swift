import Foundation
import SwiftUI
import Testing
@testable import PathGlance

// The rules of the shared components, away from their views: where a sheet rests and
// which drag moves it (`SheetRest`, `SheetMetrics`, `SheetScrollEdges`,
// `SheetDragTracker`), how tags wrap (`TagFlowMath`), which banner shows
// (`BannerPaging`), a hold that opens one explanation (`HoldMark`), and the small words
// and marks of rows.

@Suite("Where a sheet comes to rest")
struct SheetRestTests {
    // A 874-point screen with a 34-point bottom inset: the card is 900 high and rests 376.56 down at half.
    private let metrics = SheetMetrics(
        height: 874,
        bottomInset: 34,
        onlyFull: false,
        topGap: 8,
        spare: 32
    )

    private func target(
        _ translation: CGFloat,
        velocity: CGFloat = 0,
        expanded: Bool = false,
        metrics: SheetMetrics? = nil
    ) -> SheetRest {
        let metrics = metrics ?? self.metrics
        return SheetRest.target(
            translation: translation,
            velocity: velocity,
            isExpanded: expanded,
            full: metrics.full,
            halfRest: metrics.halfRest
        )
    }

    @Test func aFlickGoesOneStepDownOrAllTheWayUp() {
        #expect(
            target(20, velocity: 501, expanded: true) == .half,
            "From full, a flick down stops at half"
        )
        #expect(target(20, velocity: 501) == .closed, "From half it closes")
        #expect(
            target(300, velocity: -501) == .expanded,
            "A flick up goes to full, wherever the card is"
        )
        #expect(
            target(20, velocity: 500, expanded: true) == .expanded,
            "Exactly at the threshold is not a flick"
        )
        #expect(target(-20, velocity: -500) == .half)
    }

    @Test func aSlowReleaseGoesToTheNearestRest() {
        let half = metrics.halfRest
        #expect(
            target(0) == .half && target(0, expanded: true) == .expanded,
            "Let go where it was, it stays"
        )
        #expect(target(half / 2 - 1, expanded: true) == .expanded)
        #expect(target(half / 2 + 1, expanded: true) == .half)
        #expect(target(-half / 2 - 1) == .expanded, "Pulled up more than half way to full")
        #expect(target(-half / 2 + 1) == .half)
        let toClose = (metrics.full - half) * 0.4
        #expect(target(toClose - 1) == .half)
        #expect(target(toClose + 1) == .closed, "Past two fifths of the way down it closes")
    }

    @Test func aPhoneOnItsSideHasNoHalfHeight() {
        let side = SheetMetrics(
            height: 402,
            bottomInset: 21,
            onlyFull: true,
            topGap: 8,
            spare: 32
        )
        #expect(side.halfRest == 0 && side.full == 415)
        #expect(target(side.full * 0.35 - 1, metrics: side) == .expanded)
        #expect(target(side.full * 0.35 + 1, metrics: side) == .closed)
        #expect(
            target(
                20,
                velocity: 600,
                expanded: true,
                metrics: side
            ) == .closed,
            "A flick down has no half to stop at"
        )
    }

    @Test func theCardIsFullHeightAndRestsBelowItAtHalf() {
        #expect(metrics.full == 900)
        #expect(abs(metrics.halfRest - (900 - (874 * 0.56 + 34))) < 0.001)
        #expect(
            metrics.rest(isExpanded: true) == 0 && metrics.rest(
                isExpanded: false
            ) == metrics.halfRest
        )
        #expect(
            metrics.offset(isExpanded: false, drag: 40) == metrics.halfRest + 40,
            "It follows the finger"
        )
        #expect(
            metrics.offset(isExpanded: true, drag: -200) == -8,
            "And does not go above full height, beyond the gap"
        )
        #expect(metrics.offset(isExpanded: false, drag: -2000) == -8)
    }

    @Test func theContentEndsClearOfTheTabBarAtEitherHeight() {
        #expect(metrics.bottomPadding(isExpanded: true) == 66)
        #expect(
            metrics.bottomPadding(isExpanded: false) == 66 + metrics.halfRest,
            "At half height, the part off the screen is made up for"
        )
    }

    @Test func onlyAHalfHeightCardCanGrow() {
        #expect(metrics.canGrow(isExpanded: false) && !metrics.canGrow(isExpanded: true))
        #expect(
            !SheetMetrics(
                height: 402,
                bottomInset: 21,
                onlyFull: true,
                topGap: 8,
                spare: 32
            ).canGrow(isExpanded: false)
        )
    }
}

@Suite("A drag on a sheet's content")
struct SheetDragTests {
    @Test func contentThatFitsIsAtBothEdges() {
        let short = SheetScrollEdges(
            offsetY: 0,
            contentHeight: 200,
            boundsHeight: 600,
            insetTop: 0,
            insetBottom: 0
        )
        #expect(short.top == 0 && short.bottom == 0 && short.isAtTop && short.isAtBottom)
    }

    @Test func longContentIsAtOneEdgeOrNeither() {
        var long = SheetScrollEdges(
            offsetY: -10,
            contentHeight: 1000,
            boundsHeight: 600,
            insetTop: 10,
            insetBottom: 40
        )
        #expect(long.top == -10 && long.bottom == 440)
        #expect(long.isAtTop && !long.isAtBottom)
        long.offsetY = -9.5
        #expect(long.isAtTop, "Half a point off still counts")
        long.offsetY = 200
        #expect(!long.isAtTop && !long.isAtBottom)
        long.offsetY = 439.5
        #expect(long.isAtBottom)
        long.offsetY = 470
        #expect(long.isAtBottom, "Pulled past its end")
    }

    @Test func aPullDownAtTheTopMovesTheCardFromWhereItTookOver() {
        var drag = SheetDragTracker()
        drag.began(y: 0)
        // The content scrolls back up to its top first: the card does not move yet.
        #expect(
            drag.changed(
                x: 0,
                y: 30,
                isAtTop: false,
                isAtBottom: false,
                canGrow: true
            ) == nil
        )
        let taken = drag.changed(
            x: 0,
            y: 50,
            isAtTop: true,
            isAtBottom: false,
            canGrow: true
        )
        #expect(taken?.edge == .top && taken?.drag == 0, "It takes over there, not with a jump")
        let moved = drag.changed(
            x: 0,
            y: 120,
            isAtTop: true,
            isAtBottom: false,
            canGrow: true
        )
        #expect(moved?.edge == .top && moved?.drag == 70)
        // Once the card has the drag it keeps it, even back above where it took over.
        #expect(
            drag.changed(
                x: 0,
                y: 20,
                isAtTop: false,
                isAtBottom: false,
                canGrow: true
            )?.drag == -30
        )
        let ended = drag.ended(y: 90)
        #expect(ended?.edge == .top && ended?.drag == 40)
        #expect(drag == SheetDragTracker(), "Nothing of it is left for the next drag")
    }

    @Test func aPushUpAtTheEndRaisesAHalfHeightCardOnly() {
        var half = SheetDragTracker()
        half.began(y: 0)
        let taken = half.changed(
            x: 0,
            y: -10,
            isAtTop: false,
            isAtBottom: true,
            canGrow: true
        )
        #expect(taken?.edge == .bottom && taken?.drag == 0)
        #expect(
            half.changed(
                x: 0,
                y: -90,
                isAtTop: false,
                isAtBottom: true,
                canGrow: true
            )?.drag == -80
        )

        var full = SheetDragTracker()
        full.began(y: 0)
        #expect(
            full.changed(
                x: 0,
                y: -10,
                isAtTop: false,
                isAtBottom: true,
                canGrow: false
            ) == nil,
            "At full height the content just bounces"
        )
        #expect(full.ended(y: -90) == nil)
    }

    @Test func pushingUpAtTheTopAndPullingDownAtTheEndScrollTheContent() {
        var drag = SheetDragTracker()
        drag.began(y: 0)
        #expect(
            drag.changed(
                x: 0,
                y: -10,
                isAtTop: true,
                isAtBottom: false,
                canGrow: true
            ) == nil
        )
        #expect(
            drag.changed(
                x: 0,
                y: -5,
                isAtTop: false,
                isAtBottom: true,
                canGrow: true
            ) == nil,
            "Down, at the end: that scrolls back"
        )
    }

    @Test func aSidewaysDragNeverMovesTheCard() {
        var drag = SheetDragTracker()
        drag.began(y: 0)
        #expect(
            drag.changed(
                x: 12,
                y: 5,
                isAtTop: true,
                isAtBottom: true,
                canGrow: true
            ) == nil
        )
        #expect(
            drag.changed(
                x: 14,
                y: 80,
                isAtTop: true,
                isAtBottom: true,
                canGrow: true
            ) == nil,
            "Decided once, by how it began"
        )
        #expect(drag.ended(y: 80) == nil)
        drag.began(y: 0)
        #expect(
            drag.changed(
                x: 2,
                y: 9,
                isAtTop: true,
                isAtBottom: true,
                canGrow: true
            ) != nil,
            "The next drag is judged afresh"
        )
    }

    @Test func theDirectionIsJudgedByTheFirstMovementNotAStillFinger() {
        var drag = SheetDragTracker()
        drag.began(y: 0)
        #expect(
            drag.changed(
                x: 0,
                y: 0,
                isAtTop: true,
                isAtBottom: false,
                canGrow: true
            ) == nil
        )
        #expect(
            drag.changed(
                x: 1,
                y: 6,
                isAtTop: true,
                isAtBottom: false,
                canGrow: true
            )?.edge == .top
        )
    }
}

@Suite("Tags in rows")
struct TagFlowTests {
    private let tags = [CGSize(width: 80, height: 20), CGSize(width: 60, height: 24), CGSize(width: 100, height: 20), CGSize(width: 40, height: 20)]

    @Test func aNewRowBeginsWhenTheNextTagDoesNotFit() {
        let rows = TagFlowMath.rows(sizes: tags, width: 200, spacing: 6)
        #expect(rows.map(\.items) == [[0, 1], [2, 3]])
        #expect(
            rows.map(\.width) == [146, 146] && rows.map(\.height) == [24, 20],
            "A row is as high as its tallest tag"
        )
        #expect(
            TagFlowMath.rows(sizes: tags, width: 146, spacing: 6).map(\.items) == [[0, 1], [2, 3]],
            "Exactly fitting fits"
        )
        #expect(
            TagFlowMath.rows(
                sizes: tags,
                width: 145,
                spacing: 6
            ).map(\.items) == [[0], [1], [2], [3]],
            "A point short, for both pairs"
        )
    }

    @Test func withNoWidthGivenEverythingIsOnOneRow() {
        let rows = TagFlowMath.rows(sizes: tags, width: .infinity, spacing: 6)
        #expect(rows.map(\.items) == [[0, 1, 2, 3]])
        #expect(
            TagFlowMath.size(
                rows: rows,
                proposedWidth: nil,
                spacing: 6
            ) == CGSize(width: 298, height: 24)
        )
    }

    @Test func aTagWiderThanTheRoomHasARowToItselfAndAnEmptyOneNoPlace() {
        let sizes = [CGSize(width: 50, height: 20), CGSize(
            width: 300,
            height: 20
        ), .zero, CGSize(width: 50, height: 20)]
        #expect(
            TagFlowMath.rows(sizes: sizes, width: 120, spacing: 6).map(\.items) == [[0], [1], [3]]
        )
        #expect(TagFlowMath.rows(sizes: [.zero, .zero], width: 120, spacing: 6).isEmpty)
    }

    @Test func theFlowIsAsHighAsItsRowsAndTheGapsBetweenThem() {
        let rows = TagFlowMath.rows(sizes: tags, width: 200, spacing: 6)
        #expect(
            TagFlowMath.size(
                rows: rows,
                proposedWidth: 200,
                spacing: 6
            ) == CGSize(width: 200, height: 50)
        )
        #expect(TagFlowMath.size(rows: [], proposedWidth: nil, spacing: 6) == .zero)
    }

    @Test func tagsArePlacedFromTheBoundsCornerRowByRow() {
        let rows = TagFlowMath.rows(sizes: tags, width: 200, spacing: 6)
        let origins = TagFlowMath.origins(
            rows: rows,
            sizes: tags,
            in: CGRect(
                x: 16,
                y: 100,
                width: 200,
                height: 50
            ),
            spacing: 6
        )
        #expect(origins.map(\.index) == [0, 1, 2, 3])
        #expect(
            origins.map(\.origin) == [CGPoint(x: 16, y: 100), CGPoint(x: 102, y: 100), CGPoint(x: 16, y: 130), CGPoint(x: 122, y: 130)]
        )
    }
}

@Suite("Tabs that follow a swipe")
@MainActor
struct TabSlideTests {
    @Test func theUnderlineIsAsFarAlongAsThePagerInProportion() {
        // Three tabs in a 370-point row (402 less two 16-point margins), pages 402 wide.
        #expect(
            TabSlide.position(offset: 0, pageWidth: 402, count: 3) == 0 && TabSlide.position(
                offset: 201,
                pageWidth: 402,
                count: 3
            ) == 0.5
        )
        #expect(TabSlide.position(offset: 804, pageWidth: 402, count: 3) == 2)
        let half = TabSlide.indicator(position: 0.5, count: 3, width: 369)
        #expect(half.x == 61.5 && half.width == 123, "Half a page swiped is half a tab along")
        #expect(TabSlide.indicator(position: 2, count: 3, width: 369).x == 246)
    }

    @Test func pastEitherEndThePagerCountsAsAtTheEnd() {
        #expect(
            TabSlide.position(offset: -60, pageWidth: 402, count: 3) == 0,
            "Pulled past the first page"
        )
        #expect(TabSlide.position(offset: 900, pageWidth: 402, count: 3) == 2, "And past the last")
        #expect(
            TabSlide.indicator(position: 7, count: 3, width: 369).x == 246 && TabSlide.indicator(position: -1, count: 3, width: 369).x == 0
        )
    }

    @Test func noPagesOrNoWidthIsNoPlace() {
        #expect(
            TabSlide.position(offset: 10, pageWidth: 0, count: 3) == nil && TabSlide.position(offset: 10, pageWidth: 402, count: 0) == nil
        )
        #expect(TabSlide.position(offset: .nan, pageWidth: 402, count: 3) == nil)
        #expect(
            TabSlide.indicator(position: 1, count: 0, width: 369).width == 0 && TabSlide.indicator(position: 1, count: 3, width: 0).width == 0
        )
        #expect(TabSlide.leading(position: 1, count: 0) == nil)
    }

    @Test(
        arguments: [(0.0, 0), (0.49, 0), (0.5, 1), (0.51, 1), (1.49, 1), (1.5, 2), (2.0, 2), (-0.3, 0), (5.0, 2)] as [(Double, Int)]
    )
    func theNameEmphasisedChangesAsTheSwipePassesHalfWay(position: Double, tab: Int) {
        #expect(TabSlide.leading(position: CGFloat(position), count: 3) == tab)
    }

    @Test func aPagerSpeaksOnlyWhileAFingerMovesItOrItCoastsAfter() {
        let progress = PagerProgress()
        progress.moved(offset: 100, pageWidth: 402, count: 3)
        #expect(
            progress.position == nil && progress.leading == nil,
            "At rest, or turned by a tap: the tabs stand at the selection"
        )
        progress.swiping(true, count: 3)
        #expect(
            progress.position == 100.0 / 402 && progress.leading == 0,
            "A finger took it: from where it is"
        )
        progress.moved(offset: 250, pageWidth: 402, count: 3)
        #expect(
            progress.position == 250.0 / 402 && progress.leading == 1,
            "Past half-way: the next tab's name"
        )
        progress.swiping(false, count: 3)
        #expect(progress.position == nil && progress.leading == nil, "Come to rest")
        progress.swiping(true, count: 3)
        progress.reset()
        progress.moved(offset: 300, pageWidth: 402, count: 3)
        #expect(
            progress.position == nil,
            "The pager went away mid-swipe: nothing is left in flight"
        )
    }

    @Test func aPagerThatHasNotMovedYetSaysNothingWhenTaken() {
        let progress = PagerProgress()
        progress.swiping(true, count: 3)
        #expect(progress.position == nil && progress.leading == nil)
        progress.moved(offset: 402, pageWidth: 402, count: 3)
        #expect(progress.position == 1 && progress.leading == 1)
    }
}

@Suite("A stepped slider's stops and its reset")
struct SliderStepsTests {
    /// The owner, 2026-12-12: "I cant put it all the way to the right, theres a small
    /// gap". 0.15 to 0.70 by 0.05 is 10.99… steps as binary numbers, so a slider run on
    /// the values stops at 0.65.
    /// The owner, 2026-12-15: the Header blur slider is a share of Apple's, 50% to 150% by
    /// 5%, twenty-one stops, Apple's look the middle one; 75%, 90% and 110% are stops.
    @Test func theHeaderBlurHasTwentyOneStopsWithApplesLookInTheMiddle() {
        let steps = SliderSteps(range: HeaderBlur.range, step: HeaderBlur.step)
        #expect(steps.count == 20 && steps.value(at: 0) == 0.5 && steps.value(at: 20) == 1.5)
        #expect(steps.index(of: HeaderBlur.apple) == 10, "Ten stops each way")
        #expect(
            steps.index(of: HeaderBlur.standard) == 5 && steps.value(at: 5) == HeaderBlur.standard,
            "The default is a stop"
        )
        #expect(steps.value(at: 8) == 0.9 && steps.value(at: 12) == 1.1, "90% and 110% are stops")
        #expect((0...20).allSatisfy { steps.index(of: steps.value(at: Double($0))) == Double($0) })
        // The mark under the track stands where the knob's centre does at Apple's look.
        let mark = SliderMark(value: HeaderBlur.apple, word: "Middle stop: Apple's look")
        #expect(mark.x(width: 238, steps: steps) == 119, "The middle of the track")
        #expect(
            SliderMark(value: 0.5, word: "").x(width: 238, steps: steps) == SliderMark.knobInset
        )
        #expect(
            SliderMark(value: 1.5, word: "").x(
                width: 238,
                steps: steps
            ) == 238 - SliderMark.knobInset
        )
        #expect(
            SliderMark(value: 1.5, word: "").x(width: 20, steps: steps) == 10,
            "A slider narrower than two knobs: its middle"
        )
    }

    @Test func bothEndsOfAFractionalRangeCanBeReached() {
        // The Header blur slider's range and step (2026-12-14, before it left Settings the same day).
        let steps = SliderSteps(range: 0.05...0.45, step: 0.025)
        #expect(steps.count == 16 && steps.indices == 0...16, "Seventeen stops, sixteen steps")
        #expect(
            steps.value(at: 0) == 0.05 && steps.value(at: 16) == 0.45,
            "The ends are the range's own, exactly"
        )
        #expect(
            (0...16).allSatisfy { steps.index(of: steps.value(at: Double($0))) == Double($0) },
            "Every stop comes back as itself"
        )
    }

    @Test(
        arguments: [(-3.0, 0.0), (0.02, 0.0), (0.37, 4.0), (0.38, 5.0), (0.9, 11.0), (.nan, 0.0)] as [(Double, Double)]
    )
    func aValueOffAStopOrOutOfRangeTakesTheNearestStop(value: Double, index: Double) {
        #expect(SliderSteps(range: 0.15...0.70, step: 0.05).index(of: value) == index)
    }

    @Test func textSizeHasSevenStopsAndAStepThatMakesNoSenseStillHasTwoEnds() {
        let size = SliderSteps(range: -3...3, step: 1)
        #expect(
            size.count == 6 && size.value(at: 0) == -3 && size.value(at: 3) == 0 && size.value(at: 6) == 3 && size.index(of: 0) == 3
        )
        #expect(
            size.value(at: -2) == -3 && size.value(at: 40) == 3 && size.value(at: 2.6) == 0,
            "Off the end is the end; between two stops is the nearer"
        )
        let none = SliderSteps(range: 0...1, step: 0)
        #expect(
            none.count == 1 && none.value(at: 0) == 0 && none.value(at: 1) == 1 && none.index(
                of: 0.7
            ) == 0
        )
    }

    @Test func theResetHasNothingToDoOnTheDefaultsOwnStop() {
        let steps = SliderSteps(range: 0.05...0.45, step: 0.025)
        let reset = SliderReset(title: "Reset to default", value: 0.125)
        #expect(
            !reset.isNeeded(
                shown: 0.125,
                steps: steps
            ) && !reset.isNeeded(shown: 0.13, steps: steps),
            "At 12.5%: disabled"
        )
        #expect(
            reset.isNeeded(shown: 0.25, steps: steps) && reset.isNeeded(shown: 0.05, steps: steps) && reset.isNeeded(shown: 0.45, steps: steps)
        )
        #expect(reset.identifier == "sliderReset" && reset.title == "Reset to default")
        let size = SliderReset(
            title: "Reset to phone's text size",
            value: 0,
            identifier: "restoreTextSize"
        )
        #expect(
            !size.isNeeded(shown: 0, steps: SliderSteps(range: -3...3, step: 1)) && size.isNeeded(
                shown: -1,
                steps: SliderSteps(range: -3...3, step: 1)
            )
        )
    }
}

@Suite("A slider's value while it is dragged")
struct SliderDraftTests {
    @Test func byDefaultTheValueIsHandedOnAtEveryStopTheFingerCrosses() {
        // The owner, 2026-12-13: Apple's default, and FolledoUI's.
        var draft = SliderDraft(0)
        #expect(draft.applies == .whileDragging)
        #expect(draft.dragging(true) == nil && draft.isDragging)
        #expect(
            draft.moved(to: 1) == 1 && draft.moved(to: 2) == 2,
            "Text size changes under the finger"
        )
        #expect(
            draft.dragging(false) == nil && draft.shown == 2,
            "Already handed on: nothing more when it lifts"
        )
    }

    @Test func appliedOnReleaseTheKnobFollowsTheFingerAndTheValueIsHandedOnWhenItLifts() {
        // The owner, 2026-12-12: "have the update wait until the slider has been set
        // before making any changes". Kept for the header blur.
        var draft = SliderDraft(0.35, applies: .onRelease)
        #expect(draft.dragging(true) == nil && draft.isDragging)
        #expect(
            draft.moved(to: 0.40) == nil && draft.moved(to: 0.55) == nil,
            "Nothing is handed on while the finger has the knob"
        )
        #expect(draft.shown == 0.55, "The knob and the value's words are where the finger is")
        #expect(draft.dragging(false) == 0.55 && !draft.isDragging, "Lifted: the last value, once")
        #expect(draft.dragging(false) == nil, "No drag ended: nothing to hand on")
    }

    @Test(arguments: [SliderApply.whileDragging, .onRelease])
    func aTapOnTheTrackOrAnAccessibilityStepIsHandedOnAtOnce(applies: SliderApply) {
        var draft = SliderDraft(0.35, applies: applies)
        #expect(
            draft.moved(to: 0.40) == 0.40 && draft.shown == 0.40,
            "No finger on the knob: the change is the whole of it"
        )
    }

    @Test func aValueChangedFromOutsideMovesTheKnobUnlessAFingerHasIt() {
        var draft = SliderDraft(0.6)
        draft.follow(0.35)
        #expect(draft.shown == 0.35, "Restore defaults")
        _ = draft.dragging(true)
        _ = draft.moved(to: 0.5)
        draft.follow(0.35)
        #expect(draft.shown == 0.5, "The finger keeps the knob")
    }
}

@Suite("Which banner of a stack shows")
struct BannerPagingTests {
    /// The owner, 2026-12-12: banners leave with the title "only in landscape", and
    /// "this shouldnt be the default behavior for banners".
    @Test(
        arguments: [
            (BannerHiding.never, false, true, true, false), (.never, true, true, true, false),
            (.withTitleOnACompactPhone, false, true, true, true),
            (.withTitleOnACompactPhone, true, true, true, false),   // the title shows: so do the banners
            (.withTitleOnACompactPhone, false, false, true, false), // upright
            (.withTitleOnACompactPhone, false, true, false, false), // not a phone
            (.withTitleOnACompactPhone, false, false, false, false), // an iPad
        ] as [(BannerHiding, Bool, Bool, Bool, Bool)]
    )
    func bannersLeaveWithTheTitleOnlyWhereAskedOnAPhoneInCompactHeight(
        hiding: BannerHiding,
        titleIsShown: Bool,
        compactHeight: Bool,
        isPhone: Bool,
        hides: Bool
    ) {
        #expect(
            hiding.hides(
                titleIsShown: titleIsShown,
                compactHeight: compactHeight,
                isPhone: isPhone
            ) == hides
        )
    }

    @Test func aBannersFillIsSolidAndTintedInItsOwnColour() {
        // The owner, 2026-12-12: "make banners have a solid background".
        #expect(BannerSurface.base == 1, "Nothing behind a banner shows through it")
        #expect(
            BannerSurface.tint == 0.14 && BannerSurface.border == 0.45,
            "Over a plain page the banner looks as it did when its fill was see-through"
        )
        #expect(
            BannerSurface.layers.map(\.isSurface) == [true, false] && BannerSurface.layers.map(\.opacity) == [1, 0.14],
            "The surface lies under the colour"
        )
    }

    @Test func theDotsHaveRoomOfTheirOwnUnderTheBanner() {
        #expect(
            BannerPaging.dotsRoom(
                count: 0,
                reserves: false
            ) == 0 && BannerPaging.dotsRoom(count: 0, reserves: true) == 0,
            "No banner, nothing"
        )
        #expect(BannerPaging.dotsRoom(count: 1, reserves: false) == 0, "One banner has no dots")
        #expect(
            BannerPaging.dotsRoom(
                count: 2,
                reserves: false
            ) == 12 && BannerPaging.dotsRoom(count: 5, reserves: true) == 12,
            "The gap and a dot"
        )
        #expect(
            BannerPaging.dotsRoom(count: 1, reserves: true) == 12,
            "Kept under a single banner where what lies under must not move"
        )
    }

    @Test func aSheetMoreThanOneTabOpensIsOneOfItsKind() {
        let first = AppPopup.issue(
            Issue(
                id: "a",
                kind: .delay,
                title: "Signal Problem",
                updates: [],
                startedAt: Date(timeIntervalSince1970: 0)
            )
        )
        let second = AppPopup.issue(
            Issue(
                id: "b",
                kind: .other,
                title: "Track Change",
                updates: [],
                startedAt: Date(timeIntervalSince1970: 0)
            )
        )
        #expect(first.id == second.id, "Another issue takes the open sheet's place")
        #expect(
            first.title == "Signal Problem" && second.title == "Track Change" && first != second
        )
    }

    private let ids = ["a", "b", "c"]

    @Test func theOneAfterTakesADismissedBannersPlaceOrTheOneBeforeAtTheEnd() {
        #expect(BannerPaging.page(afterDismissing: "a", in: ids) == "b")
        #expect(BannerPaging.page(afterDismissing: "b", in: ids) == "c")
        #expect(BannerPaging.page(afterDismissing: "c", in: ids) == "b")
        #expect(
            BannerPaging.page(afterDismissing: "a", in: ["a"]) == nil,
            "The only one leaves nothing"
        )
        #expect(BannerPaging.page(afterDismissing: "z", in: ids) == nil)
    }

    @Test func theStackStaysOnItsPageWhileThatIsStillThere() {
        #expect(BannerPaging.page(keeping: "b", in: ids) == "b")
        #expect(
            BannerPaging.page(keeping: "z", in: ids) == "a",
            "Its banner went: back to the first"
        )
        #expect(BannerPaging.page(keeping: "z", in: []) == nil)
        #expect(
            BannerPaging.page(keeping: nil, in: ids) == nil,
            "Before any swipe it is on the first already"
        )
    }
}

@Suite("Rows: holds, marks and words")
struct RowRulesTests {
    @Test func theTabsThatChangeTheirLookShareOneSymbolAndSettingsIsAGear() {
        #expect(HeaderSymbol.look == "rectangle.grid.1x2")
        #expect(HeaderSymbol.settings == "gearshape")
        #expect(HeaderSymbol.look != HeaderSymbol.settings)
    }

    @Test func anExplanationStandsDownWhenOneInsideItTookTheSameHold() {
        let now = Date(timeIntervalSinceReferenceDate: 1000)
        let outer = HoldMark()
        outer.isOpen = true
        #expect(
            !outer.standsDown(now: now) && outer.isOpen,
            "Nothing inside took the hold: it opens"
        )

        outer.innerHeldAt = now.addingTimeInterval(-0.08)
        #expect(outer.standsDown(now: now))
        #expect(
            !outer.isOpen && outer.innerHeldAt == nil,
            "Cleared, so the next hold on it alone opens it"
        )

        outer.isOpen = true
        outer.innerHeldAt = now.addingTimeInterval(-0.5)
        #expect(
            !outer.standsDown(now: now) && outer.isOpen,
            "An inner hold from half a second ago was another hold"
        )
    }

    @Test func aCheckIsRoundInAListAndSquareOnItsOwn() {
        #expect(
            CheckShape.round.symbol(isOn: true) == "checkmark.circle.fill" && CheckShape.round.symbol(isOn: false) == "circle"
        )
        #expect(
            CheckShape.square.symbol(isOn: true) == "checkmark.square.fill" && CheckShape.square.symbol(isOn: false) == "square"
        )
    }

    @Test func anExplanationsPreviewLeavesOutEmptyLinesAndGoesWhenNoneAreLeft() {
        let lines = [AttributedString(
            "33rd 4 12 22"
        ), AttributedString(""), AttributedString("WTC 2 8")]
        #expect(EffectLines.shown(lines) == [lines[0], lines[2]])
        #expect(EffectLines.shown([AttributedString("")]) == nil)
        #expect(EffectLines.shown(nil) == nil && EffectLines.shown([]) == nil)
        #expect(EffectLines.spoken([lines[0], lines[2]]) == "Preview: 33rd 4 12 22. WTC 2 8")
    }

    @Test func aShakeSwingsBothWaysAndEndsAtRest() {
        #expect(abs(ShakeMath.offset(shakes: 0, distance: 5)) < 0.0001)
        #expect(
            abs(ShakeMath.offset(shakes: 1, distance: 5)) < 0.0001,
            "After one whole shake it is back where it was"
        )
        #expect(
            abs(ShakeMath.offset(shakes: 1.0 / 12, distance: 5) - 5) < 0.0001,
            "At its furthest, the whole distance"
        )
        #expect(
            abs(ShakeMath.offset(shakes: 3.0 / 12, distance: 5) + 5) < 0.0001,
            "Then as far the other way"
        )
    }

    @Test func aSwitchAndAFoldSayTheirState() {
        #expect(
            RowWords.switchValue(isOn: true) == "On" && RowWords.switchValue(isOn: false) == "Off"
        )
        #expect(
            RowWords.foldValue(isOpen: true) == "Expanded" && RowWords.foldValue(
                isOpen: false
            ) == "Collapsed"
        )
    }
}

@Suite("Page dots and the strip, coming to rest")
struct DotsAndStripRestTests {
    @Test func dotsThatAreNotButtonsSayWhereThingsStand() {
        #expect(PageDotMetrics.place(noun: "Notice", index: 1, count: 3) == "Notice 2 of 3")
    }

    @Test func theEndDotsReachPastTheRowAndTheOthersHalfWayToTheirNeighbours() {
        #expect(PageDotMetrics.sidePadding(dot: 0, count: 3) == (16, 3))
        #expect(PageDotMetrics.sidePadding(dot: 1, count: 3) == (3, 3))
        #expect(PageDotMetrics.sidePadding(dot: 2, count: 3) == (3, 16))
        #expect(PageDotMetrics.sidePadding(dot: 0, count: 1) == (16, 16))
    }

    @Test func theStripMovesOnlyWhenTheCardIsNotWholeOnScreen() {
        let metrics = StripMetrics.make(.rectangle, screenWidth: 440)
        #expect(
            metrics.scrollTarget(showing: 1, from: 0, count: 16) == nil,
            "The second of two whole cards: nothing moves"
        )
        #expect(
            metrics.scrollTarget(showing: 2, from: 0, count: 16) == 1,
            "Just far enough for the third to be whole"
        )
        #expect(metrics.scrollTarget(showing: 0, from: 5, count: 16) == 0)
        #expect(
            metrics.scrollTarget(showing: 0, from: 0, count: 0) == nil,
            "No cards, nowhere to go"
        )
    }

    @Test func theChoicePassesOnOnlyWhenTheChosenCardLeftTheScreen() {
        let metrics = StripMetrics.make(.rectangle, screenWidth: 440)
        #expect(metrics.handover(current: 1, first: 0, count: 16) == nil)
        #expect(
            metrics.handover(current: 0, first: 3, count: 16) == 3,
            "To the nearest card still whole on screen"
        )
        #expect(metrics.handover(current: 9, first: 3, count: 16) == 4)
        #expect(metrics.handover(current: 0, first: 0, count: 0) == nil)
    }
}

@Suite("Typing a count: what the keyboard proposes")
struct CountProposalTests {
    private func proposed(
        _ current: String,
        at location: Int,
        length: Int = 0,
        _ replacement: String,
        fresh: Bool = false
    ) -> String? {
        CountEntry.proposed(
            current: current,
            range: NSRange(location: location, length: length),
            replacement: replacement,
            isFresh: fresh
        )
    }

    @Test func theFirstDigitIntoAFieldJustOpenedReplacesTheNumber() {
        #expect(
            proposed(
                "3",
                at: 1,
                "5",
                fresh: true
            ) == "5"
        )
        #expect(proposed("3", at: 1, "5") == "35", "After that, digits go where the caret is")
        #expect(proposed("35", at: 0, "1") == "135")
    }

    @Test func deletingInAFreshFieldDeletesAndDoesNotReplace() {
        #expect(
            proposed(
                "12",
                at: 1,
                length: 1,
                "",
                fresh: true
            ) == "1"
        )
        #expect(
            proposed(
                "3",
                at: 0,
                length: 1,
                ""
            ) == ""
        )
    }

    @Test func aPasteWithNoDigitIsRefusedAndClearsNothing() {
        #expect(
            proposed(
                "3",
                at: 0,
                length: 1,
                "abc"
            ) == nil
        )
        #expect(
            proposed(
                "3",
                at: 0,
                length: 1,
                "abc",
                fresh: true
            ) == nil
        )
        #expect(
            proposed(
                "3",
                at: 0,
                length: 1,
                "a7"
            ) == "a7",
            "With a digit in it, it goes on to the row's rules"
        )
    }

    @Test func aRangeOutsideTheTextIsRefused() {
        #expect(proposed("3", at: 4, "5") == nil)
    }
}

extension StoredState {
    @Suite struct GuideConfirmTests {
        private func keepingSilenced(_ body: () -> Void) {
            let saved = UserDefaults.standard.stringArray(forKey: "silencedGuides")
            defer { UserDefaults.standard.set(saved, forKey: "silencedGuides") }
            Guide.showAllAgain()
            body()
        }

        @Test func confirmingRunsTheActionAndSilencesOnlyWhenTicked() {
            keepingSilenced {
                var ran = 0
                let guide = Guide(
                    id: "test-confirm",
                    title: "T",
                    points: [],
                    confirm: "OK"
                ) { ran += 1 }
                guide.confirmed(dontShowAgain: false, chosen: [])
                #expect(ran == 1 && !Guide.isSilenced("test-confirm"))
                guide.confirmed(dontShowAgain: true, chosen: [])
                #expect(ran == 2 && Guide.isSilenced("test-confirm"))
            }
        }

        @Test func aGuideWithBoxesHandsOverTheOnesTicked() {
            keepingSilenced {
                var ran = 0
                var ticked: Set<String>?
                var guide = Guide(
                    id: "test-options",
                    title: "T",
                    points: [],
                    confirm: "OK"
                ) { ran += 1 }
                guide.options = [Guide.Option(
                    id: "a",
                    title: "A"
                ), Guide.Option(id: "b", title: "B")]
                guide.onConfirm = { ticked = $0 }
                guide.confirmed(dontShowAgain: false, chosen: ["b"])
                #expect(ticked == ["b"] && ran == 0, "The plain action is not also run")
            }
        }

        @Test func aBoxTickedTwiceIsUnticked() {
            #expect(Guide.toggled("a", in: []) == ["a"])
            #expect(Guide.toggled("a", in: ["a", "b"]) == ["b"])
        }

        @Test func aNumberedGuideReadsItsNumbersAloud() {
            #expect(Guide.welcome.spoken("Hello", at: 2) == "3. Hello")
            #expect(Guide.location {}.spoken("Hello", at: 2) == "Hello")
        }
    }
}
