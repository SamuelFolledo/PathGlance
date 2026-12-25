import Foundation
import SwiftUI
import Testing
@testable import PathGlance

/// What can be typed into a count's field (`CountRow`) and what it becomes.
@Suite("A typed count")
struct CountEntryTests {
    private let trains = CountEntry(most: 8)
    private let lines = CountEntry(most: 3)

    @Test(
        arguments: [("abc", ""), ("1a", "1"), ("a1b2", "12"), (" 7 ", "7"), ("-3", "3"), ("2.5", "25"), ("٣", "3"), ("３", "3"), ("½", ""), ("²", ""),
        ("", ""), ("4\n", "4"), ("one 1", "1"), ("😀5", "5")]
    )
    func onlyDigitsGetIn(raw: String, digits: String) {
        #expect(CountEntry.digits(raw) == digits)
        #expect(CountEntry.digits(raw).allSatisfy { ("0"..."9").contains($0) })
    }

    @Test func aPasteOfLettersLeavesTheFieldWithoutThem() {
        #expect(lines.typed("abc") == CountEntry.Typed(text: "", value: nil))
        #expect(lines.typed("1a") == CountEntry.Typed(text: "1", value: 1))
        #expect(trains.typed("x5y") == CountEntry.Typed(text: "5", value: 5))
    }

    @Test func aPasteWithNoDigitInItChangesNothing() {
        #expect(!CountEntry.takes("abc") && !CountEntry.takes(" ") && !CountEntry.takes("½"))
        #expect(
            CountEntry.takes("") && CountEntry.takes("4") && CountEntry.takes("1a"),
            "A deletion and anything with a digit do"
        )
    }

    @Test func aNumberOverTheMostBecomesTheMostAndSaysSo() {
        #expect(
            lines.typed("9") == CountEntry.Typed(
                text: "3",
                value: 3,
                corrected: true
            )
        )
        #expect(
            trains.typed("12") == CountEntry.Typed(
                text: "8",
                value: 8,
                corrected: true
            )
        )
        #expect(
            trains.typed("8") == CountEntry.Typed(text: "8", value: 8),
            "The most itself is not a correction"
        )
        #expect(
            trains.typed("99999999999999999999") == CountEntry.Typed(
                text: "8",
                value: 8,
                corrected: true
            ),
            "A long paste is cut, not overflowed"
        )
        #expect(CountEntry(most: 12).typed("15").text == "12")
        #expect(
            CountEntry(most: 12).typed("1") == CountEntry.Typed(text: "1", value: 1),
            "On the way to 10, 11 or 12"
        )
    }

    @Test func anEmptyFieldWaitsUntilTypingEnds() {
        #expect(
            trains.typed("", from: "3") == CountEntry.Typed(text: "", value: nil),
            "Nothing is applied, and nothing is corrected"
        )
    }

    @Test(arguments: ["0", "00", "000", "0x", "٠"])
    func zeroIsRefusedAtOnceAndTheFieldGoesBackToWhatItHeld(raw: String) {
        #expect(
            trains.typed(raw, from: "3") == CountEntry.Typed(
                text: "3",
                value: 3,
                refused: true
            )
        )
        #expect(trains.typed(raw, from: "3").warns, "With the warning tap, as over the most")
        #expect(
            trains.typed(raw, from: "") == CountEntry.Typed(
                text: "",
                value: nil,
                refused: true
            ),
            "An emptied field stays empty"
        )
        #expect(
            trains.typed(raw) == CountEntry.Typed(
                text: "",
                value: nil,
                refused: true
            )
        )
    }

    @Test func aZeroInFrontOfADigitIsDroppedAndAZeroAfterOneIsPartOfTheNumber() {
        #expect(
            trains.typed("03", from: "3") == CountEntry.Typed(text: "3", value: 3),
            "Typed in front of a number it changes nothing, and warns of nothing"
        )
        #expect(
            trains.typed("05", from: "8") == CountEntry.Typed(text: "5", value: 5),
            "A pasted 05 is 5"
        )
        #expect(trains.typed("007", from: "8") == CountEntry.Typed(text: "7", value: 7))
        #expect(
            CountEntry(most: 12).typed("10", from: "1") == CountEntry.Typed(text: "10", value: 10)
        )
        #expect(
            trains.typed("30", from: "3") == CountEntry.Typed(
                text: "8",
                value: 8,
                corrected: true
            ),
            "30 is over the most, like any other number"
        )
        #expect(!trains.typed("5", from: "3").warns && trains.typed("9", from: "3").warns)
    }

    @Test func theRowAlwaysReadsItsNumber() {
        #expect(
            trains.editing(8) == "8" && trains.editing(12) == "8",
            "The most is a number like the others"
        )
        #expect(trains.editing(7) == "7")
        #expect(lines.editing(0) == "1")
        #expect(CountEntry(most: 0).most == 1, "A range always has 1 in it")
    }

    @Test func theWidgetTabsRowsUseIt() {
        #expect(CountEntry(most: Board.mostPerLine).editing(8) == "8")
        #expect(Board.mostPerLine == 8 && RoundLook.mostTrains == 2 && InlineLook.mostTrains == 4)
        #expect(WidgetStyle.mostLines == 3 && RoundLook.mostLines == 2 && InlineLook.mostLines == 2)
    }
}

/// A touch outside the field while a count is typed: when the keypad goes.
@Suite("A touch elsewhere while typing")
struct OutsideTouchTests {
    private let field = CGRect(
        x: 250,
        y: 400,
        width: 44,
        height: 32
    )
    private let bar = CGRect(
        x: 100,
        y: 500,
        width: 200,
        height: 40
    )

    private enum Step { case down(
        CGFloat,
        CGFloat,
        bar: Bool
    ), move(CGFloat, CGFloat), up }

    /// What each step of a touch answers: followed, or the keypad goes.
    private func run(_ steps: [Step]) -> [Bool] {
        var touch = OutsideTouch()
        return steps.map { step in
            switch step {
            case .down(let x, let y, let showsBar): return touch.began(
                at: CGPoint(x: x, y: y),
                field: field,
                bar: showsBar ? bar : nil
            )
            case .move(let x, let y): return touch.moved(to: CGPoint(x: x, y: y))
            case .up: return touch.ended()
            }
        }
    }

    @Test func aTapPutsTheKeypadAwayAsItLifts() {
        // A finger that only trembles is still a tap; the keypad goes once.
        #expect(
            run(
                [.down(
                    50,
                    200,
                    bar: false
                ), .move(53, 204), .up, .up]
            ) == [true, false, true, false]
        )
    }

    @Test func aTouchThatTravelsIsASwipeAndPutsItAwayOnce() {
        // Past the slop it is a scroll or a swipe: said then, and not again on the lift.
        #expect(
            run(
                [.down(
                    50,
                    200,
                    bar: false
                ), .move(50, 209), .move(50, 211), .move(50, 300), .up]
            ) == [true, false, true, false, false]
        )
        #expect(
            run(
                [.down(
                    50,
                    200,
                    bar: false
                ), .move(58, 207)]
            ) == [true, true],
            "Counted along the diagonal"
        )
        #expect(OutsideTouch.slop == 10)
    }

    @Test func aTouchOnTheFieldOrOnTheBarIsNotElsewhere() {
        #expect(
            run(
                [.down(
                    260,
                    410,
                    bar: true
                ), .move(260, 300), .up]
            ) == [false, false, false]
        )
        #expect(
            run(
                [.down(
                    150,
                    520,
                    bar: true
                ), .up]
            ) == [false, false],
            "Cancel and Save are showing"
        )
        #expect(
            run(
                [.down(
                    150,
                    520,
                    bar: false
                ), .up]
            ) == [true, true],
            "The bar is not showing: that place is the page's"
        )
    }

    @Test func aSecondFingerIsNotFollowed() {
        #expect(
            run(
                [.down(
                    50,
                    200,
                    bar: false
                ), .down(
                    80,
                    600,
                    bar: false
                ), .up, .down(
                    80,
                    600,
                    bar: false
                )]
            ) == [true, false, true, true]
        )
        var touch = OutsideTouch()
        touch.began(
            at: CGPoint(x: 50, y: 200),
            field: field,
            bar: nil
        )
        touch.began(
            at: CGPoint(x: 80, y: 600),
            field: field,
            bar: nil
        )
        #expect(touch.start == CGPoint(x: 50, y: 200))
    }
}

/// What a row's count becomes as its field is typed into.
@Suite("A typed count is the count at once")
struct TypedCountTests {
    private let trains = CountEntry(most: 8)

    /// The owner's sequence of 2026-12-04, with the count now following the field: the
    /// preset has 8 saved, and what differs from 8 is what Save is offered for.
    @Test func theOwnersSequenceAgainstTheSavedNumber() {
        let saved = 8
        var count = saved, field = "8"
        func type(_ raw: String) -> CountEntry.Typed {
            let typed = trains.typed(raw, from: field)
            field = typed.text
            if let value = trains.count(after: typed, saved: saved) { count = value }
            return typed
        }
        _ = type("")
        #expect(field == "" && count == 8, "Erased: the count is the saved number, nothing to save")
        #expect(
            type("9").corrected && field == "8" && count == 8,
            "9 is over the most: 8, which is the saved number"
        )
        _ = type("2")
        #expect(count == 2, "2 is not 8: the preview shows 2 and Save is offered")
        _ = type("4")
        #expect(count == 4)
        _ = type("8")
        #expect(count == 8, "Back at the saved number: nothing to save")
        _ = type("3")
        let zero = type("0")
        #expect(
            zero.refused && field == "3" && count == 3,
            "A refused zero changes neither the field nor the count"
        )
        _ = type("")
        #expect(count == 8, "Erased again: the saved number, not the 3 that was there")
    }

    /// The field as the keypad builds it: each digit joins the text there unless the
    /// next one is to take its place (`isFresh`), as `DigitField` does it.
    @Test func aDigitAfterACorrectionTakesThePlaceOfTheMost() {
        var field = "8", fresh = true
        func key(_ digit: String) {
            let proposed = CountEntry.proposed(
                current: field,
                range: NSRange(location: field.utf16.count, length: 0),
                replacement: digit,
                isFresh: fresh
            ) ?? field
            let typed = trains.typed(proposed, from: field)
            fresh = CountEntry.isFresh(after: typed, wasFresh: fresh)
            field = typed.text
        }
        key("9")
        #expect(field == "8", "9 is over the most")
        key("2")
        #expect(field == "2", "The 8 was not typed: the 2 takes its place, it does not make 82")
        key("4")
        #expect(field == "8", "24 was typed: over the most, 8")
        key("0")
        #expect(field == "8", "The 0 would take the 8's place alone: zero is refused, the 8 stays")
        #expect(
            CountEntry.isFresh(after: trains.typed("0", from: "3"), wasFresh: false) == false,
            "A refused zero leaves a field that was being typed into as it was"
        )
        #expect(CountEntry.isFresh(after: trains.typed("0", from: "3"), wasFresh: true))
        #expect(CountEntry.isFresh(after: trains.typed("3"), wasFresh: true) == false)
    }

    @Test func anErasedFieldGoesBackToASavedNumberHeldToTheRange() {
        #expect(trains.count(after: trains.typed(""), saved: 12) == 8)
        #expect(trains.count(after: trains.typed("5"), saved: 2) == 5)
        #expect(
            trains.count(after: trains.typed("0", from: ""), saved: 2) == nil,
            "Refused: nothing is written"
        )
    }
}

@MainActor @Suite("Typing a count: which field holds the keypad")
struct CountEditSessionTests {
    @Test func theFieldReadsWhatIsTypedWhileItHoldsTheKeypadAndTheCountOtherwise() {
        let session = CountEditSession()
        #expect(session.text("a", count: 8) == "8" && !session.isEditing)
        session.begin("a")
        #expect(
            session.isEditing && session.owner == "a" && session.text("a", count: 8) == "8",
            "Opened: it reads the count until something is typed"
        )
        session.type("a", text: "")
        #expect(session.text("a", count: 8) == "", "Erased: empty while it is typed into")
        #expect(session.text("b", count: 3) == "3", "Another row reads its own count")
        session.type("b", text: "5")
        #expect(session.typed == "", "A row that does not hold the keypad types nothing")
        session.end("a")
        #expect(
            !session.isEditing && session.text("a", count: 8) == "8",
            "The keypad went: the count again"
        )
    }

    @Test func theScreensSaveOrCancelPutsTheKeypadAway() {
        let session = CountEditSession()
        session.begin("a")
        session.type("a", text: "2")
        session.finish()
        #expect(!session.isEditing && session.typed == nil && session.text("a", count: 8) == "8")
        session.finish()
        #expect(!session.isEditing, "With no keypad up it changes nothing")
    }

    @Test func theStepperMovesTheFieldOnlyWhileItHoldsTheKeypad() {
        let session = CountEditSession()
        session.step("a", to: 4)
        #expect(session.typed == nil && session.text("a", count: 4) == "4")
        session.begin("a")
        session.type("a", text: "")
        session.step("a", to: 5)
        #expect(
            session.text("a", count: 5) == "5",
            "With the keypad up the field follows the stepper"
        )
    }

    @Test func anotherFieldTakesTheKeypad() {
        let session = CountEditSession()
        session.begin("a")
        session.type("a", text: "5")
        session.begin("b")
        #expect(
            session.owner == "b" && session.typed == nil,
            "Another field: nothing typed into it yet"
        )
        session.end("a")
        #expect(session.owner == "b", "The first field ending late takes nothing from the second")
    }
}
