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
        // The phones newer than the table: 440 (measured: 172 by 76), 402 and 420 (assumed).
        #expect(LockScreenRoom.row(width: 440, height: 956).rectangle == CGSize(width: 172, height: 76))
        #expect(LockScreenRoom.row(width: 402, height: 874) == LockScreenRoom.row(width: 393, height: 852).with(screen: CGSize(width: 393, height: 852)))
        #expect(LockScreenRoom.row(width: 420, height: 912).screen == CGSize(width: 414, height: 896))
        // With no height, a phone of today's tall shape: 375 is the 812-point phone, 414 the 896-point one.
        #expect(LockScreenRoom.row(width: 375).rectangle == CGSize(width: 157, height: 72))
        #expect(LockScreenRoom.row(width: 414).rectangle == CGSize(width: 160, height: 72))
        #expect(LockScreenRoom.row(width: 200).screen.width == 360)
    }

    @Test func withNoMeasurementTheRoomIsTheSlotsShareFromTheOwnersPhone() {
        #expect(LockScreenRoom.assumedRoom(slot: CGSize(width: 172, height: 76)) == CGSize(width: 156, height: 60), "What was measured: 8 points at every side there")
        #expect(LockScreenRoom.assumedRoom(slot: CGSize(width: 160, height: 72)) == CGSize(width: 145, height: 57))
        #expect(LockScreenRoom.assumedRoom(slot: CGSize(width: 157, height: 72)) == CGSize(width: 142, height: 57))
        #expect(LockScreenRoom.assumedRoom(slot: CGSize(width: 153, height: 68)) == CGSize(width: 139, height: 54))
        #expect(LockScreenRoom.rectangleRoom(width: 440) == CGSize(width: 156, height: 60) && LockScreenRoom.rectangleRoom(width: 402) == CGSize(width: 145, height: 57))
        #expect(LockScreenRoom.circleRoom(width: 440) == 60, "A 60-point circle in the 76-point slot, as in the photo")
        #expect(LockScreenRoom.circleRoom(width: 402) == 57 && LockScreenRoom.circleRoom(width: 375, height: 667) == 54)
        #expect(LockScreenRoom.circleRoom(width: 414) == 60, "A 76-point slot on a 414-point screen")
    }

    @Test func whatTheWidgetMeasuredOnThisPhoneWins() {
        let measured = MeasuredRoom(width: 148, height: 58, screenWidth: 402)
        #expect(LockScreenRoom.rectangleRoom(width: 402, measured: measured) == CGSize(width: 148, height: 58))
        #expect(LockScreenRoom.rectangleRoom(width: 440, measured: measured) == CGSize(width: 156, height: 60), "Taken on another phone: not used")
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
