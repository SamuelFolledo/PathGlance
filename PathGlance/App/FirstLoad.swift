import Foundation

/// The loading screen: when it shows and what it says.
///
/// It shows when the app opens with no usable schedule on the phone (`isUsable`): a fresh
/// install, a schedule file that was lost, one from an older build, or one not checked
/// for more than three days. Its wait ends when a usable schedule arrives or the first
/// download ends without one; with an old schedule on the phone it ends after
/// `longestWaitWithOldSchedule` at the most, and the old one shows with the Trains tab's
/// warning while the download goes on. Its train then leaves the screen and the screen
/// goes (`TrainRun`). After a failed download with nothing on the phone, the Trains tab
/// says what it says without a schedule. (the owner's pick E, 2026-12-08; also for an
/// unusable schedule, 2026-12-08)
enum FirstLoad {
    static let headline = "Waiting to hear from PATH."
    static let detail = "Independent app, not affiliated with PATH or the Port Authority of NY & NJ."
    /// Who made the app, at the very bottom as splash screens credit their maker (the
    /// owner's words, 2026-12-08; placed as common practice puts it: "from Meta").
    static var credit: LoadingCredit { LoadingCredit(
        lead: "Developed by",
        name: AppInfo.developer
    ) }

    /// The launch argument that shows it whatever is on the phone, for screenshots and
    /// the UI tests: `-showLoadingScreen YES` keeps it for good; `-showLoadingScreen 3`
    /// ends its wait after 3 seconds, so the train can be seen leaving.
    static let forceKey = "showLoadingScreen"

    /// The seconds after which a forced loading screen's wait ends, if a number was given.
    static func forcedSeconds(_ defaults: UserDefaults) -> Double? {
        let seconds = defaults.double(forKey: forceKey)
        return seconds > 0 ? seconds : nil
    }

    /// Whether nothing but the launch argument's own seconds may end the wait.
    static func isForced(_ defaults: UserDefaults) -> Bool {
        defaults.bool(forKey: forceKey) || forcedSeconds(defaults) != nil
    }

    /// The longest the loading screen keeps an old schedule hidden while the download
    /// goes on: a slow network shows the old one, with its warning, rather than nothing.
    static let longestWaitWithOldSchedule: TimeInterval = 8

    /// Whether a schedule on the phone can be shown without waiting: there is one, it is
    /// from this build's format (it has ride times), and it was checked within
    /// `AppModel.oldSchedule` (three days, when the Trains tab starts warning), counted
    /// either way so a schedule dated ahead of the clock counts as old too.
    static func isUsable(_ schedule: ScheduleData?, now: Date) -> Bool {
        guard let schedule, schedule.travel != nil else { return false }
        return abs(now.timeIntervalSince(schedule.importedAt)) <= AppModel.oldSchedule
    }

    static func shows(usable: Bool, firstTryFinished: Bool, forced: Bool = false) -> Bool {
        forced || (!usable && !firstTryFinished)
    }
}
