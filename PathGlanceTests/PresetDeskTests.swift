import Foundation
import Testing
@testable import PathGlance

/// One shape's presets as the Widget tab works on them: saved, viewed, drafts.
@Suite("Preset drafts: preview at once, widget on Save")
struct PresetDeskTests {
    private func desk() -> PresetDesk<RoundLook> {
        PresetDesk(
            book: PresetBook(selected: "default"),
            builtIn: RoundPreset.builtIn.map { (id: $0.id, look: $0.look) }
        )
    }

    @Test func aFreshDeskViewsThePresetInUseAndOffersNothing() {
        let desk = desk()
        #expect(
            desk.viewed == "default" && desk.inUse == "default" && !desk.showsButtons && !desk.hasAnythingUnsaved
        )
        #expect(
            desk.look("default") == RoundLook() && desk.savedLook("no-such") == nil && desk.look("no-such") == nil
        )
    }

    @Test func anEditShowsAtOnceAndIsNotSaved() {
        var desk = desk()
        var look = RoundLook()
        look.trains = 2
        desk.edit(look)
        #expect(desk.look("default")?.trains == 2, "The card draws saved plus draft")
        #expect(
            desk.savedLook("default") == RoundLook() && desk.book.edits.isEmpty,
            "The widget has heard of nothing"
        )
        #expect(
            desk.showsButtons && desk.hasDraft("default") && !desk.isUnsaved("default"),
            "Viewed: buttons, and no unsaved mark"
        )
        desk.edit(RoundLook())
        #expect(
            !desk.showsButtons && desk.drafts.isEmpty,
            "Changed back to what is saved: nothing to save"
        )
    }

    @Test func viewingAnotherPresetWaitsForSaveToo() {
        var desk = desk()
        desk.view("clock")
        #expect(
            desk.showsButtons && desk.inUse == "default",
            "Not the one in use: Save is how it becomes that"
        )
        desk.view("no-such-preset")
        #expect(desk.viewed == "clock")
        desk.save()
        #expect(
            desk.inUse == "clock" && !desk.showsButtons && desk.book.edits.isEmpty,
            "As built, so no edits are kept"
        )
    }

    @Test func saveAndCancelActOnTheViewedPresetOnly() {
        var desk = desk()
        var edited = RoundLook()
        edited.skipNext = true
        desk.edit(edited)
        desk.view("clock")
        var clock = RoundPreset.builtIn[1].look
        clock.showsPeriod = true
        desk.edit(clock)
        #expect(desk.isUnsaved("default") && !desk.isUnsaved("clock"))
        desk.save()
        #expect(desk.inUse == "clock" && desk.book.edits == ["clock": clock] && !desk.showsButtons)
        #expect(
            desk.isUnsaved("default") && desk.look("default") == edited,
            "The other preset keeps its draft and its mark"
        )
        desk.view("default")
        #expect(desk.showsButtons && !desk.isUnsaved("default"))
        desk.cancel()
        #expect(
            desk.viewed == "clock" && desk.drafts.isEmpty && !desk.showsButtons,
            "Cancel drops this draft and goes back to the preset in use"
        )
        #expect(desk.look("default") == RoundLook())
    }

    @Test func cancelOnThePresetInUseStaysOnIt() {
        var desk = desk()
        var edited = RoundLook()
        edited.skipNext = true
        desk.edit(edited)
        desk.cancel()
        #expect(desk.viewed == "default" && !desk.hasAnythingUnsaved)
    }

    @Test func cancelOnAPresetOnlyViewedGoesBackToTheOneInUseWithItsDraft() {
        var desk = desk()
        var edited = RoundLook()
        edited.skipNext = true
        desk.edit(edited)
        desk.view("clock")
        desk.cancel()
        #expect(
            desk.viewed == "default" && desk.showsButtons && desk.look("default") == edited,
            "The preset in use still holds its own draft"
        )
    }

    @Test func theLineIsPartOfAPresetsDraft() {
        var desk = desk()
        desk.choose(line: .worldTradeCenter)
        #expect(
            desk.line("default") == .worldTradeCenter && desk.savedLine == nil && desk.showsButtons
        )
        #expect(desk.line("clock") == nil, "Another preset follows the saved line")
        desk.choose(line: nil)
        #expect(!desk.showsButtons, "Back at the saved line: nothing to save")
        desk.choose(line: .newark)
        desk.view("clock")
        desk.choose(line: .worldTradeCenter)
        desk.save()
        #expect(
            desk.savedLine == .worldTradeCenter && desk.line("default") == .newark && desk.isUnsaved("default")
        )
        desk.view("default")
        desk.choose(line: .worldTradeCenter)
        #expect(!desk.hasDraft("default"), "The line now saved is no change")
    }

    @Test func aDraftThatChoseTheLineNowSavedHasNothingLeft() {
        var desk = desk()
        desk.choose(line: .newark)
        desk.view("clock")
        desk.choose(line: .newark)
        desk.save()
        #expect(desk.savedLine == .newark && desk.inUse == "clock" && desk.drafts.isEmpty)
    }

    @Test func restoreIsADraftLikeAnyOther() {
        var book = PresetBook<RoundLook>(selected: "default")
        var saved = RoundLook()
        saved.font = .serif
        book.save(saved, for: "default", builtIn: RoundLook())
        var desk = PresetDesk(
            book: book,
            builtIn: RoundPreset.builtIn.map { (id: $0.id, look: $0.look) }
        )
        #expect(desk.differsFromBuiltIn("default") && !desk.showsButtons)
        desk.restore()
        #expect(
            desk.look(
                "default"
            ) == RoundLook() && desk.showsButtons && desk.savedLook("default") == saved
        )
        desk.save()
        #expect(desk.book.edits.isEmpty && !desk.differsFromBuiltIn("default"))
    }
}

extension StoredState {
    /// The owner's scenario of 2026-12-11, on the model, with what the widgets have
    /// after each step.
    @MainActor @Suite("Preset drafts on the Widget tab")
    struct PresetDraftScenarioTests {
        @Test func roundAEditedThenRoundBThenBackSaveThenRectangleA() {
            StoredState.fresh {
                let model = AppModel()
                let builtRound = RoundLook(), builtRectangle = WidgetLook()

                // 1. Round A (Default, the one in use) is edited.
                model.selectPreset("default", shape: .round)
                model.roundLook.trains = 2
                #expect(
                    model.roundLook(forPreset: "default").trains == 2,
                    "Its preview shows it at once"
                )
                #expect(
                    model.showsSaveButtons(.round) && !model.showsSaveButtons(.rectangle) && !model.showsSaveButtons(.inline)
                )
                #expect(
                    SharedStore.roundLook == builtRound,
                    "The widget keeps the last saved values"
                )

                // 2. Round B is viewed: A keeps its changes and carries the mark.
                model.selectPreset("clock", shape: .round)
                #expect(
                    model.isUnsaved(
                        preset: "default",
                        shape: .round
                    ) && model.roundLook(forPreset: "default").trains == 2
                )
                #expect(
                    model.showsSaveButtons(.round),
                    "B is not the preset in use: choosing it waits for Save too"
                )
                #expect(
                    model.roundPresets.selected == "default" && SharedStore.roundLook == builtRound,
                    "Viewing B does not switch the widget"
                )

                // 3. Back to A: its buttons are back, its mark is gone.
                model.selectPreset("default", shape: .round)
                #expect(
                    model.showsSaveButtons(.round) && !model.isUnsaved(preset: "default", shape: .round) && model.roundLook.trains == 2
                )

                // 4. Save: the widget has A with its changes; nothing is unsaved on Round.
                model.saveLook(.round)
                #expect(
                    SharedStore.roundLook.trains == 2 && model.roundPresets.selected == "default"
                )
                #expect(!model.showsSaveButtons(.round) && !model.hasUnsavedLook)
                #expect(
                    SharedStore.widgetLook == builtRectangle,
                    "Save on Round's page sends nothing for the Rectangle"
                )

                // 5. Rectangle A: the same rule on another shape, with its own saved state.
                model.look.style.maxTimes = 2
                #expect(model.showsSaveButtons(.rectangle) && !model.showsSaveButtons(.round))
                #expect(
                    model.look(
                        forPreset: "default"
                    ).style.maxTimes == 2 && SharedStore.widgetLook == builtRectangle
                )
                model.selectPreset("packed", shape: .rectangle)
                #expect(model.isUnsaved(preset: "default", shape: .rectangle))
                model.cancelLook(.rectangle)
                #expect(
                    model.presetID == "default" && model.showsSaveButtons(.rectangle),
                    "Cancel on Packed goes back to Default, which holds its own draft"
                )
                model.cancelLook(.rectangle)
                #expect(
                    !model.hasUnsavedLook && SharedStore.widgetLook == builtRectangle && SharedStore.roundLook.trains == 2
                )
            }
        }

        @Test func aRelaunchDropsEveryDraftViewedOrNot() {
            StoredState.fresh {
                let model = AppModel()
                model.roundLook.trains = 2
                model.selectPreset("clock", shape: .round)
                model.roundLook.skipNext = true
                model.look.font = .serif
                model.inlineLine = .newark
                #expect(model.hasUnsavedLook)
                let next = AppModel()
                #expect(
                    !next.hasUnsavedLook && next.roundPresetID == "default" && next.roundLook == RoundLook()
                )
                // Clock time by its id: since 2026-12-10 the presets after Default are A to Z.
                let clock = RoundPreset.builtIn.first { $0.id == "clock" }?.look
                #expect(next.roundLook(forPreset: "clock") == clock)
                #expect(next.look == WidgetLook() && next.inlineLine == nil)
            }
        }

        @Test func restoreDefaultsDropsEveryDraft() {
            StoredState.fresh {
                let model = AppModel()
                model.roundLook.trains = 2
                model.selectPreset("packed", shape: .rectangle)
                model.restoreDefaults(keeping: [.presets])
                #expect(!model.hasUnsavedLook && model.presetID == "default")
            }
        }

        @Test func saveSendsTheLineWithItsShapeOnly() {
            StoredState.fresh {
                let model = AppModel()
                model.roundLine = .worldTradeCenter
                model.inlineLine = .newark
                model.saveLook(.inline)
                #expect(
                    SharedStore.inlineLine == .newark && SharedStore.roundLine == nil && model.showsSaveButtons(.round)
                )
                model.cancelLook(.round)
                #expect(model.roundLine == nil && !model.hasUnsavedLook)
            }
        }
    }
}
