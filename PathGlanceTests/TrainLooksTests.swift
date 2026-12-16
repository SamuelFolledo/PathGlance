import CoreGraphics
import Foundation
import Testing
@testable import PathGlance

/// The train whose stops were opened last stays marked, and the list only moves for it
/// when it is not in view.
@Suite("The marked train")
struct TrainChoiceTests {
    private let now = Fixture.date("2026-11-24 07:01")
    private func train(_ minutes: Double) -> TrainTime { TrainTime(
        time: now.addingTimeInterval(minutes * 60),
        downstream: 0
    ) }

    @Test func tappingATrainMarksItAndTheArrowsCarryTheMarkAlong() {
        let first = train(4), second = train(14)
        let opened = TrainChoice.after(
            .opened(first, origin: .journalSquare, target: .thirtyThirdStreet),
            current: nil
        )
        #expect(
            opened == TrainChoice(
                origin: .journalSquare,
                target: .thirtyThirdStreet,
                id: first.time.timeIntervalSince1970
            )
        )
        let stepped = TrainChoice.after(.stepped(second), current: opened)
        #expect(
            stepped?.id == second.time.timeIntervalSince1970 && stepped?.target == .thirtyThirdStreet && stepped?.origin == .journalSquare
        )
        #expect(
            TrainChoice.after(.stepped(second), current: nil) == nil,
            "Nothing was opened, so nothing is marked"
        )
    }

    @Test func aLiveTrainIsKnownByItsScheduledTimeSoItsMarkOutlastsANewPrediction() {
        let scheduled = now.addingTimeInterval(4 * 60)
        let first = TrainTime(
            time: scheduled.addingTimeInterval(35),
            downstream: 0,
            isLive: true,
            scheduled: scheduled
        )
        let later = TrainTime(
            time: scheduled.addingTimeInterval(95),
            downstream: 0,
            isLive: true,
            scheduled: scheduled
        )
        #expect(
            TrainChoice.key(first) == scheduled.timeIntervalSince1970 && TrainChoice.key(first) == TrainChoice.key(later)
        )
        let chosen = TrainChoice.after(
            .opened(first, origin: .journalSquare, target: .thirtyThirdStreet),
            current: nil
        )
        #expect(
            chosen?.row(
                origin: .journalSquare,
                target: .thirtyThirdStreet
            ) == TrainChoice.key(later),
            "The same train a minute on is still the marked one"
        )
        // A scheduled train, and a live one nothing in the schedule stands for, go by their own time.
        #expect(TrainChoice.key(train(4)) == train(4).time.timeIntervalSince1970)
        let unmatched = TrainTime(time: scheduled, downstream: 0, isLive: true)
        #expect(TrainChoice.key(unmatched) == scheduled.timeIntervalSince1970)
    }

    @Test func theMarkStaysWhenTheSheetCloses() {
        let chosen = TrainChoice(
            origin: .journalSquare,
            target: .thirtyThirdStreet,
            train: train(4)
        )
        #expect(TrainChoice.after(.closed, current: chosen) == chosen)
    }

    @Test func anotherTrainTakesTheMark() {
        let chosen = TrainChoice(
            origin: .journalSquare,
            target: .thirtyThirdStreet,
            train: train(4)
        )
        let other = TrainChoice.after(
            .opened(train(24), origin: .journalSquare, target: .thirtyThirdStreet),
            current: chosen
        )
        #expect(other?.id == train(24).time.timeIntervalSince1970)
    }

    @Test func theMarkGoesWhenItsListIsLeftBehind() {
        let chosen = TrainChoice(
            origin: .journalSquare,
            target: .thirtyThirdStreet,
            train: train(4)
        )
        #expect(
            TrainChoice.after(.destination(.worldTradeCenter), current: chosen) == nil,
            "Another destination"
        )
        #expect(TrainChoice.after(.destination(nil), current: chosen) == nil)
        #expect(
            TrainChoice.after(.destination(.thirtyThirdStreet), current: chosen) == chosen,
            "The same one is no change"
        )
        #expect(
            TrainChoice.after(.station(.groveStreet), current: chosen) == nil,
            "Another station"
        )
        #expect(TrainChoice.after(.station(.journalSquare), current: chosen) == chosen)
        #expect(
            TrainChoice.after(.wentToDate, current: chosen) == nil,
            "A day picked in the calendar"
        )
        #expect(TrainChoice.after(.backToNow, current: chosen) == nil, "Back to now")
    }

    @Test func aMarkIsOnlyDrawnInItsOwnList() {
        let chosen = TrainChoice(origin: .journalSquare, target: .thirtyThirdStreet, id: 100)
        #expect(chosen.row(origin: .journalSquare, target: .thirtyThirdStreet) == 100)
        #expect(chosen.row(origin: .journalSquare, target: .worldTradeCenter) == nil)
        #expect(chosen.row(origin: .groveStreet, target: .thirtyThirdStreet) == nil)
    }
}

@Suite("Looks of the train list")
struct TrainsLookTests {
    private let schedule = Fixture.schedule
    private let now = Fixture.date("2026-11-24 07:01")

    private func list(
        _ origin: Station = .journalSquare,
        _ target: Station = .thirtyThirdStreet,
        favorites: [Station] = []
    ) -> TrainList {
        TrainList.build(
            schedule: schedule,
            origin: origin,
            target: target,
            favorites: favorites,
            arrivals: [],
            issues: [],
            dayTypes: DayTypeLog(),
            now: now
        )
    }

    @Test func sevenLooksWithTheirNamesDefaultFirst() {
        #expect(
            TrainsLook.allCases.map(\.name) == ["Default", "Grouped", "Timeline", "Countdown", "Compact", "By hour", "Cards"]
        )
        #expect(
            Set(
                TrainsLook.allCases.map(\.rawValue)
            ).count == 7 && Set(TrainsLook.allCases.map(\.detail)).count == 7
        )
        #expect(
            TrainsLook.defaultLook == .plain,
            "The rows on the page are the default since 2026-12-13"
        )
        #expect(TrainsLook.stored(nil) == .plain && TrainsLook.stored("no-such-look") == .plain)
        #expect(
            TrainsLook.stored("standard") == .grouped,
            "Chosen when it was the default, it is kept as Grouped"
        )
        #expect(TrainsLook.stored("plain") == .plain)
        #expect(TrainsLook.allCases.allSatisfy { TrainsLook.stored($0.rawValue) == $0 })
    }

    @Test func groupedPutsTheRowsOnCardsAndTheDefaultOnlyDropsTheCard() {
        let standard = TrainsLook.grouped, plain = TrainsLook.plain
        #expect(
            standard.rowHeight == 44 && standard.hasCard && standard.margin == 16 && standard.leading == 16 && standard.trailing == 16
        )
        #expect(!standard.groupsByHour && !standard.keepsTimesOnOneLine && standard.hasDividers)
        #expect(
            plain.rowHeight == standard.rowHeight && !plain.hasCard && plain.hasDividers && !plain.groupsByHour
        )
        #expect(TrainsLook.allCases.filter { !$0.hasCard } == [.plain, .cards])
        #expect(TrainsLook.allCases.filter(\.groupsByHour) == [.hourly])
        #expect(TrainsLook.compact.rowHeight < standard.rowHeight, "Compact shows more trains")
        #expect(
            TrainsLook.allCases.allSatisfy { $0.leading >= 16 },
            "Every look keeps room for the live dot in the margin"
        )
    }

    @Test func aNewDateEndsTheCardInEveryLookWithACardAndTheDefaultKeepsItsDivider() {
        // The owner, 2026-12-13: Grouped, Timeline, Countdown, Compact and By hour end
        // the section where a new date starts; the default (Plain) keeps its divider.
        #expect(
            TrainsLook.allCases.filter(
                \.endsSectionAtNewDay
            ) == [.grouped, .timeline, .countdown, .compact, .hourly]
        )
        // A day's heading first, trains, another day's heading, trains.
        let kinds = [true, false, false, true, false, false]
        let edges = TrainsLook.grouped.sectionEdges(isDayHeading: kinds)
        #expect(edges.ends == [2], "The last train before the new date ends its card")
        #expect(edges.starts == [1, 4], "The first train after each date's heading starts a card")
        #expect(
            TrainsLook.plain.sectionEdges(isDayHeading: kinds).ends.isEmpty && TrainsLook.cards.sectionEdges(isDayHeading: kinds).starts.isEmpty
        )
        // Two headings in a row (a day with no trains has its note, not a heading) and the ends.
        let ragged = TrainsLook.timeline.sectionEdges(isDayHeading: [false, true, true, false])
        #expect(ragged.ends == [0] && ragged.starts == [3])
        // On the real list: every day's heading has a card's end before it and a start after it.
        let slots = list().slots(byHour: true)
        let heads = slots.map { if case .dayDivider = $0.kind { return true } else { return false } }
        let real = TrainsLook.hourly.sectionEdges(isDayHeading: heads)
        #expect(
            real.starts.count == heads.filter { $0 }.count,
            "A card starts under every day's heading"
        )
        #expect(
            real.ends.count == heads.filter { $0 }.count - (heads.first == true ? 1 : 0),
            "and ends over every one but a first"
        )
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
        if case .dayDivider(let title, let isToday) = slots[start].kind {
            #expect(title == today.title && isToday)
        } else {
            Issue.record("A day begins with its heading")
        }
        #expect(slots[start + 1].id == today.rows[0].id)
        // A route note is a slot of its own, right before the train it introduces.
        let notes = slots.indices.filter { if case .trainDivider = slots[$0].kind { return true } else { return false } }
        #expect(!notes.isEmpty)
        for index in notes {
            #expect(slots[index + 1].isTrain && slots[index + 1].id == slots[index].id + 0.5)
        }
        // A departed train is marked as past, as its row is.
        let past = Dictionary(
            uniqueKeysWithValues: built.days.flatMap(\.rows).map { ($0.id, $0.isPast) }
        )
        #expect(slots.filter(\.isTrain).allSatisfy { $0.isPast == past[$0.id] })
    }

    @Test func aDayWithNoTrainsSaysSoInASlot() {
        var built = TrainList()
        let day = TrainList.Day(
            id: 20261124,
            date: PathTime.calendar.startOfDay(for: now),
            title: "Today",
            isToday: true,
            rows: []
        )
        built.days = [day]
        for byHour in [false, true] {
            let slots = built.slots(byHour: byHour)
            #expect(
                slots.count == 2 && slots[0].id == day.headerID && slots[1].id == day.headerID + 0.5
            )
            if case .noTrains = slots[1].kind {} else { Issue.record("An empty day has its note") }
        }
        #expect(
            built.hasSlot(day.headerID + 0.5, byHour: false) && built.hasSlot(day.headerID, byHour: false) && !built.hasSlot(12, byHour: true)
        )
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
                if case .train(let train, _, _, _) = next.kind { under.append(train.time) } else if case .trainDivider = next.kind { continue } else { break }
            }
            #expect(
                under.count == count && count > 0,
                "\(title) says \(count) and has \(under.count)"
            )
            let hour = calendar.component(.hour, from: under[0])
            #expect(
                under.allSatisfy { calendar.component(.hour, from: $0) == hour } && title == TrainList.hourTitle(hour)
            )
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
            if case .trainDivider = slots[index].kind, case .hour = slots[index - 1].kind {
                #expect(slots[index + 1].isTrain, "heading, note, train")
                return
            }
        }
        // Not every schedule has a route change on the hour; when the fixture's has none, nothing to check.
    }

    @Test func hourTitlesReadAsAClockDoes() {
        #expect(
            [0, 1, 9, 11, 12, 13, 23].map(TrainList.hourTitle) == ["12 AM", "1 AM", "9 AM", "11 AM", "12 PM", "1 PM", "11 PM"]
        )
        #expect(
            TrainList.trainCount(1) == "1 train" && TrainList.trainCount(6) == "6 trains" && TrainList.trainCount(0) == "0 trains"
        )
    }

    @Test func theWaitIsSaidForAnHourAndNotForATrainThatHasLeft() {
        #expect(TrainList.waitChip(until: now.addingTimeInterval(30), now: now) == "Now")
        #expect(
            TrainList.waitChip(until: now.addingTimeInterval(-30), now: now) == "Now",
            "Within the minute of grace a train is still boarding"
        )
        #expect(
            TrainList.waitChip(until: now.addingTimeInterval(4 * 60 + 30), now: now) == "in 4 min"
        )
        #expect(
            TrainList.waitChip(until: now.addingTimeInterval(59 * 60 + 59), now: now) == "in 59 min"
        )
        #expect(
            TrainList.waitChip(until: now.addingTimeInterval(60 * 60), now: now) == nil,
            "From an hour on the clock time says it"
        )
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
            #expect(
                row.route == schedule.routeName(
                    of: train,
                    from: .journalSquare
                ) && !row.route.isEmpty
            )
        }
        // The direct train takes 23 minutes in the fixture.
        #expect(rows.contains { $0.ride == 23 })
        #expect(
            TrainList.rideText(23) == "23 min" && TrainList.rideText(75) == "1 hr 15 min" && TrainList.rideText(nil) == nil && TrainList.rideText(0) == nil
        )
        #expect(
            TrainList.rideMinutes(
                from: now,
                to: nil
            ) == nil && TrainList.rideMinutes(from: now, to: now) == nil
        )
    }
}

extension StoredState {
    @MainActor @Suite("The chosen look, stored")
    struct StoredTrainsLookTests {
        @Test func theLookIsRememberedAndRestoreDefaultsReturnsToDefault() {
            StoredState.fresh {
                let model = AppModel()
                #expect(
                    model.trainsLook == .plain,
                    "A fresh install shows the default: the rows on the page (2026-12-13)"
                )
                model.trainsLook = .cards
                #expect(AppModel().trainsLook == .cards, "The next launch has it")
                model.restoreDefaults()
                #expect(model.trainsLook == .plain && AppModel().trainsLook == .plain)
            }
        }

        @Test func aLookThisBuildDoesNotKnowIsTheDefault() {
            StoredState.fresh {
                UserDefaults.standard.set("neon", forKey: TrainsLook.key)
                #expect(AppModel().trainsLook == .plain)
            }
        }
    }
}
