import CoreGraphics
import Foundation
import SwiftUI
import Testing
import UIKit
@testable import PathGlance

/// The train whose stops were opened last stays marked, and the list only moves for it
/// when it is not in view.
@Suite("The marked train")
struct TrainChoiceTests {
    private let now = Fixture.date("2026-11-24 07:01")
    private func train(_ minutes: Double) -> TrainTime { TrainTime(time: now.addingTimeInterval(minutes * 60), downstream: 0) }

    @Test func tappingATrainMarksItAndTheArrowsCarryTheMarkAlong() {
        let first = train(4), second = train(14)
        let opened = TrainChoice.after(.opened(first, origin: .journalSquare, target: .thirtyThirdStreet), current: nil)
        #expect(opened == TrainChoice(origin: .journalSquare, target: .thirtyThirdStreet, id: first.time.timeIntervalSince1970))
        let stepped = TrainChoice.after(.stepped(second), current: opened)
        #expect(stepped?.id == second.time.timeIntervalSince1970 && stepped?.target == .thirtyThirdStreet && stepped?.origin == .journalSquare)
        #expect(TrainChoice.after(.stepped(second), current: nil) == nil, "Nothing was opened, so nothing is marked")
    }

    @Test func aLiveTrainIsKnownByItsScheduledTimeSoItsMarkOutlastsANewPrediction() {
        let scheduled = now.addingTimeInterval(4 * 60)
        let first = TrainTime(time: scheduled.addingTimeInterval(35), downstream: 0, isLive: true, scheduled: scheduled)
        let later = TrainTime(time: scheduled.addingTimeInterval(95), downstream: 0, isLive: true, scheduled: scheduled)
        #expect(TrainChoice.key(first) == scheduled.timeIntervalSince1970 && TrainChoice.key(first) == TrainChoice.key(later))
        let chosen = TrainChoice.after(.opened(first, origin: .journalSquare, target: .thirtyThirdStreet), current: nil)
        #expect(chosen?.row(origin: .journalSquare, target: .thirtyThirdStreet) == TrainChoice.key(later), "The same train a minute on is still the marked one")
        // A scheduled train, and a live one nothing in the schedule stands for, go by their own time.
        #expect(TrainChoice.key(train(4)) == train(4).time.timeIntervalSince1970)
        let unmatched = TrainTime(time: scheduled, downstream: 0, isLive: true)
        #expect(TrainChoice.key(unmatched) == scheduled.timeIntervalSince1970)
    }

    @Test func theMarkStaysWhenTheSheetCloses() {
        let chosen = TrainChoice(origin: .journalSquare, target: .thirtyThirdStreet, train: train(4))
        #expect(TrainChoice.after(.closed, current: chosen) == chosen)
    }

    @Test func anotherTrainTakesTheMark() {
        let chosen = TrainChoice(origin: .journalSquare, target: .thirtyThirdStreet, train: train(4))
        let other = TrainChoice.after(.opened(train(24), origin: .journalSquare, target: .thirtyThirdStreet), current: chosen)
        #expect(other?.id == train(24).time.timeIntervalSince1970)
    }

    @Test func theMarkGoesWhenItsListIsLeftBehind() {
        let chosen = TrainChoice(origin: .journalSquare, target: .thirtyThirdStreet, train: train(4))
        #expect(TrainChoice.after(.destination(.worldTradeCenter), current: chosen) == nil, "Another destination")
        #expect(TrainChoice.after(.destination(nil), current: chosen) == nil)
        #expect(TrainChoice.after(.destination(.thirtyThirdStreet), current: chosen) == chosen, "The same one is no change")
        #expect(TrainChoice.after(.station(.groveStreet), current: chosen) == nil, "Another station")
        #expect(TrainChoice.after(.station(.journalSquare), current: chosen) == chosen)
        #expect(TrainChoice.after(.wentToDate, current: chosen) == nil, "A day picked in the calendar")
        #expect(TrainChoice.after(.backToNow, current: chosen) == nil, "Back to now")
    }

    @Test func aMarkIsOnlyDrawnInItsOwnList() {
        let chosen = TrainChoice(origin: .journalSquare, target: .thirtyThirdStreet, id: 100)
        #expect(chosen.row(origin: .journalSquare, target: .thirtyThirdStreet) == 100)
        #expect(chosen.row(origin: .journalSquare, target: .worldTradeCenter) == nil)
        #expect(chosen.row(origin: .groveStreet, target: .thirtyThirdStreet) == nil)
    }
}

@Suite("What of the list is in view")
struct ListWindowTests {
    /// A list 800 points high, the header and column names over its top 300, the tab bar
    /// over its last 80, scrolled so that child 100 stands right under the column names.
    private let window = ListWindow(offset: 100 * 44 - 300, height: 800, topInset: 300, bottomInset: 80)

    @Test func theClearPartIsUnderTheFadeAndOverTheTabBar() {
        #expect(ListWindow.fade == 14, "The header's fade runs 14 points under the column names")
        #expect(window.clear == (4400 + 14)...(4400 + 420))
    }

    @Test func aRowUnderTheFadeTheHeaderOrTheTabBarIsNotInView() {
        #expect(!window.shows(index: 100, rowHeight: 44), "Right under the column names it is in the fade")
        #expect(window.shows(index: 101, rowHeight: 44))
        #expect(window.shows(index: 108, rowHeight: 44), "The last row wholly above the tab bar: it ends at 396 of 420")
        #expect(!window.shows(index: 109, rowHeight: 44), "The next one runs under the tab bar")
        #expect(!window.shows(index: 99, rowHeight: 44) && !window.shows(index: 60, rowHeight: 44), "Under the header")
        #expect(!window.shows(index: 400, rowHeight: 44), "Far below")
    }

    @Test func inViewNothingMovesAndOutOfViewTheRowComesNearTheTop() {
        for index in 101...108 {
            #expect(window.reveal(index: index, rowHeight: 44) == nil, "\(index) is in view: the list does not scroll at all")
        }
        #expect(window.reveal(index: 140, rowHeight: 44) == 138, "Two rows are left above it, clear of the fade")
        #expect(window.reveal(index: 20, rowHeight: 44) == 18)
        #expect(window.reveal(index: 1, rowHeight: 44) == 0 && window.reveal(index: 0, rowHeight: 44) == 0)
        #expect(window.reveal(index: 100, rowHeight: 44) == 98, "In the fade counts as out of view")
    }

    @Test func aListNotYetMeasuredShowsNothing() {
        #expect(!ListWindow().shows(index: 0, rowHeight: 44))
        #expect(!window.shows(index: 101, rowHeight: 0))
    }

    @Test(arguments: TrainsLook.allCases)
    func theSameHoldsAtEveryLooksRowHeight(look: TrainsLook) {
        let height = look.rowHeight
        let resting = ListWindow(offset: 50 * height - 300, height: 800, topInset: 300, bottomInset: 80)
        #expect(!resting.shows(index: 50, rowHeight: height))
        let third = 50 + ListWindow.rowsAbove
        #expect(resting.shows(index: third, rowHeight: height), "\(look): the row a reveal lands on is itself in view")
    }
}

@Suite("Looks of the train list")
struct TrainsLookTests {
    private let schedule = Fixture.schedule
    private let now = Fixture.date("2026-11-24 07:01")

    private func list(_ origin: Station = .journalSquare, _ target: Station = .thirtyThirdStreet, favorites: [Station] = []) -> TrainList {
        TrainList.build(schedule: schedule, origin: origin, target: target, favorites: favorites, arrivals: [], issues: [], dayTypes: DayTypeLog(), now: now)
    }

    @Test func sevenLooksWithTheirNamesDefaultFirst() {
        #expect(TrainsLook.allCases.map(\.name) == ["Default", "Plain", "Timeline", "Countdown", "Compact", "By hour", "Cards"])
        #expect(Set(TrainsLook.allCases.map(\.rawValue)).count == 7 && Set(TrainsLook.allCases.map(\.detail)).count == 7)
        #expect(TrainsLook.stored(nil) == .standard && TrainsLook.stored("no-such-look") == .standard)
        #expect(TrainsLook.allCases.allSatisfy { TrainsLook.stored($0.rawValue) == $0 })
    }

    @Test func defaultIsTheListAsItWasAndPlainOnlyDropsTheCard() {
        let standard = TrainsLook.standard, plain = TrainsLook.plain
        #expect(standard.rowHeight == 44 && standard.hasCard && standard.margin == 16 && standard.leading == 16 && standard.trailing == 16)
        #expect(!standard.groupsByHour && !standard.keepsTimesOnOneLine && standard.hasDividers)
        #expect(plain.rowHeight == standard.rowHeight && !plain.hasCard && plain.hasDividers && !plain.groupsByHour)
        #expect(TrainsLook.allCases.filter { !$0.hasCard } == [.plain, .cards])
        #expect(TrainsLook.allCases.filter(\.groupsByHour) == [.hourly])
        #expect(TrainsLook.compact.rowHeight < standard.rowHeight, "Compact shows more trains")
        #expect(TrainsLook.allCases.allSatisfy { $0.leading >= 16 }, "Every look keeps room for the live dot in the margin")
    }

    @Test func everyLookDrawsEveryTrainOfTheList() {
        let built = list()
        let trains = built.trains
        for byHour in [false, true] {
            let slots = built.slots(byHour: byHour)
            let drawn: [TrainTime] = slots.compactMap { slot in
                if case .train(let train, _, _, _) = slot.kind { return train }
                return nil
            }
            #expect(drawn == trains, "No look leaves a train out")
            #expect(slots.map(\.id) == slots.map(\.id).sorted(), "In the order of the clock")
            #expect(Set(slots.map(\.id)).count == slots.count, "Every slot has its own id")
        }
    }

    @Test func slotsAreTheDaysHeadingsNotesAndTrainsInOrder() {
        let built = list()
        let slots = built.slots(byHour: false)
        // One heading a day, a slot a row, and nothing else.
        #expect(slots.count == built.days.reduce(0) { $0 + 1 + max($1.rows.count, 1) })
        let today = built.days[7]
        let start = slots.firstIndex { $0.id == today.headerID }!
        if case .day(let title, let isToday) = slots[start].kind {
            #expect(title == today.title && isToday)
        } else {
            Issue.record("A day begins with its heading")
        }
        #expect(slots[start + 1].id == today.rows[0].id)
        // A route note is a slot of its own, right before the train it introduces.
        let notes = slots.indices.filter { if case .route = slots[$0].kind { return true } else { return false } }
        #expect(!notes.isEmpty)
        for index in notes {
            #expect(slots[index + 1].isTrain && slots[index + 1].id == slots[index].id + 0.5)
        }
        // A departed train is marked as past, as its row is.
        let past = Dictionary(uniqueKeysWithValues: built.days.flatMap(\.rows).map { ($0.id, $0.isPast) })
        #expect(slots.filter(\.isTrain).allSatisfy { $0.isPast == past[$0.id] })
    }

    @Test func aDayWithNoTrainsSaysSoInASlot() {
        var built = TrainList()
        let day = TrainList.Day(id: 20261124, date: PathTime.calendar.startOfDay(for: now), title: "Today", isToday: true, rows: [])
        built.days = [day]
        for byHour in [false, true] {
            let slots = built.slots(byHour: byHour)
            #expect(slots.count == 2 && slots[0].id == day.headerID && slots[1].id == day.headerID + 0.5)
            if case .noTrains = slots[1].kind {} else { Issue.record("An empty day has its note") }
        }
        #expect(built.hasSlot(day.headerID + 0.5, byHour: false) && built.hasSlot(day.headerID, byHour: false) && !built.hasSlot(12, byHour: true))
    }

    @Test func byHourEveryHourThatHasTrainsGetsAHeadingWithItsCount() {
        let built = list()
        let slots = built.slots(byHour: true)
        let calendar = PathTime.calendar
        var hours = 0
        for (index, slot) in slots.enumerated() {
            guard case .hour(let title, let count) = slot.kind else { continue }
            hours += 1
            // The trains under a heading, up to the next heading of any kind, are that hour's.
            var under: [Date] = []
            for next in slots[(index + 1)...] {
                if case .train(let train, _, _, _) = next.kind { under.append(train.time) } else if case .route = next.kind { continue } else { break }
            }
            #expect(under.count == count && count > 0, "\(title) says \(count) and has \(under.count)")
            let hour = calendar.component(.hour, from: under[0])
            #expect(under.allSatisfy { calendar.component(.hour, from: $0) == hour } && title == TrainList.hourTitle(hour))
            #expect(built.hasSlot(slot.id, byHour: true) && !built.hasRow(slot.id))
        }
        // The weekday fixture runs from 6 AM to 10:50 PM direct, and overnight via Hoboken.
        #expect(hours > built.days.count * 10)
        #expect(slots.filter(\.isTrain).count == built.slots(byHour: false).filter(\.isTrain).count)
    }

    @Test func aRouteNoteOnTheHourComesUnderTheNewHoursHeading() {
        let built = list()
        let slots = built.slots(byHour: true)
        for index in slots.indices.dropFirst() {
            if case .route = slots[index].kind, case .hour = slots[index - 1].kind {
                #expect(slots[index + 1].isTrain, "heading, note, train")
                return
            }
        }
        // Not every schedule has a route change on the hour; when the fixture's has none, nothing to check.
    }

    @Test func hourTitlesReadAsAClockDoes() {
        #expect([0, 1, 9, 11, 12, 13, 23].map(TrainList.hourTitle) == ["12 AM", "1 AM", "9 AM", "11 AM", "12 PM", "1 PM", "11 PM"])
        #expect(TrainList.trainCount(1) == "1 train" && TrainList.trainCount(6) == "6 trains" && TrainList.trainCount(0) == "0 trains")
    }

    @Test func theWaitIsSaidForAnHourAndNotForATrainThatHasLeft() {
        #expect(TrainList.waitChip(until: now.addingTimeInterval(30), now: now) == "Now")
        #expect(TrainList.waitChip(until: now.addingTimeInterval(-30), now: now) == "Now", "Within the minute of grace a train is still boarding")
        #expect(TrainList.waitChip(until: now.addingTimeInterval(4 * 60 + 30), now: now) == "in 4 min")
        #expect(TrainList.waitChip(until: now.addingTimeInterval(59 * 60 + 59), now: now) == "in 59 min")
        #expect(TrainList.waitChip(until: now.addingTimeInterval(60 * 60), now: now) == nil, "From an hour on the clock time says it")
        #expect(TrainList.waitChip(until: now.addingTimeInterval(-61), now: now) == nil, "Left")
    }

    @Test func everyTrainCarriesItsRideAndWhereItEnds() {
        let built = list(favorites: [.groveStreet])
        #expect(built.now == now)
        let rows = built.days[7].rows.filter { $0.train != nil }
        #expect(!rows.isEmpty)
        for row in rows {
            guard case .train(let train, let cells) = row.kind else { continue }
            let ride = try! #require(row.ride)
            // The ride is the time from leaving to the last column, the destination.
            #expect(cells.last == train.time.addingTimeInterval(TimeInterval(ride * 60)))
            #expect(TrainList.rideMinutes(from: train.time, to: cells.last ?? nil) == ride)
            #expect(row.route == schedule.routeName(of: train, from: .journalSquare) && !row.route.isEmpty)
        }
        // The direct train takes 23 minutes in the fixture.
        #expect(rows.contains { $0.ride == 23 })
        #expect(TrainList.rideText(23) == "23 min" && TrainList.rideText(75) == "1 hr 15 min" && TrainList.rideText(nil) == nil && TrainList.rideText(0) == nil)
        #expect(TrainList.rideMinutes(from: now, to: nil) == nil && TrainList.rideMinutes(from: now, to: now) == nil)
    }
}

extension StoredState {
    @MainActor @Suite("The chosen look, stored")
    struct StoredTrainsLookTests {
        @Test func theLookIsRememberedAndRestoreDefaultsReturnsToDefault() {
            StoredState.fresh {
                let model = AppModel()
                #expect(model.trainsLook == .standard, "A fresh install shows the list as it has always been")
                model.trainsLook = .cards
                #expect(AppModel().trainsLook == .cards, "The next launch has it")
                model.restoreDefaults()
                #expect(model.trainsLook == .standard && AppModel().trainsLook == .standard)
            }
        }

        @Test func aLookThisBuildDoesNotKnowIsTheDefault() {
            StoredState.fresh {
                UserDefaults.standard.set("neon", forKey: TrainsLook.key)
                #expect(AppModel().trainsLook == .standard)
            }
        }
    }
}

/// What a change of look, and a turn to another line's list, cost on the main thread.
///
/// Measured on 2026-12-04 in the simulator (Debug, an Apple silicon Mac), a list of 22
/// days and about 2,260 children, resting at the present, which is a week down:
///
/// - working out what the list draws (`slots`): 0.7 ms, 3 ms by the hour;
/// - building the whole list, which is done off the main thread: 65 ms;
/// - drawing a list for the first time, and every change of look: 260 to 340 ms for
///   each list that has been opened. The lazy stack lays out every child above the one
///   the list stands at (about 780 at the present, 0.3 ms each), so two weeks ahead the
///   same change takes 600 to 750 ms, and at the very top 45 ms.
///
/// The first two are held far under a frame here. The third is where the lag is, and it
/// is held to no worse than it is: the limits are about twice what was measured, so a
/// slower Mac passes and a change that doubles the cost does not.
@MainActor @Suite("What switching look costs")
struct TrainLookCostTests {
    private let now = Fixture.date("2026-11-24 09:00")

    private var list: TrainList {
        TrainList.build(schedule: Fixture.schedule, origin: .journalSquare, target: .thirtyThirdStreet, favorites: [.newport],
                        arrivals: [], issues: [], dayTypes: DayTypeLog(), now: now)
    }

    /// The quickest of three goes, in milliseconds: one slow go is the Mac, not the code.
    private func quickest(_ body: () -> Void) -> Double {
        (0..<3).map { _ in
            let start = CACurrentMediaTime()
            body()
            return (CACurrentMediaTime() - start) * 1000
        }.min() ?? 0
    }

    @Test func threeWeeksOfTrainsAreWorkedOutWellInsideAFrame() {
        let list = list
        #expect(list.days.count == AppModel.daysBack + AppModel.daysAhead + 1)
        #expect(list.slots(byHour: false).count > 2000, "The list is as long as a real one")
        #expect(quickest { _ = list.slots(byHour: false) } < 8, "Measured 0.7 ms")
        #expect(quickest { _ = list.slots(byHour: true) } < 16, "Measured 3 ms: a calendar is asked the hour of every train")
        #expect(quickest { _ = list.hasSlot(list.days[10].rows[5].id - 0.25, byHour: true) } < 16)
    }

    @Test func theWholeListIsBuiltInAFractionOfASecond() {
        // Off the main thread in the app (`TrainListCache`), and all but today is kept.
        #expect(quickest { _ = self.list } < 500, "Measured 65 ms")
    }

    @Test func aChangeOfLookAtThePresentIsNoSlowerThanItWas() async throws {
        let list = list
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        let scene = try #require(scenes.first)
        let window = UIWindow(windowScene: scene)
        window.frame = CGRect(x: 0, y: 0, width: 402, height: 700)
        var top: Double? = list.rowID(for: now)
        let binding = Binding<Double?>(get: { top }, set: { top = $0 })
        func rows(_ look: TrainsLook) -> AnyView {
            AnyView(TrainRows(list: list, origin: .journalSquare, target: .thirtyThirdStreet, look: look, skipped: 0, hidesTarget: false, moves: 0,
                              showsPeriod: true, hasHiddenColumns: false, topID: binding, window: ListWindowBox(),
                              onSelectTrain: { _ in }, onMenu: { _ in }, onSettle: { _ in }, onRefresh: {}))
        }
        func drawn(_ body: () -> Void) -> Double {
            let start = CACurrentMediaTime()
            body()
            window.layoutIfNeeded()
            CATransaction.flush()
            return (CACurrentMediaTime() - start) * 1000
        }
        let controller = UIHostingController(rootView: rows(.standard))
        let first = drawn {
            window.rootViewController = controller
            window.isHidden = false
        }
        defer { window.isHidden = true }
        #expect(first < 700, "A list's first drawing, at the present: measured 310 to 340 ms, took \(first)")
        for look in [TrainsLook.countdown, .hourly, .standard] {
            try await Task.sleep(for: .milliseconds(150))
            let change = drawn { controller.rootView = rows(look) }
            #expect(change < 600, "To \(look.name): measured 260 to 285 ms, took \(change)")
        }
        // The list still stands where it stood: the look changed, not the place.
        #expect(top == list.rowID(for: now))
    }
}
