import Foundation
import SwiftUI
import Testing
@testable import PathGlance

extension StoredState {
/// What the app does with a tap, apart from drawing it: where it goes, what it remembers
/// and what it puts back.
@MainActor @Suite struct AppModelTests {
    // MARK: Tabs and the starting station

    @Test func tappingTheTabAlreadyShowingResetsIt() {
        StoredState.fresh {
            let model = AppModel()
            #expect(model.tab == .trains)
            model.select(.issues)
            #expect(
                model.tab == .issues && model.resetCount.isEmpty,
                "Going to another tab resets nothing"
            )
            model.select(.issues)
            #expect(model.resetCount[.issues] == 1)

            // On Trains the reset also leaves the station a widget sent us to, and goes back to now.
            model.open(origin: .harrison, target: .worldTradeCenter)
            #expect(model.tab == .trains && model.visitingStation == .harrison)
            let jumps = model.jumpCount
            model.listAnchor = Fixture.date("2026-11-20 09:00")
            model.select(.trains)
            #expect(model.visitingStation == nil)
            #expect(model.jumpCount == jumps + 1)
            #expect(abs(model.listAnchor.timeIntervalSinceNow) < 5)
            #expect(model.resetCount[.trains] == 1)
        }
    }

    @Test func theStartingStationIsTheWidgetsThenTheChosenThenTheNearest() {
        StoredState.fresh {
            let model = AppModel()
            #expect(model.station(nearest: nil) == .journalSquare)
            #expect(model.station(nearest: .hoboken) == .hoboken)
            model.chooseStation(.newport)
            #expect(model.station(nearest: .hoboken) == .newport)
            #expect(SharedStore.manualStation == .newport, "The widget follows the same choice")

            // A widget line from another station is a visit: it does not change the choice.
            model.open(origin: .harrison, target: .newark)
            #expect(model.station(nearest: .hoboken) == .harrison)
            #expect(model.browseTarget == .newark)
            #expect(SharedStore.manualStation == .newport)

            // A widget line from the station already in use is not a visit.
            model.open(origin: .newport, target: .thirtyThirdStreet)
            #expect(model.visitingStation == nil)

            // Choosing a station ends a visit; choosing none follows the nearest again.
            model.open(origin: .harrison, target: .newark)
            model.chooseStation(nil)
            #expect(model.visitingStation == nil)
            #expect(model.station(nearest: .hoboken) == .hoboken)
            #expect(SharedStore.manualStation == nil)
        }
    }

    @Test func theStartTabArgumentOpensThatTab() {
        StoredState.fresh {
            UserDefaults.standard.set("issues", forKey: "startTab")
            #expect(AppModel().tab == .issues)
            UserDefaults.standard.set("widget", forKey: "startTab")
            #expect(AppModel().tab == .widget)
            UserDefaults.standard.set("nonsense", forKey: "startTab")
            #expect(AppModel().tab == .trains)
        }
    }

    // MARK: Favorite stops and lines

    @Test func aFavoriteStopGetsAColumnUntilItIsHiddenOrDropped() {
        StoredState.fresh {
            let model = AppModel()
            model.toggleFavorite(.groveStreet)
            model.toggleFavorite(.newport)
            #expect(model.columnStops == [.groveStreet, .newport], "In the order they were starred")
            model.hiddenColumns.insert(.groveStreet)
            #expect(model.columnStops == [.newport])
            #expect(
                model.favoriteStops == [.groveStreet, .newport],
                "Hiding a column keeps the favorite"
            )

            // Both are still there on the next launch.
            let next = AppModel()
            #expect(
                next.favoriteStops == [.groveStreet, .newport] && next.hiddenColumns == [.groveStreet]
            )

            // Unstarring forgets that its column was hidden, so starring again shows it.
            model.toggleFavorite(.groveStreet)
            #expect(model.favoriteStops == [.newport] && model.hiddenColumns.isEmpty)
            model.toggleFavorite(.groveStreet)
            #expect(model.columnStops == [.newport, .groveStreet])

            model.editFavorites()
            #expect(model.tab == .trains && model.favoritesRequests == 1)
        }
    }

    @Test func clearingFavoritesAsksFirst() {
        StoredState.fresh {
            let model = AppModel()
            model.toggleFavorite(.groveStreet)
            model.hiddenColumns = [.groveStreet]
            model.clearFavorites()
            #expect(model.guide?.id == "clear-favorites")
            #expect(model.guide?.isDestructive == true)
            #expect(
                model.favoriteStops == [.groveStreet],
                "Nothing is cleared until the answer is yes"
            )
            model.guide?.action()
            #expect(model.favoriteStops.isEmpty && model.hiddenColumns.isEmpty)
            #expect(SharedStore.favoriteStops.isEmpty)
        }
    }

    @Test func hiddenLinesAndTheirOrderReachTheWidgetAndTheNextLaunch() {
        StoredState.fresh {
            let model = AppModel()
            #expect(model.lineOrder == BoardRules.terminals && model.hiddenTargets.isEmpty)
            model.setTarget(.worldTradeCenter, shown: false)
            model.lineOrder = [.hoboken, .newark, .journalSquare, .worldTradeCenter, .thirtyThirdStreet]
            #expect(SharedStore.hiddenTargets == [.worldTradeCenter])
            #expect(SharedStore.lineOrder.first == .hoboken)
            let next = AppModel()
            #expect(next.hiddenTargets == [.worldTradeCenter] && next.lineOrder.first == .hoboken)
            // What the widget draws from Journal Square follows both.
            #expect(
                BoardRules.widgetTargets(
                    from: .journalSquare,
                    hidden: next.hiddenTargets,
                    order: next.lineOrder
                ) == [.thirtyThirdStreet]
            )
            model.setTarget(.worldTradeCenter, shown: true)
            #expect(SharedStore.hiddenTargets.isEmpty)
        }
    }

    // MARK: Guides

    @Test func aSilencedGuideJustRunsAndOneThatCannotBeSilencedAlwaysAsks() {
        StoredState.fresh {
            let model = AppModel()
            var ran = 0
            let guide = Guide(
                id: "test-guide",
                title: "T",
                points: [],
                confirm: "OK"
            ) { ran += 1 }
            model.ask(guide)
            #expect(model.guide?.id == "test-guide" && ran == 0, "It waits for the answer")
            model.guide = nil
            Guide.silence("test-guide")
            model.ask(guide)
            #expect(model.guide == nil && ran == 1)

            var always = guide
            always.canBeSilenced = false
            model.ask(always)
            #expect(model.guide?.id == "test-guide" && ran == 1)
        }
    }

    @Test func theWelcomeNoteOpensWithTheAppUntilSilencedAndOnRequest() {
        StoredState.fresh {
            UserDefaults.standard.set(false, forKey: "skipWelcome")
            #expect(AppModel().guide?.id == Guide.welcomeID)
            Guide.silence(Guide.welcomeID)
            let model = AppModel()
            #expect(model.guide == nil)
            model.showWelcome()
            #expect(
                model.guide?.id == Guide.welcomeID,
                "Asked for under About, it shows even when silenced"
            )
        }
    }

    @Test func theLegendStaysClosedUntilAskedFor() {
        StoredState.fresh {
            let model = AppModel()
            #expect(!model.legendHidden)
            model.legendHidden = true
            #expect(AppModel().legendHidden, "Closed for good, not just until the next launch")
            model.select(.issues)
            model.showLegend()
            #expect(!model.legendHidden && model.tab == .widget)
            #expect(model.resetCount[.widget] == 1, "The tab goes to its top, where the legend is")
        }
    }

    // MARK: Banners

    @Test func aClosedBannerComesBackTomorrowOrOnNews() throws {
        try StoredState.fresh {
            UserDefaults.standard.set(true, forKey: "sampleBanners")
            let model = AppModel()
            let now = Date()
            let tomorrow = now.addingTimeInterval(26 * 3600)
            let signal = try #require(model.boardIssues.first { $0.id == "sample-signal" })
            #expect(!model.isBannerDismissed(signal.id, issue: signal, now: now))
            model.dismissBanner(signal.id, now: now)
            #expect(model.isBannerDismissed(signal.id, issue: signal, now: now))
            #expect(!model.isBannerDismissed(signal.id, issue: signal, now: tomorrow))
            #expect(
                model.dismissedBanners[signal.id]?.update == signal.updates.last?.id,
                "It remembers the update it was closed on"
            )

            // PATH says something new: the banner is back the same day.
            var worse = signal
            worse.updates.append(
                IssueUpdate(
                    id: 99,
                    date: now,
                    subject: "PATHAlert Update: Signal Problem",
                    message: "JSQ-33 delayed up to 30 min."
                )
            )
            #expect(!model.isBannerDismissed(signal.id, issue: worse, now: now))
            // Word that it is over is not worth bringing it back for.
            var over = signal
            over.updates.append(
                IssueUpdate(
                    id: 100,
                    date: now,
                    subject: "PATHAlert Final Update: Signal Problem",
                    message: "JSQ-33 resuming normal service."
                )
            )
            #expect(model.isBannerDismissed(signal.id, issue: over, now: now))

            // A banner that is not an issue (a holiday note) simply stays away for the day.
            model.dismissBanner("holiday-20261126", now: now)
            #expect(model.dismissedBanners["holiday-20261126"]?.update == nil)
            #expect(model.isBannerDismissed("holiday-20261126", now: now))

            // Closed banners survive a relaunch the same day.
            #expect(AppModel().isBannerDismissed(signal.id, issue: signal, now: now))
        }
    }

    @Test func closedBannersFromEarlierDaysAreForgotten() throws {
        try StoredState.fresh {
            let now = Date()
            let yesterday = now.addingTimeInterval(-26 * 3600)
            let old = ["old": BannerDismissal(day: PathTime.ymd(of: yesterday), update: 1),
                       "today": BannerDismissal(day: PathTime.ymd(of: now), update: 2)]
            UserDefaults.standard.set(try JSONEncoder().encode(old), forKey: "bannerDismissals")
            let model = AppModel()
            #expect(
                model.dismissedBanners.keys.sorted() == ["today"],
                "Yesterday's are dropped at launch"
            )

            // Closing one on a later day clears out the day before's.
            let tomorrow = now.addingTimeInterval(26 * 3600)
            model.dismissBanner("next", now: tomorrow)
            #expect(model.dismissedBanners.keys.sorted() == ["next"])
            #expect(!model.isBannerDismissed("today", now: now))
        }
    }

    @Test func sampleIssuesShowOnlyWhenAskedFor() {
        StoredState.fresh {
            let plain = AppModel()
            #expect(!plain.boardIssues.contains { $0.id.hasPrefix("sample-") })
            #expect(!plain.archivedIssues.contains { $0.id.hasPrefix("sample-") })
            UserDefaults.standard.set(true, forKey: "sampleBanners")
            let model = AppModel()
            #expect(
                Set(model.boardIssues.map(\.id)).isSuperset(
                    of: ["sample-signal", "sample-track", "sample-notice"]
                )
            )
            #expect(model.archivedIssues.last?.id == "sample-ended")
            // The made-up issues ride on the Trains tab as line banners; the unplaced notice does not.
            let banners = model.relevantIssues(station: .newark, target: .worldTradeCenter)
            #expect(banners.contains { $0.issue.id == "sample-signal" && $0.relevance == .line })
            #expect(!banners.contains { $0.issue.id == "sample-notice" })
            // Whatever is at the station itself is listed before what is only on the line.
            let firstLine = banners.firstIndex { $0.relevance != .station } ?? banners.count
            #expect(!banners[firstLine...].contains { $0.relevance == .station })
        }
    }

    @Test func mutingAKindIsRememberedAndElevatorsStartMuted() {
        StoredState.fresh {
            let model = AppModel()
            #expect(model.mutedKinds == [.elevator])
            model.setMuted(.plannedWork, true)
            model.setMuted(.elevator, false)
            #expect(SharedStore.mutedKinds == [.plannedWork])
            #expect(AppModel().mutedKinds == [.plannedWork])
            // Unmuting everything is remembered as nothing muted, not as "never chosen".
            model.setMuted(.plannedWork, false)
            #expect(AppModel().mutedKinds.isEmpty)
        }
    }

    // MARK: Text size, sections, train list

    /// The owner, 2026-12-15: the slider is a share of Apple's, under a new key; a softness
    /// kept by an earlier slider, on any of its scales, is forgotten at launch, never read.
    @Test func aSoftnessKeptByAnEarlierSliderIsForgottenAtLaunch() {
        StoredState.fresh {
            UserDefaults.standard.set(0.3, forKey: "headerSoftness")
            UserDefaults.standard.set(0.4, forKey: "headerBlurOnAppleScale")
            UserDefaults.standard.set(0.5, forKey: "headerBlur")
            #expect(
                AppModel().headerSoftness == 0.75,
                "Not read: the share of Apple's starts at the theme's"
            )
            #expect(
                HeaderBlur.forgottenKeys.allSatisfy { UserDefaults.standard.object(
                    forKey: $0
                ) == nil }
            )
            #expect(
                HeaderBlur.forgottenKeys == ["headerSoftness", "headerBlurOnAppleScale", "headerBlur"]
            )
            UserDefaults.standard.set(0.2, forKey: "headerSoftness")
            AppModel().restoreDefaults()
            #expect(
                UserDefaults.standard.object(forKey: "headerSoftness") == nil,
                "Restore defaults forgets it too"
            )
        }
    }

    /// The owner, 2026-12-15: the Header blur slider sets a share of Apple's, stored under
    /// its own key, on a stop, and Restore defaults brings back the theme's 75%.
    @Test func theHeaderShareOfApplesIsStoredBroughtOntoAStopAndRestored() {
        StoredState.fresh {
            #expect(
                AppModel().headerSoftness == 0.75,
                "Nothing stored: the theme's, 75% of Apple's"
            )
            let model = AppModel()
            model.headerSoftness = 1.1
            #expect(AppModel().headerSoftness == 1.1, "Stored")
            #expect(HeaderBlur.storedKey == "headerShareOfApple")
            UserDefaults.standard.set(4.0, forKey: HeaderBlur.storedKey)
            #expect(AppModel().headerSoftness == 1.5, "Out of range: brought in")
            UserDefaults.standard.set(0.92, forKey: HeaderBlur.storedKey)
            #expect(AppModel().headerSoftness == 0.9, "Off a stop: onto the nearest")
            UserDefaults.standard.set("soft", forKey: HeaderBlur.storedKey)
            #expect(AppModel().headerSoftness == 0.75)
            model.headerSoftness = 1.3
            model.restoreDefaults()
            #expect(
                model.headerSoftness == 0.75 && AppModel().headerSoftness == 0.75,
                "Restore defaults returns it to the theme's"
            )
            #expect(UserDefaults.standard.object(forKey: HeaderBlur.storedKey) == nil)
        }
    }

    @Test func theHeaderEffectIsStoredAndRestored() {
        StoredState.fresh {
            #expect(
                AppModel().headerEffect == .custom,
                "Nothing stored: the theme's, the custom fade, until the owner has tried both"
            )
            #expect(
                Theme.Header.effect == .custom && HeaderEffect.packageDefault == .system,
                "FolledoUI's default is Apple's"
            )
            let model = AppModel()
            model.headerEffect = .system
            #expect(AppModel().headerEffect == .system, "Stored")
            UserDefaults.standard.set("frosted", forKey: AppModel.headerEffectKey)
            #expect(
                AppModel().headerEffect == .custom,
                "A word that names no effect reads as the default"
            )
            model.headerEffect = .system
            model.restoreDefaults()
            #expect(
                model.headerEffect == .custom && AppModel().headerEffect == .custom,
                "Restore defaults returns the card's choice"
            )
            #expect(UserDefaults.standard.object(forKey: AppModel.headerEffectKey) == nil)
        }
    }

    @Test func aStoredTextSizeOutOfRangeIsBroughtBackIn() {
        StoredState.fresh {
            UserDefaults.standard.set(9, forKey: "textSizeOffset")
            #expect(AppModel().textSizeOffset == 3)
            UserDefaults.standard.set(-9, forKey: "textSizeOffset")
            #expect(AppModel().textSizeOffset == -3)
            UserDefaults.standard.removeObject(forKey: "textSizeOffset")
            // The absolute step of older builds is not read: the app follows the phone.
            UserDefaults.standard.set(5, forKey: "textSizeStep")
            let model = AppModel()
            #expect(model.textSizeOffset == 0)
            model.textSizeOffset = -2
            #expect(AppModel().textSizeOffset == -2)
        }
    }

    @Test func newSectionsStartFoldedOnceEvenForSomeoneWithASavedSet() {
        StoredState.fresh {
            #expect(AppModel().foldedSections == AppModel.defaultFoldedSections)

            // Someone who had folded a section before "Lines preferred" existed.
            UserDefaults.standard.removeObject(forKey: "foldedNewSectionsOnce")
            UserDefaults.standard.set(["widget-font"], forKey: "foldedSections")
            let model = AppModel()
            #expect(model.foldedSections == ["widget-font", "settings-lines"])

            // Once they open it, it stays open.
            model.foldedSections.remove("settings-lines")
            #expect(AppModel().foldedSections == ["widget-font"])
        }
    }

    @Test func theTrainListWritesTimesWithOrWithoutThePeriod() {
        StoredState.fresh {
            let model = AppModel()
            let evening = Fixture.date("2026-11-24 19:05")
            #expect(model.showsPeriod && model.clock(evening) == "7:05 PM")
            model.showsPeriod = false
            #expect(model.clock(evening) == "7:05")
            #expect(!AppModel().showsPeriod)
        }
    }

    @Test func theIssuesViewChoiceIsRemembered() {
        StoredState.fresh {
            let model = AppModel()
            #expect(!model.issuesAsList)
            model.issuesAsList = true
            #expect(AppModel().issuesAsList)
        }
    }

    // MARK: Restore defaults

    private func changeEverything(_ model: AppModel) {
        model.chooseStation(.newport)
        model.toggleFavorite(.groveStreet)
        model.hiddenColumns = [.groveStreet]
        model.setTarget(.worldTradeCenter, shown: false)
        model.lineOrder = [.hoboken, .newark, .journalSquare, .worldTradeCenter, .thirtyThirdStreet]
        model.setMuted(.delay, true)
        model.textSizeOffset = 2
        model.issuesAsList = true
        model.legendHidden = true
        model.showsPeriod = false
        model.foldedSections = ["widget-font"]
        model.roundLine = .worldTradeCenter
        model.inlineLine = .worldTradeCenter
        model.dismissBanner("anything", now: Date())
        Guide.silence(Guide.welcomeID)
    }

    @Test func restoreDefaultsPutsEverythingBack() {
        StoredState.fresh {
            let model = AppModel()
            changeEverything(model)
            model.open(origin: .harrison, target: .newark)
            model.restoreDefaults()
            #expect(model.manualStation == nil && model.visitingStation == nil)
            #expect(model.favoriteStops.isEmpty && model.hiddenColumns.isEmpty)
            #expect(model.hiddenTargets.isEmpty && model.lineOrder == BoardRules.terminals)
            #expect(model.mutedKinds == SharedStore.defaultMutedKinds)
            #expect(
                model.textSizeOffset == 0 && !model.issuesAsList && !model.legendHidden && model.showsPeriod
            )
            #expect(model.foldedSections == AppModel.defaultFoldedSections)
            #expect(model.roundLine == nil && model.inlineLine == nil)
            #expect(model.dismissedBanners.isEmpty)
            #expect(!Guide.isSilenced(Guide.welcomeID), "Every guide shows again")

            // And a relaunch finds the same fresh install.
            let next = AppModel()
            #expect(
                next.manualStation == nil && next.favoriteStops.isEmpty && next.hiddenColumns.isEmpty
            )
            #expect(
                next.lineOrder == BoardRules.terminals && next.textSizeOffset == 0 && !next.issuesAsList
            )
        }
    }

    @Test func keepingFavoriteStopsAlsoKeepsTheLinesPreferred() {
        StoredState.fresh {
            let model = AppModel()
            changeEverything(model)
            model.restoreDefaults(keeping: [.favoriteStops])
            #expect(model.favoriteStops == [.groveStreet] && model.hiddenColumns == [.groveStreet])
            #expect(model.hiddenTargets == [.worldTradeCenter] && model.lineOrder.first == .hoboken)
            // Everything else still goes back.
            #expect(
                model.manualStation == nil && model.mutedKinds == SharedStore.defaultMutedKinds && model.textSizeOffset == 0
            )
            #expect(AppModel().hiddenColumns == [.groveStreet])
        }
    }

    @Test func keepingMutedIssuesKeepsOnlyThose() {
        StoredState.fresh {
            let model = AppModel()
            changeEverything(model)
            model.restoreDefaults(keeping: [.mutedIssues])
            #expect(model.mutedKinds == [.elevator, .delay])
            #expect(
                model.favoriteStops.isEmpty && model.hiddenColumns.isEmpty && model.lineOrder == BoardRules.terminals
            )
        }
    }

    @Test func keepingPresetsKeepsEveryShapesLookAndLine() {
        StoredState.fresh {
            let model = AppModel()
            changeEverything(model)
            model.selectPreset("packed", shape: .inline)
            model.inlineLook.skipNext = true
            model.selectPreset("bignumber", shape: .round)
            // A line chosen on a preset is that preset's unsaved change: chosen on the
            // ones about to be saved.
            model.roundLine = .worldTradeCenter
            model.inlineLine = .worldTradeCenter
            model.saveLook()
            model.restoreDefaults(keeping: [.presets])
            #expect(model.inlinePresetID == "packed" && model.inlineLook.skipNext)
            #expect(model.roundPresetID == "bignumber" && model.roundLook.lineBelow)
            #expect(model.roundLine == .worldTradeCenter && model.inlineLine == .worldTradeCenter)
            #expect(!model.hasUnsavedLook)
            #expect(model.favoriteStops.isEmpty, "Only the presets were kept")

            model.restoreDefaults()
            #expect(model.inlinePresetID == "default" && model.inlineLook == InlineLook())
            #expect(model.roundPresetID == "default" && model.roundLook == RoundLook())
            #expect(model.inlinePresets.edits.isEmpty && SharedStore.inlineLook == InlineLook())
        }
    }

    // MARK: Presets of the Inline widget, and ones that no longer exist

    @Test func theInlineWidgetKeepsItsOwnPresetsAndEdits() {
        StoredState.fresh {
            let model = AppModel()
            #expect(model.inlinePresetID == "default" && model.presetID(.inline) == "default")
            #expect(!model.canRestorePreset(.inline))

            model.selectPreset("packed", shape: .inline)
            #expect(model.inlineLook == InlinePreset.builtIn.first { $0.id == "packed" }!.look)
            #expect(model.hasUnsavedLook)
            #expect(SharedStore.inlineLook == InlineLook(), "The widget waits for Save")
            model.inlineLook.maxTrains = 2
            #expect(model.isEdited(preset: "packed", shape: .inline))
            model.saveLook()
            #expect(SharedStore.inlineLook.maxTrains == 2 && !SharedStore.inlineLook.showsFrom)
            #expect(
                model.inlinePresets.selected == "packed" && model.inlinePresets.edits.keys.sorted() == ["packed"]
            )
            #expect(
                model.presetID == "default" && model.roundPresetID == "default",
                "The other shapes are untouched"
            )

            // The next launch is on the same preset with the same edit.
            let next = AppModel()
            #expect(next.inlinePresetID == "packed" && next.inlineLook.maxTrains == 2)
            #expect(next.inlineLook(forPreset: "default") == InlineLook())

            // Restore preset is an edit: Cancel undoes it, Save sends it.
            model.restorePreset(.inline)
            #expect(model.inlineLook == InlinePreset.builtIn.first { $0.id == "packed" }!.look)
            model.revertLook()
            #expect(model.inlineLook.maxTrains == 2)
            model.restorePreset(.inline)
            model.saveLook()
            #expect(model.inlinePresets.edits.isEmpty && !model.canRestorePreset(.inline))
        }
    }

    @Test func aPresetThatDoesNotExistOrIsAlreadyInHandChangesNothing() {
        StoredState.fresh {
            let model = AppModel()
            for shape in [WidgetShape.rectangle, .round, .inline] {
                model.selectPreset("no-such-preset", shape: shape)
            }
            #expect(
                model.presetID == "default" && model.roundPresetID == "default" && model.inlinePresetID == "default"
            )
            #expect(!model.hasUnsavedLook)

            // Tapping the card already in hand keeps what is being edited on it.
            model.look.font = .serif
            model.roundLook.skipNext = true
            model.inlineLook.skipNext = true
            model.selectPreset("default", shape: .rectangle)
            model.selectPreset("default", shape: .round)
            model.selectPreset("default", shape: .inline)
            #expect(
                model.look.font == .serif && model.roundLook.skipNext && model.inlineLook.skipNext
            )
        }
    }

    @Test func aWidgetLeftOnARemovedPresetIsSentTheFirstOne() {
        StoredState.fresh {
            // The last build's "Roomy" (Rectangle) and "Wait and time" (Round) are gone.
            UserDefaults.standard.set("roomy", forKey: "widgetPresetID")
            UserDefaults.standard.set("waitandtime", forKey: "roundPresetID")
            SharedStore.widgetLook = WidgetLook(
                font: .rounded,
                style: WidgetStyle(density: .regular, showsHeader: false)
            )
            SharedStore.roundLook = RoundLook(content: .minutes, showsFrom: false)
            let model = AppModel()
            #expect(model.presetID == "default" && model.look == WidgetLook())
            #expect(model.roundPresetID == "default" && model.roundLook == RoundLook())
            #expect(
                SharedStore.widgetLook == WidgetLook(),
                "The lock screen is redrawn with the preset the app now shows"
            )
            #expect(SharedStore.roundLook == RoundLook())
            #expect(!model.hasUnsavedLook && !model.isEdited(preset: "default", shape: .rectangle))
        }
    }

    @Test func afterTheWelcomeNoteTheLocationQuestionFollowsWhileIosHasNeverBeenAsked() async throws {
        try await StoredState.freshAsync {
            let unasked = FakeLocationManager(.notDetermined)
            let model = AppModel()
            model.offerLocation(service: LocationService(manager: unasked))
            #expect(model.guide == nil, "It waits for the welcome note to leave the screen")
            try await Task.sleep(for: .milliseconds(700))
            #expect(model.guide?.id == Guide.locationID)
            model.guide?.action()
            #expect(unasked.calls.contains("whenInUse"), "Allow location asks iOS")

            let settled = AppModel()
            settled.offerLocation(service: LocationService(manager: FakeLocationManager(.denied)))
            try await Task.sleep(for: .milliseconds(700))
            #expect(
                settled.guide == nil,
                "iOS was asked before: the app does not ask again by itself"
            )

            // "Not now" is remembered.
            model.guide?.onCancel?()
            let declined = AppModel()
            declined.offerLocation(
                service: LocationService(manager: FakeLocationManager(.notDetermined))
            )
            try await Task.sleep(for: .milliseconds(700))
            #expect(declined.guide == nil)
        }
    }
}
}
