import Foundation

/// The loading screen: when it shows and what it says.
///
/// It shows only when the app opens with no schedule at all on the phone: a fresh
/// install, or after the schedule file was lost. Its wait ends when a schedule arrives or
/// the first download ends without one; its train then leaves the screen and the screen
/// goes (`TrainRun`). After a failed download the Trains tab says what it says without a
/// schedule. A phone that has a schedule never sees it. (the owner's pick E, 2026-12-08)
enum FirstLoad {
    static let headline = "Waiting to hear from PATH."
    static let detail = "Independent app, not affiliated with PATH or the Port Authority of NY & NJ."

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

    static func shows(hasSchedule: Bool, firstTryFinished: Bool, forced: Bool = false) -> Bool {
        forced || (!hasSchedule && !firstTryFinished)
    }
}
