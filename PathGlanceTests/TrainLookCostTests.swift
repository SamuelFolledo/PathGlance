import CoreGraphics
import Foundation
import SwiftUI
import Testing
import UIKit
@testable import PathGlance

/// What a list's first drawing, a change of look and a move cost on the main thread, and
/// that each leaves the list exactly where it belongs.
///
/// Measured in the simulator (Debug, an Apple silicon Mac), a list of 22 days and about
/// 2,260 children:
///
/// - working out what the list draws (`slots`): 0.7 ms (3 ms by the hour, a look removed
///   on 2026-12-18);
/// - building the whole list, which is done off the main thread: 65 ms;
/// - drawing a list. Until 2026-12-05 the list was one lazy stack told to stand at a
///   child by its id, and it laid out every child above that one: 45 ms at the very top,
///   310 to 340 ms at the present (about 780 children above), 730 to 750 ms two weeks
///   ahead, and 260 to 285 ms and 600 to 630 ms for a change of look. Since then only
///   the children near where the list stands are in the stack (`ListFrame`), and it
///   costs the same wherever the list stands: 40 to 80 ms for a first drawing, 45 to 105
///   ms for a change of look. That is the cost of drawing the rows on screen.
///
/// The limits are about twice what was measured, so a slower Mac passes and a change
/// that brings back a cost that grows with the place does not.
///
/// **Every cost is the time the main thread ran, the least of several goes** (2026-12-20).
/// A Mac loaded by other work (load averages of 38 to 330 seen on 16 cores while other
/// sessions built) made a drawing take two to four times its cost by the clock on the
/// wall, and seven checks failed with the code unchanged. Load only adds time: the time
/// the main thread waited for a core (so it is not counted: `mainThreadTime`, the thread's
/// own running time), and slower goes (so the least of several goes is taken: `least`).
/// What is measured is still what the main thread spends on the drawing, the cost these
/// limits were set for; a check fails only when every go is over its limit, which more
/// work in the drawing does on any Mac (checked by making the rows' drawing do 250 ms
/// more work: every cost check failed).
@MainActor @Suite("What switching look costs")
struct TrainLookCostTests {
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

    /// The quickest of `goes` goes of the main thread's own time, in milliseconds: one
    /// slow go is the Mac, not the code.
    private func quickest(_ body: () -> Void) -> Double {
        (0..<TrainLookCostTests.goes).map { _ in
            let start = TrainLookCostTests.mainThreadTime()
            body()
            return TrainLookCostTests.mainThreadTime() - start
        }.min() ?? 0
    }

    /// How many goes a cost is given.
    static let goes = 8

    /// The time the calling thread has spent running, in milliseconds: its own work,
    /// and not the time it waited while other processes had the Mac's cores.
    static func mainThreadTime() -> Double {
        var time = timespec()
        clock_gettime(CLOCK_THREAD_CPUTIME_ID, &time)
        return Double(time.tv_sec) * 1000 + Double(time.tv_nsec) / 1_000_000
    }

    /// The least of up to `goes` measurements, in milliseconds, stopping at the first
    /// one under `limit`: a loaded Mac only adds time, so the least is the code's cost.
    /// `again` puts things back as they were before the next go (a list put back where it
    /// stood, a look put back); it is not measured.
    static func least(
        under limit: Double,
        _ measure: () async throws -> Double,
        again: () async throws -> Void = {}
    ) async throws -> Double {
        var best = Double.infinity
        for go in 0..<goes {
            if go > 0 { try await again() }
            best = min(best, try await measure())
            if best < limit { break }
        }
        return best
    }

    @Test func threeWeeksOfTrainsAreWorkedOutWellInsideAFrame() {
        let list = list
        #expect(list.days.count == AppModel.daysBack + AppModel.daysAhead + 1)
        #expect(list.slots().count > 2000, "The list is as long as a real one")
        #expect(quickest { _ = list.slots() } < 8, "Measured 0.7 ms")
        #expect(quickest { _ = list.hasSlot(list.days[10].rows[5].id - 0.25) } < 16)
        let slots = list.slots()
        let frame = ListFrame(count: slots.count, rowHeight: 44)
        #expect(
            quickest { _ = frame.pieces(
                [frame.rows(
                    around: ListWindow(
                        offset: 40000,
                        height: 874,
                        topInset: 208,
                        bottomInset: 34
                    )
                )]
            ) } < 2
        )
        #expect(quickest { _ = TrainList.index(of: slots[1500].id, in: slots) } < 1)
    }

    @Test func theWholeListIsBuiltInAFractionOfASecond() {
        // Off the main thread in the app (`TrainListCache`), and all but today is kept.
        #expect(quickest { _ = self.list } < 500, "Measured 65 ms")
    }

    /// A list's rows in a window of their own, as `TrainListPage` hosts them.
    @MainActor
    final class Host {
        let list: TrainList
        let window: UIWindow
        let box = ListWindowBox()
        var top: Double?
        /// Whether the rows say the way back to the next train is offered.
        var away = false
        var move: ListMove
        var look = TrainsLook.timeline
        var size = DynamicTypeSize.large
        private var controller: UIHostingController<AnyView>?

        init(
            list: TrainList,
            at place: Double?,
            size: CGSize = CGSize(width: 402, height: 700)
        ) throws {
            self.list = list
            top = place
            move = ListMove(id: place, serial: 1)
            let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
            window = UIWindow(windowScene: try #require(scenes.first))
            window.frame = CGRect(origin: .zero, size: size)
        }

        private func rows(_ list: TrainList) -> AnyView {
            AnyView(
                TrainRows(
                    list: list,
                    origin: .journalSquare,
                    target: .thirtyThirdStreet,
                    look: look,
                    skipped: 0,
                    hidesTarget: false,
                    move: move,
                    showsPeriod: true,
                    hasHiddenColumns: false,
                    topID: Binding { self.top } set: { self.top = $0 },
                    isAway: Binding { self.away } set: { self.away = $0 ?? false },
                    window: box
                ) { _ in
                } onMenu: { _ in
                } onSettle: { _ in
                } onRefresh: {}
                .environment(\.dynamicTypeSize, size)
            )
        }

        /// Milliseconds the main thread spends on `body` and the drawing it causes: the
        /// time it ran, not the time it waited for a core (`mainThreadTime`).
        func drawn(_ body: () -> Void) -> Double {
            let start = TrainLookCostTests.mainThreadTime()
            body()
            window.layoutIfNeeded()
            CATransaction.flush()
            return TrainLookCostTests.mainThreadTime() - start
        }

        /// Draws the list, or draws it again as it now is, and says what that cost.
        @discardableResult
        func show(_ other: TrainList? = nil) -> Double {
            let view = rows(other ?? list)
            return drawn {
                if let controller {
                    controller.rootView = view
                } else {
                    let controller = UIHostingController(rootView: view)
                    self.controller = controller
                    window.rootViewController = controller
                    window.isHidden = false
                }
            }
        }

        func rest(_ seconds: Double = 0.15) async {
            try? await Task.sleep(for: .milliseconds(Int(seconds * 1000)))
        }

        /// The list's own scroll view.
        var scroll: UIScrollView? {
            func find(_ view: UIView) -> UIScrollView? {
                if let scroll = view as? UIScrollView, scroll.contentSize.height > 10000 { return scroll }
                for sub in view.subviews { if let found = find(sub) { return found } }
                return nil
            }
            return controller.flatMap { find($0.view) }
        }

        /// Whether the child with this id leads the list, to the point.
        func stands(at id: Double?, in list: TrainList? = nil) -> Bool {
            let slots = (list ?? self.list).slots()
            let frame = ListFrame(count: slots.count, rowHeight: box.rowHeight)
            let index = id.map { TrainList.index(of: $0, in: slots) } ?? 0
            return abs(
                box.window.top - frame.place(top: index, in: box.window)
            ) <= 1 && abs(box.contentHeight - frame.height) <= 1
        }

        /// Waits, ten seconds at most, for the list to stand at the child with this
        /// id: a busy Mac takes longer over the same drawing, and a run of the list
        /// counts its frames, which come slowly while other tests share the main thread.
        func settles(at id: Double?, in list: TrainList? = nil) async -> Bool {
            for _ in 0..<200 {
                await rest(0.05)
                if stands(at: id, in: list) { return true }
            }
            return false
        }

        func close() { window.isHidden = true }
    }

    @Test(arguments: TrainsLook.allCases)
    func aListFirstDrawnStandsAtItsPlaceInEveryLookAndTextSize(look: TrainsLook) async throws {
        let list = list
        let places = [list.rowID(for: now), list.rowID(
            for: now.addingTimeInterval(14 * 86400)
        ), list.days.first?.rows.first?.id]
        var heights: [CGFloat] = []
        for size in [DynamicTypeSize.large, .accessibility1] {
            for place in places {
                let host = try Host(list: list, at: place)
                defer { host.close() }
                host.look = look
                host.size = size
                host.show()
                #expect(
                    await host.settles(at: place),
                    "\(look.name) at \(size), top \(host.box.window.top), rows \(host.box.rowHeight) high"
                )
                await host.rest()
                #expect(
                    host.top == place,
                    "The child it was given still leads it: \(look.name) at \(size), \(String(describing: host.top)) for \(String(describing: place))"
                )
                heights.append(host.box.rowHeight)
            }
        }
        #expect(heights[0] == look.rowHeight(scale: 100))
        #expect(
            heights[3] > heights[0],
            "A larger text size makes higher rows, and the list is placed by them"
        )
    }

    @Test func aFirstDrawingAndAChangeOfLookCostTheSameWhereverTheListStands() async throws {
        let list = list
        for (name, place) in [("the present", list.rowID(for: now)), ("two weeks ahead", list.rowID(for: now.addingTimeInterval(14 * 86400)))] {
            // Each go of a first drawing is a list of its own, in a window of its own.
            let first = try await Self.least(under: 170) {
                let host = try Host(list: list, at: place)
                defer { host.close() }
                return host.show()
            }
            #expect(
                first < 170,
                "A list's first drawing at \(name): measured 40 to 80 ms (310 to 750 before), least of \(Self.goes) took \(first)"
            )
            let host = try Host(list: list, at: place)
            defer { host.close() }
            host.show()
            await host.rest()
            #expect(host.stands(at: place))
            var previous = host.look
            for look in [TrainsLook.countdown, .cards, .timeline, .plain] {
                let change = try await Self.least(under: 220) {
                    host.look = look
                    return host.show()
                } again: {
                    // Back to the look it came from, so each go is the same change.
                    host.look = previous
                    host.show()
                    await host.rest()
                }
                previous = look
                #expect(
                    change < 220,
                    "To \(look.name) at \(name): measured 45 to 105 ms (260 to 630 before), least of \(Self.goes) took \(change)"
                )
                await host.rest()
                // The list still stands where it stood: the look changed, not the place.
                #expect(
                    host.stands(at: place),
                    "\(look.name) at \(name): top \(host.box.window.top)"
                )
                #expect(host.top == place)
            }
        }
    }

    @Test func aChangeOfTextSizeKeepsTheListAtItsTrain() async throws {
        let list = list
        let place = list.rowID(for: now)
        let host = try Host(list: list, at: place)
        defer { host.close() }
        host.show()
        await host.rest()
        let before = host.box.rowHeight
        host.size = .accessibility2
        host.show()
        await host.rest()
        #expect(host.box.rowHeight > before)
        #expect(host.stands(at: place) && host.top == place)
    }

    @Test func aMoveGoesToItsTrainAtOnceOrByAnAnimationAndBack() async throws {
        let list = list
        let present = list.rowID(for: now), ahead = list.rowID(for: now.addingTimeInterval(14 * 86400)), back = list.days.first?.rows.first?.id
        let host = try Host(list: list, at: present)
        defer { host.close() }
        host.show()
        await host.rest()
        // As `TrainListPage.move` does: the child is named, and the rows carry the move out.
        var from = present
        for (place, animated) in [(ahead, false), (present, true), (back, true), (ahead, true), (present, false)] {
            let target = try #require(place), origin = try #require(from)
            let cost = try await Self.least(under: 220) {
                host.top = target
                host.move = host.move.next(to: target, animated: animated)
                return host.show()
            } again: {
                // Back where the move starts, so each go is the same move.
                host.top = origin
                host.move = host.move.next(to: origin, animated: false)
                host.show()
                _ = await host.settles(at: origin)
            }
            from = place
            #expect(
                cost < 220,
                "A move costs what a drawing costs, however far: least of \(Self.goes) took \(cost)"
            )
            #expect(
                await host.settles(at: place),
                "Animated \(animated): top \(host.box.window.top)"
            )
            await host.rest(0.2)
            #expect(host.top == place)
        }
    }

    @Test func scrollingKeepsEveryStepAndTheChildThatLeadsIsReported() async throws {
        let list = list
        let host = try Host(list: list, at: list.rowID(for: now))
        defer { host.close() }
        host.show()
        await host.rest()
        let scroll = try #require(host.scroll)
        let slots = list.slots()
        let frame = ListFrame(count: slots.count, rowHeight: host.box.rowHeight)
        // Down two screens' worth forty times and back twenty: the rows drawn change many
        // times over, and none of that may move the list.
        // The window's own margins reach a list in a window made here only once it is
        // touched: one small move first, so the steps counted are plain steps.
        scroll.contentOffset.y += 1
        await host.rest()
        var kept: Int?
        // The walk is made again, from where the last one ended, while its average is over
        // the limit: the least average of the walks is the code's cost.
        let mean = try await Self.least(under: 30) {
            var steadily = 0, costs: [Double] = []
            for step in 1...60 {
                let y = scroll.contentOffset.y + (step <= 40 ? 150 : -150)
                costs.append(host.drawn { scroll.contentOffset.y = y })
                await host.rest(0.02)
                if abs(scroll.contentOffset.y - y) < 1 { steadily += 1 }
            }
            // Whether every step stays is asked of the first walk.
            kept = kept ?? steadily
            return costs.reduce(0, +) / Double(costs.count)
        }
        let first = kept ?? 0
        // The suite's other tests open windows of their own meanwhile, and a window
        // opening can hand this one its margins again, which moves the list once: one
        // step of the sixty may be that (seen 2026-12-11, about one run in four).
        #expect(first >= 59, "Every step stays where it was put: \(first) of 60")
        #expect(host.box.window.offset == scroll.contentOffset.y)
        #expect(
            host.top == slots[frame.topIndex(host.box.window)].id,
            "The child that leads the list is the one reported"
        )
        #expect(host.top != list.rowID(for: now))
        #expect(
            mean < 30,
            "A step of 150 points: measured 10 to 11 ms on average (10 before), least of \(Self.goes) walks took \(mean)"
        )
    }

    /// The owner's jump on its side (recorded 2026-12-15): scrolling on past today's last
    /// trains, each time the block of rows at the top of what is drawn left, the list fell
    /// back by the margin and a row (15 rows of 44 points, 12 of 57). Each block was a
    /// lazy stack of its own, and the scroll view kept its place by one that had gone.
    /// A list as high as a phone on its side is stepped on 6 points at a time from 10 PM
    /// past midnight, across many blocks; every step stays where it was put.
    @Test(arguments: [TrainsLook.timeline, .plain, .countdown, .cards])
    func steppingOnOnItsSideNeverFallsBackWhenABlockLeavesTheTop(look: TrainsLook) async throws {
        let list = list
        // From 10 PM, as in the recording, on past midnight into tomorrow.
        let host = try Host(
            list: list,
            at: list.rowID(for: Fixture.date("2026-11-24 22:00")),
            size: CGSize(width: 956, height: 440)
        )
        defer { host.close() }
        host.look = look
        host.show()
        await host.rest()
        let scroll = try #require(host.scroll)
        scroll.contentOffset.y += 1
        await host.rest()
        var falls: [CGFloat] = []
        for _ in 1...750 {
            let y = scroll.contentOffset.y + 6
            scroll.contentOffset.y = y
            await host.rest(0.02)
            if abs(scroll.contentOffset.y - y) >= 1 { falls.append(scroll.contentOffset.y - y) }
        }
        // A window opening for another test can hand this one its margins again, which
        // undoes one step (as in `scrollingKeepsEveryStepAndTheChildThatLeadsIsReported`):
        // a step back, never a row or more.
        #expect(
            falls.allSatisfy { abs($0) <= 6 } && falls.count <= 1,
            "\(look.name): 4,500 points in steps of 6, fell by \(falls)"
        )
    }

    @Test func rowsThatGoAboveMoveTheListWithThemAndTheSameTrainStillLeads() async throws {
        let list = list
        let place = list.rowID(for: now)
        let host = try Host(list: list, at: place)
        defer { host.close() }
        host.show()
        await host.rest()
        // Live times came in and a day's worth of rows above went: the list is rebuilt.
        var other = list
        other.days.removeFirst()
        other.version = UUID()
        host.show(other)
        #expect(
            await host.settles(at: place, in: other),
            "Top \(host.box.window.top), content \(host.box.contentHeight), top id \(String(describing: host.top)) for \(String(describing: place))"
        )
        #expect(host.top == place)
    }

    /// The list on screen says when the way back to the next train is offered: six rows
    /// of the look on, or three fifths of the room where that is less, and not a point
    /// sooner; back inside that it is taken away again; and a change of look while the
    /// list is scrolled asks the question again with the new rows.
    @Test(arguments: [TrainsLook.plain, .countdown, .cards])
    func theWayBackIsOfferedAtItsDistanceAndTakenAwayInsideIt(look: TrainsLook) async throws {
        let list = list
        let place = try #require(list.rowID(for: now))
        let host = try Host(list: list, at: place)
        defer { host.close() }
        host.look = look
        host.show()
        #expect(await host.settles(at: place))
        let scroll = try #require(host.scroll)
        // The window's own margins reach a list in a window made here only once it is touched.
        scroll.contentOffset.y += 1
        await host.rest()
        scroll.contentOffset.y -= 1
        await host.rest()
        #expect(!host.away, "\(look.name): at the next train there is nothing to go back to")
        let slots = list.slots()
        let index = TrainList.index(of: place, in: slots)
        /// The room and the offset at which the next train leads the list, as the scroll view now stands.
        func measure() -> (rule: BackToTop, home: CGFloat) {
            let window = host.box.window
            let frame = ListFrame(count: slots.count, rowHeight: host.box.rowHeight)
            return (frame.backToTop(
                home: index,
                in: window
            ), frame.top(of: index) - window.topInset)
        }
        let (rule, home) = measure()
        #expect(rule.room > 300 && rule.threshold == min(6 * look.rowHeight, 0.6 * rule.room))
        for (distance, offered) in [(rule.threshold - 2, false), (rule.threshold, true), (rule.threshold + 300, true), (rule.threshold - 2, false),
                                    (-(rule.room - 2), false), (-rule.room, true), (-(rule.room - 2), false), (0, false)] as [(CGFloat, Bool)] {
            scroll.contentOffset.y = home + distance
            await host.rest()
            #expect(
                host.away == offered,
                "\(look.name), \(distance) points from the next train, threshold \(rule.threshold), room \(rule.room)"
            )
        }
        // The same train leading the list in another look is as many rows on, and
        // another distance: five rows are not far enough where six rows are the
        // threshold, and are where three fifths of the room is less than five rows.
        for (other, rows) in [(TrainsLook.plain, 5), (.countdown, 5), (.cards, 5), (.cards, 6), (.countdown, 6), (.plain, 3)] {
            let ahead = slots[index + rows].id
            host.look = other
            host.top = ahead
            host.move = host.move.next(to: ahead, animated: false)
            host.show()
            #expect(await host.settles(at: ahead))
            await host.rest()
            let now = measure().rule
            #expect(now.distance == CGFloat(rows) * other.rowHeight)
            #expect(
                host.away == (now.distance >= now.threshold),
                "\(rows) rows on in \(other.name): \(now)"
            )
            #expect(host.away == (rows == 6 || now.distance >= 0.6 * now.room))
        }
    }

    @Test func aLongAnimatedMoveArrivesAndNeverDrawsTheListByTheThousand() async throws {
        let list = list
        let present = try #require(list.rowID(for: now)), ahead = try #require(
            list.rowID(for: now.addingTimeInterval(14 * 86400))
        )
        let host = try Host(list: list, at: ahead)
        defer { host.close() }
        host.show()
        #expect(await host.settles(at: ahead))
        let scroll = try #require(host.scroll)
        scroll.contentOffset.y += 1
        await host.rest()
        #expect(host.away, "Two weeks ahead the way back is offered")
        // "Back to now": the list is put two screens short of the present and scrolls the rest.
        let cost = try await Self.least(under: 220) {
            host.top = present
            host.move = host.move.next(to: present, animated: true)
            return host.show()
        } again: {
            // Back two weeks ahead, so each go is the same move.
            host.top = ahead
            host.move = host.move.next(to: ahead, animated: false)
            host.show()
            _ = await host.settles(at: ahead)
        }
        #expect(
            cost < 220,
            "Starting a move across two weeks costs what a drawing costs: least of \(Self.goes) took \(cost)"
        )
        #expect(await host.settles(at: present), "Top \(host.box.window.top)")
        await host.rest(0.3)
        #expect(host.top == present && !host.away, "At the next train the way back is gone")
    }

}
