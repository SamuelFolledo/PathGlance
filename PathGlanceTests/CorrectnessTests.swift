import Foundation
import CoreLocation
import Testing
@testable import PathGlance

/// The faults two reviews found by reading the code, each pinned by a test: wrong times
/// first, then what a widget may claim when it is read late, then what the app keeps.
@Suite("Clock changes")
struct ClockChangeTests {
    @Test func aScheduledTimeIsItsClockTimeOnTheDayTheClocksGoForward() {
        // Sunday March 14, 2027 has 23 hours. Sundays run at :07 and :37.
        let trains = Fixture.schedule.departures(
            from: .journalSquare,
            to: .thirtyThirdStreet,
            after: Fixture.date("2027-03-14 07:55"),
            limit: 2
        )
        #expect(Fixture.clocks(trains) == ["8:07", "8:37"])
        // Before the change, at 2 AM, nothing moves either.
        let early = Fixture.schedule.departures(
            from: .journalSquare,
            to: .thirtyThirdStreet,
            after: Fixture.date("2027-03-14 00:50"),
            limit: 1
        )
        #expect(Fixture.clocks(early) == ["1:07"])
        // The made-up schedule repeats every half hour, which hides an hour's slip in the
        // middle of the day. Where service starts and stops it cannot hide: the first
        // Hoboken train is at 6:12, and after the last direct train (10:37 PM) comes 11:07.
        let first = Fixture.schedule.departures(
            from: .hoboken,
            to: .thirtyThirdStreet,
            after: Fixture.date("2027-03-14 05:30"),
            limit: 1
        )
        #expect(first.first?.time == Fixture.date("2027-03-14 06:12"))
        let late = Fixture.schedule.departures(
            from: .journalSquare,
            to: .thirtyThirdStreet,
            after: Fixture.date("2027-03-14 22:40"),
            limit: 1
        )
        #expect(late.first?.time == Fixture.date("2027-03-14 23:07"))
    }

    @Test func aScheduledTimeIsItsClockTimeOnTheDayTheClocksGoBack() {
        // Sunday November 7, 2027 has 25 hours.
        let trains = Fixture.schedule.departures(
            from: .journalSquare,
            to: .thirtyThirdStreet,
            after: Fixture.date("2027-11-07 07:55"),
            limit: 2
        )
        #expect(Fixture.clocks(trains) == ["8:07", "8:37"])
        let first = Fixture.schedule.departures(
            from: .hoboken,
            to: .thirtyThirdStreet,
            after: Fixture.date("2027-11-07 05:30"),
            limit: 1
        )
        #expect(first.first?.time == Fixture.date("2027-11-07 06:12"))
        let late = Fixture.schedule.departures(
            from: .journalSquare,
            to: .thirtyThirdStreet,
            after: Fixture.date("2027-11-07 22:40"),
            limit: 1
        )
        #expect(late.first?.time == Fixture.date("2027-11-07 23:07"))
    }

    @Test func anOrdinaryDayIsUnchangedAndTripsAfterMidnightStillFollow() {
        let trains = Fixture.schedule.departures(
            from: .journalSquare,
            to: .thirtyThirdStreet,
            after: Fixture.date("2026-11-24 07:55"),
            limit: 2
        )
        #expect(Fixture.clocks(trains) == ["8:00", "8:10"])
        let anchor = PathTime.DayAnchor(day: Fixture.date("2026-11-24 12:00"))
        #expect(anchor.midnight == anchor.noonLess12)
        #expect(
            PathTime.DayAnchor(day: Fixture.date("2027-03-14 12:00")).noonLess12 != PathTime.DayAnchor(day: Fixture.date("2027-03-14 12:00")).midnight
        )
    }

    @Test func liveTrainsAreScoredAgainstTheClockOnAClockChangeDay() {
        var log = DayTypeLog()
        // The first Hoboken train of that Sunday, at 6:12, is a Sunday train exactly. Counted
        // from midnight it would read 5:12, when nothing runs from Hoboken.
        log.record(
            arrivals: [Fixture.arrival(
                .hoboken,
                "33rd Street",
                at: Fixture.date("2027-03-14 06:12")
            )],
            schedule: Fixture.schedule,
            now: Fixture.date("2027-03-14 06:05")
        )
        let day = log.days["20270314"]
        #expect(day?.samples == 1)
        #expect(day?.errorSum[DayType.sunday.rawValue] == 0)
        #expect(PathTime.clockMinute(of: Fixture.date("2027-03-14 08:07")) == 8 * 60 + 7)
    }
}

@Suite("Live trains among scheduled ones")
struct LiveMergeTests {
    private let now = Fixture.date("2026-11-24 07:58")

    private func plan(
        _ arrivals: [RealtimeArrival],
        from station: Station = .exchangePlace,
        to target: Station = .worldTradeCenter
    ) -> BoardPlan.Group {
        var plan = BoardPlan(
            station: station,
            targets: [target],
            schedule: Fixture.schedule,
            now: now
        )
        plan.apply(realtime: arrivals, now: now)
        return plan.groups[0]
    }

    @Test func aSecondServiceIsNotHiddenByTheGapBetweenTwoLiveTrains() {
        // Two lines reach World Trade Center from Exchange Place: every 10 minutes at :00
        // and every 20 at :06. The feed gives one train of each, 16 minutes apart.
        let untouched = plan([])
        #expect(
            Array(
                Fixture.clocks(untouched.trains).prefix(6)
            ) == ["8:00", "8:06", "8:10", "8:20", "8:26", "8:30"]
        )

        let live = plan(
            [Fixture.arrival(
                .exchangePlace,
                "World Trade Center",
                at: Fixture.date("2026-11-24 08:10")
            ),
            Fixture.arrival(
                .exchangePlace,
                "World Trade Center",
                at: Fixture.date("2026-11-24 08:26")
            )]
        )
        #expect(
            Array(Fixture.clocks(live.trains).prefix(5)) == ["8:10", "8:20", "8:26", "8:30", "8:40"]
        )
        #expect(
            live.trains.prefix(4).map(\.isLive) == [true, false, true, false],
            "8:20 is still a scheduled train"
        )
    }

    @Test func aLateTrainTakesThePlaceOfTheOneItIs() {
        // Journal Square to 33rd: every 10 minutes. The 8:00 is running at 8:04.
        let group = plan(
            [Fixture.arrival(.journalSquare, "33rd Street", at: Fixture.date("2026-11-24 08:04"))],
            from: .journalSquare,
            to: .thirtyThirdStreet
        )
        #expect(Array(Fixture.clocks(group.trains).prefix(3)) == ["8:04", "8:10", "8:20"])
        // Badly late: nothing is shown leaving before the first live train.
        let late = plan(
            [Fixture.arrival(.journalSquare, "33rd Street", at: Fixture.date("2026-11-24 08:14"))],
            from: .journalSquare,
            to: .thirtyThirdStreet
        )
        #expect(Array(Fixture.clocks(late.trains).prefix(2)) == ["8:14", "8:20"])
    }

    @Test func aPredictionADayOutIsNotBelieved() {
        let bogus = Fixture.arrival(
            .exchangePlace,
            "World Trade Center",
            at: now.addingTimeInterval(24 * 60 * 60)
        )
        let group = plan([bogus])
        #expect(group.trains.first?.isLive == false)
        #expect(
            Fixture.clocks(group.trains) == Fixture.clocks(plan([]).trains),
            "The schedule is untouched"
        )
        // Beside a real one it changes nothing either.
        let real = Fixture.arrival(
            .exchangePlace,
            "World Trade Center",
            at: Fixture.date("2026-11-24 08:00")
        )
        #expect(Fixture.clocks(plan([real, bogus]).trains) == Fixture.clocks(plan([real]).trains))
    }

    @Test func twoPredictionsForTheSameSecondAreOneTrain() {
        let at = Fixture.date("2026-11-24 08:00")
        let group = plan(
            [Fixture.arrival(
                .exchangePlace,
                "World Trade Center",
                at: at
            ), Fixture.arrival(.exchangePlace, "WTC", at: at)]
        )
        #expect(group.trains.filter { $0.time == at }.count == 1)
        #expect(
            Set(group.trains.map(\.time)).count == group.trains.count,
            "No two rows share a time"
        )
    }

    @Test func skippingTheNextTrainMeansOneStillToLeave() {
        var plan = BoardPlan(
            station: .journalSquare,
            targets: [.thirtyThirdStreet],
            schedule: Fixture.schedule,
            now: now
        )
        plan.style.skipNext = true
        // 8:00 has just gone and is still on the board for its minute. The next to leave
        // is 8:10, so the board starts from 8:20.
        let board = plan.board(at: Fixture.date("2026-11-24 08:00").addingTimeInterval(30))
        #expect(board.rows.first?.times.first == Fixture.date("2026-11-24 08:20"))
    }
}

@Suite("A list resting at the present")
struct RestingListTests {
    @Test func liveTimesCanTakeAwayTheRowTheListRestsOn() throws {
        let now = Fixture.date("2026-11-24 07:58")
        func list(_ arrivals: [RealtimeArrival]) -> TrainList {
            TrainList.build(
                schedule: Fixture.schedule,
                origin: .journalSquare,
                target: .thirtyThirdStreet,
                favorites: [],
                arrivals: arrivals,
                issues: [],
                dayTypes: DayTypeLog(),
                now: now
            )
        }
        // At rest the top row is the 8:00, the first train at or after now.
        let plain = list([])
        let top = try #require(plain.rowID(for: now))
        #expect(plain.hasRow(top) && !plain.isAhead(top: top, now: now))
        // The feed says it is running at 8:04. Its row is a different one now, so the
        // page has to find the present again instead of keeping a row that is gone.
        let live = list(
            [Fixture.arrival(.journalSquare, "33rd Street", at: Fixture.date("2026-11-24 08:04"))]
        )
        #expect(!live.hasRow(top))
        let present = try #require(live.rowID(for: now))
        #expect(present != top && live.hasRow(present) && !live.isAhead(top: present, now: now))
        // Left on the row after it, the header would say the list had been scrolled past the next train.
        let after = try #require(live.rowID(for: Fixture.date("2026-11-24 08:05")))
        #expect(live.isAhead(top: after, now: now))
    }
}

@Suite("Live feed age")
struct LiveFeedAgeTests {
    private let now = Fixture.date("2026-11-24 07:00")

    @Test func aMessageCountsDownFromWhenItWasWritten() {
        let written = now.addingTimeInterval(-30)
        let arrivals = RealtimeFeed.arrivals(
            in: FakeNet.live([("JSQ", "33rd Street", 120)], written: written),
            now: now
        )
        #expect(arrivals.count == 1)
        #expect(
            abs(
                (arrivals.first?.arrival ?? .distantPast).timeIntervalSince(
                    written.addingTimeInterval(120)
                )
            ) < 1
        )
    }

    @Test func aMessageWrittenMinutesAgoIsLeftOut() {
        let old = FakeNet.live(
            [("JSQ", "33rd Street", 120)],
            written: now.addingTimeInterval(-10 * 60)
        )
        #expect(RealtimeFeed.arrivals(in: old, now: now).isEmpty)
        #expect(
            RealtimeFeed.parse(old, now: now) != nil,
            "The feed answered; it just had nothing current"
        )
    }

    @Test func aStampFromTheFutureOrNoStampCountsFromNow() {
        let ahead = FakeNet.live(
            [("JSQ", "33rd Street", 120)],
            written: now.addingTimeInterval(10 * 60)
        )
        #expect(
            RealtimeFeed.arrivals(in: ahead, now: now).first?.arrival == now.addingTimeInterval(120)
        )
        let bare = Data(
            #"{"results":[{"consideredStation":"JSQ","destinations":[{"messages":[{"headSign":"33rd Street","secondsToArrival":"120"}]}]}]}"#.utf8
        )
        #expect(
            RealtimeFeed.arrivals(in: bare, now: now).first?.arrival == now.addingTimeInterval(120)
        )
        #expect(RealtimeFeed.parse(Data("<html>".utf8), now: now) == nil)
    }

    @Test func stampsAreReadWithAnyFractionOfASecond() {
        #expect(RealtimeFeed.stamp("2026-11-24T07:00:00.123456-05:00") == now)
        #expect(RealtimeFeed.stamp("2026-11-24T07:00:00-05:00") == now)
        #expect(RealtimeFeed.stamp("yesterday") == nil && RealtimeFeed.stamp(nil) == nil)
    }
}

@Suite("Timelines read late")
struct TimelineTests {
    private let now = Fixture.date("2026-11-24 07:58")

    private func plan(minutes: Bool = true) -> BoardPlan {
        var plan = BoardPlan(
            station: .journalSquare,
            targets: [.thirtyThirdStreet, .worldTradeCenter],
            schedule: Fixture.schedule,
            now: now
        )
        plan.style.showsMinutes = minutes
        return plan
    }

    @Test func aMinuteTimelineCoversTheWholeHorizonAndEndsWithoutACount() {
        let moments = WidgetTimeline.moments(plan: plan(), now: now, everyMinute: true)
        let exact = moments.filter { !$0.isStale }
        // Every whole minute for two hours, plus each train's leaving.
        #expect(exact.count >= 120)
        #expect(
            exact.last.map { $0.date.timeIntervalSince(now) >= WidgetTimeline.horizon - 60 } == true
        )
        #expect(moments.first?.date == now && moments.first?.isEstimate == false)
        // A train's minute of grace ends between whole minutes: the board changes then too.
        #expect(
            exact.contains { $0.date == Fixture.date(
                "2026-11-24 08:03"
            ).addingTimeInterval(BoardPlan.grace) }
        )
        // After the horizon the entries are stale, and the last says nothing is known.
        let late = moments.filter(\.isStale)
        #expect(
            !late.isEmpty && late.allSatisfy { $0.date >= now.addingTimeInterval(
                WidgetTimeline.horizon
            ) }
        )
        #expect(moments.last?.isLast == true && moments.filter(\.isLast).count == 1)
        #expect(moments.map(\.date) == moments.map(\.date).sorted())
        // Past the point a reload was due, a count is marked as the schedule's alone.
        #expect(
            moments.first { $0.date.timeIntervalSince(now) > WidgetTimeline.trusted }?.isEstimate == true
        )
    }

    @Test func aStaleBoardWritesClockTimesNotCounts() {
        let plan = plan()
        let fresh = plan.board(at: now)
        #expect(fresh.rows.first?.minutesFrom == now && !fresh.isEstimate)
        let later = now.addingTimeInterval(3 * 60 * 60)
        let stale = plan.board(at: later, stale: true)
        #expect(stale.rows.allSatisfy { $0.minutesFrom == nil })
        #expect(stale.isEstimate)
        #expect(stale.lines.first?.text.contains("min") == false)
    }

    @Test func widgetsAskForAReloadNoMoreOftenThanTheirAllowance() {
        // Apple grants each widget 40 to 70 a day.
        let interval = WidgetTimeline.reloadDate(
            from: now,
            usesRealtime: true
        ).timeIntervalSince(now)
        #expect(24 * 60 * 60 / interval <= 48)
        #expect(
            WidgetTimeline.reloadDate(
                from: now,
                usesRealtime: false
            ).timeIntervalSince(now) == 60 * 60
        )
    }

    /// Until 2026-12-02 such a wait was written "~2". The mark is gone from every widget.
    @Test func aWaitFromTheScheduleAloneCarriesNoMark() throws {
        var plan = plan()
        plan.liveMissing = true
        let board = plan.board(at: now)
        #expect(board.isEstimate)
        let round = try #require(
            RoundFace.make(
                board: board,
                look: RoundLook(content: .minutes, showsFrom: false),
                line: nil,
                now: now
            )
        )
        #expect(round.value == "2")
        let certain = try #require(
            RoundFace.make(
                board: self.plan().board(at: now),
                look: RoundLook(content: .minutes, showsFrom: false),
                line: nil,
                now: now
            )
        )
        #expect(certain.value == "2")
        var look = InlineLook()
        look.showsMinutes = true
        let line = try #require(
            InlineFace.make(
                board: board,
                look: look,
                line: nil,
                now: now
            )
        )
        #expect(
            line.candidates.first?.contains("in 2") == true && line.candidates.allSatisfy { !$0.contains("~") }
        )
        // Clock times are what the schedule says: nothing to mark.
        look.showsMinutes = false
        #expect(
            InlineFace.make(
                board: board,
                look: look,
                line: nil,
                now: now
            )?.candidates.first?.contains("~") == false
        )
    }

    @Test func aLookTellsLiveTimesFromTheScheduleAlone() {
        let arrival = Fixture.arrival(
            .journalSquare,
            "33rd Street",
            at: now.addingTimeInterval(120)
        )
        let good = FeedSnapshot(
            fetchedAt: now,
            askedLive: true,
            arrivals: [arrival],
            alerts: Data("[]".utf8),
            liveAt: now
        )
        let look = SharedFeed.look(
            from: good,
            now: now,
            usesRealtime: true,
            isFresh: true
        )
        #expect(
            look.arrivals.count == 1 && look.alerts?.isEmpty == true && look.liveAt == now && !look.liveMissing && look.isFresh
        )

        // The live feed failed this time, but answered ten minutes ago.
        let failed = FeedSnapshot(
            fetchedAt: now,
            askedLive: true,
            arrivals: nil,
            alerts: nil,
            liveAt: now.addingTimeInterval(-600)
        )
        let degraded = SharedFeed.look(
            from: failed,
            now: now,
            usesRealtime: true,
            isFresh: false
        )
        #expect(degraded.arrivals.isEmpty && degraded.alerts == nil && degraded.liveMissing)
        #expect(
            degraded.liveAt == now.addingTimeInterval(-600),
            "The header shows when it last answered"
        )

        // An hour without an answer: there is no live time to show at all.
        let stale = FeedSnapshot(
            fetchedAt: now,
            askedLive: true,
            arrivals: [],
            alerts: nil,
            liveAt: now.addingTimeInterval(-3600)
        )
        #expect(
            SharedFeed.look(
                from: stale,
                now: now,
                usesRealtime: true,
                isFresh: false
            ).liveAt == nil
        )
        // With live times switched off nothing is missing.
        #expect(
            !SharedFeed.look(
                from: failed,
                now: now,
                usesRealtime: false,
                isFresh: false
            ).liveMissing
        )
    }
}

extension StoredState {
    @MainActor @Suite struct SharedLookTests {
        @Test func threeWidgetsMakeOneSetOfRequests() async throws {
            try await StoredState.keepingFiles {
                await StoredState.freshAsync {
                    let net = FakeNet(
                        [FakeNet.liveFeed: .init(
                            body: FakeNet.live([("JSQ", "33rd Street", 180)])
                        ), FakeNet.alertFeed: .init(body: Data("[]".utf8))]
                    )
                    let now = Date()
                    let looks = await net.run {
                        async let a = SharedFeed.look(
                            now: now,
                            maxAge: SharedFeed.widgetAge,
                            usesRealtime: true
                        )
                        async let b = SharedFeed.look(
                            now: now,
                            maxAge: SharedFeed.widgetAge,
                            usesRealtime: true
                        )
                        async let c = SharedFeed.look(
                            now: now,
                            maxAge: SharedFeed.widgetAge,
                            usesRealtime: true
                        )
                        return await [a, b, c]
                    }
                    #expect(net.asked.count == 2, "One request to each feed, not three")
                    #expect(
                        looks.filter(\.isFresh).count == 1,
                        "Only one of them writes down what it taught"
                    )
                    #expect(looks.allSatisfy { $0.arrivals.count == 1 && !$0.liveMissing })

                    // Past its age the look is made again.
                    let later = await net.run { await SharedFeed.look(
                        now: now.addingTimeInterval(SharedFeed.widgetAge + 1),
                        maxAge: SharedFeed.widgetAge,
                        usesRealtime: true
                    ) }
                    #expect(later.isFresh && net.asked.count == 4)
                }
            }
        }

        @Test func aFailedLookIsRememberedAndSaysSo() async throws {
            try await StoredState.keepingFiles {
                await StoredState.freshAsync {
                    let dead = FakeNet()
                    let now = Date()
                    let first = await dead.run { await SharedFeed.look(
                        now: now,
                        maxAge: SharedFeed.widgetAge,
                        usesRealtime: true
                    ) }
                    #expect(
                        first.liveMissing && first.alerts == nil && first.liveAt == nil && first.arrivals.isEmpty
                    )
                    let second = await dead.run { await SharedFeed.look(
                        now: now.addingTimeInterval(5),
                        maxAge: SharedFeed.widgetAge,
                        usesRealtime: true
                    ) }
                    #expect(
                        !second.isFresh && dead.asked.count == 2,
                        "The failure is not retried a moment later"
                    )
                }
            }
        }

        @Test func aWidgetThatDidNotMakeTheLookWritesNothing() async throws {
            try await StoredState.keepingFiles {
                try await StoredState.freshAsync {
                    SharedStore.remove("issues.json")
                    SharedStore.remove(IssueLog.activeFileName)
                    SharedStore.remove("daytypes.json")
                    let saturday = Fixture.date("2026-11-28 07:15")
                    let arrivals = [Fixture.arrival(
                        .journalSquare,
                        "33rd Street",
                        at: Fixture.date("2026-11-28 07:35")
                    )]
                    let alerts = try #require(
                        PathAlertFeed.alerts(
                            in: FakeNet.alerts(
                                [(1, 905, "PATHAlert: Delay", "NWK-WTC delayed.", true, saturday.addingTimeInterval(-300))]
                            )
                        )
                    )
                    _ = WidgetPlanner.plan(
                        now: saturday,
                        style: WidgetStyle(),
                        station: .journalSquare,
                        schedule: Fixture.schedule,
                        arrivals: arrivals,
                        alerts: alerts,
                        learns: false
                    )
                    #expect(
                        IssueLog.load(
                            now: saturday
                        ).issues.isEmpty && DayTypeLog.load().days.isEmpty
                    )

                    // The one that did writes both logs, and the small file of open issues with them.
                    let plan = WidgetPlanner.plan(
                        now: saturday,
                        style: WidgetStyle(),
                        station: .journalSquare,
                        schedule: Fixture.schedule,
                        arrivals: arrivals,
                        alerts: alerts
                    )
                    #expect(IssueLog.load(now: saturday).active.count == 2)
                    #expect(
                        Set(IssueLog.loadActive(now: saturday).map(\.id)) == Set(
                            IssueLog.load(now: saturday).active.map(\.id)
                        )
                    )
                    #expect(DayTypeLog.load().days["20261128"]?.samples == 1)
                    #expect(plan.groups.contains { $0.delay != .none })
                    // And one reading afterwards sees the same issues without merging anything.
                    let reader = WidgetPlanner.plan(
                        now: saturday,
                        style: WidgetStyle(),
                        station: .journalSquare,
                        schedule: Fixture.schedule,
                        arrivals: arrivals,
                        alerts: nil,
                        learns: false
                    )
                    #expect(reader.groups.contains { $0.delay != .none })
                }
            }
        }

        @Test func aHolidayNobodyHasSeenRunMarksTheWidget() async throws {
            try await StoredState.keepingFiles {
                await StoredState.freshAsync {
                    SharedStore.remove("daytypes.json")
                    SharedStore.remove("issues.json")
                    SharedStore.remove(IssueLog.activeFileName)
                    // Christmas Eve 2026 is a Thursday and not a major holiday. With nothing
                    // learned the weekday schedule is a guess.
                    let eve = Fixture.date("2026-12-24 09:00")
                    let plan = WidgetPlanner.plan(
                        now: eve,
                        style: WidgetStyle(),
                        station: .journalSquare,
                        schedule: Fixture.schedule,
                        arrivals: [],
                        alerts: nil
                    )
                    #expect(plan.dayIsUnsure && plan.board(at: eve).stationSign == .minor)
                    // Christmas Day, a Friday, is a major holiday: the weekend schedule, and no sign.
                    let christmas = Fixture.date("2026-12-25 09:00")
                    let major = WidgetPlanner.plan(
                        now: christmas,
                        style: WidgetStyle(),
                        station: .journalSquare,
                        schedule: Fixture.schedule,
                        arrivals: [],
                        alerts: nil
                    )
                    #expect(!major.dayIsUnsure && !major.board(at: christmas).hasAlert)
                    let ordinary = Fixture.date("2026-11-24 09:00")
                    let plain = WidgetPlanner.plan(
                        now: ordinary,
                        style: WidgetStyle(),
                        station: .journalSquare,
                        schedule: Fixture.schedule,
                        arrivals: [],
                        alerts: nil
                    )
                    #expect(!plain.dayIsUnsure && !plain.board(at: ordinary).hasAlert)
                }
            }
        }

        @Test func theBackgroundCheckReadsIssuesFirstAndLeavesAFreshScheduleAlone() async throws {
            try await StoredState.keepingFiles {
                try await StoredState.freshAsync {
                    SharedStore.remove("issues.json")
                    var fresh = Fixture.schedule
                    fresh.importedAt = Date().addingTimeInterval(-60 * 60)
                    try SharedStore.save(fresh)
                    let net = FakeNet(
                        [FakeNet.schedulePage: .init(body: Fixture.pageModel()), FakeNet.alertFeed: .init(body: Data("[]".utf8))]
                    )
                    await net.run { await AppModel.backgroundRefresh() }
                    #expect(
                        net.asked.count == 1 && net.asked[0].contains(FakeNet.alertFeed),
                        "An hour-old schedule is not downloaded again"
                    )

                    // A day old: issues are still asked for first.
                    fresh.importedAt = Date().addingTimeInterval(-25 * 60 * 60)
                    try SharedStore.save(fresh)
                    let again = FakeNet(
                        [FakeNet.schedulePage: .init(body: Fixture.pageModel()), FakeNet.alertFeed: .init(body: Data("[]".utf8))]
                    )
                    await again.run { await AppModel.backgroundRefresh() }
                    #expect(
                        again.asked.count == 2 && again.asked[0].contains(FakeNet.alertFeed) && again.asked[1].contains(FakeNet.schedulePage)
                    )
                }
            }
        }

        @Test func anOldOrFailedScheduleIsSaidOnTheTrainsTab() async throws {
            try await StoredState.keepingFiles {
                try await StoredState.freshAsync {
                    var schedule = Fixture.schedule
                    let now = Date()
                    schedule.importedAt = now.addingTimeInterval(-60 * 60)
                    try SharedStore.save(schedule)
                    let model = AppModel()
                    #expect(model.scheduleWarning(now: now) == nil)
                    model.errorMessage = "The page could not be read."
                    #expect(model.scheduleWarning(now: now)?.contains("failed") == true)
                    model.errorMessage = nil
                    #expect(
                        model.scheduleWarning(
                            now: now.addingTimeInterval(4 * 24 * 60 * 60)
                        )?.contains("Last checked") == true
                    )
                }
            }
        }
    }
}

@Suite("What the app keeps")
struct StoredLogTests {
    private let now = Fixture.date("2026-11-24 08:00")

    @Test func aDamagedDayTypeFileNeverStopsTheApp() throws {
        // Two numbers where three belong, one day that is not a day at all, one good day.
        let json = #"{"days":{"20261125":{"ymd":20261125,"samples":50,"errorSum":[1,2]},"bad":"x","20261126":{"ymd":20261126,"samples":60,"errorSum":[300,30,300]}}}"#
        var log = try JSONDecoder().decode(DayTypeLog.self, from: Data(json.utf8))
        #expect(log.days["20261125"]?.samples == 0 && log.days["20261125"]?.errorSum == [0, 0, 0])
        #expect(log.days["bad"] == nil)
        #expect(
            log.days["20261126"]?.matched == .saturday,
            "A day from an older build still counts"
        )
        #expect(log.resolution(forYMD: 20_261_125) == nil)
        _ = log.overrides(around: Fixture.date("2026-11-25 08:00"))
        log.record(
            arrivals: [Fixture.arrival(
                .journalSquare,
                "33rd Street",
                at: Fixture.date("2026-11-25 08:00")
            )],
            schedule: Fixture.schedule,
            now: Fixture.date("2026-11-25 07:58")
        )
        #expect(log.days["20261125"]?.samples == 1)
        // A file that is not the log at all gives an empty one.
        #expect(
            try JSONDecoder().decode(DayTypeLog.self, from: Data(#"{"days":7}"#.utf8)).days.isEmpty
        )
    }

    @Test func theSameTrainSeenAgainCountsOnce() {
        var log = DayTypeLog()
        let arrivals = [Fixture.arrival(
            .journalSquare,
            "33rd Street",
            at: Fixture.date("2026-11-24 08:10")
        ),
                        Fixture.arrival(
                            .newark,
                            "World Trade Center",
                            at: Fixture.date("2026-11-24 08:10")
                        )]
        for minute in [0, 1, 2] {
            log.record(
                arrivals: arrivals,
                schedule: Fixture.schedule,
                now: now.addingTimeInterval(TimeInterval(minute * 60))
            )
        }
        #expect(log.days["20261124"]?.samples == 2)
        #expect(log.days["20261124"]?.looks == 1, "Looks a minute apart are one look")
        // Tomorrow's recording drops today's list of trains: only the day in hand needs it.
        log.record(
            arrivals: [Fixture.arrival(
                .journalSquare,
                "33rd Street",
                at: Fixture.date("2026-11-25 08:10")
            )],
            schedule: Fixture.schedule,
            now: Fixture.date("2026-11-25 08:00")
        )
        #expect(log.days["20261124"]?.seen == nil && log.days["20261125"]?.seen?.count == 1)
    }

    @Test func oneMomentIsNotEnoughToChangeADaysSchedule() {
        // A Tuesday whose live trains fit the Saturday schedule much better.
        var day = DayObservation(ymd: 20_261_124, samples: 50, errorSum: [300, 30, 300])
        day.looks = 1
        day.firstLook = now
        day.lastLook = now
        #expect(day.matched == nil, "Fifty trains from a single look")
        day.looks = 3
        day.lastLook = now.addingTimeInterval(20 * 60)
        #expect(day.matched == nil, "Three looks, but all within twenty minutes")
        day.lastLook = now.addingTimeInterval(40 * 60)
        #expect(day.matched == .saturday)
    }

    @Test func looksAreCountedWhenTheyAreMinutesApart() {
        var log = DayTypeLog()
        for (index, minute) in [0, 20, 40].enumerated() {
            let at = now.addingTimeInterval(TimeInterval(minute * 60))
            log.record(
                arrivals: [Fixture.arrival(
                    .journalSquare,
                    "33rd Street",
                    at: at.addingTimeInterval(180)
                )],
                schedule: Fixture.schedule,
                now: at
            )
            #expect(log.days["20261124"]?.looks == index + 1)
        }
        #expect(log.days["20261124"]?.isSpreadOut == true)
    }

    @Test func lastYearsHolidayOnlyCarriesWhenItRanSomethingUnusual() {
        func observed(_ ymd: Int, fits type: DayType) -> DayObservation {
            var sums = [300.0, 300.0, 300.0]
            sums[type.rawValue] = 30
            return DayObservation(ymd: ymd, samples: 60, errorSum: sums)
        }
        // Christmas 2025 was a Thursday and ran the Sunday schedule: that carries to Friday 2026.
        var log = DayTypeLog(days: ["20251225": observed(20_251_225, fits: .sunday)])
        let carried = log.resolution(forYMD: 20_261_225)
        #expect(carried?.type == .sunday)
        if case .earlierYear(2025)? = carried?.source {} else { Issue.record(
            "Expected last year's answer"
        ) }

        // Christmas Eve 2027 is a Friday that ran its ordinary weekday schedule. That says
        // nothing about Sunday, Christmas Eve 2028, and a weekday answer never lands on a Sunday.
        log = DayTypeLog(days: ["20271224": observed(20_271_224, fits: .weekday)])
        let eve = log.resolution(forYMD: 20_281_224)
        #expect(eve?.type == .sunday)
        if case .unknownHoliday? = eve?.source {} else { Issue.record(
            "Expected an unknown holiday"
        ) }

        // July 4, 2026 is a Saturday that ran Saturday: nothing to carry to Sunday July 4, 2027.
        log = DayTypeLog(days: ["20260704": observed(20_260_704, fits: .saturday)])
        // A major holiday on a Sunday already runs the weekend schedule: nothing to say.
        #expect(log.resolution(forYMD: 20_270_704) == nil)
    }

    @Test func oneUnreadableAlertDoesNotLoseTheRest() throws {
        let good: [String: Any] = ["messageid": 1, "ebid": 900, "Subject": "Delay", "SentMessage": "JSQ-33 delayed.", "TemplateName": "PATHAlert",
                                    "state": "Open", "sentdate2": "/Date(1795306769581)/"]
        var bad = good
        bad["messageid"] = "not a number"
        var undated = good
        undated["sentdate2"] = nil
        let data = try JSONSerialization.data(withJSONObject: [good, bad, undated])
        #expect(PathAlertFeed.alerts(in: data)?.count == 1)
        #expect(
            PathAlertFeed.alerts(in: Data("<html>".utf8)) == nil,
            "Not a list at all is still a failure"
        )
    }

    @Test func anAlertsDateIsItsFirstRunOfDigits() {
        let plain = PathAlert.date(fromStamp: "/Date(1795306769581)/")
        #expect(plain == Date(timeIntervalSince1970: 1_795_306_769.581))
        #expect(PathAlert.date(fromStamp: "/Date(1795306769581-0500)/") == plain)
        #expect(PathAlert.date(fromStamp: "/Date()/") == nil)
    }

    private func kind(_ subject: String, _ message: String) throws -> IssueKind {
        let data = FakeNet.alerts([(1, 900, subject, message, true, now)])
        return IssueLog.kind(of: try #require(PathAlertFeed.alerts(in: data)))
    }

    @Test func issuesAreSortedByWholeWordsAndTrainsStoppedComeFirst() throws {
        #expect(
            try kind(
                "PATHAlert",
                "Unplanned service suspension on JSQ-33 due to a track condition."
            ) == .suspension
        )
        #expect(
            try kind(
                "PATHAlert",
                "NWK-WTC service is suspended. Use the escalator at the north end to exit."
            ) == .suspension
        )
        #expect(try kind("PATHAlert", "JSQ-33 delayed up to 15 minutes.") == .delay)
        #expect(
            try kind("Elevator Outage", "The Grove Street elevator is out of service.") == .elevator
        )
        #expect(try kind("PATHAlert", "The Grove Street elevator is out of service.") == .elevator)
        #expect(
            try kind(
                "Planned Service Change",
                "HOB-33 service is suspended this weekend for track work."
            ) == .plannedWork
        )
        #expect(try kind("PATHAlert", "Planned track work this weekend.") == .plannedWork)
        #expect(try kind("PATHAlert", "Holiday schedule on Friday.") == .other)
    }

    @Test func aLineSaidToBeFineAgainIsNotMarked() {
        #expect(PathLines.affected(in: "JSQ-33 delays have cleared.") == [])
        #expect(
            PathLines.affected(in: "JSQ-33 is delayed. NWK-WTC delays have cleared.") == ["JSQ-33"]
        )
        #expect(
            PathLines.affected(in: "HOB-WTC service has resumed after an earlier suspension.") == []
        )
        #expect(
            PathLines.affected(
                in: "NWK-WTC suspended. Expect delays on JSQ-33."
            ) == ["NWK-WTC", "JSQ-33"]
        )
        #expect(
            IssueWording.saysPlanned(
                "Unplanned outage"
            ) == false && IssueWording.saysPlanned("Planned work")
        )
    }

    @Test func aMeasuredDelayIsOneIssueWithItsLatestReading() {
        var log = IssueLog()
        for minute in 0..<10 {
            log.noteDetectedDelays(
                [(origin: .journalSquare, target: .thirtyThirdStreet, minutes: 10 + minute)],
                at: .journalSquare,
                now: now.addingTimeInterval(TimeInterval(minute * 60))
            )
        }
        #expect(log.active.count == 1)
        let updates = log.active[0].updates
        #expect(updates.count == 2, "The first reading and the newest, not ten")
        #expect(updates.last?.message.contains("19 min") == true)
        #expect(Set(updates.map(\.id)).count == updates.count)
        // Two written within the same second still differ.
        #expect(IssueLog.updateID(now) != IssueLog.updateID(now.addingTimeInterval(0.25)))
    }

    @Test func aMeasuredDelayIsOnlyClosedByALookAtItsLine() {
        var log = IssueLog()
        log.noteDetectedDelays(
            [(origin: .journalSquare, target: .worldTradeCenter, minutes: 12)],
            at: .journalSquare,
            now: now
        )
        // A widget showing only the 33rd Street line did not measure World Trade Center.
        log.noteDetectedDelays(
            [],
            at: .journalSquare,
            checked: [.thirtyThirdStreet],
            now: now.addingTimeInterval(60)
        )
        #expect(log.active.count == 1)
        // Another station's widget did not measure it either.
        log.noteDetectedDelays([], at: .hoboken, now: now.addingTimeInterval(120))
        #expect(log.active.count == 1)
        log.noteDetectedDelays(
            [],
            at: .journalSquare,
            checked: [.worldTradeCenter],
            now: now.addingTimeInterval(180)
        )
        #expect(log.active.isEmpty)
    }

    @Test func aMeasuredDelayNobodyConfirmsEndsByItself() {
        var log = IssueLog()
        log.noteDetectedDelays(
            [(origin: .journalSquare, target: .worldTradeCenter, minutes: 12)],
            at: .journalSquare,
            now: now
        )
        log.expireDetected(now: now.addingTimeInterval(30 * 60))
        #expect(log.active.count == 1)
        // The station changed, or the widget was removed: the app closes it when it next merges.
        log.merge(alerts: [], now: now.addingTimeInterval(41 * 60))
        #expect(log.active.isEmpty && log.archived.first?.endedAt == now)
    }

    @Test func theArchiveKeepsNinetyDays() {
        var log = IssueLog(
            issues: [
                Issue(
                    id: "old",
                    kind: .delay,
                    title: "Old",
                    updates: [],
                    startedAt: now.addingTimeInterval(-100 * 86_400),
                    endedAt: now.addingTimeInterval(-91 * 86_400)
                ),
                Issue(
                    id: "recent",
                    kind: .delay,
                    title: "Recent",
                    updates: [],
                    startedAt: now.addingTimeInterval(-30 * 86_400),
                    endedAt: now.addingTimeInterval(-29 * 86_400)
                ),
            ]
        )
        log.merge(alerts: [], now: now)
        #expect(log.issues.map(\.id) == ["recent"])
    }
}

@Suite("Where the phone is")
struct FixQualityTests {
    @Test func aFixMustBeGoodEnoughToNameAStation() {
        let jsq = Station.journalSquare
        #expect(
            Station.near(
                latitude: jsq.latitude,
                longitude: jsq.longitude,
                accuracy: 50
            ) == .journalSquare
        )
        #expect(
            Station.near(latitude: jsq.latitude, longitude: jsq.longitude, accuracy: -1) == nil,
            "The phone could not say how sure it is"
        )
        #expect(
            Station.near(latitude: jsq.latitude, longitude: jsq.longitude, accuracy: 5_000) == nil,
            "Precise Location is off"
        )
        // Los Angeles is not near PATH.
        #expect(Station.near(latitude: 34.05, longitude: -118.24, accuracy: 50) == nil)
        // Forty-odd km west of Newark is not either; Bayonne, a few km away, is.
        #expect(Station.near(latitude: 40.90, longitude: -74.70, accuracy: 50) == nil)
        #expect(Station.near(latitude: 40.669, longitude: -74.114, accuracy: 50) != nil)
    }

    @Test func aWidgetKeepsTheSavedStationWhenItsOwnFixIsRough() {
        let saved = Fixture.date("2026-11-24 06:00")
        let newer = Fixture.date("2026-11-24 07:00")
        let hoboken = Station.hoboken
        let rough = WidgetPlanner.Fix(
            latitude: hoboken.latitude,
            longitude: hoboken.longitude,
            timestamp: newer,
            accuracy: 3_000
        )
        #expect(
            WidgetPlanner.station(
                manual: nil,
                saved: .newport,
                savedAt: saved,
                fix: rough
            ) == .newport
        )
        let sharp = WidgetPlanner.Fix(
            latitude: hoboken.latitude,
            longitude: hoboken.longitude,
            timestamp: newer,
            accuracy: 30
        )
        #expect(
            WidgetPlanner.station(
                manual: nil,
                saved: .newport,
                savedAt: saved,
                fix: sharp
            ) == .hoboken
        )
        let away = WidgetPlanner.Fix(
            latitude: 34.05,
            longitude: -118.24,
            timestamp: newer,
            accuracy: 30
        )
        #expect(
            WidgetPlanner.station(
                manual: nil,
                saved: .newport,
                savedAt: saved,
                fix: away
            ) == .newport
        )
    }
}

extension StoredState {
    @MainActor @Suite struct FixTests {
        private func fix(
            _ station: Station,
            accuracy: Double = 30,
            age: TimeInterval = 0
        ) -> CLLocation {
            CLLocation(
                coordinate: CLLocationCoordinate2D(
                    latitude: station.latitude,
                    longitude: station.longitude
                ),
                altitude: 0,
                horizontalAccuracy: accuracy,
                verticalAccuracy: 0,
                timestamp: Date().addingTimeInterval(-age)
            )
        }

        @Test func aRoughOldOrFarFixKeepsTheLastStation() {
            StoredState.fresh {
                let service = LocationService(manager: FakeLocationManager(.authorizedAlways))
                let system = CLLocationManager()
                service.locationManager(system, didUpdateLocations: [fix(.groveStreet)])
                #expect(service.station == .groveStreet && !service.isFarFromPath)

                service.locationManager(
                    system,
                    didUpdateLocations: [fix(.hoboken, accuracy: 4_000)]
                )
                #expect(service.station == .groveStreet, "Too rough to tell stations apart")
                service.locationManager(system, didUpdateLocations: [fix(.hoboken, accuracy: -1)])
                #expect(service.station == .groveStreet, "No accuracy at all")
                service.locationManager(system, didUpdateLocations: [fix(.hoboken, age: 20 * 60)])
                #expect(service.station == .groveStreet, "Where the phone was twenty minutes ago")

                let losAngeles = CLLocation(
                    coordinate: CLLocationCoordinate2D(latitude: 34.05, longitude: -118.24),
                    altitude: 0,
                    horizontalAccuracy: 30,
                    verticalAccuracy: 0,
                    timestamp: Date()
                )
                service.locationManager(system, didUpdateLocations: [losAngeles])
                #expect(
                    service.station == .groveStreet && service.isFarFromPath && SharedStore.autoStation == .groveStreet
                )

                service.locationManager(system, didUpdateLocations: [fix(.hoboken)])
                #expect(service.station == .hoboken && !service.isFarFromPath)
            }
        }
    }
}

@Suite("Reading PATH's schedule page")
struct ImporterGuardTests {
    @Test func aPageMissingOneDirectionIsRefused() {
        // Every station still has trains and every day still has hundreds, so the older
        // checks pass; the line would simply vanish.
        #expect(throws: WebTimetableError.self) {
            try WebTimetableImporter.build(
                pageModel: Fixture.pageModel(dropping: "World Trade Center - Hoboken")
            )
        }
        #expect(throws: WebTimetableError.self) {
            try WebTimetableImporter.build(
                pageModel: Fixture.pageModel(dropping: "Hoboken - World Trade Center")
            )
        }
        #expect(throws: Never.self) { try WebTimetableImporter.build(
            pageModel: Fixture.pageModel()
        ) }
    }

    @Test func aRowWithAMistypedHalfOfTheDayIsRefused() throws {
        // 7:08 AM typed as 7:08 PM in the middle of a row makes a train that takes a day.
        let text = try #require(String(data: Fixture.pageModel(), encoding: .utf8))
        #expect(text.contains("7:08 AM"))
        let page = Data(text.replacingOccurrences(of: "7:08 AM", with: "7:08 PM").utf8)
        #expect(throws: WebTimetableError.self) { try WebTimetableImporter.build(pageModel: page) }
    }

    @Test func aScheduleDatedInTheFutureIsStillRefreshed() {
        let now = Fixture.date("2026-11-24 08:00")
        var schedule = Fixture.schedule
        schedule.importedAt = now.addingTimeInterval(-60 * 60)
        #expect(!AppModel.needsDownload(schedule, now: now))
        schedule.importedAt = now.addingTimeInterval(-25 * 60 * 60)
        #expect(AppModel.needsDownload(schedule, now: now))
        // The clock was a week ahead when it was saved.
        schedule.importedAt = now.addingTimeInterval(7 * 24 * 60 * 60)
        #expect(AppModel.needsDownload(schedule, now: now))
        #expect(AppModel.needsDownload(nil, now: now))
    }

    @Test func settingsWritesTheDownloadTimeInNewYorkTime() {
        let text = AppModel.stampText(Fixture.date("2026-11-24 19:05"))
        #expect(text.contains("7:05") && text.contains("Nov 24"))
        #expect(AppModel.dayText(Fixture.date("2026-11-24 23:30")) == "Nov 24")
    }
}
