import CoreGraphics
import Foundation
import Testing
@testable import PathGlance

// The loading screen (the owner's pick E, 2026-12-08): when it shows, what it says, where
// its name sits, and how its train makes its one trip (quick when loading is quick, waiting
// at the right edge when it is slow) and is drawn.

@Suite("When the loading screen shows")
struct FirstLoadTests {
    @Test func onlyWithoutAUsableScheduleUntilTheFirstTryEnds() {
        #expect(
            FirstLoad.shows(usable: false, firstTryFinished: false),
            "Nothing usable, download running"
        )
        #expect(
            !FirstLoad.shows(usable: false, firstTryFinished: true),
            "The first try failed: the app shows itself"
        )
        #expect(
            !FirstLoad.shows(usable: true, firstTryFinished: false),
            "A usable schedule on the phone: never"
        )
        #expect(!FirstLoad.shows(usable: true, firstTryFinished: true))
        #expect(
            FirstLoad.shows(usable: true, firstTryFinished: true, forced: true),
            "-showLoadingScreen keeps it"
        )
    }

    @Test func aScheduleIsUsableForThreeDaysFromItsCheck() {
        let now = Fixture.date("2026-11-24 08:00")
        var schedule = Fixture.schedule
        #expect(!FirstLoad.isUsable(nil, now: now), "A fresh install")
        schedule.importedAt = now.addingTimeInterval(-25 * 60 * 60)
        #expect(
            FirstLoad.isUsable(schedule, now: now),
            "A day old: due a download, but shown at once"
        )
        schedule.importedAt = now.addingTimeInterval(-AppModel.oldSchedule)
        #expect(FirstLoad.isUsable(schedule, now: now), "Three days to the second: still usable")
        schedule.importedAt = now.addingTimeInterval(-AppModel.oldSchedule - 1)
        #expect(
            !FirstLoad.isUsable(schedule, now: now),
            "Past three days: the loading screen waits for a new one"
        )
        schedule.importedAt = now.addingTimeInterval(7 * 24 * 60 * 60)
        #expect(!FirstLoad.isUsable(schedule, now: now), "Dated a week ahead of the clock: old")
        schedule.importedAt = now
        schedule.travel = nil
        #expect(!FirstLoad.isUsable(schedule, now: now), "From an older build, without ride times")
    }

    @Test func anOldScheduleIsHiddenEightSecondsAtTheMost() {
        #expect(FirstLoad.longestWaitWithOldSchedule == 8)
    }

    @Test func itsWordsAreTheOwners() {
        #expect(FirstLoad.headline == "Waiting to hear from PATH.")
        #expect(
            FirstLoad.detail == "Independent app, not affiliated with PATH or the Port Authority of NY & NJ."
        )
        #expect(FirstLoad.forceKey == "showLoadingScreen")
        #expect(FirstLoad.credit == LoadingCredit(lead: "Developed by", name: "Samuel Folledo"))
    }

    @Test func theLaunchArgumentKeepsItOrEndsItAfterSomeSeconds() throws {
        let defaults = try #require(UserDefaults(suiteName: "FirstLoadTests"))
        defer { defaults.removePersistentDomain(forName: "FirstLoadTests") }
        #expect(!FirstLoad.isForced(defaults) && FirstLoad.forcedSeconds(defaults) == nil)
        defaults.set("YES", forKey: FirstLoad.forceKey)
        #expect(
            FirstLoad.isForced(defaults) && FirstLoad.forcedSeconds(defaults) == nil,
            "YES: for good"
        )
        defaults.set("3", forKey: FirstLoad.forceKey)
        #expect(
            FirstLoad.isForced(defaults) && FirstLoad.forcedSeconds(defaults) == 3,
            "3: the wait ends after 3 s"
        )
    }

    @Test func itDrawsTheTabBarsTabs() {
        #expect(AppTabBar.items.map(\.title) == ["Trains", "Issues", "Widget"])
        #expect(
            AppTabBar.items.map(\.symbol) == ["tram.fill", "exclamationmark.triangle.fill", "rectangle.on.rectangle"]
        )
    }
}

@Suite("Where the loading screen puts its name")
struct LoadingLayoutTests {
    @Test func everyWordIsThreeQuartersLargerThanItsTextStyle() {
        #expect(LoadingLayout.textScale == 1.75)
        #expect(LoadingLayout.titleSize == 59.5, "Large title, 34")
        #expect(
            LoadingLayout.creditLeadSize == 21 && LoadingLayout.creditNameSize == 26.25,
            "Credit: caption 12 over subheadline 15"
        )
        #expect(LoadingLayout.headlineSize == 29.75, "Headline, 17")
        #expect(LoadingLayout.detailSize == 26.25, "Subheadline, 15")
        #expect(LoadingLayout.tabTitleSize == 21, "Tab name, 12")
        #expect(
            LoadingLayout.tabSymbolSize == 38.5 && LoadingLayout.tabSymbolHeight == 49,
            "Tab symbol, 22 in 28"
        )
    }

    @Test func onAPhoneOnItsSideTheWordsAreTheirTextStylesOwnSize() {
        #expect(LoadingLayout.sizeFactor(height: 874) == 1, "iPhone 17 Pro upright: 75% larger")
        #expect(LoadingLayout.sizeFactor(height: 568) == 1, "The smallest iPhone upright")
        #expect(
            LoadingLayout.sizeFactor(height: 402) == 1 / 1.75,
            "On its side: the large title back to 34"
        )
        #expect(abs(LoadingLayout.titleSize * LoadingLayout.sizeFactor(height: 402) - 34) < 0.001)
    }

    @Test func aFifthOfTheWayDownButClearOfTheStatusBar() {
        #expect(
            LoadingLayout.titleTop(height: 874, topInset: 62) == 874 * 0.2,
            "iPhone 17 Pro: 174.8, well below the status bar"
        )
        #expect(
            LoadingLayout.titleTop(height: 300, topInset: 62) == 86,
            "A short screen (on its side): never under the status bar"
        )
        #expect(LoadingLayout.titleTop(height: 0, topInset: 0) == 24)
    }

    @Test func theTrainIsTheDesignsShareOfTheTrack() {
        let size = LoadingLayout.trainSize(trackWidth: 402, cars: 5)
        #expect(abs(size.width - 402 * 96 / 176) < 0.001)
        #expect(
            abs(size.width / size.height - 11.2) < 0.001,
            "The figure's own proportions, 112 by 10"
        )
        #expect(LoadingLayout.trainSize(trackWidth: 0, cars: 5) == .zero)
    }
}

@Suite("A loading train's one trip")
struct TrainRunTests {
    // A 402-point track and a 219-point five-car train: the nose meets the right edge at
    // 402/621, and the last car (22 of the figure's 112 units) is all that is left at
    // (621 - 219 * 22/112) / 621.
    private let stops = TrainRun.stops(width: 402, trainWidth: 219, cars: 5)

    @Test func itSlowsFromTheRightEdgeTowardsItsLastCar() {
        #expect(abs(stops.bend - 402.0 / 621.0) < 1e-12)
        #expect(
            abs(TrainRun.trainX(trip: stops.bend, width: 402, trainWidth: 219) + 219 - 402) < 1e-9,
            "The nose at the right edge"
        )
        let lastCar = 219.0 * 22 / 112
        #expect(abs(stops.hold - (621 - lastCar) / 621) < 1e-12)
        #expect(
            abs(
                TrainRun.trainX(trip: stops.hold, width: 402, trainWidth: 219) + lastCar - 402
            ) < 1e-9,
            "Only the last car still on screen"
        )
        #expect(
            TrainRun.stops(width: 0, trainWidth: 0, cars: 5) == TrainRun.Stops(bend: 1, hold: 1)
        )
    }

    @Test func whileLoadingItRunsOffTheEdgeAndOnlyItsLastCarWaits() {
        #expect(
            TrainRun.waiting(0, stops: stops) == 0,
            "Starts with the whole train off the left edge"
        )
        #expect(
            abs(TrainRun.waiting(1, stops: stops) - 1 / 2.4) < 1e-12,
            "A whole trip in 2.4 s at cruise speed"
        )
        let bendTime = stops.bend * 2.4
        #expect(
            abs(TrainRun.waiting(bendTime, stops: stops) - stops.bend) < 1e-12,
            "Full speed until the nose meets the edge"
        )
        #expect(
            abs(TrainRun.waitingSpeed(bendTime + 1e-9, stops: stops) - TrainRun.speed) < 1e-6,
            "It slows without a jolt"
        )
        #expect(
            TrainRun.waiting(bendTime + 0.5, stops: stops) > stops.bend + 0.1,
            "And keeps going off the edge"
        )
        #expect(
            TrainRun.waiting(
                bendTime + 1,
                stops: stops
            ) < TrainRun.waiting(bendTime, stops: stops) + TrainRun.speed,
            "Slower after the edge"
        )
        #expect(
            TrainRun.waiting(60, stops: stops) <= stops.hold && TrainRun.waiting(60, stops: stops) > stops.hold - 1e-6,
            "However long loading takes, its last car waits at the edge"
        )
        #expect(TrainRun.waiting(-1, stops: stops) == 0)
    }

    @Test func aQuickLoadIsAQuickTrip() {
        let end = TrainRun.endTime(finishedAt: 0.3, stops: stops)
        #expect(end < TrainRun.cruise, "Faster than a trip at cruise speed")
        #expect(
            abs(TrainRun.progress(end, finishedAt: 0.3, stops: stops) - 1) < 1e-9,
            "Gone exactly when the screen may go"
        )
        #expect(TrainRun.progress(end + 5, finishedAt: 0.3, stops: stops) == 1, "And never further")
        var last = 0.0
        for step in 0...200 {
            let trip = TrainRun.progress(Double(step) * end / 200, finishedAt: 0.3, stops: stops)
            #expect(trip >= last - 1e-12, "Never backwards")
            last = trip
        }
        let at = TrainRun.waiting(0.3, stops: stops)
        #expect(
            abs(TrainRun.progress(0.3 + 1e-6, finishedAt: 0.3, stops: stops) - at) < 1e-5,
            "No jump when loading ends"
        )
    }

    @Test func aLoadEndingAnywhereLeavesWithoutStoppingOrGoingBack() {
        for ended in stride(from: 0.0, through: 6, by: 0.25) {
            let end = TrainRun.endTime(finishedAt: ended, stops: stops)
            var last = 0.0
            for step in 0...300 {
                let trip = TrainRun.progress(
                    Double(step) * end / 300,
                    finishedAt: ended,
                    stops: stops
                )
                #expect(trip >= last - 1e-12, "Never backwards (loading ended at \(ended) s)")
                last = trip
            }
            #expect(abs(last - 1) < 1e-9, "Gone at the end (loading ended at \(ended) s)")
        }
    }

    @Test func aSlowLoadEndsWithAShortRunOff() {
        let exit = TrainRun.endTime(finishedAt: 10, stops: stops) - 10
        #expect(exit >= TrainRun.shortestExit && exit < 1, "Off the edge in well under a second")
        #expect(abs(TrainRun.progress(10 + exit, finishedAt: 10, stops: stops) - 1) < 1e-9)
        #expect(
            TrainRun.progress(5, finishedAt: 10, stops: stops) == TrainRun.waiting(5, stops: stops),
            "Before the end it is still waiting"
        )
        #expect(
            TrainRun.endTime(
                finishedAt: -2,
                stops: stops
            ) == TrainRun.endTime(finishedAt: 0, stops: stops),
            "Loading that ended before the start counts from the start"
        )
    }

    @Test func theTrackFillsBehindTheNose() {
        #expect(
            TrainRun.trainX(trip: 0, width: 402, trainWidth: 219) == -219,
            "Wholly off the left edge"
        )
        #expect(
            TrainRun.trainX(trip: 1, width: 402, trainWidth: 219) == 402,
            "Wholly off the right edge"
        )
        #expect(TrainRun.filled(trip: 0, width: 402, trainWidth: 219) == 0)
        #expect(
            abs(TrainRun.filled(trip: stops.bend, width: 402, trainWidth: 219) - 1) < 1e-9,
            "Full when the nose reaches the edge"
        )
        #expect(TrainRun.filled(trip: 1, width: 402, trainWidth: 219) == 1)
        #expect(TrainRun.filled(trip: 0.5, width: 0, trainWidth: 219) == 0)
        #expect(
            TrainRun.still > 0 && TrainRun.still < stops.bend,
            "With Reduce Motion it stands on screen"
        )
    }
}

@Suite("The loading train's figure")
struct TrainFigureTests {
    @Test func fiveCarsAreTheDesignsBox() {
        #expect(TrainFigure.width(cars: 5) == 112, "viewBox 0 0 112 10 on the design page")
        #expect(TrainFigure.carStarts(cars: 5) == [1, 23, 45, 67, 89], "The lead car is the last")
        #expect(TrainFigure.width(cars: 0) == TrainFigure.width(cars: 1), "Never less than one car")
    }

    @Test func eachCarHasThreeWindowsAndTwoWheels() {
        #expect(TrainFigure.windows(carStart: 23).map(\.minX) == [25, 30, 35])
        #expect(
            TrainFigure.windows(
                carStart: 1
            ).allSatisfy { $0.width == 3 && $0.height == 2.4 && $0.minY == 2.6 }
        )
        #expect(
            TrainFigure.wheels(
                carStart: 1,
                isLead: false
            ) == [CGPoint(x: 5, y: 9), CGPoint(x: 16, y: 9)]
        )
        #expect(
            TrainFigure.wheels(
                carStart: 89,
                isLead: true
            ) == [CGPoint(x: 93, y: 9), CGPoint(x: 106, y: 9)]
        )
    }
}
