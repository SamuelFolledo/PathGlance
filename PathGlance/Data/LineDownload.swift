import Foundation

/// The one schedule download a phone makes to learn each train's line after an update
/// (the owner, 2026-12-18).
///
/// Since 2026-12-12 the importer records each departure's line, and the Trains tab
/// colours a train by it. A schedule saved by an earlier build has no line on any
/// departure, so an updated phone kept the three fixed colours until its next download
/// for the app's own reasons, up to a day later (`AppModel.needsDownload`). Now the
/// first time the app opens such a schedule it downloads the schedule at once.
///
/// WHY THIS RULE AND NOT "AFTER EVERY UPDATE": it asks only the phones whose schedule
/// lacks the lines, and costs nothing on later updates. It is asked once a phone, and
/// the claim is kept whether the download works or not: a failed one is made up by the
/// daily download, and a page whose tables name no line the importer knows must not be
/// downloaded again at every launch.
enum LineDownload {
    /// Set, in the app's own preferences, once the download has been asked for.
    static let key = "linesDownloadAsked"

    /// The schedule was saved before lines were recorded: none of its departures has one.
    static func predatesLines(_ schedule: ScheduleData) -> Bool {
        !schedule.departures.values.contains { departures in
            departures.contains { $0.line != nil }
        }
    }

    /// Whether to download the schedule now for its lines: a schedule on the phone that
    /// predates them, and the download not asked for before.
    static func isDue(_ schedule: ScheduleData?, alreadyAsked: Bool) -> Bool {
        guard !alreadyAsked, let schedule else { return false }
        return predatesLines(schedule)
    }

    /// Answers `isDue` and, when it is, records that the download has been asked for,
    /// so it is answered yes once a phone.
    static func claim(_ schedule: ScheduleData?, in defaults: UserDefaults = .standard) -> Bool {
        guard isDue(schedule, alreadyAsked: defaults.bool(forKey: key)) else { return false }
        defaults.set(true, forKey: key)
        return true
    }
}
