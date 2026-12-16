import Foundation
import Testing
@testable import PathGlance

/// A pager turned or resized keeps its selection (the owner, 2026-12-13).
@Suite("A pager's selection across a change of size")
struct PagerTurnTests {
    @Test func aSwipeThatComesToRestChoosesItsPageOnlyWhenTheSizeIsNotChanging() {
        var turn = PagerTurn()
        #expect(turn.landed(page: 2, selection: 0) == 2, "A plain swipe chooses where it lands")
        #expect(
            turn.landed(page: 0, selection: 0) == nil && turn.landed(
                page: Int?.none,
                selection: 0
            ) == nil
        )
        turn.sizeChanged()
        #expect(
            turn.landed(page: 0, selection: 2) == nil,
            "Turned on the Inline page: the pager showing Rectangle for a moment chooses nothing"
        )
        #expect(turn.ignoresPlace && turn.realignsNow)
        turn.realigned()
        #expect(!turn.ignoresPlace && turn.landed(page: 1, selection: 2) == 1)
    }

    @Test func aSwipeHeldThroughATurnIsWaitedForAndThenPutBack() {
        var turn = PagerTurn()
        turn.swiping(true)
        turn.sizeChanged()
        #expect(!turn.realignsNow, "A finger still holds it: wait")
        #expect(turn.landed(page: 1, selection: 0) == nil)
        turn.swiping(false)
        #expect(turn.realignsNow, "Let go: back to the selection, not to where the finger left it")
        #expect(PagerTurn.settleDelay > 0.35, "Past a turn's own animation")
    }

    @MainActor @Test func theTabsDoNotFollowThePagerWhileItsSizeChanges() {
        let progress = PagerProgress()
        progress.swiping(true, count: 3)
        progress.moved(offset: 402, pageWidth: 402, count: 3)
        #expect(progress.position == 1)
        progress.sizeChanged()
        #expect(
            progress.position == nil && progress.leading == nil,
            "The underline goes back under the selection"
        )
        progress.moved(offset: 0, pageWidth: 874, count: 3)
        #expect(progress.position == nil, "The new width's offsets are not heard")
        #expect(progress.landed(page: "rectangle", selection: "inline") == nil)
        progress.swiping(false, count: 3)
        #expect(progress.turn.realignsNow)
        progress.realigned()
        #expect(progress.landed(page: "round", selection: "inline") == "round")
        progress.reset()
        #expect(!progress.turn.isSwiping)
    }

    @Test func aStripChoosesWhereItRestsOnlyAfterAFingerMovedIt() {
        // Found 2026-12-13: drawn anew on a turn, a strip came to rest at its start and
        // handed the choice to the first card (every shape, every pick).
        var turn = PagerTurn()
        turn.phase(isFinger: false, isMoving: true)
        turn.phase(isFinger: false, isMoving: false)
        var chooses = turn.choosesOnRest()
        #expect(!chooses, "Moved by code: the choice stays")
        turn.phase(isFinger: true, isMoving: true)
        turn.phase(isFinger: false, isMoving: true)
        turn.phase(isFinger: false, isMoving: false)
        chooses = turn.choosesOnRest()
        #expect(chooses, "A finger's swipe that came to rest")
        chooses = turn.choosesOnRest()
        #expect(!chooses, "Once a rest")
        turn.phase(isFinger: true, isMoving: true)
        turn.sizeChanged()
        turn.phase(isFinger: false, isMoving: false)
        chooses = turn.choosesOnRest()
        #expect(!chooses, "Its size changed under it: put back, not chosen")
    }
}
