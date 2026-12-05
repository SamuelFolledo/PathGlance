import Foundation
import SwiftUI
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

    @Test func theRowAlwaysReadsItsNumber() {
        #expect(trains.editing(8) == "8" && trains.editing(12) == "8", "The most is a number like the others")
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

/// A count row's two numbers: the saved one and the pending one in its field.
@Suite("Pending counts")
struct CountDraftsTests {
    private let trains = CountEntry(most: 8)
    private let row = "maxTimesStepper"

    /// Types `raw` over what the field holds, as the row does: through the entry's rules.
    private func type(_ raw: String, into drafts: inout CountDrafts, saved: Int) -> CountEntry.Typed {
        let typed = trains.typed(raw, from: drafts.text(row, saved: saved))
        drafts.type(row, text: typed.text, saved: saved)
        return typed
    }

    /// The owner's sequence of 2026-12-04, step for step. The saved number is 8 until Save.
    @Test func theOwnersSequence() {
        var drafts = CountDrafts()
        let saved = 8
        #expect(drafts.text(row, saved: saved) == "8" && !drafts.hasChange, "The field opens on the saved number, with no buttons")

        _ = type("", into: &drafts, saved: saved)
        #expect(drafts.text(row, saved: saved) == "" && !drafts.hasChange, "Erased: no buttons")

        let nine = type("9", into: &drafts, saved: saved)
        #expect(nine.corrected && drafts.text(row, saved: saved) == "8" && !drafts.hasChange, "9 is over the most: it shows 8, which is the saved number")

        _ = type("2", into: &drafts, saved: saved)
        #expect(drafts.text(row, saved: saved) == "2" && drafts.hasChange, "2 is not 8: buttons")

        drafts.rest(row)
        #expect(drafts.hasChange && drafts.text(row, saved: saved) == "2" && drafts.pending(row, saved: saved) == 2, "The keypad went: the buttons stay and the field still reads 2")
        #expect(saved == 8, "Nothing that reads the count has heard of the 2")

        // The field is opened again: nothing changes by that alone.
        #expect(drafts.hasChange && drafts.text(row, saved: saved) == "2", "Reopened: the buttons are still there, 2 is not 8")

        _ = type("4", into: &drafts, saved: saved)
        #expect(drafts.hasChange && drafts.changes == [row: 4])
        _ = type("2", into: &drafts, saved: saved)
        #expect(drafts.hasChange && drafts.changes == [row: 2], "2 again: still not 8, still buttons")
        _ = type("8", into: &drafts, saved: saved)
        #expect(!drafts.hasChange && drafts.changes.isEmpty, "8 is the saved number: no buttons")
        _ = type("", into: &drafts, saved: saved)
        #expect(!drafts.hasChange, "Erased: no buttons")
    }

    @Test func anEmptyFieldShowsTheSavedNumberAgainOnceTheKeypadGoes() {
        var drafts = CountDrafts()
        drafts.type(row, text: "", saved: 8)
        #expect(drafts.text(row, saved: 8) == "" && drafts.pending(row, saved: 8) == 8, "Empty while typed into; the stepper still counts from 8")
        drafts.rest(row)
        #expect(drafts.text(row, saved: 8) == "8" && drafts.drafts.isEmpty)
    }

    @Test func aNumberTypedBackToTheSavedOneIsForgottenAtRest() {
        var drafts = CountDrafts()
        drafts.type(row, text: "8", saved: 8)
        drafts.rest(row)
        #expect(drafts.drafts.isEmpty)
        drafts.type(row, text: "3", saved: 8)
        drafts.rest(row)
        #expect(drafts.drafts[row] == CountDrafts.Draft(text: "3", saved: 8), "A number that differs stays")
    }

    @Test func aRefusedZeroLeavesWhatWasPending() {
        var drafts = CountDrafts()
        _ = type("3", into: &drafts, saved: 8)
        let zero = type("0", into: &drafts, saved: 8)
        #expect(zero.refused && drafts.text(row, saved: 8) == "3" && drafts.changes == [row: 3])
    }

    @Test func eachRowIsComparedWithItsOwnSavedNumber() {
        var drafts = CountDrafts()
        drafts.type("a", text: "2", saved: 2)
        drafts.type("b", text: "", saved: 1)
        #expect(!drafts.hasChange)
        drafts.type("b", text: "2", saved: 1)
        #expect(drafts.hasChange && drafts.changes == ["b": 2], "Only what differs is handed to Save")
        drafts.clear()
        #expect(!drafts.hasChange && drafts.text("b", saved: 1) == "1")
    }
}

@MainActor @Suite("Typing a count: Save, Cancel")
struct CountEditSessionTests {
    /// A session whose Save writes into `saved`, as a screen's would.
    private func session(saved: [String: Int]) -> (CountEditSession, () -> [String: Int], () -> Int) {
        let session = CountEditSession()
        var numbers = saved
        var cancels = 0
        session.onSave = { changes in numbers.merge(changes) { _, new in new } }
        session.onCancel = { cancels += 1 }
        return (session, { numbers }, { cancels })
    }

    @Test func nothingButSaveChangesTheSavedNumber() {
        let (session, saved, _) = session(saved: ["a": 8])
        session.begin("a")
        #expect(session.isEditing && session.owner == "a" && !session.showsButtons, "The keypad opens without the buttons")
        session.type("a", text: "2", saved: 8)
        #expect(session.showsButtons && saved() == ["a": 8], "Typing changes only the field")
        session.end("a")
        #expect(!session.isEditing && session.showsButtons && saved() == ["a": 8], "A touch elsewhere: the keypad goes, the 2 stays pending")
        session.begin("a")
        #expect(session.showsButtons && session.drafts.text("a", saved: 8) == "2", "Opened again: nothing went away")
        session.save()
        #expect(saved() == ["a": 2] && !session.showsButtons && !session.isEditing, "Save: the pending number is the saved one, and the buttons go")
    }

    @Test func cancelPutsEveryRowBackAndTellsTheScreen() {
        let (session, saved, cancels) = session(saved: ["a": 8, "b": 1])
        session.begin("a")
        session.type("a", text: "2", saved: 8)
        session.begin("b")
        session.type("b", text: "3", saved: 1)
        #expect(session.owner == "b" && session.drafts.changes == ["a": 2, "b": 3], "Another row's field: the first keeps its pending number")
        session.cancel()
        #expect(saved() == ["a": 8, "b": 1] && cancels() == 1 && !session.showsButtons && !session.isEditing)
        #expect(session.drafts.text("a", saved: 8) == "8" && session.drafts.text("b", saved: 1) == "1")
    }

    @Test func theScreensOwnChangesShowTheSameButtons() {
        let (session, _, _) = session(saved: ["a": 8])
        session.barFrame = CGRect(x: 0, y: 500, width: 400, height: 60)
        #expect(session.shownBarFrame == nil)
        session.screenHasChanges = true
        session.begin("a")
        #expect(session.showsButtons && session.shownBarFrame == session.barFrame, "A tick waiting for Save is waiting over the keypad too")
        session.screenHasChanges = false
        session.type("a", text: "", saved: 8)
        #expect(!session.showsButtons, "An empty field is not a change")
    }

    @Test func theStepperChangesThePendingNumberOnly() {
        let (session, saved, _) = session(saved: ["a": 3])
        session.step("a", to: 4, saved: 3)
        #expect(session.showsButtons && session.drafts.pending("a", saved: 3) == 4 && saved() == ["a": 3])
        session.step("a", to: 3, saved: 3)
        #expect(!session.showsButtons && session.drafts.drafts.isEmpty, "Stepped back to the saved number: nothing is pending")
        session.begin("a")
        session.step("a", to: 4, saved: 3)
        #expect(session.drafts.text("a", saved: 3) == "4", "With the keypad up the field follows the stepper")
    }

    @Test func anotherTabOrAnotherPresetPutsTheKeypadAwayOrForgets() {
        let (session, _, _) = session(saved: ["a": 8])
        session.begin("a")
        session.type("a", text: "5", saved: 8)
        session.dismiss()
        #expect(!session.isEditing && session.drafts.changes == ["a": 5], "Another tab: the number waits in its field")
        session.dropDrafts()
        #expect(!session.showsButtons, "Another preset: the saved numbers changed under the rows")
        session.dismiss()
        session.end("b")
        #expect(!session.isEditing)
    }
}

/// The Widget tab's one pair of buttons, drawn for real: the bar tells the session what
/// Save and Cancel do and whether the tab has changes of its own.
@MainActor @Suite("The Widget tab's Cancel and Save")
struct LookSaveBarTests {
    @Test func theBarWiresTheSessionToTheTab() async {
        final class Box { var saved: [String: Int]?; var cancels = 0 }
        let box = Box()
        let session = CountEditSession()
        let bar = LookSaveBar(hasChanges: true, resetKey: AnyHashable(1)) { box.saved = $0 } onCancel: { box.cancels += 1 }
            .environmentObject(session)
        guard let scene = UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }).first else { return }
        let window = UIWindow(windowScene: scene)
        window.frame = CGRect(x: 0, y: 0, width: 300, height: 200)
        window.rootViewController = UIHostingController(rootView: bar)
        window.isHidden = false
        window.layoutIfNeeded()
        for _ in 0..<40 where !session.screenHasChanges { try? await Task.sleep(for: .milliseconds(25)) }
        #expect(session.screenHasChanges && session.showsButtons, "The tab's own unsaved changes show the buttons")
        session.type("maxTimesStepper", text: "2", saved: 8)
        session.save()
        #expect(box.saved == ["maxTimesStepper": 2], "Save hands the tab the pending numbers")
        session.cancel()
        #expect(box.cancels == 1)
        window.isHidden = true
    }
}
