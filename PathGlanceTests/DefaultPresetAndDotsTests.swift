import Foundation
import Testing
@testable import PathGlance

/// "Default" leads every shape's presets (2026-12-04), and the page dots under a strip
/// can be tapped.
@Suite("Default presets")
struct DefaultPresetTests {
    @Test func everyShapeStartsWithDefaultAtTheLookAFreshInstallHas() {
        #expect(WidgetPreset.builtIn.first.map { [$0.id, $0.name] } == ["default", "Default"])
        #expect(RoundPreset.builtIn.first.map { [$0.id, $0.name] } == ["default", "Default"])
        #expect(InlinePreset.builtIn.first.map { [$0.id, $0.name] } == ["default", "Default"])
        #expect(WidgetPreset.builtIn[0].look == WidgetLook())
        #expect(RoundPreset.builtIn[0].look == RoundLook())
        #expect(InlinePreset.builtIn[0].look == InlineLook())
    }

    @Test func thePresetsThatDrewTheSameAsDefaultAreGone() {
        // Default first, then A to Z by name (2026-12-10).
        #expect(
            RoundPreset.builtIn.map(\.id) == ["default", "arrival", "bare", "bignumber", "clock", "nexttwo", "nightowl", "ridetime", "twolines"]
        )
        #expect(
            InlinePreset.builtIn.map(\.id) == ["default", "arrival", "minutes", "nightowl", "packed", "ridetime", "three", "bothlines"]
        )
        #expect(
            RoundPreset.retired == ["minutes": "default"] && InlinePreset.retired == ["clock": "default"]
        )
        // No two presets of a shape draw the same any more.
        #expect(Set(RoundPreset.builtIn.map(\.look)).count == RoundPreset.builtIn.count)
        #expect(Set(InlinePreset.builtIn.map(\.look)).count == InlinePreset.builtIn.count)
        // What stays under the same id is another preset: Round's Clock time, Inline's Minutes.
        #expect(
            RoundPreset.builtIn.first { $0.id == "clock" }?.name == "Clock time" && InlinePreset.builtIn.first { $0.id == "minutes" }?.name == "Minutes"
        )
    }

    @Test func aLookThatMatchesBothIsTakenAsDefault() {
        // A phone with no stored preset id (a fresh install, or a build before ids).
        let rounds = RoundPreset.builtIn.map { (id: $0.id, look: $0.look) }
        let book = PresetBook.resolve(
            saved: RoundLook(),
            storedID: nil,
            storedEdits: [:],
            custom: nil,
            builtIn: rounds,
            fallback: rounds[0].id
        )
        #expect(book.selected == "default" && book.edits.isEmpty)
        #expect(RoundPreset.matching(RoundLook())?.id == "default")
    }
}

extension StoredState {
    @MainActor @Suite("Default presets, stored")
    struct StoredDefaultPresetTests {
        @Test func aFreshInstallAndRestoreDefaultsAreOnDefault() {
            StoredState.fresh {
                let model = AppModel()
                for shape in WidgetShape.allCases {
                    #expect(
                        model.presetID(shape) == "default" && !model.isEdited(
                            preset: "default",
                            shape: shape
                        )
                    )
                }
                model.selectPreset("bare", shape: .round)
                model.selectPreset("packed", shape: .inline)
                model.selectPreset("packed", shape: .rectangle)
                model.saveLook()
                model.restoreDefaults()
                for shape in WidgetShape.allCases {
                    #expect(model.presetID(shape) == "default")
                }
                #expect(
                    model.roundLook == RoundLook() && model.inlineLook == InlineLook() && model.look == WidgetLook()
                )
            }
        }

        @Test func aPhoneOnMinutesOrClockTimesMovesToDefaultWithItsEdits() {
            StoredState.fresh {
                // As the build before left it: on Minutes, edited, and on Clock times, edited.
                var round = RoundLook()
                round.skipNext = true
                var inline = InlineLook()
                inline.maxTrains = 3
                SharedStore.roundLook = round
                SharedStore.inlineLook = inline
                UserDefaults.standard.set("minutes", forKey: "roundPresetID")
                UserDefaults.standard.set("clock", forKey: "inlinePresetID")
                UserDefaults.standard.set(
                    try? JSONEncoder().encode(["minutes": round]),
                    forKey: "roundPresetEdits"
                )
                UserDefaults.standard.set(
                    try? JSONEncoder().encode(["clock": inline]),
                    forKey: "inlinePresetEdits"
                )
                let model = AppModel()
                #expect(
                    model.roundPresetID == "default" && model.roundLook == round && model.isEdited(
                        preset: "default",
                        shape: .round
                    )
                )
                #expect(
                    model.inlinePresetID == "default" && model.inlineLook == inline && model.isEdited(preset: "default", shape: .inline)
                )
                #expect(
                    SharedStore.roundLook == round && SharedStore.inlineLook == inline,
                    "The widgets go on showing what they showed"
                )
                #expect(!model.hasUnsavedLook)
                // Written down, so it is done once: the next launch finds nothing to move.
                #expect(UserDefaults.standard.string(forKey: "roundPresetID") == "default")
                #expect(UserDefaults.standard.string(forKey: "inlinePresetID") == "default")
                let again = AppModel()
                #expect(
                    again.roundPresetID == "default" && again.roundLook == round && again.inlinePresetID == "default" && again.inlineLook == inline
                )
                #expect(
                    again.roundPresets == model.roundPresets && again.inlinePresets == model.inlinePresets
                )
            }
        }

        @Test func aPhoneOnMinutesUneditedIsOnDefaultAsBuilt() {
            StoredState.fresh {
                UserDefaults.standard.set("minutes", forKey: "roundPresetID")
                UserDefaults.standard.set("clock", forKey: "inlinePresetID")
                let model = AppModel()
                #expect(model.roundPresetID == "default" && model.inlinePresetID == "default")
                #expect(model.roundLook == RoundLook() && model.inlineLook == InlineLook())
                #expect(
                    !model.isEdited(preset: "default", shape: .round) && !model.isEdited(
                        preset: "default",
                        shape: .inline
                    )
                )
            }
        }

        @Test func aPhoneThatNeverHadThemIsLeftAsItWas() {
            StoredState.fresh {
                var round = RoundLook(showsCircle: false)
                round.skipNext = true
                SharedStore.roundLook = round
                UserDefaults.standard.set("bare", forKey: "roundPresetID")
                UserDefaults.standard.set(
                    try? JSONEncoder().encode(["bare": round]),
                    forKey: "roundPresetEdits"
                )
                // Inline's Minutes is another preset under the id Round retired: it stays.
                SharedStore.inlineLook = InlineLook(showsMinutes: true)
                UserDefaults.standard.set("minutes", forKey: "inlinePresetID")
                let model = AppModel()
                #expect(
                    model.roundPresetID == "bare" && model.roundLook == round && model.roundPresets.edits.keys.sorted() == ["bare"]
                )
                #expect(
                    model.inlinePresetID == "minutes" && model.inlineLook == InlineLook(
                        showsMinutes: true
                    )
                )
            }
        }
    }
}

/// A preset removed because another draws the same hands over to it (`PresetBook.retiring`).
@Suite("Presets that were removed")
struct RetiredPresetTests {
    private let retired = ["minutes": "default"]
    private var edited: RoundLook { RoundLook(font: .serif) }
    private var other: RoundLook { RoundLook(font: .rounded, maxTrains: 2) }

    private func retiring(
        _ id: String?,
        _ edits: [String: RoundLook]
    ) -> (id: String?, edits: [String: RoundLook]) {
        PresetBook<RoundLook>.retiring(retired, storedID: id, storedEdits: edits)
    }

    @Test func theChosenOneMovesWithItsEdits() {
        let moved = retiring("minutes", ["minutes": edited, "bare": other])
        #expect(moved.id == "default" && moved.edits == ["default": edited, "bare": other])
    }

    @Test func theChosenOnesEditsWinOverTheTargetsOwn() {
        let moved = retiring("minutes", ["minutes": edited, "default": other])
        #expect(moved.id == "default" && moved.edits == ["default": edited])
    }

    @Test func chosenAndUneditedItLeavesTheTargetAsBuilt() {
        // The widget showed the preset as built, and goes on showing that.
        let moved = retiring("minutes", ["default": other])
        #expect(moved.id == "default" && moved.edits.isEmpty)
        #expect(retiring("minutes", [:]).id == "default")
    }

    @Test func notChosenItsEditsGoToATargetThatHasNoneAndIsNotInUse() {
        let moved = retiring("bare", ["minutes": edited])
        #expect(moved.id == "bare" && moved.edits == ["default": edited])
        #expect(
            retiring(nil, ["minutes": edited]).edits == ["default": edited],
            "A build before ids"
        )
    }

    @Test func notChosenItsEditsAreDroppedRatherThanChangeTheTarget() {
        #expect(
            retiring("bare", ["minutes": edited, "default": other]).edits == ["default": other],
            "The target has edits of its own"
        )
        let inUse = retiring("default", ["minutes": edited])
        #expect(
            inUse.id == "default" && inUse.edits.isEmpty,
            "The target is what the widget shows, as built"
        )
    }

    @Test func aPhoneThatNeverHadItIsGivenBackWhatItStored() {
        let same = retiring("bare", ["bare": other])
        #expect(same.id == "bare" && same.edits == ["bare": other])
        let fresh = retiring(nil, [:])
        #expect(fresh.id == nil && fresh.edits.isEmpty)
    }

    @Test(arguments: ["minutes", "bare", "default"])
    func doneTwiceItIsTheSameAsDoneOnce(chosen: String) {
        let once = retiring(chosen, ["minutes": edited, "bare": other])
        let twice = retiring(once.id, once.edits)
        #expect(twice.id == once.id && twice.edits == once.edits)
    }

    @Test func afterItTheBookIsOnTheTargetShowingWhatTheWidgetShowed() {
        let rounds = RoundPreset.builtIn.map { (id: $0.id, look: $0.look) }
        let moved = PresetBook<RoundLook>.retiring(
            RoundPreset.retired,
            storedID: "minutes",
            storedEdits: ["minutes": edited]
        )
        let book = PresetBook.resolve(
            saved: edited,
            storedID: moved.id,
            storedEdits: moved.edits,
            custom: nil,
            builtIn: rounds,
            fallback: "default"
        )
        #expect(book.selected == "default" && book.edits == ["default": edited])
        // Without it the removed preset's look would have been thrown away.
        let lost = PresetBook.resolve(
            saved: edited,
            storedID: "minutes",
            storedEdits: ["minutes": edited],
            custom: nil,
            builtIn: rounds,
            fallback: "default"
        )
        #expect(lost.edits.isEmpty)
    }
}

@Suite("Page dots and the Inline strip")
struct PageDotTests {
    @Test func aDotsTouchIsTallEnoughAndNoWiderThanItsShare() {
        #expect(PageDotMetrics.hitHeight >= 44)
        #expect(PageDotMetrics.pitch == PageDotMetrics.dot + PageDotMetrics.spacing)
        #expect(PageDotMetrics.dot == 6 && PageDotMetrics.spacing == 6, "The dots look as they did")
    }

    @Test func aDotSaysWhichPageItGoesTo() {
        #expect(
            PageDotMetrics.label(
                noun: "Preset",
                page: 1,
                count: 17,
                names: ["Default", "Packed"]
            ) == "Preset 2 of 17, Packed"
        )
        #expect(
            PageDotMetrics.label(
                noun: "Page",
                page: 2,
                count: 3,
                names: []
            ) == "Page 3 of 3"
        )
        #expect(
            PageDotMetrics.label(
                noun: "Page",
                page: 0,
                count: 3,
                names: [""]
            ) == "Page 1 of 3"
        )
    }

    @Test func theInlineStripIsTallEnoughToSwipe() {
        #expect(StripMetrics.inlineSwipeHeight >= 44)
        #expect(
            StripMetrics.make(.inline, screenWidth: 440).itemHeight == StripMetrics.inlineLineHeight
        )
        // The chosen line's outline stands a little outside it and never reaches the next line.
        for width in StripMetricsTests.widths {
            let metrics = StripMetrics.make(.inline, screenWidth: width)
            #expect(metrics.outlineOutset > 0 && metrics.outlineOutset * 2 < metrics.spacing)
        }
    }
}
