import Foundation
import Testing
@testable import PathGlance

/// What can be typed into a count's field (`CountRow`) and what it becomes.
@Suite("A typed count")
struct CountEntryTests {
    private let trains = CountEntry(most: 8)
    private let lines = CountEntry(most: 3)

    @Test(arguments: [("abc", ""), ("1a", "1"), ("a1b2", "12"), (" 7 ", "7"), ("-3", "3"), ("2.5", "25"), ("٣", "3"), ("３", "3"), ("½", ""), ("²", ""),
                      ("", ""), ("4\n", "4"), ("one 1", "1"), ("😀5", "5")])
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
        #expect(CountEntry.takes("") && CountEntry.takes("4") && CountEntry.takes("1a"), "A deletion and anything with a digit do")
    }

    @Test func aNumberOverTheMostBecomesTheMostAndSaysSo() {
        #expect(lines.typed("9") == CountEntry.Typed(text: "3", value: 3, corrected: true))
        #expect(trains.typed("12") == CountEntry.Typed(text: "8", value: 8, corrected: true))
        #expect(trains.typed("8") == CountEntry.Typed(text: "8", value: 8), "The most itself is not a correction")
        #expect(trains.typed("99999999999999999999") == CountEntry.Typed(text: "8", value: 8, corrected: true), "A long paste is cut, not overflowed")
        #expect(CountEntry(most: 12).typed("15").text == "12")
        #expect(CountEntry(most: 12).typed("1") == CountEntry.Typed(text: "1", value: 1), "On the way to 10, 11 or 12")
    }

    @Test func anEmptyFieldWaitsUntilTypingEnds() {
        #expect(trains.typed("", from: "3") == CountEntry.Typed(text: "", value: nil), "Nothing is applied, and nothing is corrected")
    }

    @Test(arguments: ["0", "00", "000", "0x", "٠"])
    func zeroIsRefusedAtOnceAndTheFieldGoesBackToWhatItHeld(raw: String) {
        #expect(trains.typed(raw, from: "3") == CountEntry.Typed(text: "3", value: 3, refused: true))
        #expect(trains.typed(raw, from: "3").warns, "With the warning tap, as over the most")
        #expect(trains.typed(raw, from: "") == CountEntry.Typed(text: "", value: nil, refused: true), "An emptied field stays empty")
        #expect(trains.typed(raw) == CountEntry.Typed(text: "", value: nil, refused: true))
    }

    @Test func aZeroInFrontOfADigitIsDroppedAndAZeroAfterOneIsPartOfTheNumber() {
        #expect(trains.typed("03", from: "3") == CountEntry.Typed(text: "3", value: 3), "Typed in front of a number it changes nothing, and warns of nothing")
        #expect(trains.typed("05", from: "8") == CountEntry.Typed(text: "5", value: 5), "A pasted 05 is 5")
        #expect(trains.typed("007", from: "8") == CountEntry.Typed(text: "7", value: 7))
        #expect(CountEntry(most: 12).typed("10", from: "1") == CountEntry.Typed(text: "10", value: 10))
        #expect(trains.typed("30", from: "3") == CountEntry.Typed(text: "8", value: 8, corrected: true), "30 is over the most, like any other number")
        #expect(!trains.typed("5", from: "3").warns && trains.typed("9", from: "3").warns)
    }

    @Test func whatIsKeptWhenTypingEndsIsHeldToTheRange() {
        #expect(trains.saved("5", before: 2) == CountEntry.Saved(value: 5))
        #expect(trains.saved("8", before: 2) == CountEntry.Saved(value: 8), "The most is the plain number")
        #expect(trains.saved("", before: 2) == CountEntry.Saved(value: 2), "Empty keeps the count from before")
        #expect(trains.saved("0", before: 2) == CountEntry.Saved(value: 1, corrected: true), "The field never holds it; if it did, under 1 becomes 1")
        #expect(trains.saved("20", before: 2) == CountEntry.Saved(value: 8, corrected: true))
        #expect(lines.saved("3", before: 1) == CountEntry.Saved(value: 3))
        #expect(lines.saved("abc", before: 2) == CountEntry.Saved(value: 2), "Nothing typed is nothing changed")
        #expect(lines.saved("", before: 9) == CountEntry.Saved(value: 3), "A count from before that is out of range is held to it too")
    }

    @Test func theRowAlwaysReadsItsNumber() {
        #expect(trains.editing(8) == "8" && trains.editing(12) == "8", "The most is a number like the others")
        #expect(trains.editing(7) == "7")
        #expect(lines.editing(0) == "1")
        #expect(CountEntry(most: 0).most == 1, "A range always has 1 in it")
    }

    @Test func cancelAndSaveAreOfferedOnceTheFieldReadsAnotherNumber() {
        #expect(!trains.differs("3", before: 3), "The keypad has just opened")
        #expect(trains.differs("4", before: 3))
        #expect(trains.differs("", before: 3), "An emptied field: Cancel is the plain way back")
        #expect(!trains.differs(trains.typed("0", from: "3").text, before: 3), "A refused zero changed nothing")
        #expect(!trains.differs(trains.typed("9", from: "8").text, before: 8), "Over the most, on the most already")
        #expect(!trains.differs("8", before: 12), "A count over the most reads as the most")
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
    private let field = CGRect(x: 250, y: 400, width: 44, height: 32)
    private let bar = CGRect(x: 100, y: 500, width: 200, height: 40)

    private enum Step { case down(CGFloat, CGFloat, bar: Bool), move(CGFloat, CGFloat), up }

    /// What each step of a touch answers: followed, or the keypad goes.
    private func run(_ steps: [Step]) -> [Bool] {
        var touch = OutsideTouch()
        return steps.map { step in
            switch step {
            case .down(let x, let y, let showsBar): return touch.began(at: CGPoint(x: x, y: y), field: field, bar: showsBar ? bar : nil)
            case .move(let x, let y): return touch.moved(to: CGPoint(x: x, y: y))
            case .up: return touch.ended()
            }
        }
    }

    @Test func aTapPutsTheKeypadAwayAsItLifts() {
        // A finger that only trembles is still a tap; the keypad goes once.
        #expect(run([.down(50, 200, bar: false), .move(53, 204), .up, .up]) == [true, false, true, false])
    }

    @Test func aTouchThatTravelsIsASwipeAndPutsItAwayOnce() {
        // Past the slop it is a scroll or a swipe: said then, and not again on the lift.
        #expect(run([.down(50, 200, bar: false), .move(50, 209), .move(50, 211), .move(50, 300), .up]) == [true, false, true, false, false])
        #expect(run([.down(50, 200, bar: false), .move(58, 207)]) == [true, true], "Counted along the diagonal")
        #expect(OutsideTouch.slop == 10)
    }

    @Test func aTouchOnTheFieldOrOnTheBarIsNotElsewhere() {
        #expect(run([.down(260, 410, bar: true), .move(260, 300), .up]) == [false, false, false])
        #expect(run([.down(150, 520, bar: true), .up]) == [false, false], "Cancel and Save are showing")
        #expect(run([.down(150, 520, bar: false), .up]) == [true, true], "The bar is not showing: that place is the page's")
    }

    @Test func aSecondFingerIsNotFollowed() {
        #expect(run([.down(50, 200, bar: false), .down(80, 600, bar: false), .up, .down(80, 600, bar: false)]) == [true, false, true, true])
        var touch = OutsideTouch()
        touch.began(at: CGPoint(x: 50, y: 200), field: field, bar: nil)
        touch.began(at: CGPoint(x: 80, y: 600), field: field, bar: nil)
        #expect(touch.start == CGPoint(x: 50, y: 200))
    }
}

@MainActor @Suite("Typing a count: Save, Cancel")
struct CountEditSessionTests {
    @Test func saveAndCancelEachRunOnceAndEndTheEdit() {
        let session = CountEditSession()
        var saved = 0, cancelled = 0
        #expect(!session.isEditing)
        session.begin("a", save: { saved += 1 }, cancel: { cancelled += 1 })
        #expect(session.isEditing && session.owner == "a")
        session.save()
        session.save()
        session.cancel()
        #expect(saved == 1 && cancelled == 0 && !session.isEditing && session.owner == nil)

        session.begin("a", save: { saved += 1 }, cancel: { cancelled += 1 })
        session.cancel()
        session.cancel()
        #expect(saved == 1 && cancelled == 1 && !session.isEditing)
    }

    @Test func openingAnotherRowKeepsTheNumberOfTheOneBeingTyped() {
        let session = CountEditSession()
        var log: [String] = []
        session.begin("a", save: { log.append("save a") }, cancel: { log.append("cancel a") })
        session.begin("b", save: { log.append("save b") }, cancel: { log.append("cancel b") })
        #expect(log == ["save a"] && session.owner == "b" && session.isEditing, "Only Cancel discards")
        session.cancel()
        #expect(log == ["save a", "cancel b"])
    }

    @Test func cancelAndSaveShowOnlyWhileTheFieldDiffers() {
        let session = CountEditSession()
        session.barFrame = CGRect(x: 0, y: 500, width: 400, height: 60)
        session.begin("a", save: {}, cancel: {})
        #expect(session.isEditing && !session.hasChange && session.shownBarFrame == nil, "The keypad opens without them")
        session.changed("b", differs: true)
        #expect(!session.hasChange, "Only the row being typed into says")
        session.changed("a", differs: true)
        #expect(session.hasChange && session.shownBarFrame == session.barFrame)
        session.changed("a", differs: false)
        #expect(!session.hasChange, "Typed back to the row's number")
        session.changed("a", differs: true)
        session.save()
        #expect(!session.hasChange && !session.isEditing)
        session.begin("a", save: {}, cancel: {})
        #expect(!session.hasChange, "The next edit starts without them")
    }

    @Test func cancelWithNothingBeingTypedDoesNothing() {
        let session = CountEditSession()
        session.cancel()
        session.save()
        #expect(!session.isEditing)
    }
}
