import CoreLocation
import Foundation
import Testing
@testable import PathGlance

// What the widget extension, the Widget tab and the Settings sheet decide, away from
// their views: a timeline's frames and what the widgets take from each
// (`WidgetTimeline`), a tap's link, the Rectangle's spoken header, a row dragged by its
// handle (`ReorderDrag`), `SettingsText` and `WidgetWords`.

@Suite("What each widget draws through its timeline")
struct WidgetFrameTests {
    private let now = Fixture.date("2026-11-24 07:58")

    private func plan() -> BoardPlan {
        BoardPlan(
            station: .journalSquare,
            targets: [.thirtyThirdStreet, .worldTradeCenter],
            schedule: Fixture.schedule,
            now: now
        )
    }

    @Test func thereIsAFrameForEveryMomentAndOnlyTheLastHasNoBoard() {
        let plan = plan()
        let moments = WidgetTimeline.moments(plan: plan, now: now, everyMinute: true)
        let frames = WidgetTimeline.frames(plan: plan, now: now, everyMinute: true)
        #expect(frames.map(\.date) == moments.map(\.date))
        #expect(
            frames.map(
                \.isStale
            ) == moments.map(\.isStale) && frames.map(\.isLast) == moments.map(\.isLast)
        )
        #expect(frames.last?.board == nil && frames.dropLast().allSatisfy { $0.board != nil })
        #expect(
            frames.first?.board == plan.board(at: now),
            "The first frame is the plan as it stands now"
        )
    }

    @Test func aFramePastTheHorizonIsDrawnAsAnEstimate() throws {
        let frames = WidgetTimeline.frames(plan: plan(), now: now, everyMinute: false)
        let fresh = try #require(frames.first)
        let stale = try #require(frames.first { $0.isStale && !$0.isLast })
        #expect(fresh.board?.isEstimate == false && stale.board?.isEstimate == true)
        #expect(stale.date >= now.addingTimeInterval(WidgetTimeline.horizon))
    }

    @Test func theHeadersTimeIsWhenLiveTimesWereReadOrWhenItWasDrawn() {
        let read = now.addingTimeInterval(-40)
        #expect(WidgetTimeline.shownAt(usesRealtime: true, liveAt: read, now: now) == read)
        #expect(
            WidgetTimeline.shownAt(usesRealtime: true, liveAt: nil, now: now) == nil,
            "Live times wanted and not read: the header says Schedule"
        )
        #expect(
            WidgetTimeline.shownAt(usesRealtime: false, liveAt: read, now: now) == now,
            "With live times off, when the widget was drawn"
        )
    }

    @Test func aStaleFrameHasNoUpdatedTimeAndTheLastOneKeepsIt() {
        let fresh = WidgetTimeline.Frame(date: now, board: nil)
        let stale = WidgetTimeline.Frame(date: now, board: nil, isStale: true)
        let last = WidgetTimeline.Frame(
            date: now,
            board: nil,
            isStale: true,
            isLast: true
        )
        #expect(WidgetTimeline.fetchedAt(fresh, shownAt: now) == now)
        #expect(WidgetTimeline.fetchedAt(stale, shownAt: now) == nil)
        #expect(WidgetTimeline.fetchedAt(last, shownAt: now) == now, "It only says to open the app")
        #expect(WidgetTimeline.fetchedAt(fresh, shownAt: nil) == nil)
    }

    @Test func withNoScheduleTheWidgetLooksAgainInHalfAnHour() {
        #expect(WidgetTimeline.retryDate(from: now).timeIntervalSince(now) == 30 * 60)
    }

    @Test func theInlineLookGoneStaleWritesClockTimes() {
        var counting = InlineLook()
        counting.showsMinutes = true
        counting.showArrival = true
        #expect(
            !counting.stale.showsMinutes && !counting.stale.showArrival,
            "An arrival that waited for clock times does not appear because the entry is old"
        )
        var clock = InlineLook()
        clock.showsMinutes = false
        clock.showArrival = true
        #expect(clock.stale == clock, "A look on clock times is already what a stale one draws")
        var other = counting
        other.skipNext = true
        other.showsFrom = false
        #expect(other.stale.skipNext && !other.stale.showsFrom, "Nothing else changes")
    }

    @Test func aTapOpensTheLineFollowedOrTheBoardsFirst() {
        let board = plan().board(at: now)
        #expect(board.rows.map(\.target) == [.thirtyThirdStreet, .worldTradeCenter])
        #expect(
            AppLink.line(board: board, following: .worldTradeCenter) == AppLink.line(
                from: .journalSquare,
                to: .worldTradeCenter
            )
        )
        #expect(
            AppLink.line(board: board, following: nil) == AppLink.line(
                from: .journalSquare,
                to: .thirtyThirdStreet
            )
        )
        #expect(
            AppLink.line(board: board, following: .hoboken) == AppLink.line(
                from: .journalSquare,
                to: .thirtyThirdStreet
            ),
            "A line this station does not have falls back to the first"
        )
        #expect(AppLink.line(board: nil, following: .worldTradeCenter) == nil)
        #expect(
            AppLink.line(board: Board(station: .journalSquare, rows: []), following: nil) == nil
        )
    }

    @Test func theRectanglesTopRowSaysWhatItShowsAndThatItRefreshes() {
        let read = Fixture.date("2026-11-24 07:57")
        #expect(
            BoardHeader.spoken(
                station: .journalSquare,
                fetchedAt: read,
                sign: .none
            ) == "Trains from Journal Square, updated 7:57 AM. Refresh."
        )
        #expect(
            BoardHeader.spoken(
                station: .journalSquare,
                fetchedAt: nil,
                sign: .none
            ) == "Trains from Journal Square, from the schedule. Refresh."
        )
        #expect(
            BoardHeader.spoken(station: .hoboken, fetchedAt: nil, sign: .major)
            == "Trains from Hoboken, from the schedule, big issue or long delay at this station. Refresh."
        )
    }
}

@Suite("A row dragged by its handle")
struct ReorderDragTests {
    private let order = ["a", "b", "c", "d"]

    @Test(
        arguments: [(0, 0.0, 0), (0, 23.0, 0), (0, 25.0, 1), (0, 96.0, 2), (0, 900.0, 3), (2, -48.0, 1), (2, -900.0, 0), (3, 48.0, 3)] as [(Int, CGFloat, Int)]
    )
    func theRowGoesAPlaceForEveryRowsHeightAndStaysInTheList(
        start: Int,
        translation: CGFloat,
        wanted: Int
    ) {
        #expect(
            ReorderDrag.wanted(
                start: start,
                translation: translation,
                rowHeight: 48,
                count: 4
            ) == wanted
        )
    }

    @Test func theOrderFollowsTheRowUpOrDown() {
        #expect(ReorderDrag.moved(order, "a", to: 2) == ["b", "c", "a", "d"])
        #expect(ReorderDrag.moved(order, "d", to: 0) == ["d", "a", "b", "c"])
        #expect(
            ReorderDrag.moved(order, "b", to: 1) == nil,
            "Where it already is: nothing to animate"
        )
        #expect(ReorderDrag.moved(order, "z", to: 1) == nil)
        #expect(ReorderDrag.moved(order, "a", to: 9) == nil)
    }

    @Test func theRowIsDrawnUnderTheFingerHoweverFarTheLayoutHasMovedIt() {
        // Dragged 60 points from place 0, the layout has already moved it one row of 48.
        #expect(
            ReorderDrag.offset(
                translation: 60,
                index: 1,
                start: 0,
                rowHeight: 48
            ) == 12
        )
        #expect(
            ReorderDrag.offset(
                translation: 60,
                index: 0,
                start: 0,
                rowHeight: 48
            ) == 60
        )
        #expect(
            ReorderDrag.offset(
                translation: -60,
                index: 1,
                start: 2,
                rowHeight: 48
            ) == -12
        )
    }

    @Test func moveUpAndMoveDownSwapWithTheNeighbour() {
        #expect(ReorderDrag.stepped(order, "b", by: -1) == ["b", "a", "c", "d"])
        #expect(ReorderDrag.stepped(order, "b", by: 1) == ["a", "c", "b", "d"])
        #expect(
            ReorderDrag.stepped(
                order,
                "a",
                by: -1
            ) == nil && ReorderDrag.stepped(order, "d", by: 1) == nil,
            "Nothing past the ends"
        )
        #expect(ReorderDrag.stepped(order, "z", by: 1) == nil)
    }
}

@Suite("What the Settings sheet says")
struct SettingsTextTests {
    @Test func theHeaderCardOffersApplesThenCustomAndSaysTheSliderIsForCustom() {
        #expect(
            SettingsText.headerCardTitle == "Header",
            "Named for the header, effect and blur both (2026-12-13)"
        )
        #expect(SettingsText.headerEffects == [.system, .custom])
        #expect(
            SettingsText.headerEffects.map(SettingsText.headerEffectName) == ["Apple's", "Custom"]
        )
        #expect(
            SettingsText.headerEffectDetail(
                .system
            ) == "Apple's soft edge. The slider is for Custom."
        )
        #expect(
            SettingsText.headerEffectDetail(.custom) == "The app's own fade, set by the slider."
        )
        #expect(
            SettingsText.headerEffectTips(.system).contains("no strength") && SettingsText.headerEffectTips(.custom).contains("slider")
        )
        #expect(
            SettingsText.headerCardValue(effect: .custom, softness: 0.75) == "75% of Apple's",
            "Custom: the share of Apple's"
        )
        #expect(SettingsText.headerCardValue(effect: .custom, softness: 1) == "100% of Apple's")
        #expect(SettingsText.headerCardValue(effect: .custom, softness: 1.1) == "110% of Apple's")
        #expect(
            SettingsText.headerCardValue(effect: .system, softness: 0.3) == "Apple's",
            "Apple's: no strength to show"
        )
        #expect(
            SettingsText.headerSliderTitle == "Header blur" && SettingsText.headerSliderMark == "Middle stop: Apple's look"
        )
        #expect(
            SettingsText.headerSliderTips.count == 2 && SettingsText.headerSliderTips[1].contains(
                "75% of Apple's"
            )
        )
        #expect(SettingsText.headerSliderTips[1].contains("most at the top"))
    }

    @Test func theStationRowSaysWhereTheStationComesFrom() {
        func detail(nearest: String? = nil, far: Bool = false, manual: Bool = false) -> String {
            SettingsText.stationDetail(
                nearest: nearest,
                isFarFromPath: far,
                isManual: manual,
                shown: "Journal Square"
            )
        }
        #expect(detail() == "The default station. Allow location to follow the nearest.")
        #expect(detail(nearest: "Newport") == "Follows your location. Nearest now: Newport")
        #expect(detail(manual: true) == "Chosen by you.")
        #expect(detail(nearest: "Newport", manual: true) == "Chosen by you. Nearest: Newport")
        #expect(
            detail(
                nearest: "Newark",
                far: true
            ) == "You are far from PATH. Showing Journal Square.",
            "Too far for nearest to mean anything"
        )
        #expect(
            detail(
                nearest: "Newark",
                far: true,
                manual: true
            ) == "Chosen by you. You are far from PATH."
        )
    }

    @Test(
        arguments: [(CLAuthorizationStatus.notDetermined, true, "Not asked yet. Tap to allow.", "Not asked"),
        (.restricted, false, "Restricted on this phone.", "Restricted"),
        (.denied, true, "Off. Tap to turn it on in Settings.", "Denied"),
        (.authorizedWhenInUse, true, "While using the app. Tap to allow Always, so the widgets follow you.", "While using"),
        (.authorizedAlways, false, "Always allowed.", "Always")] as [(CLAuthorizationStatus, Bool, String, String)]
    )
    func theLocationRowSaysWhereAccessStands(
        status: CLAuthorizationStatus,
        canAsk: Bool,
        detail: String,
        name: String
    ) {
        #expect(SettingsText.canAskForLocation(status) == canAsk)
        #expect(SettingsText.locationDetail(status) == detail)
        #expect(SettingsText.accessName(status) == name)
    }

    @Test func iosIsAskedOncePerStepAndThenItIsTheSettingsApp() {
        #expect(SettingsText.locationStep(.notDetermined, askedForAlways: false) == .request)
        #expect(
            SettingsText.locationStep(.authorizedWhenInUse, askedForAlways: false) == .requestAlways
        )
        #expect(
            SettingsText.locationStep(.authorizedWhenInUse, askedForAlways: true) == .openSettings,
            "iOS shows the Always question once"
        )
        #expect(SettingsText.locationStep(.denied, askedForAlways: false) == .openSettings)
        #expect(SettingsText.locationStep(.authorizedAlways, askedForAlways: true) == .nothing)
        #expect(SettingsText.locationStep(.restricted, askedForAlways: false) == .nothing)
    }

    @Test func mutedKindsAreListedInTheAppsOrder() {
        #expect(SettingsText.mutedDetail([]) == "None. Every kind counts.")
        #expect(
            SettingsText.mutedDetail(
                [.elevator, .delay]
            ) == "Delays, Elevator and escalator notices"
        )
    }

    @Test func theLinesShownAreListedInYourOrder() {
        let order: [Station] = [.worldTradeCenter, .thirtyThirdStreet, .hoboken]
        #expect(
            SettingsText.linesDetail(order: order, hidden: [.thirtyThirdStreet])
            == "\(Station.worldTradeCenter.shortName), \(Station.hoboken.shortName)"
        )
        #expect(SettingsText.linesDetail(order: order, hidden: Set(order)) == "None")
    }

    @Test func aProblemReportSaysWhatAFixUsuallyNeeds() {
        #expect(
            SettingsText.reportDetails(
                station: "Newport",
                isNearest: true,
                status: .authorizedAlways,
                feedVersion: "Effective November 16, 2026"
            )
            == ["Station: Newport (nearest)", "Location access: Always", "Schedule: Effective November 16, 2026"]
        )
        #expect(
            SettingsText.reportDetails(
                station: "Newport",
                isNearest: false,
                status: .denied,
                feedVersion: nil
            )
            == ["Station: Newport", "Location access: Denied", "Schedule: none"]
        )
    }

    @Test func hidingALineIsExplainedAndHidesOnConfirm() {
        var hidden = false
        let guide = SettingsText.hideLineGuide(.hoboken) { hidden = true }
        #expect(
            guide.id == "hide-line" && guide.title == "Hide trains to Hoboken?" && guide.confirm == "Hide" && guide.points.count == 3
        )
        #expect(guide.canBeSilenced && guide.cancel != nil)
        guide.action()
        #expect(hidden)
    }

    @Test func holdingAMutedKindExplainsWhatMutingItHides() {
        #expect(SettingsText.muteTips(.delay).title == "Mute delays")
        #expect(
            SettingsText.muteTips(.delay).tips.count == 2 && SettingsText.muteTips(.delay).tips[1].contains("late trains")
        )
        #expect(SettingsText.muteTips(.plannedWork).tips[1] == "Elevator notices start out muted.")
    }
}

@Suite("What the Widget tab says")
struct WidgetWordsTests {
    @Test func anEditedPresetSaysSoUnderItsCard() {
        #expect(WidgetWords.presetName("Packed", isEdited: false) == ("Packed", "Packed"))
        #expect(
            WidgetWords.presetName(
                "Packed",
                isEdited: true
            ) == ("Packed · Edited", "Packed, edited")
        )
    }

    @Test func aPresetsCardIsMarkedViewedUnsavedOrEdited() {
        typealias Mark = WidgetWords.PresetMark
        func mark(
            viewed: Bool,
            edited: Bool,
            unsaved: Bool,
            _ style: WidgetWords.UnsavedStyle = .dashedOutline
        ) -> Mark {
            WidgetWords.presetMark(
                "Packed",
                isViewed: viewed,
                isEdited: edited,
                isUnsaved: unsaved,
                style: style
            )
        }
        #expect(
            mark(viewed: false, edited: false, unsaved: false) == Mark(
                outline: .none,
                showsDot: false,
                text: "Packed",
                spoken: "Packed"
            )
        )
        #expect(
            mark(viewed: true, edited: true, unsaved: false) == Mark(
                outline: .viewed,
                showsDot: false,
                text: "Packed · Edited",
                spoken: "Packed, edited"
            )
        )
        #expect(
            mark(viewed: true, edited: true, unsaved: true).outline == .viewed,
            "The viewed card never carries the unsaved mark: Cancel and Save say it"
        )
        #expect(
            mark(viewed: false, edited: true, unsaved: true) == Mark(
                outline: .dashed,
                showsDot: false,
                text: "Packed · Unsaved",
                spoken: "Packed, unsaved changes"
            ),
            "Unsaved stands in place of Edited"
        )
        #expect(mark(viewed: false, edited: true, unsaved: false).text == "Packed · Edited")
        #expect(
            mark(
                viewed: false,
                edited: false,
                unsaved: true,
                .colouredOutline
            ).outline == .coloured
        )
        #expect(
            mark(
                viewed: false,
                edited: false,
                unsaved: true,
                .dot
            ) == Mark(
                outline: .none,
                showsDot: true,
                text: "Packed · Unsaved",
                spoken: "Packed, unsaved changes"
            )
        )
        #expect(WidgetWords.unsavedStyle == .dashedOutline)
        #expect(
            WidgetWords.unsavedTip().hasPrefix("A dashed outline and Unsaved") && WidgetWords.unsavedTip(style: .dot).hasPrefix("A dot")
            && WidgetWords.unsavedTip(style: .colouredOutline).hasPrefix("A purple outline")
        )
    }

    @Test func eachShapesRestoreButtonHasItsOwnName() {
        #expect(
            WidgetShape.allCases.map(WidgetWords.restoreIdentifier) == ["restorePreset", "restoreRoundPreset", "restoreInlinePreset"]
        )
    }

    @Test func hidingTheStationRowIsExplainedFirst() {
        var hidden = false
        let guide = WidgetWords.hideHeaderGuide { hidden = true }
        #expect(
            guide.id == "hide-widget-header" && guide.confirm == "Hide" && guide.points.count == 4
        )
        #expect(
            guide.points[2].contains("refresh"),
            "The refresh tap goes with the row: it has to say so"
        )
        guide.action()
        #expect(hidden)
    }

    @Test func everyRoundSizeSaysWhatItMeansInTheCircle() {
        let details = WidgetDensity.allCases.map(WidgetWords.roundSizeDetail)
        #expect(
            Set(details).count == WidgetDensity.allCases.count && details.allSatisfy { !$0.isEmpty }
        )
        #expect(WidgetWords.roundSizeDetail(.regular) == "The usual size")
    }

    @Test func theRoundWidgetTakesTheRectanglesFontUntilOneOfItsOwnIsChosen() {
        var look = RoundLook()
        look.usesRectangleFont = true
        look.usesRectangleSize = true
        #expect(
            WidgetWords.sourceValue(usesRectangle: true, own: look.font.name) == "Same as Rectangle"
        )
        #expect(
            !look.owns(look.font) && !look.owns(look.density),
            "While it follows the Rectangle none of its own is ticked"
        )
        let font = WidgetFontStyle.allCases.last!, density = WidgetDensity.large
        look.choose(font)
        #expect(
            look.owns(font) && !look.usesRectangleFont && look.usesRectangleSize,
            "Choosing one of its own is choosing its own"
        )
        look.choose(density)
        #expect(look.owns(density) && !look.usesRectangleSize)
        #expect(WidgetWords.sourceValue(usesRectangle: false, own: font.name) == font.name)
    }

    @Test func lineFormatNamesTheLineFollowed() {
        #expect(
            WidgetWords.lineValue(
                "One line",
                following: .worldTradeCenter
            ) == "One line, World Trade Center"
        )
        #expect(WidgetWords.lineValue("Two lines", following: nil) == "Two lines, first preferred")
    }

    @Test func aPageBringsOnlyItsOwnCountRowsIntoViewOnceTheKeypadsHeightIsKnown() {
        #expect(WidgetWords.countRows(.rectangle) == ["maxTimesStepper", "linesStepper"])
        #expect(WidgetWords.countRows(.round) == ["roundMaxTrains", "roundLines"])
        #expect(WidgetWords.countRows(.inline) == ["inlineMaxTrains", "inlineLines"])
        #expect(
            Set(WidgetShape.allCases.flatMap(WidgetWords.countRows)).count == 6,
            "No row is on two pages"
        )
        // The tab bar and the home indicator are no keypad; a keypad with the bar's room is.
        #expect(!WidgetWords.keypadIsUp(bottomInset: 0) && !WidgetWords.keypadIsUp(bottomInset: 96))
        #expect(
            WidgetWords.keypadIsUp(bottomInset: 291) && WidgetWords.keypadIsUp(
                bottomInset: 216 + 62
            )
        )
    }

    @Test func aCountsExplanationSaysWhatKeepsAndWhatPutsBack() {
        #expect(
            WidgetWords.typingTip == "Tap the number to type it. The preview changes at once; the widget changes when you tap Save. Cancel puts back the saved number."
        )
    }

    @Test func theLinesStepperShowsANumberItOffers() {
        var style = WidgetStyle()
        style.lines = 0
        #expect(style.linesSet == 1)
        style.lines = 9
        #expect(style.linesSet == WidgetStyle.mostLines)
        style.lines = 2
        #expect(style.linesSet == 2)
    }

    @Test func theInlineStationHasTwoLinesUnlessTheTwoLineFormCouldNotBeMade() {
        #expect(
            WidgetWords.inlineStationLines(leading: nil, showsTwoLines: true) == 2,
            "No face yet: nothing says otherwise"
        )
        #expect(WidgetWords.inlineStationLines(leading: 1, showsTwoLines: true) == 2)
        #expect(
            WidgetWords.inlineStationLines(leading: 0, showsTwoLines: true) == 1,
            "Two were asked for and only one line had trains"
        )
        #expect(WidgetWords.inlineStationLines(leading: 0, showsTwoLines: false) == 2)
    }

    @Test func anOptionsExplanationComparesItOffWithItOn() {
        let looks = WidgetWords.pair(InlineLook()) { look, isOn in look.skipNext = isOn }
        #expect(!looks.off.skipNext && looks.on.skipNext)
        var on = InlineLook()
        on.skipNext = true
        #expect(looks.on == on, "Nothing else differs")
    }

    @Test func theInlinePreviewDrawsBothLinesOnlyWhenTheyFitAfterTheDate() {
        let date = Fixture.date("2026-11-29 09:00")
        #expect(InlineRoom.datePrefix(date) == "Sun 29")
        let short = InlineFace(
            symbol: nil,
            candidates: ["33rd 4m · WTC 7m", "33rd 4, 14 min", "33rd 4 min"],
            leading: 1
        )
        #expect(InlineRoom.showsBothLines(short, date: date))
        #expect(
            InlineRoom.fittedTrains(short, date: date) == nil,
            "The two-line form is not a count of trains"
        )
        let long = InlineFace(
            symbol: nil,
            candidates: [String(repeating: "W", count: 60), "33rd 4 min"],
            leading: 1
        )
        #expect(!InlineRoom.showsBothLines(long, date: date))
        #expect(InlineRoom.fittedTrains(long, date: date) == 1)
        #expect(
            !InlineRoom.showsBothLines(
                InlineFace(symbol: nil, candidates: ["33rd 4 min"]),
                date: date
            ),
            "No two-line form was made"
        )
        #expect(!InlineRoom.showsBothLines(nil, date: date))
    }
}
