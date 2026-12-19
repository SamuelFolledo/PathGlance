import Foundation

/// SIGNAL 2 of 2 that a line is not running: "No live trains", inferred from PATH's live
/// feed. (Signal 1 is PATH's own alert, "Suspended": see `BoardPlan.apply(issues:)` and
/// `BoardPlan.Group.status` in Board.swift.) Proposed 2026-11-30 on the owner's idea and
/// confirmed by him 2026-12-02. The full write-up, including what to change when PATH
/// changes its feed, is docs/shared/data.md, "Two signals that a line is not running".
///
/// WHY IT EXISTS
/// PATH does not always post an alert when a line stops, or posts it late. The owner
/// asked that the app notice when a line's live trains are not there.
///
/// WHAT THE REAL FEED LOOKS LIKE (ridepath.json, read 2026-11-30 3:28 PM, a normal weekday)
/// For each station: one or two directions ("ToNY", "ToNJ"), each a list of two to five
/// messages with a head sign, `secondsToArrival` and `lastUpdated`. For example Journal
/// Square ToNY: 33rd Street 61 s and 661 s, World Trade Center 883 s and 1783 s. Grove
/// Street ToNY: World Trade Center 330 s, 33rd Street 415 s, and nothing else.
/// A destination with no train is simply ABSENT. No field says "none" or "suspended", and
/// a mid-line station may list one train per destination. So a single look cannot tell
/// "not running" from "not listed yet", which is why the rule below is narrow, has to
/// last four minutes, and is worded "No live trains", never "Suspended".
///
/// WHAT IT HAS BEEN SEEN TO DO
/// On that normal weekday it fired for no station. It has never been watched during a
/// real outage: there was none. Every threshold here is an untested guess.
///
/// IF PATH CHANGES ITS FEED
/// - False alarms while trains run (most likely mid-line): raise `tolerance` or
///   `confirmAfter`, or ask for three scheduled trains in `isMissing`.
/// - Never fires in a real outage: PATH may list phantom trains for a dead line. Then
///   this signal cannot work; rely on signal 1 and look at the feed before changing this.
/// - PATH lists every destination, or adds a status: read that instead and delete this.
/// - A new head sign that `RealtimeFeed.serves` does not know looks like "no trains for
///   this line" at every station all day: teach `serves` the sign.
enum LiveGap {
    /// How far ahead the schedule is asked for trains.
    static let window: TimeInterval = 20 * 60
    /// The feed must list a train this much later than the first scheduled one, so the
    /// missing train would have been listed before it.
    static let tolerance: TimeInterval = 5 * 60
    /// How long the gap has to last before it is shown.
    static let confirmAfter: TimeInterval = 4 * 60
    /// A gap that no look has seen for longer than this is forgotten: seen again after
    /// that, it is a new gap. A gap that every look keeps seeing is never forgotten,
    /// however long it lasts.
    static let forgetAfter: TimeInterval = 40 * 60

    /// What is remembered of a gap between looks.
    struct Sighting: Codable, Equatable, Sendable {
        /// When the gap was first seen.
        var since: Date
        /// The last look that saw it.
        var seen: Date

        init(since: Date, seen: Date) {
            self.since = since
            self.seen = seen
        }

        private enum CodingKeys: String, CodingKey { case since, seen }

        /// Until 2026-12-05 only the first sighting was kept, as a bare date: one of
        /// those is read as a gap last seen when it was first seen.
        init(from decoder: Decoder) throws {
            if let first = try? decoder.singleValueContainer().decode(Date.self) {
                self.init(since: first, seen: first)
            } else {
                let values = try decoder.container(keyedBy: CodingKeys.self)
                self.init(
                    since: try values.decode(Date.self, forKey: .since),
                    seen: try values.decode(Date.self, forKey: .seen)
                )
            }
        }
    }

    /// One look. True only when ALL of these hold:
    ///
    /// 1. `liveForTarget == 0`: the feed lists no train whose head sign serves this line.
    /// 2. The schedule has two or more of the line's trains due within `window`. One or
    ///    none means a long gap between trains, or the line's off hours: silence is normal.
    /// 3. `othersHere` is not empty: the feed does list trains at this station, for other
    ///    destinations. With none, the feed may be down for the station; infer nothing.
    /// 4. The latest of those other trains is later than this line's first scheduled
    ///    train plus `tolerance`. The feed lists the soonest trains first, so once it
    ///    reaches past the moment our train was due, our train would have been listed.
    ///
    /// `scheduled` are the departures towards the line's end from now on.
    static func isMissing(
        liveForTarget: Int,
        othersHere: [Date],
        scheduled: [Date],
        now: Date
    ) -> Bool {
        guard liveForTarget == 0 else { return false }
        let soon = scheduled.filter { $0 > now && $0 <= now.addingTimeInterval(window) }.sorted()
        // Outside the line's hours, or between two trains far apart, a gap is normal.
        guard soon.count >= 2, let first = soon.first, let furthest = othersHere.max() else { return false }
        return furthest > first.addingTimeInterval(tolerance)
    }

    /// Across looks, because one look proves little. `sighting` is what is remembered of
    /// the gap, if it has been seen. Returns whether to show it now, and what to remember:
    ///
    /// - not missing now: show nothing and forget the sighting (a listed train ends it);
    /// - missing for the first time, or no look has seen it for longer than
    ///   `forgetAfter`: show nothing yet and remember now as the first sighting;
    /// - missing since at least `confirmAfter` ago: show it, for as long as it lasts.
    ///
    /// Until 2026-12-05 the 40 minutes were counted from the first sighting, so a gap
    /// that was still there stopped showing after 40 minutes and came back 4 minutes on.
    static func confirm(
        missing: Bool,
        sighting: Sighting?,
        now: Date
    ) -> (shows: Bool, sighting: Sighting?) {
        guard missing else { return (false, nil) }
        guard let sighting, now >= sighting.since, now >= sighting.seen, now.timeIntervalSince(sighting.seen) <= forgetAfter else {
            return (false, Sighting(since: now, seen: now))
        }
        return (now.timeIntervalSince(sighting.since) >= confirmAfter, Sighting(
            since: sighting.since,
            seen: now
        ))
    }
}

/// Where what is remembered of each gap is kept between looks, in the App Group.
enum LiveGapLog {
    static let fileName = "livegaps.json"

    static func key(
        _ station: Station,
        _ target: Station
    ) -> String { "\(station.rawValue)>\(target.rawValue)" }

    /// The targets from `station` with no live trains, by the rule above. `arrivals` must
    /// be a look that the live feed really answered. With `learns` the sightings are
    /// written down; without, they are only read.
    static func targets(
        station: Station,
        targets: [Station],
        arrivals: [RealtimeArrival],
        scheduled: (Station) -> [Date],
        now: Date,
        learns: Bool
    ) -> Set<Station> {
        var log = SharedStore.read([String: LiveGap.Sighting].self, from: fileName) ?? [:]
        guard let shown = look(
            station: station,
            targets: targets,
            arrivals: arrivals,
            scheduled: scheduled,
            now: now,
            log: &log
        ) else { return [] }
        if learns { SharedStore.write(log, to: fileName) }
        return shown
    }

    /// One look at one station, against what earlier looks left in `log`, which it
    /// brings up to date. `nil` when the feed lists no train at the station at all:
    /// then nothing is inferred and nothing remembered is touched.
    static func look(
        station: Station,
        targets: [Station],
        arrivals: [RealtimeArrival],
        scheduled: (Station) -> [Date],
        now: Date,
        log: inout [String: LiveGap.Sighting]
    ) -> Set<Station>? {
        let here = arrivals.filter { $0.station == station && $0.arrival > now.addingTimeInterval(
            -30
        ) }
        guard !here.isEmpty else { return nil }
        var shown: Set<Station> = []
        for target in targets {
            let mine = here.filter { RealtimeFeed.serves(
                headSign: $0.headSign,
                from: station,
                to: target
            ) }
            let others = here.filter { !RealtimeFeed.serves(
                headSign: $0.headSign,
                from: station,
                to: target
            ) }.map(\.arrival)
            let missing = LiveGap.isMissing(
                liveForTarget: mine.count,
                othersHere: others,
                scheduled: scheduled(target),
                now: now
            )
            let result = LiveGap.confirm(
                missing: missing,
                sighting: log[key(station, target)],
                now: now
            )
            log[key(station, target)] = result.sighting
            if result.shows { shown.insert(target) }
        }
        return shown
    }
}
