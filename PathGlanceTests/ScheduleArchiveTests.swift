import Foundation
import Testing
@testable import PathGlance

extension StoredState {
/// The list of schedules in Settings, and what the app says about a learned day.
@MainActor @Suite struct ScheduleArchiveTests {
    @Test func schedulesFiledTwiceByAnOlderBuildBecomeOne() async throws {
        try await StoredState.keepingFiles {
            SharedStore.remove("timetables/index.json")
            // As builds 1 and 2 left them: one schedule under three ids, its trains in
            // three orders, and a different schedule beside them.
            let days = ["2026-11-27 03:00", "2026-11-28 03:00", "2026-11-29 03:00"].map(
                Fixture.date
            )
            var entries: [TimetableArchive.Entry] = []
            for (index, day) in days.enumerated() {
                var copy = Fixture.schedule
                copy.importedAt = day
                if index == 1 { copy.departures = copy.departures.mapValues { $0.reversed() } }
                if index == 2 { copy.departures = copy.departures.mapValues { Array(
                    $0.dropFirst(3) + $0.prefix(3)
                ) } }
                let id = "old\(index)"
                SharedStore.write(copy, to: "timetables/\(id).json")
                entries.append(
                    .init(
                        id: id,
                        label: "Effective November 16, 2026",
                        firstSeen: day,
                        lastSeen: day,
                        departureCount: 1
                    )
                )
            }
            var other = Fixture.schedule
            other.departures[Station.newark.rawValue]?.removeFirst()
            SharedStore.write(other, to: "timetables/other.json")
            entries.append(
                .init(
                    id: "other",
                    label: "Effective October 1, 2026",
                    firstSeen: days[0],
                    lastSeen: days[0],
                    departureCount: 2
                )
            )
            // And one whose file is gone: left alone, not thrown away.
            entries.append(
                .init(
                    id: "missing",
                    label: "Effective June 1, 2026",
                    firstSeen: days[0],
                    lastSeen: days[0],
                    departureCount: 3
                )
            )
            SharedStore.write(entries, to: "timetables/index.json")

            #expect(TimetableArchive.removeDuplicates() == 2)
            let kept = TimetableArchive.entries()
            #expect(kept.count == 3)
            let merged = try #require(kept.first { $0.label == "Effective November 16, 2026" })
            #expect(merged.id == TimetableArchive.fingerprint(of: Fixture.schedule))
            #expect(
                merged.firstSeen == days[0] && merged.lastSeen == days[2],
                "In use from the first day to the last"
            )
            #expect(TimetableArchive.schedule(for: merged) != nil, "It can still be opened")
            #expect(kept.contains { $0.label == "Effective June 1, 2026" })
            #expect(
                SharedStore.read(ScheduleData.self, from: "timetables/old1.json") == nil,
                "The spare copies are gone"
            )

            // Nothing left to fold, and the next download of that schedule adds nothing.
            #expect(TimetableArchive.removeDuplicates() == 0)
            var again = Fixture.schedule
            again.importedAt = Fixture.date("2026-11-30 03:00")
            again.departures = again.departures.mapValues { $0.shuffled() }
            TimetableArchive.record(again)
            #expect(TimetableArchive.entries().count == 3)
            #expect(TimetableArchive.entries().first?.lastSeen == again.importedAt)

            SharedStore.remove("timetables/index.json")
            #expect(TimetableArchive.removeDuplicates() == 0, "An empty list is left empty")
        }
    }

    @Test func aScheduleIsSummedUpLineByLine() throws {
        #expect(ScheduleSummary.clock(5 * 60 + 5) == "5:05 AM")
        #expect(
            ScheduleSummary.clock(12 * 60) == "12:00 PM" && ScheduleSummary.clock(0) == "12:00 AM"
        )
        #expect(
            ScheduleSummary.clock(25 * 60 + 35) == "1:35 AM",
            "A train after midnight belongs to the day before"
        )

        let weekday = try #require(
            ScheduleSummary.line(
                Fixture.schedule,
                from: .journalSquare,
                to: .thirtyThirdStreet,
                day: .weekday
            )
        )
        let list = (Fixture.schedule.departures[Station.journalSquare.rawValue] ?? [])
            .filter { $0.service == DayType.weekday.rawValue && $0.downstream & Station.thirtyThirdStreet.bit != 0 }.map(\.minute).sorted()
        #expect(
            weekday.trains == list.count && weekday.first == list.first && weekday.last == list.last
        )
        #expect(weekday.peakPerHour >= 1 && weekday.peakPerHour <= weekday.trains)
        #expect(weekday.title == "J Sq to 33rd")
        #expect(
            weekday.detail == "\(ScheduleSummary.clock(weekday.first)) to \(ScheduleSummary.clock(weekday.last)) · \(weekday.trains) trains · up to \(weekday.peakPerHour) an hour"
        )
        #expect(
            ScheduleSummary.lines(Fixture.schedule, day: .sunday).map(\.id).count == Set(
                ScheduleSummary.lines(Fixture.schedule, day: .sunday).map(\.id)
            ).count
        )
        #expect(
            ScheduleSummary.line(
                Fixture.schedule,
                from: .journalSquare,
                to: .journalSquare,
                day: .weekday
            ) == nil,
            "No train runs to where it starts"
        )
    }

    @Test func aLearnedDaySaysHowItDifferedFromItsUsualSchedule() throws {
        #expect(
            ScheduleSummary.difference(
                Fixture.schedule,
                from: .journalSquare,
                to: .thirtyThirdStreet,
                ran: .weekday,
                normal: .weekday
            ) == nil
        )
        let weekday = try #require(
            ScheduleSummary.line(
                Fixture.schedule,
                from: .journalSquare,
                to: .thirtyThirdStreet,
                day: .weekday
            )
        )
        let sunday = try #require(
            ScheduleSummary.line(
                Fixture.schedule,
                from: .journalSquare,
                to: .thirtyThirdStreet,
                day: .sunday
            )
        )
        let difference = ScheduleSummary.difference(
            Fixture.schedule,
            from: .journalSquare,
            to: .thirtyThirdStreet,
            ran: .sunday,
            normal: .weekday
        )
        if weekday.trains != sunday.trains {
            #expect(
                difference?.hasPrefix(
                    "J Sq to 33rd: \(sunday.trains) trains, not \(weekday.trains)"
                ) == true
            )
        }
        // A line the usual schedule does not run at all.
        var onlySunday = Fixture.schedule
        onlySunday.departures[Station.journalSquare.rawValue]?.removeAll { $0.service == DayType.weekday.rawValue }
        #expect(
            ScheduleSummary.difference(
                onlySunday,
                from: .journalSquare,
                to: .thirtyThirdStreet,
                ran: .sunday,
                normal: .weekday
            )
            == "J Sq to 33rd: \(sunday.trains) trains, where the Weekday schedule has none"
        )
        #expect(
            ScheduleSummary.difference(
                onlySunday,
                from: .journalSquare,
                to: .thirtyThirdStreet,
                ran: .weekday,
                normal: .sunday
            ) == nil,
            "Nothing ran, nothing to say"
        )

        // Thanksgiving 2026 is a Thursday that ran Sunday's schedule.
        var holiday = DayObservation(ymd: 20261126)
        holiday.samples = 60
        holiday.errorSum = [60 * 6.0, 60 * 5.0, 60 * 0.5]
        #expect(holiday.matched == .sunday)
        #expect(DayTypeText.summary(holiday) == "Ran the Sunday schedule, not the usual Weekday")
        let lines = DayTypeText.details(holiday, schedule: Fixture.schedule)
        #expect(
            lines[0] == "How far live trains were from each schedule, on average: Weekday 6.0 min, Saturday 5.0 min, Sunday 0.5 min. From 60 live arrivals."
        )
        #expect(lines[1] == "Sunday schedule against the usual Weekday:")
        #expect(lines.count > 2)
        #expect(
            DayTypeText.details(holiday, schedule: nil).count == 1,
            "No schedule on the phone to compare"
        )

        var usual = DayObservation(ymd: 20261124)
        usual.samples = 60
        usual.errorSum = [30, 300, 300]
        #expect(DayTypeText.summary(usual) == "Ran the Weekday schedule, as usual")
        #expect(
            DayTypeText.details(usual, schedule: Fixture.schedule).last == "Nothing changed: the Weekday schedule is the usual one for this day."
        )

        var thin = DayObservation(ymd: 20261124)
        thin.samples = 3
        #expect(DayTypeText.summary(thin) == "Not enough live trains seen to tell")
        #expect(
            DayTypeText.details(thin, schedule: Fixture.schedule).last == "At least 40 live arrivals are needed before the app decides."
        )
    }

    @Test func anIssueOpenedFromIssuesKnowsWhetherItIsOnYourLine() {
        func issue(_ title: String, _ message: String) -> PathGlance.Issue {
            PathGlance.Issue(
                id: title,
                kind: .delay,
                title: title,
                updates: [IssueUpdate(
                    id: 1,
                    date: Fixture.date("2026-11-24 07:00"),
                    subject: title,
                    message: message
                )],
                startedAt: Fixture.date("2026-11-24 07:00")
            )
        }
        let line = issue("PATHAlert: Signal Problem", "JSQ-33 delayed.")
        let station = issue("PATHAlert: Elevator", "Elevator out of service at Journal Square.")
        let elsewhere = issue("PATHAlert: Delay", "HOB-WTC delayed.")
        let all: [Station] = [.thirtyThirdStreet, .worldTradeCenter, .newark]
        #expect(IssueMatcher.relevance(of: line, station: .journalSquare, targets: all) == .line)
        #expect(
            IssueMatcher.relevance(of: station, station: .journalSquare, targets: all) == .station
        )
        #expect(IssueMatcher.relevance(of: elsewhere, station: .journalSquare, targets: all) == nil)
        #expect(
            IssueMatcher.relevance(
                of: line,
                station: .journalSquare,
                targets: [.worldTradeCenter]
            ) == nil,
            "Not a line the user rides"
        )
        #expect(IssueMatcher.relevance(of: line, station: .journalSquare, targets: []) == nil)
    }

    @Test func trainsTowardReachesTheWidgetOnSaveLikeEveryOtherChange() {
        StoredState.fresh {
            let model = AppModel()
            #expect(!model.hasUnsavedLook)
            model.roundLine = .worldTradeCenter
            model.inlineLine = .newark
            #expect(model.hasUnsavedLook, "The Save bar shows")
            #expect(
                SharedStore.roundLine == nil && SharedStore.inlineLine == nil,
                "The widgets are untouched"
            )

            model.revertLook()
            #expect(model.roundLine == nil && model.inlineLine == nil && !model.hasUnsavedLook)

            model.roundLine = .worldTradeCenter
            model.inlineLine = .newark
            model.saveLook()
            #expect(SharedStore.roundLine == .worldTradeCenter && SharedStore.inlineLine == .newark)
            #expect(!model.hasUnsavedLook)
            let next = AppModel()
            #expect(
                next.roundLine == .worldTradeCenter && next.inlineLine == .newark && !next.hasUnsavedLook
            )
        }
    }
}
}

/// Words the app shows that a rider, Apple or PATH will read closely.
@MainActor @Suite struct WordingTests {
    @Test func theWelcomeNoteClaimsNoEndorsementToCome() {
        let note = Guide.welcome
        #expect(
            note.points[0] == "This is an independent app. It is not made, endorsed or supported by PATH or the Port Authority."
        )
        #expect(!note.points.joined().contains("(yet)"))
        #expect(
            !note.points.joined().lowercased().contains("timetable"),
            "One word for it: schedule"
        )
        #expect(note.points.contains { $0.contains("published schedule") })
        #expect(AppInfo.disclaimer.contains("Not affiliated with"))
    }

    @Test func theVersionIsReadFromTheAppItself() throws {
        // The test host is the app, so these are the project's own numbers, not placeholders.
        #expect(AppInfo.version != "?" && AppInfo.build != "?")
        #expect(
            AppInfo.version.range(of: #"^\d+\.\d+(\.\d+)?$"#, options: .regularExpression) != nil,
            "Got \(AppInfo.version)"
        )
        #expect(Int(AppInfo.build) != nil, "Got \(AppInfo.build)")
        #expect(AppInfo.versionText == "\(AppInfo.version) (\(AppInfo.build))")
        #expect(AppInfo.versionText(version: "1.2", build: "34") == "1.2 (34)")
        #expect(AppInfo.name == "PathGlance")
    }

    @Test func aReportEmailCarriesWhatAFixNeeds() throws {
        let url = try #require(
            AppInfo.email(
                subject: "PathGlance: wrong time",
                body: "What was wrong:",
                details: ["Schedule: Effective November 16, 2026"]
            )
        )
        let parts = try #require(URLComponents(url: url, resolvingAgainstBaseURL: false))
        #expect(parts.scheme == "mailto" && parts.path == AppInfo.developerEmail)
        let items = Dictionary(
            uniqueKeysWithValues: (parts.queryItems ?? []).map { ($0.name, $0.value ?? "") }
        )
        #expect(items["subject"] == "PathGlance: wrong time")
        let body = try #require(items["body"])
        #expect(body.hasPrefix("What was wrong:"))
        #expect(body.contains("Schedule: Effective November 16, 2026"))
        #expect(body.contains("App: PathGlance \(AppInfo.versionText)") && body.contains("iOS: "))
        #expect(AppInfo.email(subject: "Hello") != nil, "A plain hello needs no details")
        #expect(
            AppInfo.privacyPolicy.absoluteString == "https://samuelfolledo.com/apps/pathglance/privacy.html"
        )
        #expect(
            AppInfo.support.absoluteString == "https://samuelfolledo.com/apps/pathglance/support.html"
        )
        #expect(AppInfo.donations.allSatisfy { $0.url.scheme == "https" })
    }

    @Test func everyPresetAndSizeHasANameOfItsOwn() {
        #expect(
            WidgetPreset.builtIn.map(\.name).count == Set(WidgetPreset.builtIn.map(\.name)).count
        )
        // A preset is not named after a size, and none says "timetable". The preset the
        // owner calls "Large" stands: the largest size is "Extra large" (2026-11-30).
        let sizes = Set(WidgetDensity.allCases.map(\.name))
        #expect(sizes == ["Compact", "Regular", "Extra large"])
        #expect(WidgetPreset.builtIn.first { $0.id == "large" }?.name == "Large")
        #expect(WidgetPreset.builtIn.first { $0.id == "timetable" }?.name == "Schedule")
        #expect(WidgetPreset.builtIn.allSatisfy { !sizes.contains($0.name) })
        #expect(
            WidgetPreset.builtIn.allSatisfy { !(
                $0.name + $0.detail
            ).lowercased().contains("timetable") }
        )
        #expect(IssueKind.allCases.map(\.pluralTitle).last == "Notices")
    }
}

@Suite struct DayWordingTests {
    @Test func aDayIsWrittenShortForAButtonAndInFullForATitle() {
        let day = Fixture.date("2026-11-21 16:12")
        #expect(PathFormat.monthDay(day) == "Nov 21")
        #expect(PathFormat.day(day) == "Sat, Nov 21")
        #expect(PathFormat.dayWithYear(day) == "Sat, Nov 21, 2026")
    }
}
