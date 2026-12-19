import Foundation
import Testing
@testable import PathGlance

@Suite("Round widget")
struct RoundWidgetTests {
    private let now = Date(timeIntervalSinceReferenceDate: 800_000_000)

    private func board(
        _ first: [Double],
        _ second: [Double] = [6, 16],
        delay: DelayLevel = .none
    ) -> Board {
        func times(
            _ minutes: [Double]
        ) -> [Date] { minutes.map { now.addingTimeInterval($0 * 60) } }
        return Board(
            station: .journalSquare,
            rows: [
                BoardRow(
                    label: "33rd",
                    target: .thirtyThirdStreet,
                    delay: delay,
                    times: times(first)
                ),
                BoardRow(label: "WTC", target: .worldTradeCenter, times: times(second)),
            ]
        )
    }

    private func face(_ content: RoundContent, _ board: Board, line: Station? = nil) -> RoundFace? {
        RoundFace.make(
            board: board,
            content: content,
            line: line,
            now: now
        )
    }

    @Test func defaultThenSixPresetsCoveringEveryContent() {
        #expect(
            RoundPreset.builtIn.map(\.id) == ["default", "arrival", "bare", "bignumber", "clock", "nexttwo", "nightowl", "ridetime", "twolines"]
        )
        // Each kind of face older builds had is a preset that is only a set of values.
        let presets = Dictionary(uniqueKeysWithValues: RoundPreset.builtIn.map { ($0.id, $0.look) })
        #expect(presets["default"] == RoundLook(content: .minutes))
        #expect(presets["clock"] == RoundLook(content: .clock, showsMinutes: false))
        #expect(presets["nexttwo"] == RoundLook(content: .nextTwo, font: .rounded))
        #expect(
            presets["twolines"] == RoundLook(content: .twoLines, font: .condensed, showsFrom: false)
        )
        #expect(presets["arrival"] == RoundLook(content: .arrival))
        #expect(presets["bignumber"] == RoundLook(content: .bigNumber, showsFrom: false))
        #expect(
            Set(RoundPreset.builtIn.dropFirst().map(\.look)).count == RoundPreset.builtIn.count - 1,
            "After Default, no two presets are the same values"
        )
        // From station is on wherever the preset was not made to use its room. Ride time
        // has it off so its ride shows (2026-12-10).
        #expect(
            RoundPreset.builtIn.filter { !$0.look.showsFrom }.map(\.id) == ["bignumber", "ridetime", "twolines"]
        )
        #expect(RoundPreset.matching(RoundLook()) == RoundPreset.builtIn[0])
        #expect(RoundPreset.matching(RoundLook(content: .minutes, font: .serif)) == nil)
    }

    @Test func minutesShowsTheLineAndTheWait() {
        let face = face(.minutes, board([4.5, 14]))
        #expect(face?.label == "33rd")
        #expect(face?.value == "4")
        #expect(face?.unit == "min")
        #expect(face?.spokenText == "33rd, 4 min")
    }

    @Test func underAMinuteIsNowAndAnHourAwayIsHoursAndMinutes() {
        let soon = face(.minutes, board([0.5, 9]))
        #expect(soon?.value == "Now")
        #expect(soon?.unit == "")
        let far = face(.minutes, board([75]))
        #expect(far?.value == "1h 15m", "A wait is never written as a clock time")
        #expect(far?.unit == "")
        let bare = RoundFace.make(
            board: board([75]),
            look: RoundLook(showsFrom: false, showsUnit: false),
            line: nil,
            now: now
        )
        #expect(bare?.value == "75" && bare?.bottom == "")
    }

    @Test func clockShowsWhenTheTrainLeaves() {
        let face = face(.clock, board([4, 14]))
        #expect(face?.value == CompactTimes.clock(now.addingTimeInterval(4 * 60)))
        #expect(face?.unit == "")
    }

    @Test func fromStationGoesOnTopAndTheLineUnderTheNumber() {
        let off = face(.minutes, board([4, 14]))
        #expect(off?.top == "33rd" && off?.bottom == "min" && off?.from == "")
        let on = RoundFace.make(
            board: board([4, 14]),
            content: .minutes,
            line: nil,
            now: now,
            showsFrom: true
        )
        #expect(on?.top == "JSQ" && on?.value == "4" && on?.bottom == "33rd")
        #expect(on?.suffix == "min", "A single wait keeps its min beside the number")
        #expect(on?.spokenText == "From JSQ, 33rd, 4 min")
        let bare = RoundFace.make(
            board: board([4, 14]),
            content: .minutes,
            line: nil,
            now: now,
            showsFrom: true,
            showsUnit: false
        )
        #expect(bare?.suffix == "" && bare?.spokenText == "From JSQ, 33rd, 4")
        #expect(
            RoundFace.make(
                board: board([4, 14]),
                content: .minutes,
                line: nil,
                now: now,
                showsUnit: false
            )?.bottom == ""
        )
        // Two waits keep it too, on the first, as one letter: the circle has no room for more.
        let pair = RoundFace.make(
            board: board([4, 14]),
            content: .nextTwo,
            line: nil,
            now: now,
            showsFrom: true
        )
        #expect(pair?.value == "4m, 14" && pair?.suffix == "")
        // The station takes priority: with it shown the circle holds one line, though two are set.
        // (For one day, 2026-12-03, it was drawn small above both rows.)
        let two = RoundFace.make(
            board: board([4, 14]),
            look: RoundLook(content: .twoLines, showsFrom: true),
            line: nil,
            now: now
        )
        #expect(
            two?.from == "JSQ" && two?.top == "JSQ" && two?.pairs.isEmpty == true && two?.bottom == "33rd" && two?.value == "4"
        )
        let without = RoundFace.make(
            board: board([4, 14]),
            look: RoundLook(content: .twoLines, showsFrom: false),
            line: nil,
            now: now
        )
        #expect(without?.top == "" && without?.pairs.count == 2)
    }

    @Test func bigNumberPutsTheLineUnderTheWait() {
        let face = face(.bigNumber, board([4, 14]))
        #expect(face?.top == "" && face?.value == "4" && face?.bottom == "33rd")
    }

    @Test func waitAndTimeOfTheLastBuildBecomesMinutes() throws {
        let old = try JSONDecoder().decode(
            RoundLook.self,
            from: Data(#"{"content":"waitAndTime","font":"standard"}"#.utf8)
        )
        #expect(old == RoundLook())
    }

    @Test func aWaitIsNeverMixedWithAClockTime() {
        // Arrival ends in a clock time, so it leaves as one whatever the option says.
        var look = RoundLook(content: .arrival, showsMinutes: true)
        #expect(!look.countsMinutes && look.drawsArrival)
        let face = RoundFace.make(
            board: board([4, 14]),
            look: look,
            line: nil,
            now: now
        )
        #expect(face?.value == CompactTimes.clock(now.addingTimeInterval(4 * 60)))
        // Minutes left chosen: the arrival waits, and the face counts.
        look.showsMinutes = true
        #expect(look.countsMinutes && !look.drawsArrival && look.showsArrival)
        #expect(
            RoundFace.make(
                board: board([4, 14]),
                look: look,
                line: nil,
                now: now
            )?.suffix == "min"
        )
        #expect(
            RoundPreset.builtIn.filter { !$0.look.showsUnit }.isEmpty,
            "Every preset that counts minutes says so"
        )
    }

    @Test func aRemovedPresetFallsBackToTheFirstAsBuilt() {
        let rounds = RoundPreset.builtIn.map { (id: $0.id, look: $0.look) }
        let book = PresetBook.resolve(
            saved: RoundLook(content: .minutes, showsFrom: false),
            storedID: "waitandtime",
            storedEdits: ["waitandtime": RoundLook(font: .serif), "clock": RoundLook(
                content: .clock,
                font: .serif,
                showsMinutes: false
            )],
            custom: nil,
            builtIn: rounds,
            fallback: "default"
        )
        #expect(book.selected == "default")
        #expect(book.edits.keys.sorted() == ["clock"])
    }

    @Test func theCountdownRingOfOlderBuildsBecomesMinutes() throws {
        let old = try JSONDecoder().decode(
            RoundLook.self,
            from: Data(#"{"content":"ring","font":"standard"}"#.utf8)
        )
        #expect(old == RoundLook())
    }

    @Test func nextTwoListsBothWaits() {
        #expect(face(.nextTwo, board([4, 14]))?.value == "4m, 14")
        #expect(face(.nextTwo, board([4]))?.value == "4")
        // The second is dropped once it is not a count of minutes.
        #expect(face(.nextTwo, board([4, 90]))?.value == "4")
    }

    @Test func twoLinesPairsEachLineWithItsWait() {
        let face = face(.twoLines, board([4, 14]))
        // Beside a line's name the unit is one letter, so a bare 4 is not mistaken for something else.
        #expect(
            face?.pairs == [RoundFace.Pair(
                label: "33rd",
                value: "4m"
            ), RoundFace.Pair(label: "WTC", value: "6m")]
        )
        let bare = RoundFace.make(
            board: board([4, 14]),
            look: RoundLook(content: .twoLines, showsFrom: false, showsUnit: false),
            line: nil,
            now: now
        )
        #expect(bare?.pairs.map(\.value) == ["4", "6"])
        // The followed line comes first.
        let other = self.face(.twoLines, board([4, 14]), line: .worldTradeCenter)
        #expect(other?.pairs.map(\.label) == ["WTC", "33rd"])
    }

    @Test func followsTheChosenLineOrTheFirstWhenTheStationLacksIt() {
        #expect(face(.minutes, board([4]), line: .worldTradeCenter)?.label == "WTC")
        #expect(face(.minutes, board([4]), line: .newark)?.label == "33rd")
        #expect(face(.minutes, board([4]), line: nil)?.label == "33rd")
    }

    @Test func aLateLineKeepsItsNameAndCarriesTheSign() {
        #expect(face(.minutes, board([4], delay: .minor))?.label == "33rd")
        #expect(face(.minutes, board([4], delay: .minor))?.sign == .minor)
        #expect(face(.minutes, board([4], delay: .major))?.sign == .major)
        #expect(face(.minutes, board([4]))?.sign == DelayLevel.none)
    }

    @Test func noTrainsMeansNoFace() {
        #expect(face(.minutes, Board(station: .journalSquare, rows: [])) == nil)
        // A line with nothing left is skipped for the one that has trains.
        #expect(face(.minutes, board([], [6]))?.label == "WTC")
    }

    @Test func redrawsEveryWholeMinute() {
        let start = now.addingTimeInterval(20)
        let dates = RoundFace.minuteDates(from: start, until: start.addingTimeInterval(5 * 60))
        #expect(dates.first == start)
        #expect(dates.count == 6)
        #expect(
            dates.dropFirst().allSatisfy { $0.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 60) == 0 }
        )
    }
}

/// Presets and their edits live in the app's defaults, so these put back what they found.
extension StoredState {
@MainActor @Suite struct PresetEditTests {
    private static let keys = ["customWidgetPreset", "customRoundPreset", "widgetPresetID", "widgetPresetEdits", "roundPresetID", "roundPresetEdits"]

    private func keepingDefaults(_ body: () throws -> Void) rethrows {
        let saved = Self.keys.map { UserDefaults.standard.object(forKey: $0) }
        let look = SharedStore.widgetLook, round = SharedStore.roundLook
        defer {
            for (key, value) in zip(Self.keys, saved) { UserDefaults.standard.set(
                value,
                forKey: key
            ) }
            SharedStore.widgetLook = look
            SharedStore.roundLook = round
        }
        Self.keys.forEach { UserDefaults.standard.removeObject(forKey: $0) }
        SharedStore.widgetLook = WidgetLook()
        SharedStore.roundLook = RoundLook()
        try body()
    }

    @Test func anEditStaysWithItsPresetOnceSaved() {
        keepingDefaults {
            let model = AppModel()
            #expect(model.presetID == "default" && model.roundPresetID == "default")
            #expect(!model.canRestorePreset(.rectangle))

            // An edit changes the preset in hand, not some other card.
            model.look.style.maxTimes = 1
            #expect(model.presetID == "default")
            #expect(model.isEdited(preset: "default", shape: .rectangle))
            #expect(model.hasUnsavedLook)
            model.saveLook()
            #expect(!model.hasUnsavedLook)
            #expect(model.presets.edits["default"] == WidgetLook(style: WidgetStyle(maxTimes: 1)))
            #expect(SharedStore.widgetLook.style.maxTimes == 1)

            // Another preset is as built; coming back finds the saved edit.
            model.selectPreset("packed", shape: .rectangle)
            #expect(model.look == WidgetPreset.builtIn.first { $0.id == "packed" }!.look)
            #expect(
                model.isEdited(preset: "default", shape: .rectangle),
                "The card left behind still says Edited"
            )
            model.selectPreset("default", shape: .rectangle)
            #expect(model.look.style.maxTimes == 1)

            // And it is still there on the next launch.
            let next = AppModel()
            #expect(next.presetID == "default" && next.look.style.maxTimes == 1)
            #expect(next.presets.edits.count == 1)
        }
    }

    @Test func turningToAnotherPresetKeepsWhatWasNotSavedOnTheOneLeftBehind() {
        keepingDefaults {
            let model = AppModel()
            model.look.font = .serif
            model.selectPreset("large", shape: .rectangle)
            #expect(
                model.look(forPreset: "default").font == .serif,
                "The unsaved change waits on its preset"
            )
            #expect(model.isUnsaved(preset: "default", shape: .rectangle), "And its card says so")
            #expect(SharedStore.widgetLook == WidgetLook(), "The widget has heard of nothing")

            // The same on the round widget, which keeps its own.
            model.roundLook.skipNext = true
            model.selectPreset("clock", shape: .round)
            #expect(model.roundLook == RoundPreset.builtIn.first { $0.id == "clock" }!.look)
            #expect(model.isUnsaved(preset: "default", shape: .round))

            // Cancel on each page goes back to the preset its widget is on; the drafts
            // there are that preset's own, and its own Cancel drops them.
            model.revertLook()
            #expect(model.presetID == "default" && model.roundPresetID == "default")
            #expect(model.look.font == .serif && model.hasUnsavedLook)
            model.revertLook()
            #expect(
                !model.hasUnsavedLook && model.look == WidgetLook() && model.roundLook == RoundLook()
            )
        }
    }

    @Test func restorePresetIsAnEditLikeAnyOther() {
        keepingDefaults {
            let model = AppModel()
            model.roundLook.font = .serif
            model.saveLook()
            #expect(model.canRestorePreset(.round))
            #expect(!model.canRestorePreset(.rectangle))

            // Restoring shows in the preview and waits for Save; Cancel undoes it.
            model.restorePreset(.round)
            #expect(model.roundLook == RoundLook())
            #expect(model.hasUnsavedLook)
            #expect(SharedStore.roundLook.font == .serif, "The widget keeps the edit until Save")
            model.revertLook()
            #expect(model.roundLook.font == .serif)

            model.restorePreset(.round)
            model.saveLook()
            #expect(model.roundPresets.edits.isEmpty)
            #expect(SharedStore.roundLook == RoundLook())
            #expect(!model.canRestorePreset(.round))
        }
    }

    @Test func saveSendsBothLooksAndCancelPutsBothBack() {
        keepingDefaults {
            let model = AppModel()
            #expect(!model.hasUnsavedLook)
            model.selectPreset("nexttwo", shape: .round)
            #expect(model.hasUnsavedLook)
            model.revertLook()
            #expect(model.roundLook == RoundLook())
            model.selectPreset("nexttwo", shape: .round)
            model.selectPreset("packed", shape: .rectangle)
            model.saveLook()
            #expect(!model.hasUnsavedLook)
            #expect(SharedStore.roundLook == RoundPreset.builtIn.first { $0.id == "nexttwo" }!.look)
            #expect(
                SharedStore.widgetLook == WidgetPreset.builtIn.first { $0.id == "packed" }!.look
            )
            #expect(model.presets.selected == "packed" && model.roundPresets.selected == "nexttwo")
        }
    }

    @Test func restoreDefaultsClearsEditsUnlessPresetsAreKept() {
        keepingDefaults {
            let model = AppModel()
            model.selectPreset("packed", shape: .rectangle)
            model.look.style.compress = true
            model.saveLook()

            model.restoreDefaults(keeping: [.presets])
            #expect(model.presetID == "packed" && model.look.style.compress)
            #expect(model.presets.edits["packed"] != nil)

            model.restoreDefaults()
            #expect(model.presetID == "default" && model.look == WidgetLook())
            #expect(model.presets.edits.isEmpty)
            #expect(AppModel().presets.edits.isEmpty)
        }
    }

    // MARK: Taking over from older builds

    private let rectangles = WidgetPreset.builtIn.map { (id: $0.id, look: $0.look) }
    private let rounds = RoundPreset.builtIn.map { (id: $0.id, look: $0.look) }

    @Test func anOlderLookThatMatchesNoPresetBecomesEditsOnTheFirst() {
        let mine = WidgetLook(font: .rounded, style: WidgetStyle(density: .regular))
        let book = PresetBook.resolve(
            saved: mine,
            storedID: nil,
            storedEdits: [:],
            custom: mine,
            builtIn: rectangles,
            fallback: "default"
        )
        #expect(book.selected == "default")
        #expect(book.edits == ["default": mine])
    }

    @Test func anOlderSpareCustomLookBecomesEditsOnTheFirst() {
        let mine = RoundLook(content: .minutes, font: .monospaced)
        let book = PresetBook.resolve(
            saved: RoundPreset.builtIn.first { $0.id == "clock" }!.look,
            storedID: nil,
            storedEdits: [:],
            custom: mine,
            builtIn: rounds,
            fallback: "default"
        )
        #expect(book.selected == "clock", "The widget stays on the preset it shows")
        #expect(book.edits == ["default": mine])

        // The first preset cannot be both in use as built and edited: what shows is kept.
        let onFirst = PresetBook.resolve(
            saved: RoundLook(),
            storedID: nil,
            storedEdits: [:],
            custom: mine,
            builtIn: rounds,
            fallback: "default"
        )
        #expect(onFirst.selected == "default" && onFirst.edits.isEmpty)
    }

    @Test func whatTheWidgetDrawsWinsOverAStaleBook() {
        // The stored book says Packed as built, but the widget has something else.
        let drawn = WidgetLook(
            font: .condensed,
            style: WidgetStyle(density: .compact, timeFormat: .short, maxTimes: 2)
        )
        let book = PresetBook.resolve(
            saved: drawn,
            storedID: "packed",
            storedEdits: ["gone": WidgetLook(), "default": WidgetLook()],
            custom: nil,
            builtIn: rectangles,
            fallback: "default"
        )
        #expect(book.selected == "packed")
        #expect(
            book.edits == ["packed": drawn],
            "Edits for presets that no longer exist, or that change nothing, are dropped"
        )
    }

    @Test func theOlderCustomLookIsReadFromItsOldKey() throws {
        try keepingDefaults {
            let old = OldCustomPreset(
                look: WidgetLook(font: .rounded, style: WidgetStyle(density: .regular))
            )
            UserDefaults.standard.set(try JSONEncoder().encode(old), forKey: "customWidgetPreset")
            SharedStore.widgetLook = WidgetPreset.builtIn.first { $0.id == "packed" }!.look
            let model = AppModel()
            #expect(model.presetID == "packed")
            #expect(model.look(forPreset: "default") == old.look)
            #expect(
                UserDefaults.standard.object(forKey: "customWidgetPreset") == nil,
                "The old key is used once"
            )
        }
    }

    @Test func aLookSavedBeforeAnOptionExistedStillReads() throws {
        let old = Data(
            #"{"font":"serif","style":{"density":"regular","timeFormat":"short","showArrival":true,"maxTimes":4}}"#.utf8
        )
        let look = try JSONDecoder().decode(WidgetLook.self, from: old)
        #expect(
            look == WidgetLook(
                font: .serif,
                style: WidgetStyle(
                    density: .regular,
                    timeFormat: .short,
                    showArrival: true,
                    maxTimes: 4
                )
            )
        )
        #expect(
            look.style.showsHeader && !look.style.skipNext && !look.style.showsPeriod && !look.style.compress
        )
        let round = try JSONDecoder().decode(
            RoundLook.self,
            from: Data(#"{"content":"clock","font":"rounded"}"#.utf8)
        )
        // Before "Minutes instead of clock times" existed, only Clock time wrote clock times.
        #expect(round == RoundLook(content: .clock, font: .rounded, showsMinutes: false))
        #expect(
            try JSONDecoder().decode(
                RoundLook.self,
                from: Data(#"{"content":"ring"}"#.utf8)
            ).showsMinutes
        )
        #expect(!look.style.showsMinutes)
    }
}
}

@Suite("Round look options")
struct RoundOptionTests {
    let now = Fixture.date("2026-11-24 07:01")

    private func board(_ look: RoundLook) -> Board {
        var plan = BoardPlan(station: .journalSquare, schedule: Fixture.schedule, now: now)
        plan.style = look.boardStyle
        return plan.board(at: now)
    }

    @Test func skippingTheNextTrainFollowsTheSecond() throws {
        let plain = try #require(
            RoundFace.make(
                board: board(RoundLook()),
                content: .minutes,
                line: nil,
                now: now
            )
        )
        var look = RoundLook()
        look.skipNext = true
        let skipped = try #require(
            RoundFace.make(
                board: board(look),
                content: .minutes,
                line: nil,
                now: now
            )
        )
        #expect(plain.value == "9" && skipped.value == "19")
    }

    @Test func onlyAClockTimeHasAPeriod() throws {
        var look = RoundLook(content: .clock, showsMinutes: false, showsFrom: false)
        look.showsPeriod = true
        #expect(look.drawsPeriod && !RoundLook(showsPeriod: true).drawsPeriod)
        let clock = try #require(
            RoundFace.make(
                board: board(look),
                content: .clock,
                line: nil,
                now: now,
                showsPeriod: true
            )
        )
        #expect(clock.value == "7:10" && clock.unit == "AM")
        let minutes = try #require(
            RoundFace.make(
                board: board(look),
                content: .minutes,
                line: nil,
                now: now,
                showsPeriod: true
            )
        )
        #expect(minutes.unit == "min")
    }

    @Test func minutesOrClockTimesOnEveryRoundPreset() throws {
        let plain = board(RoundLook())
        func value(_ content: RoundContent, minutes: Bool) throws -> RoundFace {
            try #require(
                RoundFace.make(
                    board: plain,
                    look: RoundLook(
                        content: content,
                        showsMinutes: minutes,
                        showsFrom: content != .twoLines
                    ),
                    line: nil,
                    now: now
                )
            )
        }
        // Minutes and Clock time are one layout: the option says which it writes.
        #expect(try value(.minutes, minutes: false).value == "7:10")
        #expect(
            try value(
                .clock,
                minutes: true
            ).value == "9" && value(.clock, minutes: true).unit == "min"
        )
        #expect(try value(.bigNumber, minutes: false).value == "7:10")
        #expect(try value(.nextTwo, minutes: false).value == "7:10 :20")
        #expect(
            try value(.twoLines, minutes: false).pairs.count == 2 && value(.twoLines, minutes: false).pairs.allSatisfy { $0.value.contains(":") }
        )
        #expect(
            RoundPreset.builtIn.filter { !$0.look.showsMinutes }.map(\.id) == ["arrival", "clock", "nightowl"]
        )
        // AM and PM goes under the time, or beside it when the station has taken that row.
        let under = try #require(
            RoundFace.make(
                board: plain,
                look: RoundLook(
                    content: .clock,
                    showsPeriod: true,
                    showsMinutes: false,
                    showsFrom: false
                ),
                line: nil,
                now: now
            )
        )
        #expect(under.bottom == "AM" && under.suffix == "")
        let beside = try #require(
            RoundFace.make(
                board: plain,
                look: RoundLook(content: .clock, showsPeriod: true, showsMinutes: false),
                line: nil,
                now: now
            )
        )
        #expect(
            beside.top == "JSQ" && beside.bottom == "33rd" && beside.suffix == "AM" && beside.valueText == "7:10 AM"
        )
        let two = try #require(
            RoundFace.make(
                board: plain,
                look: RoundLook(
                    content: .nextTwo,
                    showsPeriod: true,
                    showsMinutes: false,
                    showsFrom: false
                ),
                line: nil,
                now: now
            )
        )
        #expect(two.value == "7:10 :20" && two.bottom == "AM")
        #expect(
            !RoundLook(
                content: .twoLines,
                showsPeriod: true,
                showsMinutes: false,
                showsFrom: false
            ).drawsPeriod
        )
    }

    @Test func arrivalShowsWhenTheTrainLeavesAndArrives() throws {
        let look = RoundPreset.builtIn.first { $0.id == "arrival" }!.look
        let face = try #require(
            RoundFace.make(
                board: board(look),
                look: look,
                line: nil,
                now: now
            )
        )
        #expect(face.top == "JSQ→33rd" && face.value == "7:10" && face.bottom == "→7:33")
    }

    @Test func theRectangleCountsMinutes() {
        var style = WidgetStyle()
        style.showsMinutes = true
        style.showArrival = true
        var plan = BoardPlan(station: .journalSquare, schedule: Fixture.schedule, now: now)
        plan.style = style
        let line = plan.board(at: now).lines(perLine: 3)[0]
        #expect(line.text == "33rd 9 min, 19, 29", "text is \(line.text)")
        #expect(line.arrival == nil, "An arrival time has no place beside minutes")
        // A minute later every count is one less.
        #expect(
            plan.board(at: now.addingTimeInterval(60)).lines(perLine: 2)[0].timesText == "8 min, 18"
        )
    }

    @Test func minutesAreWrittenForReading() {
        func at(_ minutes: [Double]) -> [Date] { minutes.map { now.addingTimeInterval($0 * 60) } }
        #expect(CompactTimes.minutes(at([0.5, 4, 14.9]), from: now) == "Now, 4 min, 14")
        #expect(CompactTimes.minutes(at([4, 14]), from: now, compress: true) == "4min,14")
        #expect(CompactTimes.minutes(at([0.2]), from: now) == "Now")
        // An hour or more away is written in hours and minutes, never as a clock time.
        #expect(CompactTimes.minutes(at([55, 75]), from: now) == "55 min, 1 hr 15 min")
        #expect(CompactTimes.minutes(at([55, 75]), from: now, format: .short) == "55m, 1h 15m")
        #expect(CompactTimes.minutes(at([55, 75]), from: now, format: .bare) == "55, 75")
        #expect(CompactTimes.minutes(at([4, 14, 24]), from: now, format: .short) == "4m, 14, 24")
        #expect(CompactTimes.minutes(at([4, 14, 24]), from: now, format: .bare) == "4, 14, 24")
    }
}

@Suite("One line widget")
struct InlineWidgetTests {
    let now = Fixture.date("2026-11-24 07:01")

    private func face(
        _ look: InlineLook,
        line: Station? = nil,
        delay: DelayLevel = .none
    ) throws -> InlineFace {
        var plan = BoardPlan(station: .journalSquare, schedule: Fixture.schedule, now: now)
        plan.style = look.boardStyle
        var board = plan.board(at: now)
        board.rows[0].delay = delay
        return try #require(
            InlineFace.make(
                board: board,
                look: look,
                line: line,
                now: now
            )
        )
    }

    private func preset(
        _ id: String
    ) -> InlineLook { InlinePreset.builtIn.first { $0.id == id }!.look }

    @Test func sixPresetsThatAllDiffer() {
        #expect(
            InlinePreset.builtIn.map(\.id) == ["default", "arrival", "minutes", "nightowl", "packed", "ridetime", "three", "bothlines"]
        )
        #expect(Set(InlinePreset.builtIn.map(\.look)).count == InlinePreset.builtIn.count)
        #expect(
            InlinePreset.builtIn.filter { !$0.look.showsFrom }.map(\.id) == ["packed", "ridetime", "three", "bothlines"]
        )
    }

    @Test func eachPresetReadsAsDrawn() throws {
        #expect(try face(preset("default")).candidates.first == "JSQ → 33rd 7:10, 7:20")
        #expect(try face(preset("arrival")).candidates == ["JSQ → 33rd 7:10 → 7:33"])
        #expect(try face(preset("minutes")).candidates.first == "JSQ → 33rd in 9 min, 19")
        // Packed names both lines first (2026-12-10), then the line alone.
        let packed = try face(preset("packed"))
        #expect(packed.candidates.first?.hasPrefix("33rd 7:10 :20 :30 :40 · ") == true)
        #expect(packed.candidates[packed.leading] == "33rd 7:10 :20 :30 :40")
        #expect(try face(preset("three")).candidates.first == "33rd 7:10, 7:20, 7:30")
    }

    @Test func trainsAreDroppedBeforeTextIsCut() throws {
        let face = try face(preset("three"))
        #expect(face.candidates == ["33rd 7:10, 7:20, 7:30", "33rd 7:10, 7:20", "33rd 7:10"])
    }

    @Test func thereIsNoSymbolWithoutAnIssue() throws {
        #expect(try face(preset("default")).symbol == nil)
        #expect(try face(preset("three")).symbol == nil)
    }

    @Test func anIssueLeadsTheLineWithTheSignAndAddsNoWord() throws {
        let marked = try face(preset("default"), delay: .major)
        #expect(marked.symbol == WarningSign.big)
        #expect(marked.candidates.first == "JSQ → 33rd 7:10, 7:20")
        var look = preset("default")
        look.showsIssueMark = false
        let plain = try face(look, delay: .major)
        #expect(plain.symbol == nil && plain.candidates.first == "JSQ → 33rd 7:10, 7:20")
        // A short delay is the same sign in outline, and the text is the same again.
        let short = try face(preset("default"), delay: .minor)
        #expect(
            short.symbol == WarningSign.small && short.candidates.first == "JSQ → 33rd 7:10, 7:20"
        )
    }

    @Test func itFollowsItsLineAndSkipsTheNextTrain() throws {
        #expect(
            try face(
                preset("three"),
                line: .worldTradeCenter
            ).candidates.first?.hasPrefix("WTC ") == true
        )
        var look = preset("default")
        look.skipNext = true
        #expect(try face(look).candidates.first == "JSQ → 33rd 7:20, 7:30")
    }

    @Test func aLookSavedBeforeAnOptionExistedStillReads() throws {
        #expect(
            try JSONDecoder().decode(
                InlineLook.self,
                from: Data(#"{"showsFrom":false}"#.utf8)
            ) == InlineLook(showsFrom: false)
        )
    }

    @Test func spokenTextSaysTheArrowsAsWords() throws {
        #expect(try face(preset("arrival")).spokenText == "JSQ to 33rd 7:10 to 7:33")
    }
}

@Suite("Rectangle without the station row")
struct HeaderlessRectangleTests {
    let now = Fixture.date("2026-11-24 07:01")

    private func board(_ style: WidgetStyle, station: Station = .journalSquare) -> Board {
        let targets = BoardRules.widgetTargets(
            from: station,
            hidden: [],
            schedule: Fixture.schedule,
            count: style.lineCount
        )
        var plan = BoardPlan(
            station: station,
            targets: targets,
            schedule: Fixture.schedule,
            now: now
        )
        plan.style = style
        return plan.board(at: now)
    }

    @Test func aThirdLineNeedsTheStationRowGoneAndTextThatFits() {
        #expect(WidgetStyle(lines: 3).lineCount == 2)
        #expect(WidgetStyle(showsHeader: false, lines: 3).lineCount == 3)
        #expect(WidgetStyle(density: .large, showsHeader: false, lines: 3).lineCount == 2)
        #expect(WidgetStyle(showsHeader: false).lineCount == 2)
    }

    @Test func threeLinesAddsTheStationsOtherLine() {
        let look = WidgetPreset.builtIn.first { $0.id == "threelines" }!.look
        #expect(board(look.style).rows.map(\.label) == ["33rd", "WTC", "NWK"])
        #expect(board(WidgetStyle()).rows.map(\.label) == ["33rd", "WTC"])
        // A station with no third line stays at what it has.
        #expect(board(look.style, station: .newark).rows.count == 1)
    }

    @Test func sixteenPresetsAndOnlyThreeLinesHidesTheStation() {
        #expect(WidgetPreset.builtIn.count == 17, "Bold times was added on 2026-12-10")
        #expect(
            WidgetPreset.builtIn.filter { !$0.look.style.showsHeader }.map(\.id) == ["threelines"]
        )
    }

    @Test func extraLargeIsLargerThanRegular() {
        #expect(
            WidgetStyle(density: .large).timesPerLine < WidgetStyle(density: .regular).timesPerLine
        )
        let saved = try? JSONDecoder().decode(
            WidgetStyle.self,
            from: Data(#"{"density":"large","thirdLine":true}"#.utf8)
        )
        #expect(saved?.density == .large && saved?.lines == 3)
    }
}
