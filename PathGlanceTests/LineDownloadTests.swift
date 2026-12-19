import Foundation
import Testing
@testable import PathGlance

/// The one download an updated phone makes to learn each train's line (2026-12-18).
@Suite("The schedule downloaded once for its lines")
struct LineDownloadTests {
    let schedule = Fixture.schedule

    /// The fixture as an earlier build saved it: no line on any departure.
    private var old: ScheduleData {
        var old = schedule
        old.departures = old.departures.mapValues { $0.map { Departure(
            minute: $0.minute,
            service: $0.service,
            downstream: $0.downstream
        ) } }
        return old
    }

    /// A store of preferences of its own, empty, so nothing the app keeps is touched.
    private func defaults() throws -> UserDefaults {
        let name = "LineDownloadTests-\(UUID().uuidString)"
        let store = try #require(UserDefaults(suiteName: name))
        store.removePersistentDomain(forName: name)
        return store
    }

    @Test func aScheduleWithNoLineOnAnyTrainPredatesTheLines() throws {
        #expect(LineDownload.predatesLines(old))
        #expect(!LineDownload.predatesLines(schedule), "The fixture's tables all name a line")
        // One train with a line is enough: it was saved by a build that records them.
        var one = old
        let station = try #require(one.departures.keys.sorted().first)
        one.departures[station]?[0].line = .journalSquare33
        #expect(!LineDownload.predatesLines(one))
    }

    @Test func itIsDueOnlyForASchedulePredatingTheLinesAndOnlyOnce() {
        #expect(LineDownload.isDue(old, alreadyAsked: false))
        #expect(!LineDownload.isDue(old, alreadyAsked: true), "Asked once: never again")
        #expect(!LineDownload.isDue(schedule, alreadyAsked: false), "Lines already there")
        #expect(
            !LineDownload.isDue(nil, alreadyAsked: false),
            "No schedule: the first download is the daily rule's"
        )
    }

    @Test func aPhoneClaimsTheDownloadOnceWhateverHappensNext() throws {
        let store = try defaults()
        #expect(!LineDownload.claim(schedule, in: store), "Nothing to ask for")
        #expect(!store.bool(forKey: LineDownload.key), "and nothing recorded")
        #expect(LineDownload.claim(old, in: store), "The first launch with an old schedule asks")
        #expect(store.bool(forKey: LineDownload.key))
        #expect(
            !LineDownload.claim(old, in: store),
            "The download failed and the old schedule is still there: not asked again"
        )
    }
}
