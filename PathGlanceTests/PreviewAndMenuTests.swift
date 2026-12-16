import CoreLocation
import Foundation
import SwiftUI
import Testing
@testable import PathGlance

// What the Widget tab's previews say and whether a change takes anything away
// (`PreviewFeed`, `PreviewLines`), the archive's words (`DayTypeText`), and the station
// menu and tab bar's decisions (`StationChoice`, `TabBadge`).

@Suite("What a preview says for a look")
struct PreviewLinesTests {
    private let board = SampleBoard.board(style: WidgetStyle())

    @Test func theRectangleReadsItsTopRowThenItsLines() {
        var style = WidgetStyle()
        style.maxTimes = 2
        let lines = PreviewLines.rectangle(
            board: SampleBoard.board(style: style),
            style: style,
            now: SampleBoard.now
        )
        #expect(lines.first == "From \(Station.journalSquare.shortName)  9:16 AM")
        #expect(lines.count == 1 + style.lineCount)
        #expect(
            lines[1] == SampleBoard.board(style: style).lines(perLine: 2)[0].text,
            "As many times as the look asks for"
        )

        style.showsHeader = false
        let bare = PreviewLines.rectangle(
            board: SampleBoard.board(style: style),
            style: style,
            now: SampleBoard.now
        )
        #expect(bare.allSatisfy { !$0.hasPrefix("From ") } && bare.count == style.lineCount)
    }

    @Test func zeroTrainsAskedForStillShowsOne() {
        var style = WidgetStyle()
        style.maxTimes = 0
        let lines = PreviewLines.rectangle(board: board, style: style, now: SampleBoard.now)
        #expect(lines[1] == board.lines(perLine: 1)[0].text)
    }

    @Test func theCircleAndTheLineAreOneLineEachOrNothing() throws {
        let round = try #require(
            RoundFace.make(
                board: board,
                look: RoundLook(),
                line: nil,
                now: SampleBoard.now
            )
        )
        #expect(PreviewLines.round(round) == [round.parts.joined(separator: " · ")])
        #expect(PreviewLines.round(nil).isEmpty)
        let inline = try #require(
            InlineFace.make(
                board: board,
                look: InlineLook(),
                line: nil,
                now: SampleBoard.now
            )
        )
        #expect(PreviewLines.inline(inline) == [inline.candidates[0]], "The fullest line")
        #expect(
            PreviewLines.inline(nil).isEmpty && PreviewLines.inline(
                InlineFace(symbol: nil, candidates: [])
            ).isEmpty
        )
    }

    @Test func theRectangleLosesSomethingWhenARowOrAWordGoes() {
        let two = ["33rd 9:20 9:30", "WTC 9:23 9:33"]
        #expect(
            !PreviewLines.rectangleLoses(
                hadHeader: true,
                hasHeader: true,
                old: two,
                new: two
            )
        )
        #expect(
            PreviewLines.rectangleLoses(
                hadHeader: true,
                hasHeader: false,
                old: two,
                new: two
            ),
            "The top row goes"
        )
        #expect(
            !PreviewLines.rectangleLoses(
                hadHeader: false,
                hasHeader: true,
                old: two,
                new: two
            ),
            "A row that comes takes nothing away"
        )
        #expect(
            PreviewLines.rectangleLoses(
                hadHeader: false,
                hasHeader: false,
                old: two,
                new: ["33rd 9:20", "WTC 9:23 9:33"]
            ),
            "A time goes from a line that stays"
        )
        #expect(
            PreviewLines.rectangleLoses(
                hadHeader: false,
                hasHeader: false,
                old: two,
                new: [two[0]]
            ),
            "A whole line goes"
        )
        #expect(
            !PreviewLines.rectangleLoses(
                hadHeader: false,
                hasHeader: false,
                old: [two[0]],
                new: two
            )
        )
    }

    @Test func theCircleLosesSomethingWhenAPartItDrewIsGone() throws {
        var from = RoundLook()
        from.showsFrom = true
        let with = try #require(
            RoundFace.make(
                board: board,
                look: from,
                line: nil,
                now: SampleBoard.now
            )
        )
        var plain = from
        plain.showsFrom = false
        let without = try #require(
            RoundFace.make(
                board: board,
                look: plain,
                line: nil,
                now: SampleBoard.now
            )
        )
        #expect(with.parts.contains("JSQ") && !without.parts.contains("JSQ"))
        #expect(PreviewLines.roundLoses(old: with, new: without), "The station goes")
        #expect(!PreviewLines.roundLoses(old: with, new: with), "Nothing changed, nothing lost")
        #expect(
            !PreviewLines.roundLoses(
                old: nil,
                new: with
            ) && PreviewLines.roundLoses(old: with, new: nil)
        )
    }

    @Test func theLineLosesSomethingWhenItsFullestFormLosesWords() {
        let long = InlineFace(
            symbol: nil,
            candidates: ["JSQ → 33rd 9:20, 9:30"]
        ), short = InlineFace(symbol: nil, candidates: ["33rd 9:20, 9:30"])
        #expect(PreviewLines.inlineLoses(old: long, new: short))
        #expect(!PreviewLines.inlineLoses(old: short, new: long))
        #expect(!PreviewLines.inlineLoses(old: nil, new: nil))
    }

    @Test func aLineTheOtherLookDoesNotHaveComparesAsNothing() {
        let lines = board.lines(perLine: 2)
        #expect(PreviewLines.text(of: lines, at: 0) == lines[0].text)
        #expect(PreviewLines.text(of: lines, at: lines.count).isEmpty)
    }

    @Test func aChangeBeingShownKnowsItsOtherSideAndItsColor() {
        let a = InlineLook()
        var b = InlineLook()
        b.skipNext = true
        #expect(LookChange<InlineLook>.Phase.idle.other == nil)
        let removing = LookChange<InlineLook>.Phase.removing(next: b).other
        #expect(removing?.look == b && removing?.isRemoval == true)
        let inserting = LookChange<InlineLook>.Phase.inserting(previous: a).other
        #expect(inserting?.look == a && inserting?.isRemoval == false)
        #expect(
            TextDiff.color(isRemoval: true) == TextDiff.removedColor && TextDiff.color(isRemoval: false) == TextDiff.addedColor
        )
        #expect(TextDiff.removedColor != TextDiff.addedColor)
    }
}

extension StoredState {
    @MainActor @Suite("The previews' feed") struct PreviewFeedLinesTests {
        @Test func onTheSampleEveryShapeHasItsLines() {
            StoredState.fresh {
                let model = AppModel()
                let feed = PreviewFeed()
                feed.usesSample = true
                let now = feed.now
                #expect(now == SampleBoard.moment(now), "Counted from a whole minute")
                #expect(
                    feed.board(
                        model: model,
                        station: .hoboken,
                        style: WidgetStyle()
                    ) == SampleBoard.board(style: WidgetStyle(), now: now),
                    "The sample is the same whatever the phone's station"
                )
                let rectangle = feed.lines(
                    model: model,
                    station: .journalSquare,
                    look: WidgetLook()
                )
                #expect(
                    rectangle == PreviewLines.rectangle(
                        board: SampleBoard.board(style: WidgetStyle(), now: now),
                        style: WidgetStyle(),
                        now: now
                    )
                )
                #expect(
                    feed.lines(model: model, station: .journalSquare, look: RoundLook()).count == 1
                )
                #expect(
                    feed.lines(model: model, station: .journalSquare, look: InlineLook()).count == 1
                )
            }
        }

        @Test func onThisPhonesTrainsItDrawsTheScheduleFromTheStation() async throws {
            try await StoredState.keepingFiles {
                try await StoredState.freshAsync {
                    try SharedStore.save(Fixture.schedule)
                    let model = AppModel()
                    let feed = PreviewFeed()
                    let board = feed.board(
                        model: model,
                        station: .journalSquare,
                        style: WidgetStyle()
                    )
                    #expect(board?.station == .journalSquare && board?.rows.isEmpty == false)
                    #expect(
                        feed.lines(
                            model: model,
                            station: .journalSquare,
                            look: WidgetLook()
                        ).first?.hasPrefix("From ") == true
                    )

                    SharedStore.remove("schedule.json")
                    let empty = AppModel()
                    #expect(
                        feed.board(
                            model: empty,
                            station: .journalSquare,
                            style: WidgetStyle()
                        ) == nil
                    )
                    #expect(
                        feed.lines(
                            model: empty,
                            station: .journalSquare,
                            look: WidgetLook()
                        ).isEmpty,
                        "No schedule, nothing to say"
                    )
                    #expect(
                        feed.lines(model: empty, station: .journalSquare, look: RoundLook()).isEmpty
                    )
                }
            }
        }
    }
}

@Suite("The archive's words")
struct ArchiveWordsTests {
    @Test func aLearnedDayIsHeadedWithItsDate() {
        #expect(DayTypeText.title(ymd: 20261126) == "Thu, Nov 26, 2026")
    }

    @Test func onlyADayThatRanAnotherScheduleIsMarked() {
        // Thanksgiving 2026, a Thursday: the live trains were nearest the Sunday schedule.
        let holiday = DayObservation(ymd: 20261126, samples: 100, errorSum: [500, 400, 80])
        #expect(holiday.matched == .sunday && DayTypeText.isUnusual(holiday))
        let usual = DayObservation(ymd: 20261124, samples: 100, errorSum: [80, 400, 500])
        #expect(usual.matched == .weekday && !DayTypeText.isUnusual(usual))
        #expect(
            !DayTypeText.isUnusual(DayObservation(ymd: 20261126)),
            "Too few trains seen to tell is not unusual"
        )
    }

    @Test func aRowThatOpensInPlaceClosesOnASecondTap() {
        #expect(DayTypeText.toggled(20261126, opened: nil) == 20261126)
        #expect(
            DayTypeText.toggled(20261126, opened: 20261124) == 20261126,
            "Another row was open: this one takes its place"
        )
        #expect(DayTypeText.toggled(20261126, opened: 20261126) == nil)
    }

    @Test func aKeptScheduleSaysWhenItWasInUseAndHowBigItIs() {
        let entry = TimetableArchive.Entry(
            id: "x",
            label: "Effective November 16, 2026",
            firstSeen: Fixture.date("2026-11-21 09:00"),
            lastSeen: Fixture.date("2026-12-04 09:00"),
            departureCount: 12_345
        )
        #expect(entry.useText == "In use Sat, Nov 21, 2026 – Fri, Dec 4, 2026")
        #expect(entry.departuresText == "12345 station departures a week")
    }
}

@Suite("The station menu and the tab bar")
struct StationChoiceTests {
    @Test(
        arguments: [(CLAuthorizationStatus.authorizedAlways, StationChoice.Nearest.follow, "Always from"), (.authorizedWhenInUse, .follow, "Always from"),
                    (.notDetermined, .ask, "From"), (.denied, .openSettings, "From"), (.restricted, .none, "From")]
        as [(CLAuthorizationStatus, StationChoice.Nearest, String)]
    )
    func theNearestSectionDependsOnLocationAccess(
        status: CLAuthorizationStatus,
        section: StationChoice.Nearest,
        title: String
    ) {
        #expect(StationChoice.nearest(status) == section)
        #expect(StationChoice.listTitle(status) == title)
        #expect(StationChoice.hasLocation(status) == (section == .follow))
    }

    @Test func theStationFollowsThePhoneOnlyWithNothingPickedOrVisited() {
        #expect(StationChoice.followsNearest(manual: nil, visiting: nil))
        #expect(!StationChoice.followsNearest(manual: .hoboken, visiting: nil))
        #expect(
            !StationChoice.followsNearest(manual: nil, visiting: .hoboken),
            "A widget's line was tapped at another station"
        )
    }

    @Test func changingTheStationSaysHowLongItStays() {
        var changed = false
        let picked = StationChoice.guide(.hoboken) { changed = true }
        #expect(
            picked.id == "change-station" && picked.title == "Start from Hoboken?" && picked.confirm == "Change"
        )
        #expect(
            picked.points[0] == "The Trains tab and the lock screen widgets will show trains from Hoboken."
        )
        #expect(
            picked.points == ["The Trains tab and the lock screen widgets will show trains from Hoboken.", "It stays on this station until you choose another."],
            "The guide is raised only without location, so it names no \"Nearest to you\""
        )
        picked.action()
        #expect(changed)
        let nearest = StationChoice.guide(nil) {}
        #expect(
            nearest.title == "Start from the nearest station?" && nearest.points[1] == "The station follows your location from now on."
        )
    }

    @Test func theStarSaysWhatATapWillDo() {
        #expect(
            StationChoice.star(
                .newport,
                isFavorite: false
            ) == ("star", "Add Newport to favorite stops")
        )
        #expect(
            StationChoice.star(
                .newport,
                isFavorite: true
            ) == ("star.fill", "Remove Newport from favorite stops")
        )
    }

    @Test func theStationButtonBringsTrainsForwardOnlyWhenItsMenuOpensOverAnotherTab() {
        #expect(StationChoice.bringsTrainsForward(tab: .issues, isShowing: false))
        #expect(!StationChoice.bringsTrainsForward(tab: .trains, isShowing: false))
        #expect(
            !StationChoice.bringsTrainsForward(tab: .widget, isShowing: true),
            "Closing the menu changes no tab"
        )
        #expect(StationChoice.buttonLabel(.journalSquare) == "From Journal Square. Change station")
    }

    @Test func aThreeLetterBadgeIsSetSmallerToKeepToItsCircle() {
        #expect(StationChoice.badgeFontSize("33") == 17 && StationChoice.badgeFontSize("JSQ") == 14)
        #expect(
            Station.allCases.allSatisfy { !$0.badge.isEmpty && $0.badge.count <= 3 },
            "No badge is longer than the smaller size was chosen for"
        )
    }

    @Test func onlyTheIssuesTabCountsAndSaysSo() {
        #expect(
            TabBadge.count(tab: .issues, issues: 3) == 3 && TabBadge.count(tab: .trains, issues: 3) == 0 && TabBadge.count(tab: .widget, issues: 3) == 0
        )
        #expect(
            TabBadge.label(title: "Issues", count: 3) == "Issues, 3 open" && TabBadge.label(title: "Issues", count: 0) == "Issues"
        )
    }
}
