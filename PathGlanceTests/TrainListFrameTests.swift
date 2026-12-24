import CoreGraphics
import Foundation
import Testing
@testable import PathGlance

/// Where each child of a train list lies and which of them are drawn (`ListFrame`): the
/// list is kept in its place by distance, so this arithmetic is what puts it there.
@Suite("Where a train list's children lie")
struct ListFrameTests {
    private let now = Fixture.date("2026-11-24 09:00")
    /// A row's scale in hundredths at the usual text size and at a large one.
    static let scales: [CGFloat] = [100, 135, 235]

    private var list: TrainList {
        TrainList.build(
            schedule: Fixture.schedule,
            origin: .journalSquare,
            target: .thirtyThirdStreet,
            favorites: [.newport],
            arrivals: [],
            issues: [],
            dayTypes: DayTypeLog(),
            now: now
        )
    }

    private func window(
        top: CGFloat,
        height: CGFloat = 874,
        topInset: CGFloat = 208,
        bottomInset: CGFloat = 34
    ) -> ListWindow {
        ListWindow(
            offset: top - topInset,
            height: height,
            topInset: topInset,
            bottomInset: bottomInset
        )
    }

    /// The rooms a phone on its side leaves a list: 402 high with a 228-point header
    /// over it (measured in the simulator, 2026-12-12), a header as high as the list,
    /// one higher than it, and room for less than one row.
    static let compactRooms: [(height: CGFloat, topInset: CGFloat)] = [(402, 228), (402, 402), (402, 460), (402, 380), (0, 0)]

    @Test(arguments: compactRooms.indices)
    func aListInAShortRoomStillAdvancesAsItIsScrolled(room: Int) {
        // The owner, 2026-12-12: "on landscape mode in Trains, when scrolling down to up,
        // it keeps showing the same schedule". Not reproduced; these hold what the
        // arithmetic must do there, whatever the room.
        let (height, topInset) = ListFrameTests.compactRooms[room]
        let frame = ListFrame(count: 2260, rowHeight: 44)
        var leads: [Int] = [], drawn: [Range<Int>] = []
        for step in 0..<6 {
            let here = window(
                top: 45_000 + CGFloat(step) * 400,
                height: height,
                topInset: topInset,
                bottomInset: 0
            )
            leads.append(frame.topIndex(here))
            drawn.append(frame.rows(around: here))
            #expect(
                drawn[step].contains(leads[step]),
                "The row that leads the list is among those drawn"
            )
            #expect(
                frame.place(top: leads[step], part: frame.part(here), in: here) == here.top,
                "Put back where it stands, it does not move"
            )
        }
        #expect(
            leads == [1022, 1031, 1040, 1050, 1059, 1068],
            "Each 400 points scrolled is nine rows on, in any room"
        )
        #expect(
            zip(drawn, drawn.dropFirst()).allSatisfy { $0.lowerBound <= $1.lowerBound && $0.upperBound <= $1.upperBound } && drawn[0] != drawn[5]
        )
        // Scrolled back before the next train, and the way back to it, as upright.
        let before = window(
            top: 45_000 - 900,
            height: height,
            topInset: topInset,
            bottomInset: 0
        )
        #expect(frame.topIndex(before) == 1002)
        let away = frame.backToTop(
            home: 1022,
            in: window(
                top: 45_000 + 1600,
                height: height,
                topInset: topInset,
                bottomInset: 0
            )
        )
        #expect(
            away.isShown == (height - topInset > 0),
            "Offered wherever there is any room to see the list in"
        )
    }

    @Test(arguments: TrainsLook.allCases)
    func everyChildOfEveryLookIsOneHeightAtEveryTextSize(look: TrainsLook) {
        let slots = list.slots()
        for scale in ListFrameTests.scales {
            let frame = ListFrame(count: slots.count, look: look, scale: scale)
            // The height the rows themselves are given.
            #expect(frame.rowHeight == look.rowHeight(scale: scale))
            #expect(frame.rowHeight == (look.rowHeight * scale / 100).rounded())
            #expect(frame.height == CGFloat(slots.count) * frame.rowHeight)
            for index in slots.indices {
                let top = frame.top(of: index)
                #expect(top == CGFloat(index) * frame.rowHeight)
                // There and back, from the child's first point to its last.
                guard frame.index(at: top) == index, frame.index(
                    at: top + frame.rowHeight - 0.25
                ) == index,
                      frame.index(at: top + frame.rowHeight / 2) == index else {
                    Issue.record(
                        "Child \(index) of \(look.name) at \(scale) is not found where it lies"
                    )
                    return
                }
            }
        }
        #expect(
            look.rowHeight(scale: 135) > look.rowHeight(scale: 100),
            "A larger text size makes a higher row"
        )
    }

    @Test(arguments: TrainsLook.allCases)
    func aDaysHeadingAndARouteNoteAreChildrenLikeATrain(look: TrainsLook) {
        // Across the day boundaries: each day's heading lies one row under the last
        // train of the day before, and its first train one row under the heading.
        let list = list
        let slots = list.slots()
        let frame = ListFrame(count: slots.count, look: look, scale: 100)
        var headings = 0
        for day in list.days.dropFirst() {
            let heading = TrainList.index(of: day.headerID, in: slots)
            guard case .dayDivider = slots[heading].kind else {
                Issue.record("No heading for \(day.title)")
                continue
            }
            headings += 1
            #expect(slots[heading - 1].isTrain, "The day before ends with a train")
            #expect(frame.top(of: heading) - frame.top(of: heading - 1) == frame.rowHeight)
            let firstTrain = TrainList.index(of: day.rows[0].id, in: slots)
            #expect(firstTrain == heading + 1, "The day's first train is under its heading")
            #expect(frame.index(at: frame.top(of: heading) + 1) == heading)
        }
        #expect(headings == list.days.count - 1)
    }

    @Test func theGapBetweenCardsIsInsideTheRowsHeight() {
        #expect(TrainRows.cardGap < TrainsLook.cards.rowHeight)
        #expect(ListFrame(count: 10, look: .cards, scale: 100).height == CGFloat(720))
    }

    @Test func aPointAboveTheListIsItsFirstChildAndOneBelowItsLast() {
        let frame = ListFrame(count: 100, rowHeight: 44)
        #expect(frame.index(at: -500) == 0)
        #expect(frame.index(at: 100 * 44 + 500) == 99)
        #expect(ListFrame(count: 0, rowHeight: 44).index(at: 10) == 0)
        #expect(
            ListFrame(count: -3, rowHeight: 0) == ListFrame(count: 0, rowHeight: 1),
            "Nonsense is held to an empty list"
        )
    }

    @Test func theChildThatLeadsIsTheOneUnderTheHeader() {
        let frame = ListFrame(count: 2000, rowHeight: 44)
        #expect(frame.topIndex(window(top: 44 * 777)) == 777)
        #expect(
            frame.topIndex(window(top: 44 * 777 - 0.4)) == 777,
            "A pixel's rounding is not another row"
        )
        #expect(frame.topIndex(window(top: 44 * 777 - 1)) == 776)
        #expect(
            frame.topIndex(window(top: 44 * 777 + 43)) == 777,
            "Until the whole row has gone under the header"
        )
        #expect(frame.topIndex(window(top: 44 * 778)) == 778)
        #expect(frame.topIndex(window(top: -60)) == 0, "Pulled down past the top")
        #expect(window(top: 300).top == 300)
    }

    @Test(arguments: TrainsLook.allCases)
    func aChildIsPutAtTheTopByItsDistanceAndTheListStopsAtItsEnd(look: TrainsLook) {
        let count = list.slots().count
        for scale in ListFrameTests.scales {
            let frame = ListFrame(count: count, look: look, scale: scale)
            let resting = window(top: 0)
            #expect(frame.place(top: 0, in: resting) == 0)
            #expect(frame.place(top: 777, in: resting) == 777 * frame.rowHeight)
            #expect(
                frame.topIndex(window(top: frame.place(top: 777, in: resting))) == 777,
                "Put there, that child leads"
            )
            // The last screenful: the list rests with its end at the tab bar.
            let free = resting.height - resting.topInset - resting.bottomInset
            #expect(frame.place(top: count - 1, in: resting) == frame.height - free)
            #expect(frame.place(top: count + 50, in: resting) == frame.height - free)
            #expect(frame.place(top: -4, in: resting) == 0)
            // Before the scroll view has said how high it is, nothing is held back.
            #expect(frame.place(top: count - 1, in: ListWindow()) == frame.top(of: count - 1))
        }
        // A list shorter than the screen rests at its top.
        #expect(ListFrame(count: 3, look: look, scale: 100).place(top: 2, in: window(top: 0)) == 0)
    }

    @Test(arguments: TrainsLook.allCases)
    func theChildrenDrawnAreWhatIsOnScreenAndAMarginInWholeBlocks(look: TrainsLook) {
        let count = list.slots().count
        for scale in ListFrameTests.scales {
            let frame = ListFrame(count: count, look: look, scale: scale)
            for top in stride(from: CGFloat(0), to: frame.height, by: 3777) {
                let place = window(top: top)
                let rows = frame.rows(around: place)
                let first = frame.index(at: place.offset), last = frame.index(
                    at: place.offset + place.height
                )
                #expect(
                    rows.lowerBound <= max(first - frame.margin, 0) && rows.upperBound >= min(
                        last + 1 + frame.margin,
                        count
                    )
                )
                #expect(
                    rows.lowerBound % ListFrame.step == 0 && (rows.upperBound % ListFrame.step == 0 || rows.upperBound == count)
                )
                #expect(rows.lowerBound >= 0 && rows.upperBound <= count)
                // Never more than the screen, the two margins and a block's rounding at each end.
                #expect(rows.count <= last - first + 1 + 2 * (frame.margin + ListFrame.step))
            }
            #expect(
                CGFloat(frame.margin) * frame.rowHeight >= ListFrame.marginHeight,
                "The margin is a distance, whatever the rows' height"
            )
        }
    }

    @Test func theDrawnChildrenChangeOnceABlockAndNotWithEveryRow() {
        let frame = ListFrame(count: 2260, rowHeight: 44)
        var changes = 0
        var last = frame.rows(around: window(top: 30000))
        for step in 1...200 {
            let rows = frame.rows(around: window(top: 30000 + CGFloat(step) * 44))
            if rows != last { changes += 1 }
            last = rows
        }
        // Each end of what is drawn moves on once a block: at most twice a block, and
        // never with every row (blocks of 4 since 2026-12-15, of 20 before).
        let blocks = 200 / ListFrame.step
        #expect(
            changes >= blocks - 1 && changes <= 2 * blocks + 1 && changes < 200,
            "200 rows scrolled, blocks of \(ListFrame.step): \(changes) changes"
        )
    }

    @Test func aListNotYetMeasuredDrawsAScreenfulAndAnEmptyOneNothing() {
        let frame = ListFrame(count: 2260, rowHeight: 44)
        let rows = frame.rows(around: ListWindow())
        #expect(rows.lowerBound == 0 && rows.count >= Int(ListFrame.assumedHeight / 44))
        #expect(ListFrame(count: 0, rowHeight: 44).rows(around: window(top: 0)).isEmpty)
        #expect(ListFrame(count: 0, rowHeight: 44).pieces([0..<10]).isEmpty)
    }

    /// VoiceOver reads the children that can be seen, with at least half of each in the
    /// room under the header and the column names and above the tab bar; the rest drawn,
    /// behind them or in the margin beyond the screen, are left out (the owner, 2026-12-20).
    @Test func voiceOverHearsOnlyTheChildrenSeenBetweenTheHeaderAndTheTabBar() {
        let frame = ListFrame(count: 2260, rowHeight: 44)
        // The room runs from 45,000 down the list to 45,632 (874 high, 208 over it, 34 under).
        let here = window(top: 45_000)
        let heard = frame.heard(in: here)
        // Child 1022 lies from 44,968 to 45,012: its middle is under the column names.
        #expect(heard == 1023..<1037, "Fourteen rows of 44 in 632 points")
        #expect(
            frame.rows(around: here).lowerBound < heard.lowerBound && frame.rows(
                around: here
            ).upperBound > heard.upperBound,
            "Rows are drawn beyond what is heard, at both ends"
        )
        // The tab bar over the list's bottom (it runs on under it) covers more than the inset.
        var covered = here
        covered.bottomCover = 90
        #expect(frame.heard(in: covered) == 1023..<1036, "One row behind the tab bar is not heard")
        // Half a row scrolled: the child half under the header is still heard, a point
        // more and it is not.
        #expect(frame.heard(in: window(top: 44 * 1023 + 22)).lowerBound == 1023)
        #expect(frame.heard(in: window(top: 44 * 1023 + 23)).lowerBound == 1024)
        // At the very top and the very end.
        #expect(frame.heard(in: window(top: 0)).lowerBound == 0)
        #expect(frame.heard(in: window(top: frame.height - 300)).upperBound == 2260)
        // Not measured yet, every child; an empty list, none.
        #expect(frame.heard(in: ListWindow()) == 0..<2260)
        #expect(ListFrame(count: 0, rowHeight: 44).heard(in: here).isEmpty)
        let full = window(
            top: 45_000,
            height: 300,
            topInset: 300,
            bottomInset: 0
        )
        #expect(
            frame.heard(in: full).isEmpty,
            "A header as high as the list leaves nothing to hear"
        )
    }

    /// A block is told the part of what is heard inside it; a block wholly outside is told
    /// the same empty part whichever side it lies on, so it is not drawn again for that.
    @Test func aBlockIsToldOnlyItsOwnPartOfWhatIsHeard() {
        let heard = 1023..<1037
        #expect(ListFrame.heard(heard, in: 1020..<1024) == 1023..<1024)
        #expect(ListFrame.heard(heard, in: 1024..<1028) == 1024..<1028)
        #expect(ListFrame.heard(heard, in: 1036..<1040) == 1036..<1037)
        #expect(ListFrame.heard(heard, in: 1040..<1044) == 1040..<1040)
        #expect(ListFrame.heard(heard, in: 1000..<1004) == 1000..<1000)
        #expect(
            ListFrame.heard(1100..<1110, in: 1040..<1044) == ListFrame.heard(
                1000..<1010,
                in: 1040..<1044
            ),
            "Above or below the room, the same"
        )
        let frame = ListFrame(count: 2260, rowHeight: 44)
        let here = window(top: 45_000)
        let fresh = frame.heard(nil, in: here, isShown: true)
        #expect(fresh == 1023..<1037, "Worked out where it stands")
        let kept = frame.heard(1030..<1040, in: here, isShown: true)
        #expect(kept == 1030..<1040, "As last worked out")
        #expect(
            frame.heard(1030..<1040, in: here, isShown: false).isEmpty,
            "Another destination's list, drawn beside the screen, is heard nowhere"
        )
    }

    @Test func theChildrenDrawnForAPlaceAreTheOnesDrawnOnceThere() {
        let frame = ListFrame(count: 2260, rowHeight: 44)
        let here = window(top: 44 * 100)
        let there = window(top: frame.place(top: 1500, in: here))
        #expect(frame.rows(top: 1500, in: here) == frame.rows(around: there))
        #expect(frame.rows(top: 1500, in: here).contains(1500))
        // At the end the list cannot go further, and what is drawn is what is there.
        let end = frame.rows(top: 2259, in: here)
        #expect(end.upperBound == 2260 && end.contains(2259))
    }

    @Test(arguments: TrainsLook.allCases)
    func thePiecesAreAlwaysExactlyAsHighAsTheList(look: TrainsLook) {
        let count = list.slots().count
        let frame = ListFrame(count: count, look: look, scale: 135)
        let cases: [[Range<Int>]] = [[], [0..<40], [760..<820], [765..<815], [100..<140, 2000..<2040], [100..<140, 120..<180], [100..<140, 140..<160],
                                     [2000..<2040, 100..<140], [count - 13..<count], [count - 5..<count + 40], [-10..<5], [300..<300]]
        for ranges in cases {
            let pieces = frame.pieces(ranges)
            #expect(
                abs(
                    pieces.reduce(0) { $0 + $1.height(rowHeight: frame.rowHeight) } - frame.height
                ) < 0.001,
                "\(ranges)"
            )
            #expect(Set(pieces.map(\.id)).count == pieces.count, "Every piece has an id of its own")
            // Top to bottom, nothing drawn twice, and every child asked for is drawn.
            var reached = 0
            var drawn = IndexSet()
            for piece in pieces {
                switch piece {
                case .gap(_, let height):
                    #expect(height > 0)
                    reached += Int((height / frame.rowHeight).rounded())
                case .rows(let id, let rows):
                    #expect(
                        rows.lowerBound == reached && rows.lowerBound == id * ListFrame.step && rows.count <= ListFrame.step && !rows.isEmpty
                    )
                    reached = rows.upperBound
                    drawn.insert(integersIn: rows)
                }
            }
            #expect(reached == count)
            for range in ranges {
                let wanted = range.clamped(to: 0..<count)
                #expect(wanted.isEmpty || drawn.contains(integersIn: wanted), "\(ranges)")
            }
        }
    }

    @Test func aBlockIsTheSamePieceWhateverIsDrawnAroundIt() {
        let frame = ListFrame(count: 2260, rowHeight: 44)
        let before = frame.pieces([760..<840]), after = frame.pieces([780..<860]), far = frame.pieces([780..<860, 2000..<2040])
        let step = ListFrame.step
        let block = ListFrame.Piece.rows(id: 800 / step, 800..<800 + step)
        #expect(before.contains(block) && after.contains(block) && far.contains(block))
        #expect(
            before.first == .gap(id: 0, height: 760 * 44) && before.last == .gap(
                id: 1,
                height: CGFloat(2260 - 840) * 44
            )
        )
        #expect(
            far.filter { if case .gap = $0 { return true } else { return false } }.count == 3,
            "Room above, between and below"
        )
        #expect(
            frame.pieces(
                [0..<2260]
            ).allSatisfy { if case .rows = $0 { return true } else { return false } },
            "All of it drawn: no room left"
        )
        #expect(ListFrame.Piece.gap(id: 0, height: 5).id != ListFrame.Piece.rows(id: 0, 0..<4).id)
        #expect(ListFrame.Piece.gap(id: 1, height: 5).height(rowHeight: 44) == 5)
        #expect(ListFrame.Piece.rows(id: 0, 0..<4).height(rowHeight: 44) == 176)
    }

    @Test func thePartOfARowScrolledPastIsKeptWhenTheListIsPutBack() {
        let frame = ListFrame(count: 2260, rowHeight: 44)
        let place = window(top: 44 * 800 + 17)
        #expect(frame.topIndex(place) == 800 && frame.part(place) == 17)
        #expect(frame.part(window(top: 44 * 800)) == 0)
        #expect(
            frame.part(window(top: -30)) == 0,
            "Pulled down past the top: nothing is scrolled past"
        )
        // Two rows came above the child that led the list: it is put back two rows
        // down, the same 17 points past its top.
        #expect(frame.place(top: 802, part: 17, in: place) == CGFloat(44 * 802 + 17))
        #expect(frame.place(top: 797, part: 17, in: place) == CGFloat(44 * 797 + 17))
        #expect(
            frame.place(top: 802, part: 900, in: place) == CGFloat(44 * 803),
            "Never more than the row itself"
        )
        #expect(frame.place(top: 802, part: -5, in: place) == CGFloat(44 * 802))
        let aim = ListAim(index: 802, part: 17)
        #expect(
            aim.step(frame: frame, window: window(top: 44 * 802 + 17), isMoving: false) == .arrived
        )
        #expect(aim.step(frame: frame, window: place, isMoving: false) == .again(44 * 802 + 17))
    }

    // MARK: Finding a child by its id

    @Test func theChildrenAreInTheOrderOfTheirIdsAndFoundByThem() {
        let slots = list.slots()
        #expect(
            zip(slots, slots.dropFirst()).allSatisfy { $0.id < $1.id },
            "A search by halves needs the ids in order"
        )
        for index in stride(from: 0, to: slots.count, by: 7) {
            #expect(TrainList.index(of: slots[index].id, in: slots) == index)
        }
        #expect(TrainList.index(of: slots[slots.count - 1].id, in: slots) == slots.count - 1)
        #expect(TrainList.index(of: 0, in: slots) == 0, "Before the list: its first child")
        #expect(
            TrainList.index(of: .greatestFiniteMagnitude, in: slots) == slots.count - 1,
            "After it: its last"
        )
        #expect(TrainList.index(of: 5, in: []) == 0)
    }

    @Test func whatAListDrawsIsWorkedOutOnceForAList() {
        let memo = SlotMemo()
        let list = list
        let first = memo.slots(of: list)
        #expect(first.map(\.id) == list.slots().map(\.id))
        #expect(memo.slots(of: list) == first, "Asked again, the same")
        var other = list
        other.version = UUID()
        other.days.removeLast()
        #expect(memo.slots(of: other).count < first.count, "Another list is worked out afresh")
    }

    @Test func whatALookAddsToTheSlotsIsWorkedOutOnceForAListAndALook() {
        let memo = SlotMemo()
        let list = list
        let timeline = memo.layout(of: list, look: .timeline)
        #expect(
            timeline.look == .timeline && timeline.rails.count == timeline.slots.count && !timeline.sectionEnds.isEmpty
        )
        #expect(
            memo.layout(of: list, look: .timeline).rails == timeline.rails,
            "Asked again, the same"
        )
        let countdown = memo.layout(of: list, look: .countdown)
        #expect(
            countdown.look == .countdown && countdown.rails.isEmpty && countdown.slots == timeline.slots,
            "Another look is worked out afresh, over the same slots"
        )
        var other = list
        other.version = UUID()
        other.days.removeLast()
        #expect(
            memo.layout(of: other, look: .countdown).slots.count < countdown.slots.count,
            "Another list is too"
        )
    }
}

/// Putting the list somewhere from code, and keeping it where it is when what is drawn
/// changes under it.
@Suite("Keeping a train list's place")
struct ListPlaceTests {
    private let frame = ListFrame(count: 2260, rowHeight: 44)
    private func window(top: CGFloat, topInset: CGFloat = 208) -> ListWindow {
        ListWindow(
            offset: top - topInset,
            height: 874,
            topInset: topInset,
            bottomInset: 34
        )
    }
    private func place(
        look: TrainsLook = .timeline,
        rowHeight: CGFloat = 44,
        move: ListMove = ListMove(),
        version: UUID = ListPlaceTests.version
    ) -> ListPlace {
        ListPlace(
            version: version,
            look: look,
            rowHeight: rowHeight,
            move: move
        )
    }
    private static let version = UUID()

    @Test func aListIsThereOnceItsScrollViewSaysSo() {
        let aim = ListAim(index: 800)
        #expect(aim.step(frame: frame, window: window(top: 44 * 800), isMoving: false) == .arrived)
        #expect(
            aim.step(
                frame: frame,
                window: window(top: 44 * 800 + 0.7),
                isMoving: false
            ) == .arrived,
            "To the pixel"
        )
        // The header's height is not part of it: the distance is counted from under it.
        #expect(
            aim.step(
                frame: frame,
                window: window(top: 44 * 800, topInset: 0),
                isMoving: false
            ) == .arrived
        )
        // Near the end the list cannot put the child at the top, and is there all the same.
        let end = ListAim(index: 2259)
        #expect(
            end.step(
                frame: frame,
                window: window(top: frame.place(top: 2259, in: window(top: 0))),
                isMoving: false
            ) == .arrived
        )
    }

    @Test func aListThatDidNotGoIsAskedAgainAFewTimesAndThenLeftAlone() {
        var aim = ListAim(index: 800)
        let elsewhere = window(top: 44 * 100)
        #expect(aim.step(frame: frame, window: elsewhere, isMoving: false) == .again(44 * 800))
        aim.tries = ListAim.mostTries - 1
        #expect(aim.step(frame: frame, window: elsewhere, isMoving: false) == .again(44 * 800))
        aim.tries = ListAim.mostTries
        #expect(aim.step(frame: frame, window: elsewhere, isMoving: false) == .giveUp)
    }

    @Test func aListOnItsWayIsFollowedAndOneMovedByAnythingElseIsLeftToIt() {
        let elsewhere = window(top: 44 * 100)
        #expect(
            ListAim(index: 800, animated: true).step(
                frame: frame,
                window: elsewhere,
                isMoving: true
            ) == .follow
        )
        #expect(
            ListAim(index: 800, animated: true).step(
                frame: frame,
                window: elsewhere,
                isMoving: false
            ) == .again(44 * 800),
            "Its animation ended short: it is put there"
        )
        #expect(
            ListAim(index: 800).step(frame: frame, window: elsewhere, isMoving: true) == .giveUp,
            "Something else is scrolling it"
        )
        #expect(
            ListAim(index: 800, animated: true).step(
                frame: frame,
                window: window(top: 44 * 800),
                isMoving: true
            ) == .arrived
        )
    }

    @Test func aLongAnimatedMoveStartsTwoScreensShortOnTheSideItComesFrom() {
        let here = window(top: 44 * 800)
        // 874 high: two screens are 1,748 points.
        #expect(ListFrame.longestRun == 2)
        #expect(
            frame.runUp(to: 44 * 800 + 1748, from: 44 * 800, in: here) == nil,
            "Near enough to scroll the whole way"
        )
        #expect(frame.runUp(to: 44 * 800 - 1748, from: 44 * 800, in: here) == nil)
        #expect(
            frame.runUp(to: 44 * 2000, from: 44 * 800, in: here) == CGFloat(44 * 2000 - 1748),
            "From above: it comes up from under"
        )
        #expect(
            frame.runUp(to: 44 * 100, from: 44 * 800, in: here) == CGFloat(44 * 100 + 1748),
            "From below: it comes down from over"
        )
        // Before the scroll view has said its height, a screen is taken to be 1,000 points.
        #expect(frame.runUp(to: 44 * 2000, from: 0, in: ListWindow()) == CGFloat(44 * 2000 - 2000))
    }

    @Test func everythingBetweenIsDrawnForAShortMoveAndOnlyTheEndsOfALongOne() {
        let here = window(top: 44 * 800)
        // Thirty rows on: one stretch, from what is on screen to what will be.
        let short = frame.rows(scrollingFrom: here, toTop: 830)
        #expect(short == [frame.rows(from: here, toTop: 830)])
        #expect(
            short[0].lowerBound == frame.rows(around: here).lowerBound && short[0].upperBound == frame.rows(top: 830, in: here).upperBound
        )
        #expect(
            frame.rows(from: here, toTop: 770) == frame.rows(top: 770, in: here).lowerBound..<frame.rows(around: here).upperBound,
            "And the other way"
        )
        #expect(short[0].count < 140, "A hundred rows or so, not the list")
        // A thousand rows on: the two ends, and room between.
        #expect(
            frame.rows(
                scrollingFrom: here,
                toTop: 1800
            ) == [frame.rows(around: here), frame.rows(top: 1800, in: here)]
        )
        // From the start of a long move's run, everything to its end is one stretch.
        let wanted = frame.place(top: 1800, in: here)
        var start = here
        start.offset = (frame.runUp(to: wanted, from: here.top, in: here) ?? 0) - start.topInset
        #expect(frame.rows(scrollingFrom: start, toTop: 1800).count == 1)
    }

    @Test func aLongMoveIsFollowedFromTheStartOfItsRunLikeAnyOther() {
        let wanted = CGFloat(44 * 2000), via = wanted - 1748
        let aim = ListAim(index: 2000, animated: true, via: via)
        #expect(aim.step(frame: frame, window: window(top: via), isMoving: true) == .follow)
        #expect(aim.step(frame: frame, window: window(top: via + 900), isMoving: true) == .follow)
        #expect(aim.step(frame: frame, window: window(top: wanted), isMoving: false) == .arrived)
        #expect(
            aim.step(
                frame: frame,
                window: window(top: wanted - 40),
                isMoving: false
            ) == .again(wanted),
            "Its run ended short: it is put there"
        )
    }

    @Test func aRunGoesOnWhenTheListIsToldTheSamePlaceAgain() {
        let run = ListAim(index: 800, animated: true)
        #expect(
            ListAim.keepsRunning(run, to: 800, part: 0),
            "The rows were rebuilt under it: the same child, the run goes on"
        )
        #expect(!ListAim.keepsRunning(run, to: 801, part: 0), "Another child: it is put there")
        #expect(!ListAim.keepsRunning(run, to: 800, part: 12))
        #expect(!ListAim.keepsRunning(ListAim(index: 800), to: 800, part: 0), "Nothing was running")
    }

    @Test func aMoveAskedForTwiceIsTwoMoves() {
        let first = ListMove().next(to: 100, animated: false)
        let second = first.next(to: 100, animated: false)
        #expect(first != second && second.serial == 2 && second.id == 100)
        #expect(first.next(to: 5, animated: true).animated)
    }

    @Test func aNewListGoesToWhereItWasToldOrToTheChildThatLedIt() {
        #expect(
            ListSettle.after(
                nil,
                place(move: ListMove(id: 500, serial: 1)),
                top: 300,
                isAimed: false
            ) == .go(500, animated: false)
        )
        #expect(
            ListSettle.after(
                nil,
                place(move: ListMove(id: 500, serial: 1, animated: true)),
                top: 300,
                isAimed: false
            ) == .go(500, animated: false),
            "A list first drawn is put there, not scrolled there"
        )
        #expect(
            ListSettle.after(
                nil,
                place(),
                top: 300,
                isAimed: false
            ) == .go(300, animated: false)
        )
        #expect(
            ListSettle.after(
                nil,
                place(),
                top: nil,
                isAimed: false
            ) == .go(nil, animated: false)
        )
    }

    @Test func nothingChangedNothingMoves() {
        #expect(
            ListSettle.after(
                place(),
                place(),
                top: 300,
                isAimed: false
            ) == nil
        )
        #expect(
            ListSettle.after(
                place(),
                place(),
                top: 300,
                isAimed: true
            ) == nil
        )
    }

    @Test func aMoveGoesWhereItSaysWhateverElseChanged() {
        let old = place(move: ListMove(id: 500, serial: 1))
        let moved = ListMove(id: 900, serial: 2, animated: true)
        #expect(
            ListSettle.after(
                old,
                place(move: moved),
                top: 300,
                isAimed: false
            ) == .go(900, animated: true)
        )
        #expect(
            ListSettle.after(
                old,
                place(
                    look: .cards,
                    rowHeight: 72,
                    move: moved,
                    version: UUID()
                ),
                top: 300,
                isAimed: false
            ) == .go(900, animated: true)
        )
        #expect(
            ListSettle.after(
                old,
                place(move: ListMove(id: nil, serial: 2)),
                top: 300,
                isAimed: false
            ) == .go(300, animated: false)
        )
    }

    @Test func anotherLookOrTextSizePutsTheListAgainAtTheChildThatLedIt() {
        #expect(
            ListSettle.after(
                place(),
                place(look: .cards, rowHeight: 72),
                top: 300,
                isAimed: false
            ) == .stay
        )
        #expect(
            ListSettle.after(
                place(),
                place(look: .plain),
                top: 300,
                isAimed: false
            ) == .stay
        )
        #expect(
            ListSettle.after(
                place(),
                place(rowHeight: 59),
                top: 300,
                isAimed: false
            ) == .stay
        )
    }

    @Test func otherRowsAtTheSameHeightsOnlyShiftTheListUnlessItWasOnItsWay() {
        #expect(
            ListSettle.after(
                place(),
                place(version: UUID()),
                top: 300,
                isAimed: false
            ) == .shift
        )
        #expect(
            ListSettle.after(
                place(),
                place(version: UUID()),
                top: 300,
                isAimed: true
            ) == .stay
        )
    }

    @Test func aBannerComingOrGoingKeepsTheSameTrainUnderTheHeader() {
        let before = window(top: 44 * 800)
        // The header grew by a banner's height and the scroll view kept its offset.
        var after = before
        after.topInset += 60
        #expect(after.keepingTop(of: before) == CGFloat(44 * 800))
        // The scroll view moved with it by itself: nothing to do.
        #expect(window(top: 44 * 800, topInset: 268).keepingTop(of: before) == nil)
        // Nothing over the list changed: scrolling is just scrolling.
        #expect(window(top: 44 * 900).keepingTop(of: before) == nil)
        // At the very top, pulled down a little: never above the top.
        let pulled = window(top: -30)
        var grown = pulled
        grown.topInset += 60
        #expect(grown.keepingTop(of: pulled) == CGFloat(0))
    }

    @Test func theScrollViewCountingTheHeaderAsItsInsetIsNotTheHeaderGrowing() {
        // As logged on a 956-point phone (2026-12-24): the first reports leave the
        // header's 306.67 points out of the inset and the height; the first touch, a
        // finger already 3 points into a drag, brings a report that counts them in.
        let first = ListWindow(
            offset: 44_088,
            height: 649.33,
            topInset: 0,
            bottomInset: 102
        )
        let counted = ListWindow(
            offset: 44_091 - 306.67,
            height: 956,
            topInset: 306.67,
            bottomInset: 102
        )
        #expect(
            counted.keepingTop(of: first) == nil,
            "the drag goes on: nothing over the list moved"
        )
        // The same room, a banner's 60 points more of header: the train is kept.
        var grown = counted
        grown.topInset += 60
        #expect(grown.keepingTop(of: counted) == counted.top)
    }
}

/// A list that is not on screen is left alone until it is.
@Suite("What a list off screen puts off")
struct ListStandbyTests {
    /// The looks a list is drawn in, one drawing after another.
    private func looks(
        _ standby: inout ListStandby,
        _ drawings: [(TrainsLook, Bool)]
    ) -> [TrainsLook] {
        drawings.map { standby.look(wanted: $0.0, isActive: $0.1) }
    }

    @Test func theListOnScreenTakesANewLookAtOnce() {
        var standby = ListStandby()
        #expect(looks(&standby, [(.timeline, true), (.cards, true)]) == [.timeline, .cards])
        #expect(standby.drawn == .cards)
    }

    @Test func aListNeverDrawnTakesTheLookThereIs() {
        var standby = ListStandby()
        #expect(looks(&standby, [(.countdown, false)]) == [.countdown])
    }

    @Test func aListOffScreenKeepsItsLookUntilItComesOnScreen() {
        var standby = ListStandby()
        // Two changes while off screen; then its tab is tapped, or a swipe brings it in;
        // off screen again, it keeps what it took.
        let drawn = looks(
            &standby,
            [(.timeline, false), (.cards, false), (.countdown, false), (.countdown, true), (.countdown, false)]
        )
        #expect(drawn == [.timeline, .timeline, .timeline, .countdown, .countdown])
    }

    @Test func aListOffScreenFollowsAMoveWhenItComesOnScreenAndOnlyOnce() {
        var standby = ListStandby()
        let nothingOwed = standby.cameOnScreen()
        let first = standby.moved(isActive: false), second = standby.moved(isActive: false)
        let owes = standby.owesMove
        let follows = standby.cameOnScreen(), again = standby.cameOnScreen()
        #expect(!nothingOwed, "Nothing was moved: nothing to catch up on")
        #expect(!first && !second, "Off screen: not now, however many times the lists moved")
        #expect(owes && follows)
        #expect(!again, "It has followed")
    }

    @Test func aListOnScreenFollowsAMoveAtOnceAndOwesNothing() {
        var standby = ListStandby()
        let moves = standby.moved(isActive: true)
        let owes = standby.owesMove, catchesUp = standby.cameOnScreen()
        #expect(moves && !owes && !catchesUp)
        // Owing one, then moved while on screen: that settles it.
        _ = standby.moved(isActive: false)
        let settles = standby.moved(isActive: true), after = standby.cameOnScreen()
        #expect(settles && !after)
        #expect(ListStandbyBox().value == ListStandby())
    }

    /// A list told to go where it stands has arrived: it must not wait for a scroll.
    @Test func whereTheListStandsStillHoldsWhenOnlyWhereItIsToldToGoHasChanged() {
        let version = UUID()
        let place = ListPlace(
            version: version,
            look: .timeline,
            rowHeight: 52,
            move: ListMove()
        )
        var moved = place
        moved.move = place.move.next(to: 1_797_000_000, animated: true)
        #expect(
            ListSettle.keepsLayout(place, moved),
            "Back to now, a date: the rows are where they were"
        )
        #expect(!ListSettle.keepsLayout(nil, place), "Never drawn: nothing is known")
        var other = moved
        other.version = UUID()
        #expect(!ListSettle.keepsLayout(place, other), "Other rows")
        other = moved
        other.look = .countdown
        #expect(!ListSettle.keepsLayout(place, other), "Another look")
        other = moved
        other.rowHeight = 60
        #expect(!ListSettle.keepsLayout(place, other), "Another text size")
    }
}
