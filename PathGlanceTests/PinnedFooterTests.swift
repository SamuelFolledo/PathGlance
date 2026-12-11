import Foundation
import SwiftUI
import Testing
@testable import PathGlance

/// The footer a tab pins above the tab bar: where it stands and what its buttons are.
@Suite("A tab's pinned footer")
struct PinnedFooterRulesTests {
    @Test func itStandsAboveTheBarAndInTheBarsPlaceOverAKeyboard() {
        #expect(PinnedFooterRules.place(hasFooter: false, isKeyboardUp: false) == .hidden)
        #expect(PinnedFooterRules.place(hasFooter: false, isKeyboardUp: true) == .hidden, "Nothing to save: the keypad has no bar over it")
        #expect(PinnedFooterRules.place(hasFooter: true, isKeyboardUp: false) == .aboveBar)
        #expect(PinnedFooterRules.place(hasFooter: true, isKeyboardUp: true) == .overKeyboard)
    }

    @Test func whatFloatsOverThePageStandsAboveTheFooter() {
        // A 40-point footer with 16 under it: a Back to top button is lifted by 56.
        #expect(PinnedFooterRules.clearance(place: .aboveBar, footerHeight: 40, below: 16) == 56)
        #expect(PinnedFooterRules.clearance(place: .hidden, footerHeight: 40, below: 16) == 0, "No footer: where it always was")
        #expect(PinnedFooterRules.clearance(place: .overKeyboard, footerHeight: 40, below: 16) == 0, "Over a keyboard the footer is not over the page")
        #expect(PinnedFooterRules.clearance(place: .aboveBar, footerHeight: 0, below: 16) == 16, "Before it is measured: at least the room under it")
        #expect(PinnedFooterRules.clearance(place: .aboveBar, footerHeight: -3, below: -1) == 0)
        // Whatever the footer's height, the button's lower edge is never under the footer's top.
        for height in stride(from: CGFloat(20), through: 120, by: 20) {
            #expect(PinnedFooterRules.clearance(place: .aboveBar, footerHeight: height, below: 16) >= height + 16)
        }
    }

    @Test func theBuiltInPairIsCancelAndSave() {
        var taps: [String] = []
        let cancel = PinnedFooterButton.cancel(id: "cancelLook", keyboardID: "countCancel") { taps.append("cancel") }
        let save = PinnedFooterButton.save(id: "saveLook", keyboardID: "countSave") { taps.append("save") }
        #expect(cancel.title == "Cancel" && cancel.role == .cancel && cancel.spoken == "Cancel changes" && cancel.symbol == "arrow.uturn.backward")
        #expect(save.title == "Save" && save.role == .confirm && save.spoken == nil && save.symbol == "checkmark")
        cancel.action()
        save.action()
        #expect(taps == ["cancel", "save"])
        #expect(PinnedFooterRules.identifier(save, place: .aboveBar) == "saveLook" && PinnedFooterRules.identifier(save, place: .overKeyboard) == "countSave")
        let plain = PinnedFooterButton.save(id: "saveStation") {}
        #expect(PinnedFooterRules.identifier(plain, place: .overKeyboard) == "saveStation", "With no name of its own over a keyboard it keeps its id")
    }

    @Test func twoFootersAreTheSameByWhatTheyShowNotByWhatTheirButtonsDo() {
        let first = PinnedFooterItem(id: "look", token: AnyHashable(0), buttons: [.save(id: "s") {}], content: nil)
        let again = PinnedFooterItem(id: "look", token: AnyHashable(0), buttons: [.save(id: "s") { _ = 1 }], content: nil)
        #expect(first == again)
        #expect(first != PinnedFooterItem(id: "station", token: AnyHashable(0), buttons: [.save(id: "s") {}], content: nil))
        #expect(first != PinnedFooterItem(id: "look", token: AnyHashable(0), buttons: [.cancel(id: "c") {}, .save(id: "s") {}], content: nil))
        let custom = PinnedFooterItem(id: "tip", token: AnyHashable(1), buttons: nil, content: AnyView(Text("3 of 5")))
        #expect(custom != PinnedFooterItem(id: "tip", token: AnyHashable(2), buttons: nil, content: AnyView(Text("4 of 5"))), "Any content says it changed with its token")
        #expect(custom != PinnedFooterItem(id: "tip", token: AnyHashable(1), buttons: nil, content: nil))
    }
}

/// Picking the station you leave from: stored at once without location, a draft with it.
@Suite("Picking the from station")
struct StationPickTests {
    @Test func withoutLocationAPickIsStoredAtOnce() {
        #expect(StationPick.outcome(picking: .hoboken, saved: nil, hasLocation: false) == .save(.hoboken))
        #expect(StationPick.outcome(picking: nil, saved: .hoboken, hasLocation: false) == .save(nil))
    }

    @Test func withLocationAPickIsADraftUntilSaved() {
        #expect(StationPick.outcome(picking: .hoboken, saved: nil, hasLocation: true) == .draft(StationDraft(station: .hoboken)))
        #expect(StationPick.outcome(picking: nil, saved: .hoboken, hasLocation: true) == .draft(StationDraft(station: nil)), "Back to the nearest is a pick like any other")
        #expect(StationPick.outcome(picking: .hoboken, saved: .hoboken, hasLocation: true) == .draft(nil), "The stored station again: nothing to save")
        #expect(StationPick.outcome(picking: nil, saved: nil, hasLocation: true) == .draft(nil))
    }

    @Test func theAppShowsTheDraftAndOffersTheButtonsWhileThereIsOne() {
        #expect(StationPick.shown(saved: .journalSquare, draft: StationDraft(station: .hoboken)) == .hoboken)
        #expect(StationPick.shown(saved: .journalSquare, draft: StationDraft(station: nil)) == nil, "The nearest, as a draft")
        #expect(StationPick.shown(saved: .journalSquare, draft: nil) == .journalSquare)
        #expect(StationPick.showsButtons(draft: StationDraft(station: nil)) && !StationPick.showsButtons(draft: nil))
    }

    @Test(arguments: [
        (StationPick.Event.anotherTab, true), (.fullScreenCover, true), (.relaunch, true),
        (.sheet, false), (.alert, false), (.menu, false), (.destination, false), (.background, false),
    ] as [(StationPick.Event, Bool)])
    func anUnsavedPickIsLetGoOnlyWhenTheTrainsViewTrulyGoesAway(event: StationPick.Event, leaves: Bool) {
        let draft = StationDraft(station: .hoboken)
        #expect(StationPick.leaves(event) == leaves)
        #expect(StationPick.draft(draft, after: event) == (leaves ? nil : draft))
        #expect(StationPick.draft(nil, after: event) == nil, "Nothing waiting: nothing comes of it")
        // Lost for whatever reason, the app shows the last saved station.
        #expect(StationPick.shown(saved: .journalSquare, draft: StationPick.draft(draft, after: event)) == (leaves ? .journalSquare : .hoboken))
    }

    @Test func everyEventHasAnAnswer() {
        #expect(StationPick.Event.allCases.count == 8, "A new event is added to the table above")
    }
}

extension StoredState {
    @MainActor @Suite("The from station waits for Save when location is on")
    struct StationDraftModelTests {
        @Test func leavingTheTrainsTabLetsAnUnsavedPickGo() {
            StoredState.fresh {
                let model = AppModel()
                model.select(.trains)
                model.chooseStation(.hoboken, hasLocation: true)
                model.stationLeft(.sheet)
                model.stationLeft(.background)
                model.browse(.worldTradeCenter, from: .hoboken)
                #expect(model.stationDraft == StationDraft(station: .hoboken), "A sheet, the background and another destination keep it")
                model.select(.trains)
                #expect(model.stationDraft != nil, "A second tap on Trains is not leaving")
                model.select(.issues)
                #expect(model.stationDraft == nil && model.station(nearest: .journalSquare) == .journalSquare, "Another tab: the last saved station, here the nearest")
                model.select(.trains)
                #expect(!StationPick.showsButtons(draft: model.stationDraft), "Back on Trains the pair is gone")
                #expect(model.manualStation == nil && SharedStore.manualStation == nil, "Nothing was stored on the way")
                // A saved pick is not a draft: it stays through a change of tab.
                model.chooseStation(.newport, hasLocation: true)
                model.saveStation()
                model.select(.widget)
                model.select(.trains)
                #expect(model.station(nearest: .journalSquare) == .newport)
                model.chooseStation(.hoboken, hasLocation: true)
                model.stationLeft(.fullScreenCover)
                #expect(model.station(nearest: .journalSquare) == .newport, "Covered by a whole screen: back to the saved station")
            }
        }

        @Test func withLocationThePickShowsAtOnceAndTheWidgetsWaitForSave() {
            StoredState.fresh {
                let model = AppModel()
                model.chooseStation(.hoboken, hasLocation: true)
                #expect(model.station(nearest: .journalSquare) == .hoboken, "The app shows it at once")
                #expect(model.manualStation == nil && SharedStore.manualStation == nil, "The stored station, which the widgets read, has not changed")
                #expect(StationPick.showsButtons(draft: model.stationDraft))
                model.cancelStation()
                #expect(model.station(nearest: .journalSquare) == .journalSquare && model.stationDraft == nil, "Cancel: the nearest again")
                model.chooseStation(.hoboken, hasLocation: true)
                model.saveStation()
                #expect(SharedStore.manualStation == .hoboken && model.stationDraft == nil && model.station(nearest: .journalSquare) == .hoboken)
                // Saved, it stays on Hoboken wherever the phone goes, as a manual pick always did.
                #expect(model.station(nearest: .newport) == .hoboken)
                // Back to the nearest is a draft too.
                model.chooseStation(nil, hasLocation: true)
                #expect(model.station(nearest: .newport) == .newport && SharedStore.manualStation == .hoboken)
                model.saveStation()
                #expect(SharedStore.manualStation == nil)
                model.saveStation()
                #expect(SharedStore.manualStation == nil, "With nothing waiting, Save changes nothing")
            }
        }

        @Test func withoutLocationThePickIsStoredAtOnceAsBefore() {
            StoredState.fresh {
                let model = AppModel()
                model.chooseStation(.newport)
                #expect(SharedStore.manualStation == .newport && model.stationDraft == nil)
            }
        }

        @Test func aDraftIsDroppedByARelaunchARestoreAndAPickWithoutLocation() {
            StoredState.fresh {
                let model = AppModel()
                model.chooseStation(.hoboken, hasLocation: true)
                #expect(AppModel().station(nearest: .journalSquare) == .journalSquare, "Never stored")
                model.restoreDefaults()
                #expect(model.stationDraft == nil)
                model.chooseStation(.hoboken, hasLocation: true)
                model.chooseStation(.newport, hasLocation: false)
                #expect(model.stationDraft == nil && SharedStore.manualStation == .newport)
            }
        }
    }
}
