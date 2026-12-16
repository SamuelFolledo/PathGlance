import Foundation
import Testing
@testable import PathGlance

extension StoredState {
/// What the app and its widgets share through the App Group: the widget reads these
/// with no app running, so what is written must read back the same.
@MainActor @Suite struct SharedStoreTests {
    @Test func aFreshInstallReadsAsTheDefaults() {
        StoredState.fresh {
            #expect(
                SharedStore.manualStation == nil && SharedStore.autoStation == nil && SharedStore.autoStationDate == nil
            )
            #expect(SharedStore.useRealtime)
            #expect(SharedStore.mutedKinds == [.elevator])
            #expect(SharedStore.favoriteStops.isEmpty && SharedStore.hiddenTargets.isEmpty)
            #expect(SharedStore.lineOrder == BoardRules.terminals)
            #expect(
                SharedStore.widgetLook == WidgetLook() && SharedStore.widgetLook == WidgetPreset.builtIn[0].look
            )
            #expect(
                SharedStore.roundLook == RoundLook() && SharedStore.roundLook == RoundPreset.builtIn[0].look
            )
            #expect(
                SharedStore.inlineLook == InlineLook() && SharedStore.inlineLook == InlinePreset.builtIn[0].look
            )
            #expect(SharedStore.roundLine == nil && SharedStore.inlineLine == nil)
        }
    }

    @Test func everyBuiltInLookReadsBackAsItWasWritten() {
        StoredState.fresh {
            for preset in WidgetPreset.builtIn {
                SharedStore.widgetLook = preset.look
                #expect(SharedStore.widgetLook == preset.look, "\(preset.id)")
            }
            for preset in RoundPreset.builtIn {
                SharedStore.roundLook = preset.look
                #expect(SharedStore.roundLook == preset.look, "\(preset.id)")
            }
            for preset in InlinePreset.builtIn {
                SharedStore.inlineLook = preset.look
                #expect(SharedStore.inlineLook == preset.look, "\(preset.id)")
            }
            // And a look with every option away from its default.
            var style = WidgetStyle(
                density: .regular,
                timeFormat: .short,
                showArrival: true,
                maxTimes: 2,
                showsHeader: false,
                lines: 3,
                fillsRoom: false
            )
            style.skipNext = true
            style.showsPeriod = true
            style.compress = true
            style.showsMinutes = true
            SharedStore.widgetLook = WidgetLook(font: .monospaced, style: style)
            #expect(SharedStore.widgetLook == WidgetLook(font: .monospaced, style: style))
            let round = RoundLook(
                content: .clock,
                font: .serif,
                skipNext: true,
                showsPeriod: true,
                showsMinutes: true,
                showsFrom: false,
                showsUnit: false
            )
            SharedStore.roundLook = round
            #expect(SharedStore.roundLook == round)
        }
    }

    @Test func aRoundLookSavedBeforeItsOptionsExistedGetsThatFacesDefaults() {
        StoredState.fresh {
            // Older builds stored only the content and the font.
            SharedStore.defaults.set("clock", forKey: "roundContent")
            #expect(
                !SharedStore.roundLook.showsMinutes && SharedStore.roundLook.showsFrom && SharedStore.roundLook.showsUnit
            )
            SharedStore.defaults.set("bigNumber", forKey: "roundContent")
            // Big number had no "min" then; a look saved that way keeps it off.
            var big = RoundPreset.builtIn.first { $0.id == "bignumber" }?.look
            big?.showsUnit = false
            #expect(SharedStore.roundLook == big)
            SharedStore.defaults.set("twoLines", forKey: "roundContent")
            #expect(SharedStore.roundLook.showsMinutes && !SharedStore.roundLook.showsFrom)
            // A face this build does not have falls back to Minutes.
            SharedStore.defaults.set("hologram", forKey: "roundContent")
            #expect(SharedStore.roundLook == RoundLook())
        }
    }

    @Test func storedValuesThisBuildDoesNotKnowAreDropped() {
        StoredState.fresh {
            let defaults = SharedStore.defaults
            defaults.set("atlantis", forKey: "manualStation")
            defaults.set(["atlantis", Station.newport.rawValue], forKey: "favoriteStops")
            defaults.set(["atlantis", Station.hoboken.rawValue], forKey: "hiddenTargets")
            defaults.set(["rumour", IssueKind.delay.rawValue], forKey: "mutedIssueKinds")
            defaults.set(
                [Station.newark.rawValue, "atlantis", Station.newport.rawValue],
                forKey: "lineOrder"
            )
            defaults.set("sideways", forKey: "widgetDensity")
            defaults.set("comic", forKey: "fontStyle")
            defaults.set(Data("not a look".utf8), forKey: "inlineLook")
            #expect(SharedStore.manualStation == nil)
            #expect(SharedStore.favoriteStops == [.newport])
            #expect(SharedStore.hiddenTargets == [.hoboken])
            #expect(SharedStore.mutedKinds == [.delay])
            // Newport is not a line's end, so it is dropped too; the missing ends follow in the usual order.
            #expect(
                SharedStore.lineOrder == [.newark, .thirtyThirdStreet, .worldTradeCenter, .journalSquare, .hoboken]
            )
            #expect(SharedStore.widgetLook == WidgetLook())
            #expect(SharedStore.inlineLook == InlineLook())
        }
    }

    @Test func theStationFromLocationIsKeptWithWhenItWasFound() {
        StoredState.fresh {
            let found = Fixture.date("2026-11-24 07:05")
            SharedStore.setAutoStation(.groveStreet, at: found)
            #expect(SharedStore.autoStation == .groveStreet && SharedStore.autoStationDate == found)
            SharedStore.useRealtime = false
            #expect(!SharedStore.useRealtime)
        }
    }

    private func changeEverything() {
        SharedStore.manualStation = .newport
        SharedStore.useRealtime = false
        SharedStore.mutedKinds = [.delay]
        SharedStore.favoriteStops = [.groveStreet]
        SharedStore.hiddenTargets = [.hoboken]
        SharedStore.lineOrder = [.newark, .hoboken, .journalSquare, .worldTradeCenter, .thirtyThirdStreet]
        SharedStore.widgetLook = WidgetPreset.builtIn[1].look
        SharedStore.roundLook = RoundPreset.builtIn[2].look
        SharedStore.inlineLook = InlinePreset.builtIn[2].look
        SharedStore.roundLine = .worldTradeCenter
        SharedStore.inlineLine = .worldTradeCenter
    }

    @Test func restoreDefaultsClearsEveryPreference() {
        StoredState.fresh {
            changeEverything()
            SharedStore.setAutoStation(.groveStreet)
            SharedStore.restoreDefaults()
            for key in SharedStore.preferenceKeys {
                #expect(SharedStore.defaults.object(forKey: key) == nil, "\(key) was left behind")
            }
            #expect(
                SharedStore.autoStation == .groveStreet,
                "Where the phone is, is not a preference"
            )
        }
    }

    @Test(arguments: SharedStore.Kept.allCases)
    func aKeptThingSurvivesAndNothingElseDoes(kept: SharedStore.Kept) {
        StoredState.fresh {
            changeEverything()
            SharedStore.restoreDefaults(keeping: [kept])
            #expect((SharedStore.favoriteStops == [.groveStreet]) == (kept == .favoriteStops))
            #expect((SharedStore.hiddenTargets == [.hoboken]) == (kept == .favoriteStops))
            #expect((SharedStore.lineOrder.first == .newark) == (kept == .favoriteStops))
            #expect((SharedStore.mutedKinds == [.delay]) == (kept == .mutedIssues))
            #expect((SharedStore.widgetLook == WidgetPreset.builtIn[1].look) == (kept == .presets))
            #expect((SharedStore.roundLook == RoundPreset.builtIn[2].look) == (kept == .presets))
            #expect((SharedStore.inlineLook == InlinePreset.builtIn[2].look) == (kept == .presets))
            #expect((SharedStore.roundLine == .worldTradeCenter) == (kept == .presets))
            #expect((SharedStore.inlineLine == .worldTradeCenter) == (kept == .presets))
            #expect(SharedStore.manualStation == nil && SharedStore.useRealtime, "Never kept")
        }
    }

    // MARK: Files

    /// Runs `body`, then puts the App Group's files named here back as they were and
    /// removes any timetable the body added to the archive.
    private func keepingFiles(_ body: () throws -> Void) throws {
        let names = ["schedule.json", "timetables/index.json"]
        let urls = try names.map { try #require(SharedStore.fileURL($0)) }
        let saved = urls.map { try? Data(contentsOf: $0) }
        let folder = try #require(SharedStore.fileURL("timetables"))
        let before = Set((try? FileManager.default.contentsOfDirectory(atPath: folder.path)) ?? [])
        defer {
            for (url, data) in zip(urls, saved) {
                if let data { try? data.write(to: url, options: .atomic) } else { try? FileManager.default.removeItem(at: url) }
            }
            for name in (try? FileManager.default.contentsOfDirectory(atPath: folder.path)) ?? [] where !before.contains(name) {
                try? FileManager.default.removeItem(at: folder.appendingPathComponent(name))
            }
        }
        try body()
    }

    @Test func theTimetableTheWidgetReadsIsTheOneTheAppSaved() throws {
        try keepingFiles {
            try SharedStore.save(Fixture.schedule)
            let loaded = try #require(
                SharedStore.loadSchedule(now: Fixture.date("2026-11-24 07:00"))
            )
            #expect(loaded.feedVersion == Fixture.schedule.feedVersion)
            #expect(
                loaded.departures.mapValues(
                    \.count
                ) == Fixture.schedule.departures.mapValues(\.count)
            )
            let now = Fixture.date("2026-11-24 07:01")
            #expect(
                Fixture.clocks(
                    loaded.departures(
                        from: .journalSquare,
                        to: .thirtyThirdStreet,
                        after: now,
                        limit: 3
                    )
                )
                == Fixture.clocks(
                    Fixture.schedule.departures(
                        from: .journalSquare,
                        to: .thirtyThirdStreet,
                        after: now,
                        limit: 3
                    )
                )
            )
        }
    }

    @Test func theArchiveKeepsEachDistinctTimetableOnce() throws {
        try keepingFiles {
            let first = Fixture.date("2026-11-20 03:00"), second = Fixture.date("2026-11-21 03:00"), third = Fixture.date("2026-11-22 03:00")
            var schedule = Fixture.schedule
            schedule.importedAt = first
            let known = Set(TimetableArchive.entries().map(\.id))
            TimetableArchive.record(schedule)
            let added = TimetableArchive.entries().filter { !known.contains($0.id) }
            let entry = try #require(added.first)
            #expect(added.count == 1)
            #expect(entry.label == "Effective November 16, 2026")
            #expect(entry.firstSeen == first && entry.lastSeen == first)
            #expect(entry.departureCount == schedule.departures.values.reduce(0) { $0 + $1.count })

            // The same timetable downloaded again is the same entry, seen later.
            schedule.importedAt = second
            TimetableArchive.record(schedule)
            let again = TimetableArchive.entries().filter { !known.contains($0.id) }
            #expect(
                again.count == 1 && again.first?.firstSeen == first && again.first?.lastSeen == second
            )

            // One train fewer is a different timetable, listed first as the newest seen.
            var changed = schedule
            changed.importedAt = third
            changed.feedVersion = nil
            changed.departures[Station.newark.rawValue]?.removeFirst()
            TimetableArchive.record(changed)
            let both = TimetableArchive.entries().filter { !known.contains($0.id) }
            #expect(both.count == 2 && both.first?.lastSeen == third)
            #expect(
                both.first?.label == "Schedule",
                "A page with no effective date still gets a name"
            )
            #expect(both.first?.departureCount == entry.departureCount - 1)

            // Each can be opened again.
            let stored = try #require(TimetableArchive.schedule(for: entry))
            #expect(
                stored.departures[Station.newark.rawValue]?.count == schedule.departures[Station.newark.rawValue]?.count
            )
            let newest = try #require(both.first)
            let newer = try #require(TimetableArchive.schedule(for: newest))
            #expect(
                newer.departures[Station.newark.rawValue]?.count == (schedule.departures[Station.newark.rawValue]?.count ?? 0) - 1
            )
        }
    }
}
}
