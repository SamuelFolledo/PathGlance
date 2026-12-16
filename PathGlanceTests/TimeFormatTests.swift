import Foundation
import Testing
@testable import PathGlance

@Suite("Waits: the unit on the first of each kind")
struct WaitListTests {
    private let now = Fixture.date("2026-11-24 07:00")
    private func after(
        _ minutes: Double...
    ) -> [Date] { minutes.map { now.addingTimeInterval($0 * 60) } }

    @Test func theUnitIsSaidOnceForMinutesAndOnceForHours() {
        // The owner's example, in both styles.
        #expect(
            CompactTimes.minutes(
                after(
                    20,
                    50,
                    80,
                    110
                ),
                from: now,
                format: .short
            ) == "20m, 50, 1h 20m, 1h 50"
        )
        #expect(
            CompactTimes.minutes(
                after(
                    20,
                    50,
                    80,
                    110
                ),
                from: now
            ) == "20 min, 50, 1 hr 20 min, 1 hr 50"
        )
        // An hour on the dot has no minutes to drop.
        #expect(
            CompactTimes.minutes(after(60, 120, 150), from: now, format: .short) == "1h, 2h, 2h 30"
        )
        #expect(CompactTimes.minutes(after(65, 120), from: now) == "1 hr 5 min, 2 hr")
        // "Now" carries no unit, so the first count after it does.
        #expect(
            CompactTimes.minutes(after(0.5, 10, 20), from: now, format: .short) == "Now, 10m, 20"
        )
    }

    @Test func withoutUnitsEveryWaitIsBareMinutes() {
        #expect(CompactTimes.minutes(after(20, 50, 80), from: now, format: .bare) == "20, 50, 80")
        #expect(
            CompactTimes.minutes(
                after(20, 50),
                from: now,
                format: .bare,
                ride: 23
            ) == "20→23, 50"
        )
    }

    @Test func compactTextTakesEverySpaceOut() {
        #expect(
            CompactTimes.minutes(
                after(
                    20,
                    50,
                    80,
                    110
                ),
                from: now,
                format: .short,
                compress: true
            ) == "20m,50,1h20m,1h50"
        )
        #expect(
            CompactTimes.minutes(
                after(
                    20,
                    50,
                    80,
                    110
                ),
                from: now,
                compress: true
            ) == "20min,50,1hr20min,1hr50"
        )
        #expect(
            CompactTimes.minutes(
                after(20, 50),
                from: now,
                format: .short,
                compress: true,
                ride: 23
            ) == "20m→23m,50"
        )
    }

    @Test func theDurationFollowsTheFirstWaitWithAnArrow() {
        #expect(
            CompactTimes.minutes(
                after(20, 50),
                from: now,
                format: .short,
                ride: 23
            ) == "20m→23m, 50"
        )
        #expect(CompactTimes.minutes(after(20, 50), from: now, ride: 23) == "20 min→23 min, 50")
        #expect(
            CompactTimes.minutes(
                after(20, 50),
                from: now,
                ride: 75,
                arrow: " → "
            ) == "20 min → 1 hr 15 min, 50"
        )
        // Never on a later wait, and never with a dot.
        let text = CompactTimes.minutes(after(4, 14, 24), from: now, ride: 23)
        #expect(text == "4 min→23 min, 14, 24" && !text.contains("·") && !text.contains("ride"))
    }

    @Test func theArrivalFollowsTheFirstTimeOnly() {
        let times = [Fixture.date("2026-11-24 09:20"), Fixture.date("2026-11-24 09:40")]
        #expect(
            CompactTimes.string(
                times,
                arrivalOfFirst: Fixture.date("2026-11-24 09:42"),
                format: .full
            ) == "9:20→9:42, 9:40"
        )
        // AM or PM still closes the line, after the last time.
        #expect(
            CompactTimes.string(
                times,
                arrivalOfFirst: Fixture.date("2026-11-24 09:42"),
                format: .full,
                showsPeriod: true
            ) == "9:20→9:42, 9:40 AM"
        )
    }
}

@Suite("Compact text is one switch")
struct CompactTextTests {
    private let now = Fixture.date("2026-11-24 07:01")

    @Test func theSwitchSetsBothHalvesAndReadsEither() {
        var style = WidgetStyle()
        #expect(!style.isCompact)
        style.isCompact = true
        #expect(style.compress && style.timeFormat == .short)
        style.isCompact = false
        #expect(!style.compress && style.timeFormat == .full)
        // A look saved with only shortened times, or only squeezed, still reads as compact
        // and still draws as it did.
        #expect(
            WidgetStyle(timeFormat: .short).isCompact && !WidgetStyle(timeFormat: .short).compress
        )
        var squeezed = WidgetStyle()
        squeezed.compress = true
        #expect(squeezed.isCompact && squeezed.timeFormat == .full)
        var inline = InlineLook()
        inline.isCompact = true
        #expect(inline.timeFormat == .short && inline.trainSummary.contains("compact"))
    }

    @Test func compactWaitsLoseTheirSpacesOnEveryShape() throws {
        var style = WidgetStyle()
        style.showsMinutes = true
        style.unitStyle = .short
        style.isCompact = true
        var plan = BoardPlan(station: .journalSquare, schedule: Fixture.schedule, now: now)
        plan.style = style
        #expect(plan.board(at: now).lines(perLine: 2)[0].text == "33rd 9m,19")
        var look = InlineLook(showsMinutes: true, unitStyle: .short)
        look.isCompact = true
        var inlinePlan = BoardPlan(station: .journalSquare, schedule: Fixture.schedule, now: now)
        inlinePlan.style = look.boardStyle
        let face = try #require(
            InlineFace.make(
                board: inlinePlan.board(at: now),
                look: look,
                line: nil,
                now: now
            )
        )
        #expect(face.candidates.first == "JSQ → 33rd in 9m,19")
    }
}

/// Signal 1 of 2 that a line is not running: PATH's own alert says "suspended".
/// What triggers it and what to change if PATH changes its alerts is in
/// docs/shared/data.md, "Two signals that a line is not running". No real suspension was
/// open when this was written, so every issue here is made up; the line codes and the
/// wording are the ones in PATH's real alerts.
@Suite("A line that is suspended or has no live trains")
struct LineStatusTests {
    private let now = Fixture.date("2026-11-24 07:01")

    private func issue(_ kind: IssueKind, lines: [String]) -> PathGlance.Issue {
        PathGlance.Issue(
            id: UUID().uuidString,
            kind: kind,
            title: "Test",
            updates: [],
            startedAt: now,
            endedAt: nil,
            affectedLines: lines
        )
    }

    /// Scenario: PATH posts "JSQ-33 service is suspended" and the rider is at Journal
    /// Square. Why: listing scheduled trains for a suspended line sends the rider to a
    /// platform no train will come to. The other line at the station is untouched, a mere
    /// delay keeps its times, and a user who muted suspensions sees no change.
    @Test func aSuspensionTakesTheTimesOffItsLineOnly() throws {
        var plan = BoardPlan(station: .journalSquare, schedule: Fixture.schedule, now: now)
        plan.apply(issues: [issue(.suspension, lines: ["JSQ-33"])], muted: [])
        let lines = plan.board(at: now).lines
        #expect(lines[0].text == "33rd Suspended")
        #expect(lines[1].text.hasPrefix("WTC ") && !lines[1].text.contains("Suspended"))
        // A delay marks the line and keeps its times.
        var late = BoardPlan(station: .journalSquare, schedule: Fixture.schedule, now: now)
        late.apply(issues: [issue(.delay, lines: ["JSQ-33"])], muted: [])
        #expect(!late.board(at: now).lines[0].text.contains("Suspended"))
        // Muted, a suspension changes nothing.
        var muted = BoardPlan(station: .journalSquare, schedule: Fixture.schedule, now: now)
        muted.apply(issues: [issue(.suspension, lines: ["JSQ-33"])], muted: [.suspension])
        #expect(muted.board(at: now).lines[0].status == nil)
    }

    /// Scenario: the suspension alert is still open, but the live feed lists a train for
    /// the line in four minutes. Why: PATH's alerts often stay open after service is back,
    /// so a train the feed reports is believed over the alert and the times return.
    @Test func aLiveTrainOutweighsTheAlert() {
        var plan = BoardPlan(station: .journalSquare, schedule: Fixture.schedule, now: now)
        plan.apply(
            realtime: [Fixture.arrival(
                .journalSquare,
                "33rd Street",
                at: now.addingTimeInterval(4 * 60)
            )],
            now: now
        )
        plan.apply(issues: [issue(.suspension, lines: ["JSQ-33"])], muted: [])
        let line = plan.board(at: now).lines[0]
        #expect(line.status == nil && !line.text.contains("Suspended"))
    }

    /// Scenario: signal 2 has fired for the first line (set by hand here; `LiveGapTests`
    /// covers when it fires). Why: this signal is a guess, so the schedule's times stay
    /// and the line gets the outline sign on all three widget shapes. (Until 2026-12-02
    /// the times were marked with a tilde instead.)
    @Test func noLiveTrainsKeepsTheScheduleAndShowsTheOutlineSign() throws {
        var plan = BoardPlan(station: .journalSquare, schedule: Fixture.schedule, now: now)
        plan.groups[0].hasNoLive = true
        let board = plan.board(at: now)
        #expect(
            board.lines[0].status == .noLive && board.lines[0].delay == .minor && !board.lines[0].text.contains("~")
        )
        #expect(board.lines[0].text.hasPrefix("33rd 7:"), "The schedule's times stay")
        #expect(board.signs(for: board.lines, showsStation: true) == [.minor, .none])
        #expect(board.lines[1].status == nil)
        let round = try #require(
            RoundFace.make(
                board: board,
                look: RoundLook(showsFrom: false),
                line: nil,
                now: now
            )
        )
        #expect(round.sign == .minor && !round.parts.joined().contains("~"))
        let inline = try #require(
            InlineFace.make(
                board: board,
                look: InlineLook(),
                line: nil,
                now: now
            )
        )
        #expect(
            inline.symbol == WarningSign.small && inline.candidates.allSatisfy { !$0.contains("~") }
        )
    }

    /// Scenario: the same suspension as drawn by the circle and the line above the clock.
    /// Why: each shape builds its own text, and each must say the word, keep the line's
    /// name, and leave the station where the look puts it.
    @Test func theCircleAndTheLineSaySuspended() throws {
        var plan = BoardPlan(station: .journalSquare, schedule: Fixture.schedule, now: now)
        plan.apply(issues: [issue(.suspension, lines: ["JSQ-33"])], muted: [])
        let board = plan.board(at: now)
        let round = try #require(
            RoundFace.make(
                board: board,
                look: RoundLook(showsFrom: false),
                line: nil,
                now: now
            )
        )
        #expect(
            round.parts == ["33rd", "Suspended"] && round.sign == .major && round.spokenText == "33rd, suspended"
        )
        // The same face whatever the look: the station gives up its row to the word.
        let withStation = try #require(
            RoundFace.make(
                board: board,
                look: RoundLook(),
                line: nil,
                now: now
            )
        )
        #expect(withStation.parts == ["33rd", "Suspended"] && withStation.sign == .major)
        let inline = try #require(
            InlineFace.make(
                board: board,
                look: InlineLook(),
                line: nil,
                now: now
            )
        )
        #expect(inline.candidates == ["JSQ → 33rd Suspended"] && inline.symbol == WarningSign.big)
    }

    /// Scenario: the strips the Trains tab puts over a line's list. Why: the two signals
    /// must read differently ("Suspended" is PATH's word, "No live trains" is ours) and
    /// both must say the times under them are the schedule.
    @Test func theTrainsTabHasAStripForEach() {
        let suspended = TrainBanners.status(.suspended, target: .thirtyThirdStreet, day: 20261124)
        let quiet = TrainBanners.status(.noLive, target: .thirtyThirdStreet, day: 20261124)
        #expect(
            suspended.title == "Suspended" && quiet.title == "No live trains" && suspended.id != quiet.id
        )
        #expect(suspended.subtitle.contains("33rd Street") && quiet.subtitle.contains("schedule"))
    }
}

/// Signal 2 of 2 that a line is not running: PATH's live feed lists nothing for it.
///
/// The feed (read 2026-11-30) lists, per station, only destinations with a train
/// coming; a line that is not running is just absent, and nothing says "none". Each case
/// below is one reason that absence might NOT mean the line is down, and the rule must
/// stay quiet for all of them. If PATH changes its feed and these start failing or the
/// mark shows wrongly, docs/shared/data.md, "Two signals that a line is not running",
/// says what to change. The rule has never been seen firing on a real outage.
@Suite("Inferring a line with no live trains")
struct LiveGapTests {
    private let now = Fixture.date("2026-11-24 07:00")
    private func after(
        _ minutes: Double...
    ) -> [Date] { minutes.map { now.addingTimeInterval($0 * 60) } }

    /// Scenarios, in order:
    /// 1. The real thing: another line's trains at +3 and +14 min, ours due at +4 and
    ///    +14 by the schedule, none of ours listed. Fires.
    /// 2. One of ours is listed: the line is running.
    /// 3. Nothing at all listed for the station: the feed may be down there, not the line.
    /// 4. Only one of ours due in twenty minutes: a long gap between trains is normal.
    /// 5. None of ours scheduled: outside the line's hours.
    /// 6. The feed's furthest train (+6) is not yet past ours (+4, plus five minutes of
    ///    lateness allowed): ours may simply be the next one the feed adds.
    @Test func itTakesALiveFeedTwoScheduledTrainsAndNoneListed() {
        // The feed lists another line's train well after ours was due, and none of ours.
        #expect(
            LiveGap.isMissing(
                liveForTarget: 0,
                othersHere: after(3, 14),
                scheduled: after(4, 14),
                now: now
            )
        )
        // One of ours is listed.
        #expect(
            !LiveGap.isMissing(
                liveForTarget: 1,
                othersHere: after(3, 14),
                scheduled: after(4, 14),
                now: now
            )
        )
        // Nothing else at the station: the feed may be down here.
        #expect(
            !LiveGap.isMissing(
                liveForTarget: 0,
                othersHere: [],
                scheduled: after(4, 14),
                now: now
            )
        )
        // Only one train due in the next twenty minutes: a long gap is normal.
        #expect(
            !LiveGap.isMissing(
                liveForTarget: 0,
                othersHere: after(3, 14),
                scheduled: after(4, 34),
                now: now
            )
        )
        // Outside the line's hours.
        #expect(
            !LiveGap.isMissing(
                liveForTarget: 0,
                othersHere: after(3, 14),
                scheduled: [],
                now: now
            )
        )
        // The feed does not yet reach past our first train, so ours may simply be next.
        #expect(
            !LiveGap.isMissing(
                liveForTarget: 0,
                othersHere: after(2, 6),
                scheduled: after(4, 14),
                now: now
            )
        )
    }

    /// Scenarios: first sighting (remember, show nothing); two minutes on (still too
    /// soon); five minutes on (show); a train appears (forget at once); a sighting no
    /// look has seen for three hours (start over). Why: a mid-line station lists so few
    /// trains that one look is weak evidence, so the gap must last before a rider is
    /// told anything.
    @Test func itIsShownOnlyOnceItHasLasted() {
        let seenNow = LiveGap.Sighting(since: now, seen: now)
        let first = LiveGap.confirm(missing: true, sighting: nil, now: now)
        #expect(!first.shows && first.sighting == seenNow)
        let soon = LiveGap.confirm(
            missing: true,
            sighting: seenNow,
            now: now.addingTimeInterval(2 * 60)
        )
        #expect(
            !soon.shows && soon.sighting == LiveGap.Sighting(
                since: now,
                seen: now.addingTimeInterval(2 * 60)
            )
        )
        let later = LiveGap.confirm(
            missing: true,
            sighting: soon.sighting,
            now: now.addingTimeInterval(5 * 60)
        )
        #expect(
            later.shows && later.sighting == LiveGap.Sighting(
                since: now,
                seen: now.addingTimeInterval(5 * 60)
            )
        )
        // The line coming back forgets it.
        let back = LiveGap.confirm(
            missing: false,
            sighting: later.sighting,
            now: now.addingTimeInterval(5 * 60)
        )
        #expect(!back.shows && back.sighting == nil)
        // A sighting nothing has seen for a long time starts over.
        let late = now.addingTimeInterval(3 * 3600)
        let stale = LiveGap.confirm(missing: true, sighting: seenNow, now: late)
        #expect(!stale.shows && stale.sighting == LiveGap.Sighting(since: late, seen: late))
        // So does one from a clock that has since gone back.
        let early = now.addingTimeInterval(-60)
        #expect(
            LiveGap.confirm(
                missing: true,
                sighting: seenNow,
                now: early
            ).sighting == LiveGap.Sighting(since: early, seen: early)
        )
    }

    /// Scenario: the line stays missing and the app looks every minute for an hour and
    /// a half. Why: until 2026-12-05 the strip went away at 40 minutes, when the first
    /// sighting was forgotten although the gap was still being seen, and came back at
    /// 44. A gap that continues shows for as long as it continues.
    @Test func aGapThatContinuesShowsForAsLongAsItContinues() {
        var sighting: LiveGap.Sighting?
        var shown: [Int] = []
        for minute in 0...90 {
            let result = LiveGap.confirm(
                missing: true,
                sighting: sighting,
                now: now.addingTimeInterval(Double(minute) * 60)
            )
            sighting = result.sighting
            if result.shows { shown.append(minute) }
        }
        #expect(shown == Array(4...90), "From the fourth minute on without a break")
        #expect(
            shown.contains(40) && shown.contains(41) && shown.contains(43) && shown.contains(44),
            "Through the 40 and 44 minute marks"
        )
        #expect(sighting?.since == now, "The first sighting is kept all the while")
        // Looked at only every 20 minutes (a widget's pace), it still does not lapse.
        sighting = nil
        let sparse = stride(from: 0, through: 120, by: 20).map { minute -> Bool in
            let result = LiveGap.confirm(
                missing: true,
                sighting: sighting,
                now: now.addingTimeInterval(Double(minute) * 60)
            )
            sighting = result.sighting
            return result.shows
        }
        #expect(sparse == [false, true, true, true, true, true, true])
        // Not seen for more than 40 minutes (the app was closed): it is a new gap.
        let reopened = LiveGap.confirm(
            missing: true,
            sighting: sighting,
            now: now.addingTimeInterval(161 * 60)
        )
        #expect(
            !reopened.shows && reopened.sighting?.since == now.addingTimeInterval(161 * 60),
            "41 minutes after the last look, at 120"
        )
    }

    @Test func aGapNoLookHasSeenForFortyMinutesStartsOver() {
        let seen = LiveGap.Sighting(since: now, seen: now.addingTimeInterval(30 * 60))
        let within = LiveGap.confirm(
            missing: true,
            sighting: seen,
            now: now.addingTimeInterval(70 * 60)
        )
        #expect(within.shows, "Exactly 40 minutes since the last look: still the same gap")
        let after = now.addingTimeInterval(70 * 60 + 1)
        let over = LiveGap.confirm(missing: true, sighting: seen, now: after)
        #expect(!over.shows && over.sighting == LiveGap.Sighting(since: after, seen: after))
    }

    /// The whole look at a station, minute after minute: 33rd has trains due and the
    /// feed lists only World Trade Center trains.
    @Test func aStationsLooksKeepTheStripThroughTheFortiethMinute() {
        var log: [String: LiveGap.Sighting] = [:]
        var shown: [Int] = []
        for minute in 0...50 {
            let moment = now.addingTimeInterval(Double(minute) * 60)
            let live = [3, 14].map { RealtimeArrival(
                station: .journalSquare,
                headSign: "World Trade Center",
                arrival: moment.addingTimeInterval($0 * 60)
            ) }
            let result = LiveGapLog.look(
                station: .journalSquare,
                targets: [.thirtyThirdStreet, .worldTradeCenter],
                arrivals: live,
                scheduled: { _ in [4, 14].map { moment.addingTimeInterval($0 * 60) } },
                now: moment,
                log: &log
            )
            if result == [.thirtyThirdStreet] { shown.append(minute) }
        }
        #expect(shown == Array(4...50))
        #expect(log[LiveGapLog.key(.journalSquare, .thirtyThirdStreet)]?.since == now)
        #expect(
            log[LiveGapLog.key(.journalSquare, .worldTradeCenter)] == nil,
            "A line with live trains has nothing remembered"
        )
        // A look in which the feed lists nothing at the station infers nothing and forgets nothing.
        let before = log
        #expect(
            LiveGapLog.look(
                station: .journalSquare,
                targets: [.thirtyThirdStreet],
                arrivals: [],
                scheduled: { _ in [] },
                now: now.addingTimeInterval(51 * 60),
                log: &log
            ) == nil
        )
        #expect(log == before)
    }

    @Test func whatWasKeptBeforeIsStillRead() throws {
        // Until 2026-12-05 the file held the first sighting alone, as a bare date.
        let old = try JSONEncoder().encode(["journalSquare>thirtyThirdStreet": now])
        let read = try JSONDecoder().decode([String: LiveGap.Sighting].self, from: old)
        #expect(
            read == ["journalSquare>thirtyThirdStreet": LiveGap.Sighting(since: now, seen: now)]
        )
        let kept = ["a>b": LiveGap.Sighting(since: now, seen: now.addingTimeInterval(600))]
        #expect(
            try JSONDecoder().decode(
                [String: LiveGap.Sighting].self,
                from: JSONEncoder().encode(kept)
            ) == kept
        )
    }
}

@Suite("Where the copy came from, and what it offers")
struct DistributionTests {
    @Test func aTestFlightCopyIsToldByTheStoreItCameFrom() {
        #expect(
            AppInfo.distribution(isDebug: false, isSimulator: false, store: .sandbox) == .testFlight
        )
        #expect(
            AppInfo.distribution(
                isDebug: false,
                isSimulator: false,
                store: .production
            ) == .appStore
        )
        #expect(
            AppInfo.distribution(isDebug: false, isSimulator: false, store: .xcode) == .development
        )
    }

    @Test func aDebugBuildOrASimulatorIsDevelopmentWhateverTheStoreSays() {
        for store in [AppInfo.StoreEnvironment.sandbox, .production, .xcode, nil] {
            #expect(
                AppInfo.distribution(
                    isDebug: true,
                    isSimulator: false,
                    store: store
                ) == .development
            )
            #expect(
                AppInfo.distribution(
                    isDebug: false,
                    isSimulator: true,
                    store: store
                ) == .development
            )
        }
    }

    @Test func untilTheStoreHasAnsweredAReleaseCopyOffersWhatTheAppStoreCopyDoes() {
        let waiting = AppInfo.distribution(isDebug: false, isSimulator: false, store: nil)
        #expect(waiting == .appStore)
        #expect(!AppInfo.showsSupport(in: waiting), "No tip link can flash before the answer")
    }

    @Test func storeKitsEnvironmentsAreReadAsTheyAre() {
        #expect(AppInfo.store(.sandbox) == .sandbox)
        #expect(AppInfo.store(.production) == .production)
        #expect(AppInfo.store(.xcode) == .xcode)
    }

    @Test func tipLinksStayOutOfTheAppStoreCopy() {
        #expect(AppInfo.showsSupport(in: .development) && AppInfo.showsSupport(in: .testFlight))
        #expect(!AppInfo.showsSupport(in: .appStore))
    }

    @MainActor @Test func theTestsRunInASimulatorOrADebugBuild() async {
        #expect(AppInfo.distribution == .development)
        // Asking changes nothing there, and does not reach StoreKit.
        await AppOrigin.shared.load()
        #expect(AppOrigin.shared.distribution == .development)
    }
}

@Suite("The location step after the welcome note")
struct LocationOfferTests {
    @Test func itIsOfferedOnlyWhileUndecided() {
        #expect(Guide.offersLocation(undetermined: true, declined: false))
        #expect(!Guide.offersLocation(undetermined: true, declined: true), "Not now is remembered")
        #expect(
            !Guide.offersLocation(undetermined: false, declined: false),
            "iOS has been asked already"
        )
    }

    @Test func itSaysWhatLocationIsForAndCanBeDeclined() {
        var allowed = false
        let guide = Guide.location { allowed = true }
        #expect(
            guide.confirm == "Allow location" && guide.cancel == "Not now" && !guide.canBeSilenced
        )
        #expect(
            guide.points.contains { $0.contains("Journal Square") } && guide.points.contains { $0.contains("stays on your phone") }
        )
        guide.action()
        #expect(allowed)
    }

    @Test func theWelcomeNoteLeadsOnToIt() {
        var went = false
        Guide.welcome { went = true }.action()
        #expect(went)
    }
}

@Suite("The legend says each mark briefly")
struct LegendTextTests {
    @Test func noBoldNamesAndTheSignInItsTwoWeights() {
        for shape in WidgetShape.allCases {
            let items = WidgetWords.legend(shape)
            #expect(!items.contains { $0.title.lowercased().contains("bold") })
            #expect(items.allSatisfy { $0.subtitle.count <= 60 }, "\(shape) has a long explanation")
            #expect(Set(items.map(\.id)).count == items.count)
        }
        let rectangle = WidgetWords.legend(.rectangle)
        #expect(
            rectangle.first { $0.symbol == WarningSign.small }?.subtitle == "Small issue or short delay"
        )
        #expect(
            rectangle.first { $0.symbol == WarningSign.big }?.subtitle == "Big issue or long delay"
        )
        #expect(
            rectangle.first { $0.id == "legend-arrival" }?.subtitle == "Arrival time at that line's last stop."
        )
        #expect(
            rectangle.first { $0.id == "legend-refresh" }?.subtitle == "Refreshes the times shown."
        )
        // 2026-12-02: the owner took out the first, third, seventh and eighth of the nine.
        // The same day "33rd?", "33rd!" and the triangle's own entry gave way to the two signs.
        #expect(
            rectangle.map(
                \.id
            ) == ["legend-refresh", "legend-small", "legend-big", "legend-arrival"]
        )
        for shape in WidgetShape.allCases {
            let ids = WidgetWords.legend(shape).map(\.id)
            #expect(
                !ids.contains("legend-updated") && !ids.contains("legend-schedule") && !ids.contains("legend-estimate")
                && !ids.contains("legend-suspended") && !ids.contains("legend-nolive")
                && !ids.contains(
                    "legend-short"
                ) && !ids.contains("legend-long") && !ids.contains("legend-alert"),
                "\(shape)"
            )
        }
    }
}
