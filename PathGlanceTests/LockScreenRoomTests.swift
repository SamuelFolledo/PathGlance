import CoreGraphics
import Foundation
import Testing
@testable import PathGlance

/// The lock screen widgets' slots and rooms, from the phones measured on 2026-12-15
/// (docs/shared/lock-screen-metrics.md; the owner's C1a).
@Suite("The room a lock screen widget has")
struct LockScreenRoomTests {
    /// One measured phone: its screen, Rectangle slot and room, Round slot and room, and
    /// the Inline text's room after a sign with "Tue 15" in front.
    struct Phone: Sendable, CustomTestStringConvertible {
        var name: String
        var screen: CGSize
        var rectangle: CGSize
        var rectangleRoom: CGSize
        var circle: CGFloat
        var circleRoom: CGFloat
        var textAfterSign: CGFloat
        var testDescription: String { name }
    }

    static let phones: [Phone] = [
        Phone(
            name: "iPhone 17 Pro Max",
            screen: CGSize(width: 440, height: 956),
            rectangle: CGSize(width: 174, height: 76),
            rectangleRoom: CGSize(width: 158, height: 60),
            circle: 76,
            circleRoom: 60,
            textAfterSign: 268.5
        ),
        Phone(
            name: "iPhone 16 Plus",
            screen: CGSize(width: 430, height: 932),
            rectangle: CGSize(width: 174, height: 76),
            rectangleRoom: CGSize(width: 158, height: 60),
            circle: 76,
            circleRoom: 60,
            textAfterSign: 259.6
        ),
        Phone(
            name: "iPhone Air",
            screen: CGSize(width: 420, height: 912),
            rectangle: CGSize(width: 169, height: 73.3),
            rectangleRoom: CGSize(width: 153, height: 57.5),
            circle: 73.3,
            circleRoom: 57.5,
            textAfterSign: 249.9
        ),
        Phone(
            name: "iPhone 11",
            screen: CGSize(width: 414, height: 896),
            rectangle: CGSize(width: 170, height: 76),
            rectangleRoom: CGSize(width: 154, height: 60),
            circle: 76,
            circleRoom: 60,
            textAfterSign: 249.9
        ),
        Phone(
            name: "iPhone 17 Pro",
            screen: CGSize(width: 402, height: 874),
            rectangle: CGSize(width: 162, height: 72),
            rectangleRoom: CGSize(width: 148, height: 58),
            circle: 72,
            circleRoom: 58,
            textAfterSign: 239.8
        ),
        Phone(
            name: "iPhone 17e",
            screen: CGSize(width: 390, height: 844),
            rectangle: CGSize(width: 160, height: 72),
            rectangleRoom: CGSize(width: 146, height: 58),
            circle: 72,
            circleRoom: 58,
            textAfterSign: 230.6
        ),
        Phone(
            name: "iPhone 13 mini",
            screen: CGSize(width: 375, height: 812),
            rectangle: CGSize(width: 157, height: 72),
            rectangleRoom: CGSize(width: 143, height: 58),
            circle: 72,
            circleRoom: 58,
            textAfterSign: 225.8
        ),
        Phone(
            name: "iPhone SE (3rd generation)",
            screen: CGSize(width: 375, height: 667),
            rectangle: CGSize(width: 153, height: 68),
            rectangleRoom: CGSize(width: 141, height: 56),
            circle: 68,
            circleRoom: 56,
            textAfterSign: 216.1
        ),
    ]

    @Test(arguments: phones)
    func eachMeasuredPhoneHasItsOwnRow(phone: Phone) {
        let width = phone.screen.width, height = phone.screen.height
        let row = LockScreenRoom.row(width: width, height: height)
        #expect(
            row.screen == phone.screen && LockScreenRoom.hasOwnRow(width: width, height: height)
        )
        #expect(row.rectangle == phone.rectangle && row.circle == phone.circle, "The slots drawn")
        #expect(LockScreenRoom.rectangleRoom(width: width, height: height) == phone.rectangleRoom)
        #expect(LockScreenRoom.circleRoom(width: width, height: height) == phone.circleRoom)
        #expect(row.inlineTextAfterSign == phone.textAfterSign)
    }

    @Test func everyMeasuredPhoneIsInTheTableWidestFirst() {
        #expect(LockScreenRoom.table.map(\.screen) == LockScreenRoomTests.phones.map(\.screen))
    }

    @Test func aScreenFrom428PointsTakesThe430RowNotTheNearestSmaller() {
        // The owner, 2026-12-15, A-Q1b: the 428 × 926 phones are the 430 phones' size, so
        // they take that row (174 × 76 and 158 × 60, a 76 circle), not the iPhone Air's.
        let row = LockScreenRoom.row(width: 428, height: 926)
        #expect(row.screen == CGSize(width: 430, height: 932))
        #expect(
            LockScreenRoom.rectangleRoom(width: 428, height: 926) == CGSize(width: 158, height: 60)
        )
        #expect(!LockScreenRoom.hasOwnRow(width: 428, height: 926))
        #expect(LockScreenRoom.row(width: 429).screen == CGSize(width: 430, height: 932))
        // Narrower than 428: the nearest smaller as before; 430 and up: its own or smaller.
        #expect(
            LockScreenRoom.row(width: 427, height: 926).screen == CGSize(width: 420, height: 912)
        )
        #expect(
            LockScreenRoom.row(width: 435, height: 940).screen == CGSize(width: 430, height: 932)
        )
        #expect(
            LockScreenRoom.row(width: 440, height: 956).screen == CGSize(width: 440, height: 956)
        )
        // The Inline text follows the row: the 430 phone's.
        let day = Date(timeIntervalSince1970: 1_797_000_000)
        #expect(
            InlineRoom.textRoom(screenWidth: 428, screenHeight: 926, date: day)
                == InlineRoom.textRoom(screenWidth: 430, screenHeight: 932, date: day)
        )
    }

    @Test func aScreenWithNoRowTakesTheNearestSmallerRow() {
        // The iPhone 16 and 15 (393 × 852) were not measured: the 390 × 844 row.
        #expect(
            LockScreenRoom.row(width: 393, height: 852).screen == CGSize(width: 390, height: 844)
        )
        #expect(!LockScreenRoom.hasOwnRow(width: 393, height: 852))
        // Wider than every row: the widest. Smaller than every row: the smallest.
        #expect(
            LockScreenRoom.row(width: 450, height: 1000).screen == CGSize(width: 440, height: 956)
        )
        #expect(
            LockScreenRoom.row(width: 320, height: 568).screen == CGSize(width: 375, height: 667)
        )
        // Of one width, the tallest no taller: a 414 × 736 screen is not the 414 × 896 phone.
        #expect(
            LockScreenRoom.row(width: 414, height: 736).screen == CGSize(width: 375, height: 667)
        )
        // With no height, the tallest row of the width.
        #expect(LockScreenRoom.row(width: 375).screen == CGSize(width: 375, height: 812))
        #expect(LockScreenRoom.hasOwnRow(width: 402))
    }

    @Test func whatTheWidgetMeasuredOnThisPhoneWins() {
        let measured = MeasuredRoom(width: 147, height: 57, screenWidth: 402)
        #expect(
            LockScreenRoom.rectangleRoom(
                width: 402,
                measured: measured
            ) == CGSize(width: 147, height: 57)
        )
        #expect(
            LockScreenRoom.rectangleRoom(
                width: 440,
                measured: measured
            ) == CGSize(width: 158, height: 60),
            "Taken on another phone: not used"
        )
        let circle = MeasuredRoom(width: 57, height: 57, screenWidth: 402)
        #expect(LockScreenRoom.circleRoom(width: 402, measured: circle) == 57)
    }

    @Test func aMeasurementThatCannotBeTheLockScreensIsNotBelieved() {
        let slot = CGSize(width: 160, height: 72)
        #expect(
            MeasuredRoom(
                width: 200,
                height: 60,
                screenWidth: 402
            ).room(inSlot: slot, screenWidth: 402) == nil,
            "Wider than the slot"
        )
        #expect(
            MeasuredRoom(
                width: 150,
                height: 90,
                screenWidth: 402
            ).room(inSlot: slot, screenWidth: 402) == nil,
            "Taller than the slot"
        )
        #expect(
            MeasuredRoom(
                width: 80,
                height: 40,
                screenWidth: 402
            ).room(inSlot: slot, screenWidth: 402) == nil,
            "Under two thirds of it: some other place drew the view"
        )
        #expect(
            MeasuredRoom(
                width: 160,
                height: 72,
                screenWidth: 402
            ).room(inSlot: slot, screenWidth: 402) == slot,
            "The whole slot can be believed: no margin at all"
        )
    }

    @Test func aSizeIsNotedOnlyWhenItIsOneAndIsNew() {
        #expect(MeasuredRoom.noting(size: .zero, screenWidth: 402, previous: nil) == nil)
        #expect(
            MeasuredRoom.noting(
                size: CGSize(width: 145, height: 57),
                screenWidth: 0,
                previous: nil
            ) == nil,
            "The app has not said which phone this is"
        )
        let first = MeasuredRoom.noting(
            size: CGSize(width: 145.3, height: 56.7),
            screenWidth: 402,
            previous: nil
        )
        #expect(first == MeasuredRoom(width: 145, height: 57, screenWidth: 402))
        #expect(
            MeasuredRoom.noting(
                size: CGSize(width: 145, height: 57),
                screenWidth: 402,
                previous: first
            ) == nil,
            "The same again: nothing to write"
        )
        #expect(
            MeasuredRoom.noting(
                size: CGSize(width: 148, height: 57),
                screenWidth: 402,
                previous: first
            )?.width == 148
        )
    }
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
            #expect(
                SharedStore.measuredRoom(.rectangle) == MeasuredRoom(
                    width: 145,
                    height: 57,
                    screenWidth: 402
                )
            )
            #expect(
                SharedStore.measuredRoom(.round)?.width == 57 && SharedStore.measuredRoom(
                    .inline
                ) == nil
            )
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
        return RoundFace.make(
            board: board,
            look: preset.look,
            line: nil,
            now: SampleBoard.now
        )
    }

    @Test func everyPresetWithASignPutsItWhereNoTextStands() throws {
        for preset in RoundPreset.builtIn {
            let face = try #require(face(preset, sign: .major), "\(preset.name)")
            #expect(face.sign == .major)
            if !face.pairs.isEmpty || face.top.isEmpty {
                #expect(
                    face.signPlace == .above,
                    "\(preset.name): nothing stands at the top, the sign has it"
                )
            } else {
                #expect(
                    face.signPlace == .inTopRow,
                    "\(preset.name): the sign leads the top row \"\(face.top)\" and is never laid over it"
                )
            }
        }
        let places = try RoundPreset.builtIn.map { try #require(face($0, sign: .minor)).signPlace }
        #expect(
            Dictionary(uniqueKeysWithValues: zip(RoundPreset.builtIn.map(\.id), places)) ==
            [
                "default": .inTopRow,
                "clock": .inTopRow,
                "nexttwo": .inTopRow,
                "twolines": .above,
                "arrival": .inTopRow,
                "bignumber": .above,
                "bare": .inTopRow,
                "ridetime": .inTopRow,
                "nightowl": .inTopRow
            ]
        )
    }

    @Test func withNoSignNothingChanges() throws {
        for preset in RoundPreset.builtIn {
            let face = try #require(face(preset, sign: .none))
            #expect(face.signPlace == .none && face.signClearance == 0)
        }
    }

    @Test func aSignAloneAtTheTopMovesTheTextDownAndTakesTheNumberAStepSmaller() {
        var face = RoundFace(
            label: "33rd",
            value: "4",
            unit: "min",
            bottom: "33rd"
        )
        #expect(face.valueSize == 38 && face.signClearance == 0)
        face.sign = .major
        #expect(face.signPlace == .above && face.valueSize == 32 && face.signClearance == 6)
        face.value = "Now"
        #expect(face.valueSize == 20)
        face.sign = .none
        #expect(face.valueSize == 24)
        // With a top row the sign is in that row: the number keeps its size.
        var stacked = RoundFace(
            label: "33rd",
            value: "4",
            top: "JSQ",
            bottom: "33rd"
        )
        #expect(stacked.valueSize == 26)
        stacked.sign = .minor
        #expect(
            stacked.signPlace == .inTopRow && stacked.valueSize == 26 && stacked.signClearance == 0
        )
        // Two lines stand in the middle of the circle, clear of the top: nothing moves.
        var two = RoundFace(
            pairs: [.init(label: "33rd", value: "4m"), .init(label: "WTC", value: "7m")],
            sign: .major
        )
        #expect(two.signPlace == .above && two.signClearance == 0)
        two.sign = .none
        #expect(two.signPlace == .none)
    }

    @Test(
        arguments: [("4", "", 38.0), ("14", "", 32.0), ("Now", "", 24.0), ("9:20", "", 20.0), ("4, 14", "m", 16.0), ("1h 5m", "", 20.0)] as [(String, String, Double)]
    )
    func theNumberIsAsLargeAsItsLengthAllows(value: String, suffix: String, size: Double) {
        let found: CGFloat = RoundFace(value: value, suffix: suffix).valueSize
        #expect(Double(found) == size, "\(value): \(found)")
    }
}

/// The debug row in Settings says what the widget measured and whether it is used.
@Suite("The widget room's debug row")
struct RoomReportTests {
    @Test func withNothingMeasuredTheTablesRoomIsUsedAndSaidSo() throws {
        let report = try #require(
            LockScreenRoom.report(
                .rectangle,
                width: 402,
                height: 874,
                measured: nil
            )
        )
        #expect(
            report == LockScreenRoom.Report(
                slot: CGSize(width: 162, height: 72),
                measured: nil,
                used: CGSize(width: 148, height: 58),
                source: .table
            )
        )
        let row = try #require(SettingsText.roomRow(.rectangle, report: report))
        #expect(row.title == "Rectangle room")
        #expect(
            row.detail == "Nothing measured yet: the widget has not been drawn on this phone. The previews use the room measured for this screen size, 148 × 58 (slot 162 × 72)."
        )
    }

    @Test func theCardsRowsCopyAsOneTextWithTheScreenFirst() {
        let text = SettingsText.roomCopy(
            screenWidth: 440,
            screenHeight: 956,
            rows: [("Rectangle room", "Measured 158 × 60."), ("Round room", "Measured 60 × 60.")]
        )
        #expect(
            text == "PathGlance widget room, 440 × 956 pt screen\nRectangle room: Measured 158 × 60.\nRound room: Measured 60 × 60."
        )
    }

    @Test func aMeasurementOnThisScreenIsBelievedAndUsed() throws {
        // The owner's iPhone 17 Pro Max, copied from the debug card on 2026-12-14.
        let measured = MeasuredRoom(width: 158, height: 60, screenWidth: 440)
        let report = try #require(
            LockScreenRoom.report(
                .rectangle,
                width: 440,
                height: 956,
                measured: measured
            )
        )
        #expect(report.source == .measured && report.used == CGSize(width: 158, height: 60))
        #expect(
            report.used == LockScreenRoom.rectangleRoom(width: 440, height: 956),
            "With nothing measured, the same room: the table's, measured in the simulator"
        )
        #expect(
            SettingsText.roomRow(.rectangle, report: report)?.detail == "Measured 158 × 60 on a 440-point screen. Believed: the previews use it (slot 174 × 76)."
        )
        let round = try #require(
            LockScreenRoom.report(
                .round,
                width: 440,
                measured: MeasuredRoom(width: 60, height: 60, screenWidth: 440)
            )
        )
        #expect(
            round.source == .measured && round.used == CGSize(width: 60, height: 60) && round.slot == CGSize(width: 76, height: 76)
        )
        #expect(SettingsText.roomRow(.round, report: round)?.title == "Round room")
    }

    @Test func aMeasurementFromAnotherScreenOrThatCannotBeTheLockScreensIsShownAndNotUsed() throws {
        let other = MeasuredRoom(width: 156, height: 60, screenWidth: 440)
        let report = try #require(
            LockScreenRoom.report(
                .rectangle,
                width: 402,
                height: 874,
                measured: other
            )
        )
        #expect(
            report.source == .notBelieved && report.used == CGSize(
                width: 148,
                height: 58
            ) && report.measured == other
        )
        #expect(
            SettingsText.roomRow(.rectangle, report: report)?.detail
            == "Measured 156 × 60 on a 440-point screen. Not believed for this screen's slot 162 × 72: the previews use the room measured for this screen size, 148 × 58."
        )
        let tiny = try #require(
            LockScreenRoom.report(
                .round,
                width: 402,
                measured: MeasuredRoom(width: 20, height: 20, screenWidth: 402)
            )
        )
        #expect(tiny.source == .notBelieved && tiny.used == CGSize(width: 58, height: 58))
    }

    @Test func inlineHasNoSlotAndNoRow() {
        #expect(LockScreenRoom.report(.inline, width: 402, measured: nil) == nil)
        #expect(SettingsText.roomRow(.inline, report: nil) == nil)
    }
}
