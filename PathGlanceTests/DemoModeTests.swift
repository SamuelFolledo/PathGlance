import Foundation
import Testing
@testable import PathGlance

/// Demo mode's launch arguments, its clock and its offline feed (`DemoMode`, `DemoFeed`).
@Suite("Demo mode")
struct DemoModeTests {
    private let now = DemoMode.defaultMoment

    private func read(_ arguments: [String: Any]) -> DemoMode? {
        DemoMode.read({ arguments[$0] }, setAt: now)
    }

    // MARK: Arguments

    @Test func noArgumentIsNoDemo() {
        #expect(read([:]) == nil)
        #expect(
            read(["demoStation": "nowhere", "demoOpen": "everything", "fixedNow": "soon"]) == nil,
            "Unreadable values ask for nothing"
        )
    }

    @Test func demoYesIsTheFixedMorningTheOfflineFeedAndJournalSquare() throws {
        let mode = try #require(read(["demo": "YES"]))
        #expect(mode.clock == FixedClock(start: DemoMode.defaultMoment, runs: false, setAt: now))
        #expect(
            mode.offlineFeed && mode.station == .journalSquare && mode.target == nil && mode.opens == nil && !mode.forcesLandscape
        )
        #expect(
            read(["demo": true])?.offlineFeed == true && read(
                ["demo": NSNumber(value: 1)]
            )?.offlineFeed == true
        )
        #expect(read(["demo": "NO"]) == nil)
    }

    @Test func theDemosMomentIsAWednesdayMorningRushInNewYork() {
        let parts = PathTime.calendar.dateComponents(
            [.year, .month, .day, .hour, .minute, .weekday],
            from: DemoMode.defaultMoment
        )
        #expect(
            [parts.year, parts.month, parts.day, parts.hour, parts.minute, parts.weekday] == [2026, 12, 16, 8, 14, 4]
        )
    }

    /// One moment written three ways, and its seconds since 1970.
    static let moments: [(String, Double)] = [
        ("2026-12-16T08:14:00-05:00", 1_797_426_840),
        ("2026-12-16T13:14:00Z", 1_797_426_840),
        ("2026-12-16T08:14-05:00", 1_797_426_840),
    ]

    @Test(arguments: moments)
    func fixedNowReadsAnISOMomentWithOrWithoutSeconds(text: String, seconds: Double) throws {
        let mode = try #require(read(["fixedNow": text]))
        #expect(mode.clock?.start == Date(timeIntervalSince1970: seconds))
        #expect(!mode.offlineFeed && mode.station == nil, "A clock alone changes nothing else")
    }

    @Test func fixedNowWinsOverTheDemosMomentAndABadOneFallsBackToIt() {
        let evening = Date(timeIntervalSince1970: 1_797_469_200)
        #expect(read(["demo": "YES", "fixedNow": "2026-12-17T01:00:00Z"])?.clock?.start == evening)
        #expect(
            read(["demo": "YES", "fixedNow": "tomorrow"])?.clock?.start == DemoMode.defaultMoment
        )
    }

    /// "Go to date": the system's date picker rings the real today, so the demo stands
    /// at today's date, at the demo's 8:14 AM in New York, and the two marks agree (the
    /// owner, 2026-12-20, D9). `-fixedNow` still wins; every other scene keeps Dec 16.
    @Test func goToDateStandsAtTodayAtTheDemosTimeUnlessAMomentIsNamed() throws {
        // 11:40 PM in New York on Sunday, December 20, 2026: still the 20th there.
        let real = Date(timeIntervalSince1970: 1_797_828_000)
        let mode = try #require(
            DemoMode.read(
                { ["demo": "YES", "demoOpen": "date"][$0] },
                setAt: real
            )
        )
        let start = try #require(mode.clock?.start)
        let parts = PathTime.calendar.dateComponents(
            [.year, .month, .day, .hour, .minute],
            from: start
        )
        let read = [parts.year, parts.month, parts.day, parts.hour, parts.minute]
        #expect(read == [2026, 12, 20, 8, 14])
        #expect(PathTime.calendar.isDate(start, inSameDayAs: real), "The real today, in New York")
        #expect(
            DemoMode.read(
                { ["demo": "YES", "demoOpen": "date", "fixedNow": "2026-12-17T01:00:00Z"][$0] },
                setAt: real
            )?.clock?.start == Date(timeIntervalSince1970: 1_797_469_200),
            "A named moment wins"
        )
        let stops = DemoMode.read(
            { ["demo": "YES", "demoOpen": "stops"][$0] },
            setAt: real
        )
        #expect(
            stops?.clock?.start == DemoMode.defaultMoment,
            "Every other scene keeps the demo's Wednesday"
        )
        #expect(DemoMode.moment(opening: nil, real: real) == DemoMode.defaultMoment)
        #expect(
            DemoMode.read({ ["demoOpen": "date"][$0] }, setAt: real)?.clock == nil,
            "Without -demo the clock is the phone's own"
        )
    }

    @Test func theOtherArgumentsAreReadOneByOne() throws {
        let mode = try #require(
            read(
                [
                    "offlineFeed": "YES",
                    "demoStation": "hoboken",
                    "demoTarget": "worldTradeCenter",
                    "demoOpen": "suspension",
            "demoShape": "inline",
            "demoFavorites": "christopherStreet,nowhere,ninthStreet",
                    "forceLandscape": "YES",
                ]
            )
        )
        #expect(mode.clock == nil && mode.offlineFeed && mode.forcesLandscape)
        #expect(
            mode.station == .hoboken && mode.target == .worldTradeCenter && mode.opens == .suspension
        )
        #expect(mode.shape == .inline && read(["demoShape": "hexagon"]) == nil)
        #expect(
            mode.favorites == [.christopherStreet, .ninthStreet],
            "A name that is no station is left out"
        )
        #expect(read(["forceLandscape": "YES"])?.forcesLandscape == true)
    }

    // MARK: Clock

    @Test func aFrozenClockStandsStillAndARunningOneMovesOnFromItsStart() {
        let setAt = Date(timeIntervalSince1970: 1_000)
        let frozen = FixedClock(start: now, setAt: setAt)
        #expect(frozen.now(real: setAt.addingTimeInterval(600)) == now)
        let running = FixedClock(start: now, runs: true, setAt: setAt)
        #expect(running.now(real: setAt.addingTimeInterval(600)) == now.addingTimeInterval(600))
        #expect(read(["demo": "YES", "clockRuns": "YES"])?.clock?.runs == true)
    }

    @Test func withoutAFixedClockTheAppReadsThePhonesClock() {
        let before = Date()
        let read = AppClock.fixed == nil ? AppClock.now() : before
        #expect(read >= before && read <= Date())
    }

    // MARK: Sheets

    @Test func theIssueSheetsOpenTheFirstDelayAndTheFirstSuspension() {
        let issues = DemoFeed.issues(now: now)
        #expect(DemoOpen.issue.issue(in: issues)?.id == "demo-delay")
        #expect(DemoOpen.suspension.issue(in: issues)?.id == "demo-suspended")
        #expect([DemoOpen.stops, .settings, .date].allSatisfy { $0.issue(in: issues) == nil })
        #expect(DemoOpen.issue.issue(in: []) == nil)
    }
}

/// The offline feed: sample data in PATH's shapes, read through the app's real rules.
@Suite("Demo mode's offline feed")
struct DemoFeedTests {
    private let now = DemoMode.defaultMoment

    private var schedule: ScheduleData {
        get throws { try #require(DemoFeed.schedule(now: now)) }
    }

    @Test func theSampleScheduleGoesThroughTheRealImporterAndSaysItIsASample() throws {
        let schedule = try schedule
        #expect(schedule.feedVersion == "Sample schedule")
        #expect(
            schedule.importedAt == now.addingTimeInterval(-3600),
            "Downloaded an hour ago: no warning that it is old"
        )
        #expect(!AppModel.needsDownload(schedule, now: now))
    }

    @Test func theMorningRushRunsEverySixMinutesFromJournalSquareTo33rdStreet() throws {
        let trains = try schedule.departures(
            from: .journalSquare,
            to: .thirtyThirdStreet,
            after: now,
            limit: 4
        )
        #expect(trains.map { CompactTimes.clock($0.time) } == ["8:18", "8:24", "8:30", "8:36"])
    }

    @Test func everyLineRunsOnASaturdayToo() throws {
        let saturday = now.addingTimeInterval(3 * 24 * 3600)
        for (origin, target) in [(Station.journalSquare, Station.thirtyThirdStreet), (.newark, .worldTradeCenter), (.hoboken, .thirtyThirdStreet)] {
            #expect(
                try !schedule.departures(
                    from: origin,
                    to: target,
                    after: saturday,
                    limit: 1
                ).isEmpty
            )
        }
    }

    /// The stations still ahead of a train, its line, and the sign it shows.
    static let signs: [(Int, ScheduleLine, String)] = [
        (Station.worldTradeCenter.bit | Station.exchangePlace.bit, .newarkWorldTrade, "World Trade Center"),
        (Station.thirtyThirdStreet.bit | Station.hoboken.bit, .journalSquare33ViaHoboken, "33rd Street via Hoboken"),
        (Station.journalSquare.bit | Station.hoboken.bit, .journalSquare33ViaHoboken, "Journal Square via Hoboken"),
        (Station.newark.bit | Station.journalSquare.bit, .newarkWorldTrade, "Newark"),
        (Station.journalSquare.bit, .journalSquare33, "Journal Square"),
        (Station.hoboken.bit | Station.newport.bit, .hobokenWorldTrade, "Hoboken"),
    ]

    @Test(arguments: signs)
    func aTrainsSignIsTheFirstEndItReaches(downstream: Int, line: ScheduleLine, sign: String) {
        #expect(DemoFeed.headSign(downstream: downstream, line: line) == sign)
    }

    @Test func aTrainGoingNowhereHasNoSign() {
        #expect(DemoFeed.headSign(downstream: Station.groveStreet.bit, line: nil) == nil)
    }

    @Test func liveTrainsAreTheNextTwoEachWayAndNewarkWorldTradeCenterRunsLate() throws {
        let schedule = try schedule
        let live = DemoFeed.arrivals(schedule: schedule, now: now)
        #expect(
            live.allSatisfy { $0.arrival > now && $0.arrival <= now.addingTimeInterval(
                DemoFeed.liveReach
            ) }
        )
        let bySign = Dictionary(grouping: live) { "\($0.station.rawValue) \($0.headSign)" }
        #expect(bySign.values.allSatisfy { $0.count <= 2 })
        let toWTC = live.filter { $0.station == .journalSquare && $0.headSign == "World Trade Center" }.map(\.arrival)
        let scheduled = schedule.departures(
            from: .journalSquare,
            to: .worldTradeCenter,
            after: now.addingTimeInterval(-600),
            limit: 4
        ).map(\.time)
        #expect(
            !toWTC.isEmpty && toWTC.allSatisfy { scheduled.contains(
                $0.addingTimeInterval(-Double(DemoFeed.delayMinutes * 60))
            ) }
        )
        #expect(live.contains { $0.station == .journalSquare && $0.headSign == "33rd Street" })
    }

    @Test func theSuspendedLineHasNoLiveTrainAndReadsSuspendedFromHoboken() throws {
        let live = DemoFeed.arrivals(schedule: try schedule, now: now)
        #expect(!live.contains { $0.station == .hoboken && $0.headSign == "World Trade Center" })
        #expect(live.contains { $0.station == .hoboken && $0.headSign == "33rd Street" })
        let issues = DemoFeed.issues(now: now)
        #expect(
            TrainsBoard.status(
                of: .worldTradeCenter,
                origin: .hoboken,
                arrivals: live,
                issues: issues,
                quiet: [],
                now: now
            ) == .suspended
        )
        #expect(
            TrainsBoard.status(
                of: .thirtyThirdStreet,
                origin: .journalSquare,
                arrivals: live,
                issues: issues,
                quiet: [],
                now: now
            ) == nil
        )
    }

    @Test func theLookIsLiveJustNowAndTeachesNothing() throws {
        let look = DemoFeed.look(schedule: try schedule, now: now)
        #expect(look.liveAt == now && !look.liveMissing && !look.isFresh && !look.arrivals.isEmpty)
        #expect(!TrainsBoard.learnsDayType(from: look), "Nothing is written to the day types")
        #expect(DemoFeed.look(schedule: nil, now: now).arrivals.isEmpty)
    }

    @Test func theFourIssuesAreADelayASuspensionPlannedWorkAndAnElevator() {
        let issues = DemoFeed.issues(now: now)
        #expect(issues.map(\.kind) == [.delay, .suspension, .plannedWork, .elevator])
        #expect(issues.allSatisfy { $0.isActive && $0.id.hasPrefix("demo-") })
        #expect(
            issues[0].affects(from: .journalSquare, to: .worldTradeCenter) && !issues[0].affects(
                from: .journalSquare,
                to: .thirtyThirdStreet
            )
        )
        #expect(
            issues[1].severity == .major && issues[1].affects(from: .hoboken, to: .worldTradeCenter)
        )
        #expect(
            IssueMatcher.relevance(
                of: issues[0],
                station: .journalSquare,
                target: .worldTradeCenter
            ) != nil,
            "The delay is a banner from Journal Square"
        )
        let archived = DemoFeed.archived(now: now)
        #expect(archived.count == 1 && archived.allSatisfy { !$0.isActive })
    }

    @Test func thePlannedWorkIsTheComingWeekendAndReadsAsAWindowNotYetOpen() throws {
        let weekend = DemoFeed.comingWeekend(after: now)
        #expect(weekend.short == "Sat 12/19 & Sun 12/20")
        #expect(weekend.long == "Sat, Dec 19, 12 AM to Sun, Dec 20, 11:59 PM")
        let planned = DemoFeed.issues(now: now)[2]
        let windows = try #require(
            ClosureDates.windows(in: planned.latestMessage, posted: planned.startedAt)
        )
        #expect(windows.first.map { $0.start > now } == true)
    }

    /// A minute after midnight and how PATH's page writes it.
    static let clocks: [(Int, String)] = [(0, "12:00 AM"), (785, "1:05 PM"), (1450, "12:10 AM"), (720, "12:00 PM")]

    @Test(arguments: clocks)
    func aMinuteIsWrittenAsPATHsPageWritesIt(minute: Int, text: String) {
        #expect(DemoFeed.clock(minute) == text)
    }
}

extension StoredState {
    @MainActor @Suite("Demo mode on the model")
    struct DemoModelTests {
        @Test func theOfflineFeedStandsForPATHAndNothingIsStored() async {
            await StoredState.freshAsync {
                defer {
                    SharedFeed.standIn = nil
                    AppClock.fixed = nil
                }
                #expect(AppModel().demo == nil && !AppModel().isOffline)
                let storedStation = SharedStore.manualStation
                UserDefaults.standard.set("YES", forKey: "demo")
                UserDefaults.standard.set("worldTradeCenter", forKey: "demoTarget")
                UserDefaults.standard.set("issue", forKey: "demoOpen")
                UserDefaults.standard.set("round", forKey: "demoShape")
                UserDefaults.standard.set("christopherStreet", forKey: "demoFavorites")
                UserDefaults.standard.set("YES", forKey: "widgetPreviewLive")
                let storedFavorites = SharedStore.favoriteStops
                let model = AppModel()
                #expect(model.remembered.widgetShape == .round)
                #expect(
                    model.showsLiveData,
                    "-widgetPreviewLive YES arrives as a word and turns Live on"
                )
                #expect(
                    model.favoriteStops == [.christopherStreet] && SharedStore.favoriteStops == storedFavorites
                )
                #expect(model.isOffline && AppClock.now() == DemoMode.defaultMoment)
                #expect(model.schedule?.feedVersion == DemoFeed.scheduleName)
                #expect(model.openIssues.contains { $0.id == "demo-suspended" })
                #expect(model.archivedIssues.contains { $0.id == "demo-ended" })
                #expect(
                    model.manualStation == .journalSquare && model.browseTarget == .worldTradeCenter
                )
                #expect(
                    SharedStore.manualStation == storedStation,
                    "The demo's station is never stored"
                )
                #expect(
                    !IssueLog.load().active.contains { $0.id.hasPrefix("demo-") },
                    "Never written to the issue log"
                )
                let look = await SharedFeed.look(
                    now: DemoMode.defaultMoment,
                    maxAge: 0,
                    usesRealtime: true
                )
                #expect(!look.arrivals.isEmpty && look.liveAt == DemoMode.defaultMoment)
                await model.refreshIssues()
                await model.downloadSchedule()
                #expect(model.schedule?.feedVersion == DemoFeed.scheduleName, "PATH is never asked")
                await model.openDemoSheet()
                #expect(model.popup?.id == "issue")
                let sheets: [(String, KeyPath<AppModel, Int>)] = [
                    ("stops", \.stopsRequests),
                    ("settings", \.settingsRequests),
                    ("date", \.dateRequests),
                ]
                for (key, sheet) in sheets {
                    UserDefaults.standard.set(key, forKey: "demoOpen")
                    let other = AppModel()
                    await other.openDemoSheet()
                    #expect(other[keyPath: sheet] == 1, "\(key) opens")
                }
                for key in ["demo", "demoTarget", "demoOpen", "demoShape", "demoFavorites", "widgetPreviewLive"] { UserDefaults.standard.removeObject(forKey: key) }
            }
        }
    }
}
