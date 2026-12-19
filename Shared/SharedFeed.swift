import Foundation
import os

/// One look at PATH's live trains and alerts, kept in the App Group so everything that
/// needs one in the next minute or two reads it and does not ask PATH again.
struct FeedSnapshot: Codable, Sendable {
    var fetchedAt: Date
    /// Whether the live feed was asked this time (it is not when live times are turned off).
    var askedLive: Bool
    /// `nil` when the live feed could not be reached or read.
    var arrivals: [RealtimeArrival]?
    /// The alert feed's answer as it came, or `nil` when it could not be reached.
    var alerts: Data?
    /// The last time the live feed answered, carried over looks that failed.
    var liveAt: Date?
}

enum SharedFeed {
    static let fileName = "feed.json"
    /// How long a widget goes on using a look before asking again.
    static let widgetAge: TimeInterval = 120
    /// The app is on screen and wants fresher times.
    static let appAge: TimeInterval = 20
    /// Past this, the last live answer is too old to call the times live.
    static let liveLifetime: TimeInterval = 30 * 60

    /// What a caller gets from a look.
    struct Look: Sendable {
        var arrivals: [RealtimeArrival] = []
        /// `nil` when the alert feed gave no usable answer.
        var alerts: [PathAlert]?
        /// When the live feed last answered, if it has lately.
        var liveAt: Date?
        /// Live times were wanted and there are none to trust: the schedule alone is showing.
        var liveMissing = false
        /// This caller made the request. Only it writes down what the look taught, so
        /// three widgets drawing from one look count it once.
        var isFresh = false
    }

    /// The three widgets build at the same moment in one process: the first asks PATH and
    /// the others wait for its answer.
    private actor Gate {
        private var inFlight: Task<FeedSnapshot, Never>?

        func snapshot(
            now: Date,
            maxAge: TimeInterval,
            usesRealtime: Bool
        ) async -> (FeedSnapshot, isFresh: Bool) {
            if let inFlight { return (await inFlight.value, false) }
            let stored = SharedStore.read(FeedSnapshot.self, from: SharedFeed.fileName)
            if let stored, abs(
                now.timeIntervalSince(stored.fetchedAt)
            ) < maxAge, stored.askedLive || !usesRealtime {
                return (stored, false)
            }
            let task = Task { await SharedFeed.fetch(
                now: now,
                usesRealtime: usesRealtime,
                previous: stored
            ) }
            inFlight = task
            let snapshot = await task.value
            inFlight = nil
            return (snapshot, true)
        }
    }

    private static let gate = Gate()

    /// What answers instead of PATH, when something does: demo mode's offline feed
    /// (`DemoFeed`, debug builds only). Nothing is asked of PATH and nothing is stored
    /// while it is set. Always `nil` in the widget extension and in a release build.
    static var standIn: ((Date) async -> Look)?

    /// The current look: the stored one if it is under `maxAge` old, a new one otherwise.
    static func look(now: Date = Date(), maxAge: TimeInterval, usesRealtime: Bool) async -> Look {
        if let standIn { return await standIn(now) }
        let (snapshot, isFresh) = await gate.snapshot(
            now: now,
            maxAge: maxAge,
            usesRealtime: usesRealtime
        )
        return look(
            from: snapshot,
            now: now,
            usesRealtime: usesRealtime,
            isFresh: isFresh
        )
    }

    static func look(
        from snapshot: FeedSnapshot,
        now: Date,
        usesRealtime: Bool,
        isFresh: Bool
    ) -> Look {
        var look = Look(isFresh: isFresh)
        look.arrivals = usesRealtime ? (snapshot.arrivals ?? []) : []
        look.alerts = snapshot.alerts.flatMap(PathAlertFeed.alerts(in:))
        if let liveAt = snapshot.liveAt, now.timeIntervalSince(liveAt) < liveLifetime {
            look.liveAt = liveAt
        }
        look.liveMissing = usesRealtime && (snapshot.arrivals == nil || look.liveAt == nil)
        return look
    }

    /// Asks PATH for both feeds at once and stores what came back, failures included, so
    /// a failure is not retried by the next widget a moment later.
    static func fetch(
        now: Date,
        usesRealtime: Bool,
        previous: FeedSnapshot?
    ) async -> FeedSnapshot {
        async let alerts = PathAlertFeed.fetchData()
        let arrivals = usesRealtime ? await RealtimeFeed.fetchResult() : nil
        let snapshot = FeedSnapshot(
            fetchedAt: now,
            askedLive: usesRealtime,
            arrivals: arrivals,
            alerts: await alerts,
            liveAt: arrivals != nil ? now : previous?.liveAt
        )
        SharedStore.write(snapshot, to: fileName)
        return snapshot
    }

    /// Forgets the stored look. Tests start from here.
    static func reset() {
        SharedStore.remove(fileName)
    }
}
