import CoreGraphics
import Foundation
import Testing
@testable import PathGlance

/// When a list offers the way back to where it begins (`BackToTop`), and the Trains tab's
/// use of it (`ListFrame.backToTop`): "Back to now".
@Suite("When the way back to the top is offered")
struct BackToTopTests {
    // MARK: The rule, with plain numbers

    @Test func itIsOfferedSixItemsOnOrThreeFifthsOfTheRoomWhicheverIsLess() {
        #expect(
            BackToTop(
                distance: 0,
                room: 500,
                homeHeight: 44,
                itemHeight: 44
            ).threshold == 264,
            "Six rows of 44"
        )
        #expect(
            BackToTop(
                distance: 0,
                room: 500,
                homeHeight: 72,
                itemHeight: 72
            ).threshold == 300,
            "Six rows of 72 are 432: three fifths of 500 is less"
        )
        #expect(
            BackToTop(
                distance: 0,
                room: 300,
                homeHeight: 44,
                itemHeight: 44
            ).threshold == 180,
            "A short room, the keyboard up: three fifths of it"
        )
        #expect(BackToTop(distance: 0, room: 500).threshold == 300, "No rows: only the room counts")
        #expect(
            BackToTop(distance: 0, room: 500, itemHeight: 0).threshold == 300,
            "An item of no height is no item"
        )
        #expect(BackToTop.items == 6 && BackToTop.share == 0.6)
    }

    @Test(
        arguments: [(0, false), (43, false), (44, false), (200, false), (263, false), (263.5, true), (264, true), (265, true), (5000, true)] as [(CGFloat, Bool)]
    )
    func scrolledOnItComesAtTheThresholdAndNotBefore(distance: CGFloat, offered: Bool) {
        // Rows of 44 in a room of 500: the next train is out of the room one row on,
        // and the way back comes six rows on. Half a point either way is one place.
        #expect(
            BackToTop(
                distance: distance,
                room: 500,
                homeHeight: 44,
                itemHeight: 44
            ).isShown == offered
        )
    }

    @Test(
        arguments: [(-44, false), (-264, false), (-300, false), (-499, false), (-499.5, true), (-500, true), (-9000, true)] as [(CGFloat, Bool)]
    )
    func scrolledBackTheHomeHasToLeaveTheRoomFirst(distance: CGFloat, offered: Bool) {
        // Back into the past the next train goes down the screen, and is in view for
        // as long as the room is high: six rows back it is still there to see.
        let rule = BackToTop(
            distance: distance,
            room: 500,
            homeHeight: 44,
            itemHeight: 44
        )
        #expect(rule.isShown == offered)
        #expect(rule.homeIsInView == !offered)
    }

    @Test func theHomeIsInViewWhileAnyOfItIsInTheRoom() {
        #expect(BackToTop(distance: 0, room: 500, homeHeight: 44).homeIsInView)
        #expect(
            BackToTop(distance: 43, room: 500, homeHeight: 44).homeIsInView,
            "Its last point shows under the header"
        )
        #expect(!BackToTop(distance: 44, room: 500, homeHeight: 44).homeIsInView)
        #expect(
            BackToTop(distance: -499, room: 500, homeHeight: 44).homeIsInView,
            "Its first point shows over the tab bar"
        )
        #expect(!BackToTop(distance: -500, room: 500, homeHeight: 44).homeIsInView)
        // The top of the content has no height: it is in view until scrolled past.
        #expect(BackToTop(distance: 0, room: 500).homeIsInView)
        #expect(BackToTop(distance: -80, room: 500).homeIsInView, "Pulled down to refresh")
        #expect(!BackToTop(distance: 1, room: 500).homeIsInView)
    }

    @Test func aPlainScrollViewOffersItThreeFifthsOfItsRoomDown() {
        // As a scroll view reports itself: 874 high, a header of 150 and a tab bar of 84 over it.
        func rule(_ offset: CGFloat, keyboard: CGFloat = 0) -> BackToTop {
            BackToTop(top: offset + 150, height: 874, covered: 150 + 84 + keyboard)
        }
        #expect(rule(-150).room == 640 && rule(-150).distance == 0)
        #expect(rule(-150).threshold == 384)
        #expect(!rule(-150).isShown && !rule(100).isShown && !rule(233).isShown)
        #expect(rule(234).isShown && rule(3000).isShown)
        #expect(!rule(-230).isShown, "Pulled down")
        // The keyboard takes room: what is left is less, and so is three fifths of it.
        #expect(rule(-150, keyboard: 300).threshold == 204)
        #expect(rule(60, keyboard: 300).isShown && !rule(60).isShown)
        // With rows of 40 it is six rows, which is less.
        #expect(
            BackToTop(
                top: 240,
                height: 874,
                covered: 234,
                itemHeight: 40
            ).isShown
        )
        #expect(
            !BackToTop(
                top: 239,
                height: 874,
                covered: 234,
                itemHeight: 40
            ).isShown
        )
    }

    @Test func nothingIsOfferedBeforeTheScrollViewHasASize() {
        #expect(
            !BackToTop(
                distance: 4000,
                room: 0,
                homeHeight: 44,
                itemHeight: 44
            ).isShown
        )
        #expect(
            !BackToTop(top: 4000, height: 100, covered: 300).isShown,
            "More over it than it is high: no room"
        )
        #expect(BackToTop(distance: 0, room: 500, homeHeight: -3).homeHeight == 0)
    }

    // MARK: The train list

    private let now = Fixture.date("2026-11-24 09:00")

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

    /// An iPhone 17 Pro's list: 874 high, 208 of header and column names, 84 of tab bar.
    private func window(
        top: CGFloat,
        height: CGFloat = 874,
        topInset: CGFloat = 208,
        bottomInset: CGFloat = 84
    ) -> ListWindow {
        ListWindow(
            offset: top - topInset,
            height: height,
            topInset: topInset,
            bottomInset: bottomInset
        )
    }

    /// Every look at the usual text size and at a large one, both ways from the next train.
    @Test(arguments: TrainsLook.allCases, [100, 135] as [CGFloat])
    func inEveryLookAndTextSizeItComesAtItsOwnDistanceBothWays(
        look: TrainsLook,
        scale: CGFloat
    ) throws {
        let list = list
        let slots = list.slots(byHour: look.groupsByHour)
        let frame = ListFrame(count: slots.count, look: look, scale: scale)
        let home = TrainList.index(of: try #require(list.rowID(for: now)), in: slots)
        let rest = frame.top(of: home)
        let room: CGFloat = 874 - 208 - 84
        let rule = frame.backToTop(home: home, in: window(top: rest))
        #expect(
            rule.distance == 0 && rule.room == room && rule.homeHeight == frame.rowHeight && rule.itemHeight == frame.rowHeight
        )
        #expect(!rule.isShown, "\(look.name): at the next train")
        // Six rows of this look at this size, or three fifths of the room.
        let threshold = min(6 * frame.rowHeight, 0.6 * room)
        #expect(rule.threshold == threshold)
        func shown(_ distance: CGFloat) -> Bool { frame.backToTop(
            home: home,
            in: window(top: rest + distance)
        ).isShown }
        // On, into the day.
        #expect(!shown(frame.rowHeight), "\(look.name): one row on")
        #expect(!shown(threshold - 1), "\(look.name) at \(scale): a point short")
        #expect(shown(threshold), "\(look.name) at \(scale): at \(threshold)")
        #expect(shown(threshold + 1) && shown(40 * frame.rowHeight))
        // Back, into the past: the next train has to have left the room.
        #expect(!shown(-threshold), "\(look.name): the next train is still on screen")
        #expect(!shown(-(room - 1)) && shown(-room) && shown(-40 * frame.rowHeight))
        // And by rows: the child that leads the list.
        let rows = Int((threshold / frame.rowHeight).rounded(.up))
        #expect(frame.backToTop(home: home, in: window(top: frame.top(of: home + rows))).isShown)
        #expect(
            !frame.backToTop(home: home, in: window(top: frame.top(of: home + rows - 1))).isShown
        )
        #expect(rows <= 6)
    }

    @Test func aJumpToAnotherDayCountsLikeAScroll() throws {
        let list = list
        let slots = list.slots(byHour: false)
        let frame = ListFrame(count: slots.count, look: .grouped, scale: 100)
        let home = TrainList.index(of: try #require(list.rowID(for: now)), in: slots)
        for days in [-7.0, -1, 1, 13] {
            let there = TrainList.index(
                of: try #require(list.rowID(for: now.addingTimeInterval(days * 86400))),
                in: slots
            )
            #expect(
                frame.backToTop(
                    home: home,
                    in: window(top: frame.place(top: there, in: window(top: 0)))
                ).isShown,
                "\(days) days away"
            )
        }
        #expect(
            !frame.backToTop(
                home: home,
                in: window(top: frame.place(top: home, in: window(top: 0)))
            ).isShown,
            "And back at now it is gone"
        )
    }

    @Test func aChangeOfLookWhileScrolledAsksAgainWithTheNewRows() throws {
        // The list is put again at the child that led it, so the distance in rows is
        // kept and the distance in points is not.
        let list = list
        let place = try #require(list.rowID(for: now))
        func shown(_ look: TrainsLook, rowsOn: Int) -> Bool {
            let slots = list.slots(byHour: look.groupsByHour)
            let frame = ListFrame(count: slots.count, look: look, scale: 100)
            let home = TrainList.index(of: place, in: slots)
            return frame.backToTop(
                home: home,
                in: window(top: frame.top(of: home + rowsOn))
            ).isShown
        }
        // Five rows on: 220 points in Default (under its 264), 150 in Compact (under its
        // 180), 360 in Cards, where three fifths of the room (349) is the threshold.
        #expect(
            !shown(.grouped, rowsOn: 5) && !shown(.compact, rowsOn: 5) && shown(.cards, rowsOn: 5)
        )
        #expect(
            shown(.grouped, rowsOn: 6) && shown(.compact, rowsOn: 6) && shown(.cards, rowsOn: 6)
        )
        #expect(
            shown(.countdown, rowsOn: 6) && !shown(.countdown, rowsOn: 5),
            "Six rows of 60 are 360: the room's share, 349, comes first"
        )
        #expect(!shown(.cards, rowsOn: 4))
    }

    @Test func aTabBarTheListRunsUnderTakesRoomWithoutBeingAnInset() {
        // The Trains lists run on under the tab bar: their scroll views have no bottom
        // inset, and the bar's height is told to them apart.
        let frame = ListFrame(count: 2000, rowHeight: 72)
        var under = ListWindow(
            offset: 72 * 800 - 310,
            height: 874,
            topInset: 310,
            bottomInset: 0,
            bottomCover: 96
        )
        #expect(frame.backToTop(home: 800, in: under).room == 468)
        #expect(
            frame.backToTop(home: 800, in: under).threshold == 280.8,
            "Three fifths of what can be seen, not of what is under the bar"
        )
        // Where the list can stand is the scroll view's own business: the bar does not shorten it.
        #expect(frame.place(top: 1999, in: under) == frame.height - (874 - 310))
        under.bottomCover = 0
        #expect(frame.backToTop(home: 800, in: under).room == 564)
        under.bottomInset = 34
        under.bottomCover = 20
        #expect(
            frame.backToTop(home: 800, in: under).room == 530,
            "The larger of the two: they are the same edge"
        )
    }

    @Test func nearTheListsEndHomeIsWhereTheListCanStand() {
        // A list too short to put its home under the header rests where it ends: that is home.
        let frame = ListFrame(count: 12, rowHeight: 44)
        let resting = window(top: frame.place(top: 10, in: window(top: 0)))
        #expect(frame.backToTop(home: 10, in: resting).distance == 0)
        #expect(!frame.backToTop(home: 10, in: resting).isShown)
    }
}

/// A list carried from one place to another, a frame at a time (`ScrollRun`).
@MainActor @Suite("A list's run to another place")
struct ScrollRunTests {
    @Test func aRunTakesLongerTheFurtherItGoesBetweenTheShortestAndTheLongest() {
        #expect(ScrollRun.duration(distance: 0, room: 500) == Theme.Motion.shortest)
        #expect(
            ScrollRun.duration(distance: 500, room: 500) == 0.375,
            "One room of two: half way between 0.25 and 0.5"
        )
        #expect(ScrollRun.duration(distance: 1000, room: 500) == Theme.Motion.longest)
        #expect(
            ScrollRun.duration(distance: 90_000, room: 500) == Theme.Motion.longest,
            "Never longer, however far"
        )
        #expect(
            ScrollRun.duration(distance: 300, room: 0) == Theme.Motion.longest,
            "A room not yet measured"
        )
        #expect(
            ScrollRun(
                from: 100,
                to: 1100,
                room: 500
            ).duration == 0.5 && ScrollRun(from: 1100, to: 100, room: 500).duration == 0.5
        )
        #expect(ScrollRun(from: 0, to: 10, duration: -1).duration == 0)
    }

    @Test func itStartsFastSlowsToRestAndEndsExactlyThere() {
        let run = ScrollRun(from: 1000, to: 200, duration: 0.4)
        #expect(run.place(at: 0) == 1000 && run.place(at: -1) == 1000)
        #expect(run.place(at: 0.4) == 200 && run.place(at: 3) == 200)
        #expect(!run.isOver(at: 0.39) && run.isOver(at: 0.4))
        // Never back, never past the end, and each tenth of a second less far than the one before.
        let places = stride(from: 0.0, through: 0.4, by: 0.02).map(run.place(at:))
        #expect(
            zip(
                places,
                places.dropFirst()
            ).allSatisfy { $0 >= $1 } && places.allSatisfy { $0 >= 200 && $0 <= 1000 }
        )
        let steps = [0.0, 0.1, 0.2, 0.3, 0.4].map(run.place(at:))
        let covered = zip(steps, steps.dropFirst()).map { $0 - $1 }
        #expect(covered[0] > covered[1] && covered[1] > covered[2] && covered[2] > covered[3])
        #expect(run.progress(at: 0.2) == 0.875, "Half the time, seven eighths of the way")
        #expect(
            ScrollRun(from: 5, to: 9, duration: 0).place(at: 0) == 9,
            "No time at all: it is there"
        )
    }

    @Test func aLateFrameCountsForNoMoreThanAThirtiethOfASecond() {
        #expect(
            ScrollRunner.advance(since: nil, now: 100) == 0,
            "The run starts with its first frame"
        )
        #expect(abs(ScrollRunner.advance(since: 100, now: 100.01) - 0.01) < 0.0001)
        #expect(
            ScrollRunner.advance(since: 100, now: 100.4) == ScrollRunner.longestFrame,
            "Drawing held the main thread: the run does not skip ahead"
        )
        #expect(ScrollRunner.advance(since: 100, now: 99) == 0)
    }

    @Test func theRunnerPutsTheListAtEachPlaceInTurnAndLastAtTheEnd() async throws {
        let runner = ScrollRunner()
        var places: [CGFloat] = []
        var stillRunningAtTheEnd = true
        runner.start(ScrollRun(from: 0, to: 600, duration: 0.2)) { place in
            places.append(place)
            if place == 600 { stillRunningAtTheEnd = runner.isRunning }
        }
        #expect(runner.isRunning)
        // The other tests share the main thread: a frame can be a long time coming.
        for _ in 0..<1200 where runner.isRunning { try await Task.sleep(for: .milliseconds(25)) }
        #expect(!runner.isRunning)
        #expect(
            places.first == 0 && places.last == 600 && places.count >= 7,
            "It starts where it stands and takes at least six frames over 0.2 s: \(places)"
        )
        #expect(!stillRunningAtTheEnd, "Whoever is told the last place sees the run is over")
        #expect(zip(places, places.dropFirst()).allSatisfy { $0 <= $1 })
        // A run given up puts the list nowhere more, and a new run takes its place.
        let count = places.count
        runner.start(ScrollRun(from: 0, to: 600, duration: 5)) { places.append($0) }
        runner.start(ScrollRun(from: 900, to: 800, duration: 5)) { places.append($0) }
        try await Task.sleep(for: .milliseconds(80))
        runner.stop()
        let after = places.count
        try await Task.sleep(for: .milliseconds(80))
        #expect(places.count == after && !runner.isRunning)
        #expect(
            places[count...].allSatisfy { $0 <= 900 && $0 >= 800 },
            "Only the second run moved it"
        )
    }
}
