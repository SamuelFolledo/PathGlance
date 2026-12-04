import Foundation
import Testing
@testable import PathGlance

/// What can be typed into a count's field (`CountRow`) and what it becomes.
@Suite("A typed count")
struct CountEntryTests {
    private let trains = CountEntry(most: 8, topMeans: "As many as fit")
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

    @Test func emptyAndZeroWaitForSaveWhileTyping() {
        #expect(trains.typed("") == CountEntry.Typed(text: "", value: nil))
        #expect(trains.typed("0") == CountEntry.Typed(text: "0", value: nil), "Nothing is applied for 0, and nothing is corrected yet")
        #expect(trains.typed("03") == CountEntry.Typed(text: "3", value: 3), "No zero in front of a digit")
        #expect(trains.typed("000").text == "0")
    }

    @Test func saveKeepsTheNumberHeldToTheRange() {
        #expect(trains.saved("5", before: 2) == CountEntry.Saved(value: 5))
        #expect(trains.saved("", before: 2) == CountEntry.Saved(value: 2), "Empty keeps the count from before")
        #expect(trains.saved("0", before: 2) == CountEntry.Saved(value: 1, corrected: true), "Under 1 becomes 1")
        #expect(trains.saved("20", before: 2) == CountEntry.Saved(value: 8, corrected: true))
        #expect(lines.saved("3", before: 1) == CountEntry.Saved(value: 3))
        #expect(lines.saved("abc", before: 2) == CountEntry.Saved(value: 2), "Nothing typed is nothing changed")
        #expect(lines.saved("", before: 9) == CountEntry.Saved(value: 3), "A count from before that is out of range is held to it too")
    }

    @Test func theTopValueReadsAsWordsAtRestAndAsADigitWhileTyping() {
        #expect(trains.resting(8) == "As many as fit" && trains.readsAsWords(8))
        #expect(trains.resting(12) == "As many as fit", "Anything at or over the most")
        #expect(trains.resting(7) == "7" && !trains.readsAsWords(7))
        #expect(trains.editing(8) == "8", "The field shows the digit")
        #expect(lines.resting(3) == "3" && !lines.readsAsWords(3))
        #expect(lines.resting(0) == "1" && lines.editing(0) == "1")
        // Typing 8 or more on the Rectangle gives "As many as fit".
        #expect(trains.resting(trains.saved(trains.typed("8").text, before: 3).value) == "As many as fit")
        #expect(trains.resting(trains.saved(trains.typed("30").text, before: 3).value) == "As many as fit")
    }

    @Test func roomIsHeldForEverythingTheRowCanRead() {
        #expect(trains.widest == ["8", "As many\nas fit"])
        #expect(lines.widest == ["3"])
        #expect(CountEntry.stacked("As many as fit") == "As many\nas fit" && CountEntry.stacked("3") == "3")
        #expect(CountEntry.stacked("Two words") == "Two words", "Two words still fit on one line")
        #expect(CountEntry(most: 0).most == 1, "A range always has 1 in it")
    }

    @Test func theWidgetTabsRowsUseIt() {
        #expect(CountEntry(most: Board.mostPerLine, topMeans: WidgetWords.asManyAsFit).resting(8) == "As many as fit")
        #expect(CountEntry(most: RoundLook.mostTrains).resting(2) == "2", "Round and Inline have a hard limit: their top value is a number")
        #expect(Board.mostPerLine == 8 && RoundLook.mostTrains == 2 && InlineLook.mostTrains == 4)
        #expect(WidgetStyle.mostLines == 3 && RoundLook.mostLines == 2 && InlineLook.mostLines == 2)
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

    @Test func openingAnotherRowCancelsTheOneBeingTyped() {
        let session = CountEditSession()
        var log: [String] = []
        session.begin("a", save: { log.append("save a") }, cancel: { log.append("cancel a") })
        session.begin("b", save: { log.append("save b") }, cancel: { log.append("cancel b") })
        #expect(log == ["cancel a"] && session.owner == "b" && session.isEditing)
        session.save()
        #expect(log == ["cancel a", "save b"])
    }

    @Test func cancelWithNothingBeingTypedDoesNothing() {
        let session = CountEditSession()
        session.cancel()
        session.save()
        #expect(!session.isEditing)
    }
}
