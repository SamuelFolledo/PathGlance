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

    @Test func thePresetsThatLedBeforeKeepTheirIdNameAndLook() {
        // Nothing saved on them is lost or shown under another name.
        let minutes = RoundPreset.builtIn[1], clock = InlinePreset.builtIn[1]
        #expect(minutes.id == "minutes" && minutes.name == "Minutes" && minutes.look == RoundLook())
        #expect(clock.id == "clock" && clock.name == "Clock times" && clock.look == InlineLook())
        #expect(Set(RoundPreset.builtIn.map(\.id)).count == RoundPreset.builtIn.count)
        #expect(Set(InlinePreset.builtIn.map(\.id)).count == InlinePreset.builtIn.count)
    }

    @Test func aLookThatMatchesBothIsTakenAsDefault() {
        // A phone with no stored preset id (a fresh install, or a build before ids).
        let rounds = RoundPreset.builtIn.map { (id: $0.id, look: $0.look) }
        let book = PresetBook.resolve(saved: RoundLook(), storedID: nil, storedEdits: [:], custom: nil, builtIn: rounds, fallback: rounds[0].id)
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
                    #expect(model.presetID(shape) == "default" && !model.isEdited(preset: "default", shape: shape))
                }
                model.selectPreset("bare", shape: .round)
                model.selectPreset("packed", shape: .inline)
                model.selectPreset("packed", shape: .rectangle)
                model.saveLook()
                model.restoreDefaults()
                for shape in WidgetShape.allCases {
                    #expect(model.presetID(shape) == "default")
                }
                #expect(model.roundLook == RoundLook() && model.inlineLook == InlineLook() && model.look == WidgetLook())
            }
        }

        @Test func aPhoneOnMinutesOrClockTimesStaysThereWithItsEdits() {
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
                UserDefaults.standard.set(try? JSONEncoder().encode(["minutes": round]), forKey: "roundPresetEdits")
                UserDefaults.standard.set(try? JSONEncoder().encode(["clock": inline]), forKey: "inlinePresetEdits")
                let model = AppModel()
                #expect(model.roundPresetID == "minutes" && model.roundLook == round && model.isEdited(preset: "minutes", shape: .round))
                #expect(model.inlinePresetID == "clock" && model.inlineLook == inline && model.isEdited(preset: "clock", shape: .inline))
                // The new first preset is there beside them, as built.
                #expect(!model.isEdited(preset: "default", shape: .round) && model.roundLook(forPreset: "default") == RoundLook())
                #expect(!model.isEdited(preset: "default", shape: .inline) && model.inlineLook(forPreset: "default") == InlineLook())
                #expect(!model.hasUnsavedLook)
            }
        }

        @Test func aPhoneOnMinutesUneditedStaysOnMinutes() {
            StoredState.fresh {
                UserDefaults.standard.set("minutes", forKey: "roundPresetID")
                UserDefaults.standard.set("clock", forKey: "inlinePresetID")
                let model = AppModel()
                #expect(model.roundPresetID == "minutes" && model.inlinePresetID == "clock")
            }
        }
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
        #expect(PageDotMetrics.label(noun: "Preset", page: 1, count: 17, names: ["Default", "Packed"]) == "Preset 2 of 17, Packed")
        #expect(PageDotMetrics.label(noun: "Page", page: 2, count: 3, names: []) == "Page 3 of 3")
        #expect(PageDotMetrics.label(noun: "Page", page: 0, count: 3, names: [""]) == "Page 1 of 3")
    }

    @Test func theInlineStripIsTallEnoughToSwipe() {
        #expect(StripMetrics.inlineSwipeHeight >= 44)
        #expect(StripMetrics.make(.inline, screenWidth: 440).itemHeight == StripMetrics.inlineLineHeight)
        // The chosen line's outline stands a little outside it and never reaches the next line.
        for width in StripMetricsTests.widths {
            let metrics = StripMetrics.make(.inline, screenWidth: width)
            #expect(metrics.outlineOutset > 0 && metrics.outlineOutset * 2 < metrics.spacing)
        }
    }
}
