import CoreGraphics
import Foundation
import Testing
@testable import PathGlance

/// The lock screen widgets' slots as Apple publishes them, and the room inside a slot.
@Suite("The room a lock screen widget has")
struct LockScreenRoomTests {
    @Test(arguments: [
        (430.0, 932.0, 172.0, 76.0, 76.0), (428.0, 926.0, 172.0, 76.0, 76.0), (414.0, 896.0, 160.0, 72.0, 76.0), (414.0, 736.0, 170.0, 76.0, 76.0),
        (393.0, 852.0, 160.0, 72.0, 72.0), (390.0, 844.0, 160.0, 72.0, 72.0), (375.0, 812.0, 157.0, 72.0, 72.0), (375.0, 667.0, 153.0, 68.0, 68.0),
        (360.0, 780.0, 157.0, 72.0, 72.0),
    ] as [(Double, Double, Double, Double, Double)])
    func aListedScreenHasApplesSlots(width: Double, height: Double, rectangleWidth: Double, rectangleHeight: Double, circle: Double) {
        let row = LockScreenRoom.row(width: width, height: height)
        #expect(row.rectangle == CGSize(width: rectangleWidth, height: rectangleHeight) && row.circle == circle)
    }

    @Test func aScreenAppleDoesNotListTakesTheNearestRow() {
        // The phones newer than the table: 440, 402 and 420 take the nearest listed row (440's slot is the 430 row's, not measured).
        #expect(LockScreenRoom.row(width: 440, height: 956).rectangle == CGSize(width: 172, height: 76))
        #expect(LockScreenRoom.row(width: 402, height: 874) == LockScreenRoom.row(width: 393, height: 852).with(screen: CGSize(width: 393, height: 852)))
        #expect(LockScreenRoom.row(width: 420, height: 912).screen == CGSize(width: 414, height: 896))
        // With no height, a phone of today's tall shape: 375 is the 812-point phone, 414 the 896-point one.
        #expect(LockScreenRoom.row(width: 375).rectangle == CGSize(width: 157, height: 72))
        #expect(LockScreenRoom.row(width: 414).rectangle == CGSize(width: 160, height: 72))
        #expect(LockScreenRoom.row(width: 200).screen.width == 360)
    }

    @Test func withNoMeasurementTheRoomIsTheSlotLessTheSystemsMarginsMeasuredOnTheOwnersPhone() {
        #expect(LockScreenRoom.assumedRoom(slot: CGSize(width: 172, height: 76)) == CGSize(width: 158, height: 60), "Measured on a 440 × 956 phone, 2026-12-14: 7 at each side, 8 above and below")
        #expect(LockScreenRoom.assumedRoom(slot: CGSize(width: 160, height: 72)) == CGSize(width: 146, height: 56))
        #expect(LockScreenRoom.assumedRoom(slot: CGSize(width: 157, height: 72)) == CGSize(width: 143, height: 56))
        #expect(LockScreenRoom.assumedRoom(slot: CGSize(width: 153, height: 68)) == CGSize(width: 139, height: 52))
        #expect(LockScreenRoom.rectangleRoom(width: 440) == CGSize(width: 158, height: 60) && LockScreenRoom.rectangleRoom(width: 402) == CGSize(width: 146, height: 56))
        #expect(LockScreenRoom.circleRoom(width: 440) == 60, "A 60-point circle in the 76-point slot, as measured")
        #expect(LockScreenRoom.circleRoom(width: 402) == 56 && LockScreenRoom.circleRoom(width: 375, height: 667) == 52)
        #expect(LockScreenRoom.circleRoom(width: 414) == 60, "A 76-point slot on a 414-point screen")
    }

    @Test func theMarginsComeFromTheOnePhoneMeasured() {
        #expect(LockScreenRoom.measured.map(\.screen) == [CGSize(width: 440, height: 956)], "Only the owner's iPhone 17 Pro Max (2026-12-14)")
        #expect(LockScreenRoom.margins == CGSize(width: 14, height: 16) && LockScreenRoom.circleMargin == 16)
    }

    /// The owner asked whether iOS keeps a share of the slot rather than points (2026-12-14).
    /// One phone cannot tell them apart, and on Apple's slots they differ by under 2 points.
    @Test func pointsOrAShareOfTheSlotDifferByUnderTwoPointsOnEveryListedSlot() {
        #expect(LockScreenRoom.shareRoom(slot: CGSize(width: 172, height: 76)) == LockScreenRoom.assumedRoom(slot: CGSize(width: 172, height: 76)), "The same on the measured slot")
        var most: CGFloat = 0
        for row in LockScreenRoom.table {
            let points = LockScreenRoom.assumedRoom(slot: row.rectangle), share = LockScreenRoom.shareRoom(slot: row.rectangle)
            most = max(most, abs(points.width - share.width), abs(points.height - share.height))
            #expect(share.width >= points.width && share.height >= points.height, "A share leaves a smaller slot a little more room")
        }
        #expect(most < 2 && most > 1.5, "1.7 on the 375 × 667 phone's 68-point slot: \(most)")
    }

    @Test func whatTheWidgetMeasuredOnThisPhoneWins() {
        let measured = MeasuredRoom(width: 148, height: 58, screenWidth: 402)
        #expect(LockScreenRoom.rectangleRoom(width: 402, measured: measured) == CGSize(width: 148, height: 58))
        #expect(LockScreenRoom.rectangleRoom(width: 440, measured: measured) == CGSize(width: 158, height: 60), "Taken on another phone: not used")
        #expect(LockScreenRoom.circleRoom(width: 402, measured: MeasuredRoom(width: 58, height: 58, screenWidth: 402)) == 58)
    }

    @Test func aMeasurementThatCannotBeTheLockScreensIsNotBelieved() {
        let slot = CGSize(width: 160, height: 72)
        #expect(MeasuredRoom(width: 200, height: 60, screenWidth: 402).room(inSlot: slot, screenWidth: 402) == nil, "Wider than the slot")
        #expect(MeasuredRoom(width: 150, height: 90, screenWidth: 402).room(inSlot: slot, screenWidth: 402) == nil, "Taller than the slot")
        #expect(MeasuredRoom(width: 80, height: 40, screenWidth: 402).room(inSlot: slot, screenWidth: 402) == nil, "Under two thirds of it: some other place drew the view")
        #expect(MeasuredRoom(width: 160, height: 72, screenWidth: 402).room(inSlot: slot, screenWidth: 402) == slot, "The whole slot can be believed: no margin at all")
    }

    @Test func aSizeIsNotedOnlyWhenItIsOneAndIsNew() {
        #expect(MeasuredRoom.noting(size: .zero, screenWidth: 402, previous: nil) == nil)
        #expect(MeasuredRoom.noting(size: CGSize(width: 145, height: 57), screenWidth: 0, previous: nil) == nil, "The app has not said which phone this is")
        let first = MeasuredRoom.noting(size: CGSize(width: 145.3, height: 56.7), screenWidth: 402, previous: nil)
        #expect(first == MeasuredRoom(width: 145, height: 57, screenWidth: 402))
        #expect(MeasuredRoom.noting(size: CGSize(width: 145, height: 57), screenWidth: 402, previous: first) == nil, "The same again: nothing to write")
        #expect(MeasuredRoom.noting(size: CGSize(width: 148, height: 57), screenWidth: 402, previous: first)?.width == 148)
    }
}

private extension LockScreenRoom.Row {
    func with(screen: CGSize) -> LockScreenRoom.Row { LockScreenRoom.Row(screen: screen, rectangle: rectangle, circle: circle) }
}

extension StoredState {
    @Suite("The room the widget measured is handed to the app")
    struct MeasuredRoomStoreTests {
        @Test func theWidgetsNoteIsKeptPerShapeAndOnlyOnceTheAppHasSaidWhichPhone() {
            let defaults = SharedStore.defaults
            let keys = ["screenWidth", "measuredRoom-rectangle", "measuredRoom-round"]
            let saved = keys.map { defaults.object(forKey: $0) }
            defer { for (key, value) in zip(keys, saved) { defaults.set(value, forKey: key) } }
            keys.forEach(defaults.removeObject(forKey:))

            SharedStore.noteRoom(.rectangle, size: CGSize(width: 145, height: 57))
            #expect(SharedStore.measuredRoom(.rectangle) == nil && SharedStore.screenWidth == 0)
            SharedStore.screenWidth = 402
            SharedStore.screenWidth = 0
            #expect(SharedStore.screenWidth == 402, "A screen with no width yet changes nothing")
            SharedStore.noteRoom(.rectangle, size: CGSize(width: 145, height: 57))
            SharedStore.noteRoom(.round, size: CGSize(width: 57, height: 57))
            #expect(SharedStore.measuredRoom(.rectangle) == MeasuredRoom(width: 145, height: 57, screenWidth: 402))
            #expect(SharedStore.measuredRoom(.round)?.width == 57 && SharedStore.measuredRoom(.inline) == nil)
        }
    }
}

/// The circle's warning sign never lies over text.
@Suite("Where the Round widget's sign stands")
struct RoundSignPlaceTests {
    /// Each Round preset's face on the sample trains, with the station's own sign set.
    private func face(_ preset: RoundPreset, sign: DelayLevel) -> RoundFace? {
        var board = SampleBoard.board(style: preset.look.boardStyle)
        board.stationSign = sign
        return RoundFace.make(board: board, look: preset.look, line: nil, now: SampleBoard.now)
    }

    @Test func everyPresetWithASignPutsItWhereNoTextStands() throws {
        for preset in RoundPreset.builtIn {
            let face = try #require(face(preset, sign: .major), "\(preset.name)")
            #expect(face.sign == .major)
            if !face.pairs.isEmpty || face.top.isEmpty {
                #expect(face.signPlace == .above, "\(preset.name): nothing stands at the top, the sign has it")
            } else {
                #expect(face.signPlace == .inTopRow, "\(preset.name): the sign leads the top row \"\(face.top)\" and is never laid over it")
            }
        }
        let places = try RoundPreset.builtIn.map { try #require(face($0, sign: .minor)).signPlace }
        #expect(Dictionary(uniqueKeysWithValues: zip(RoundPreset.builtIn.map(\.id), places)) ==
            ["default": .inTopRow, "clock": .inTopRow, "nexttwo": .inTopRow, "twolines": .above, "arrival": .inTopRow, "bignumber": .above, "bare": .inTopRow])
    }

    @Test func withNoSignNothingChanges() throws {
        for preset in RoundPreset.builtIn {
            let face = try #require(face(preset, sign: .none))
            #expect(face.signPlace == .none && face.signClearance == 0)
        }
    }

    @Test func aSignAloneAtTheTopMovesTheTextDownAndTakesTheNumberAStepSmaller() {
        var face = RoundFace(label: "33rd", value: "4", unit: "min", bottom: "33rd")
        #expect(face.valueSize == 38 && face.signClearance == 0)
        face.sign = .major
        #expect(face.signPlace == .above && face.valueSize == 32 && face.signClearance == 6)
        face.value = "Now"
        #expect(face.valueSize == 20)
        face.sign = .none
        #expect(face.valueSize == 24)
        // With a top row the sign is in that row: the number keeps its size.
        var stacked = RoundFace(label: "33rd", value: "4", top: "JSQ", bottom: "33rd")
        #expect(stacked.valueSize == 26)
        stacked.sign = .minor
        #expect(stacked.signPlace == .inTopRow && stacked.valueSize == 26 && stacked.signClearance == 0)
        // Two lines stand in the middle of the circle, clear of the top: nothing moves.
        var two = RoundFace(pairs: [.init(label: "33rd", value: "4m"), .init(label: "WTC", value: "7m")], sign: .major)
        #expect(two.signPlace == .above && two.signClearance == 0)
        two.sign = .none
        #expect(two.signPlace == .none)
    }

    @Test(arguments: [("4", "", 38.0), ("14", "", 32.0), ("Now", "", 24.0), ("9:20", "", 20.0), ("4, 14", "m", 16.0), ("1h 5m", "", 20.0)] as [(String, String, Double)])
    func theNumberIsAsLargeAsItsLengthAllows(value: String, suffix: String, size: Double) {
        let found: CGFloat = RoundFace(value: value, suffix: suffix).valueSize
        #expect(Double(found) == size, "\(value): \(found)")
    }
}

/// The debug row in Settings says what the widget measured and whether it is used.
@Suite("The widget room's debug row")
struct RoomReportTests {
    @Test func withNothingMeasuredTheShareIsUsedAndSaidSo() throws {
        let report = try #require(LockScreenRoom.report(.rectangle, width: 402, height: 874, measured: nil))
        #expect(report == LockScreenRoom.Report(slot: CGSize(width: 160, height: 72), measured: nil, used: CGSize(width: 146, height: 56), source: .share))
        let row = try #require(SettingsText.roomRow(.rectangle, report: report))
        #expect(row.title == "Rectangle room")
        #expect(row.detail == "Nothing measured yet: the widget has not been drawn on this phone. The previews use the slot less iOS's margins, 146 × 56 (slot 160 × 72).")
    }

    @Test func theCardsRowsCopyAsOneTextWithTheScreenFirst() {
        let text = SettingsText.roomCopy(screenWidth: 440, screenHeight: 956, rows: [("Rectangle room", "Measured 158 × 60."), ("Round room", "Measured 60 × 60.")])
        #expect(text == "PathGlance widget room, 440 × 956 pt screen\nRectangle room: Measured 158 × 60.\nRound room: Measured 60 × 60.")
    }

    @Test func aMeasurementOnThisScreenIsBelievedAndUsed() throws {
        // The owner's iPhone 17 Pro Max, copied from the debug card on 2026-12-14.
        let measured = MeasuredRoom(width: 158, height: 60, screenWidth: 440)
        let report = try #require(LockScreenRoom.report(.rectangle, width: 440, height: 956, measured: measured))
        #expect(report.source == .measured && report.used == CGSize(width: 158, height: 60))
        #expect(report.used == LockScreenRoom.rectangleRoom(width: 440, height: 956), "With nothing measured, the same room: the slot less the margins")
        #expect(SettingsText.roomRow(.rectangle, report: report)?.detail == "Measured 158 × 60 on a 440-point screen. Believed: the previews use it (slot 172 × 76).")
        let round = try #require(LockScreenRoom.report(.round, width: 440, measured: MeasuredRoom(width: 60, height: 60, screenWidth: 440)))
        #expect(round.source == .measured && round.used == CGSize(width: 60, height: 60) && round.slot == CGSize(width: 76, height: 76))
        #expect(SettingsText.roomRow(.round, report: round)?.title == "Round room")
    }

    @Test func aMeasurementFromAnotherScreenOrThatCannotBeTheLockScreensIsShownAndNotUsed() throws {
        let other = MeasuredRoom(width: 156, height: 60, screenWidth: 440)
        let report = try #require(LockScreenRoom.report(.rectangle, width: 402, height: 874, measured: other))
        #expect(report.source == .notBelieved && report.used == CGSize(width: 146, height: 56) && report.measured == other)
        #expect(SettingsText.roomRow(.rectangle, report: report)?.detail
            == "Measured 156 × 60 on a 440-point screen. Not believed for this screen's slot 160 × 72: the previews use the slot less iOS's margins, 146 × 56.")
        let tiny = try #require(LockScreenRoom.report(.round, width: 402, measured: MeasuredRoom(width: 20, height: 20, screenWidth: 402)))
        #expect(tiny.source == .notBelieved && tiny.used == CGSize(width: 56, height: 56))
    }

    @Test func inlineHasNoSlotAndNoRow() {
        #expect(LockScreenRoom.report(.inline, width: 402, measured: nil) == nil)
        #expect(SettingsText.roomRow(.inline, report: nil) == nil)
    }
}
