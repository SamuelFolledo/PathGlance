import Foundation

/// The one "now" the app and its widget previews read. It is the phone's clock, unless
/// demo mode set a fixed one (`DemoMode`, debug builds only, from a launch argument):
/// then every screen draws the same chosen moment, so pictures and recordings are the
/// same on every run. The widget extension is never launched with arguments, so there it
/// is always the phone's clock.
enum AppClock {
    /// The fixed clock demo mode set, or `nil` for the phone's own.
    static var fixed: FixedClock?

    /// The present moment as the app should draw it.
    static func now() -> Date {
        fixed?.now(real: Date()) ?? Date()
    }
}

/// A clock that starts at a chosen moment. Frozen, it reads that moment forever, for
/// pictures that never move between runs; running, it moves on from it at the real
/// clock's pace, for a recording in which trains leave and times count down.
struct FixedClock: Equatable, Sendable {
    /// The moment the clock reads when the app starts.
    var start: Date
    /// Whether it moves on from `start` as real time passes.
    var runs = false
    /// The real moment it was set, which a running clock counts from.
    var setAt = Date()

    /// What the clock reads at the real moment `real`.
    func now(real: Date) -> Date {
        runs ? start.addingTimeInterval(real.timeIntervalSince(setAt)) : start
    }
}
