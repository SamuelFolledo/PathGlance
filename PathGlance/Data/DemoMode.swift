import Foundation

/// Demo mode: what the app does when launched for pictures and recordings, read from its
/// launch arguments. **Debug builds only**: `AppModel` reads it inside `#if DEBUG`, so a
/// release build never looks at these arguments, and riders cannot pass launch arguments
/// to an app from the App Store or TestFlight anyway.
///
/// - `-demo YES`: the whole demo: the fixed clock at `defaultMoment`, the offline feed
///   (`DemoFeed`) and Journal Square as the station.
/// - `-fixedNow 2026-12-16T08:14:00-05:00`: the clock reads that moment (ISO 8601), with or
///   without `-demo`.
/// - `-clockRuns YES`: the clock moves on from that moment instead of standing still.
/// - `-offlineFeed YES`: the sample schedule, live trains and issues, and no network.
/// - `-demoStation hoboken`, `-demoTarget worldTradeCenter`: the station the Trains tab
///   opens on and the line it shows (`Station`'s raw values).
/// - `-demoFavorites christopherStreet` (comma-separated): the favorite stops, each a column.
/// - `-demoShape round` (or `rectangle`, `inline`): the shape the Widget tab opens on,
///   remembered afterwards as `-startTab`'s tab is.
/// - `-demoOpen stops` (or `issue`, `suspension`, `settings`, `date`): opens that sheet once
///   the app is up (`DemoOpen`). With `date`, the demo's moment is today's date at the
///   demo's time (`moment(opening:real:)`), unless `-fixedNow` names one.
/// - `-forceLandscape YES`: the app turns on its side, since a simulator cannot be turned
///   from the command line.
struct DemoMode: Equatable {
    var clock: FixedClock?
    var offlineFeed = false
    var station: Station?
    var target: Station?
    var favorites: [Station]?
    var shape: WidgetShape?
    var opens: DemoOpen?
    var forcesLandscape = false

    /// The demo's moment: Wednesday, December 16, 2026, 8:14 AM in New York, a weekday
    /// morning rush, with the sample's planned work three days ahead.
    static let defaultMoment: Date = PathTime.calendar.date(
        from: DateComponents(
            year: 2026,
            month: 12,
            day: 16,
            hour: 8,
            minute: 14
        )
    ) ?? Date(timeIntervalSince1970: 1_797_426_840)

    /// The moment the whole demo stands at when `-fixedNow` names none: `defaultMoment`,
    /// except for "Go to date" (`-demoOpen date`), where it is **today** at the demo's
    /// time of day, 8:14 AM in New York (`real` is the phone's own clock). The system's
    /// date picker always rings the real today, which nothing can change; with the demo's
    /// day selected, the picture showed two marked days (the owner, 2026-12-20, D9: this
    /// scene's day is the real today, so the two marks agree). That picture's date then
    /// changes with each run, so it is left out of the FolledoUI before-and-after
    /// comparison.
    static func moment(opening opens: DemoOpen?, real: Date) -> Date {
        guard opens == .date else { return defaultMoment }
        let parts = PathTime.calendar.dateComponents([.hour, .minute], from: defaultMoment)
        return PathTime.calendar.date(
            bySettingHour: parts.hour ?? 8,
            minute: parts.minute ?? 14,
            second: 0,
            of: real
        ) ?? defaultMoment
    }

    /// The station the whole demo starts from when none is named.
    static let defaultStation = Station.journalSquare

    /// Demo mode as the launch arguments ask for it, read through `value` (the app passes
    /// `UserDefaults.standard`'s, where launch arguments land); `nil` when none is given.
    /// `setAt` is the real moment a running clock counts from.
    static func read(_ value: (String) -> Any?, setAt: Date = Date()) -> DemoMode? {
        func flag(_ key: String) -> Bool {
            switch value(key) {
            case let bool as Bool: return bool
            case let number as NSNumber: return number.boolValue
            case let text as String: return ["yes", "true", "1"].contains(text.lowercased())
            default: return false
            }
        }
        func text(_ key: String) -> String? { value(key) as? String }

        let isWhole = flag("demo")
        var mode = DemoMode()
        let opens = text("demoOpen").flatMap(DemoOpen.init(rawValue:))
        let demoMoment = moment(opening: opens, real: setAt)
        if let start = text("fixedNow").flatMap(moment) ?? (isWhole ? demoMoment : nil) {
            mode.clock = FixedClock(start: start, runs: flag("clockRuns"), setAt: setAt)
        }
        mode.offlineFeed = isWhole || flag("offlineFeed")
        let named = text("demoStation").flatMap(Station.init(rawValue:))
        mode.station = named ?? (isWhole ? defaultStation : nil)
        mode.target = text("demoTarget").flatMap(Station.init(rawValue:))
        mode.favorites = text("demoFavorites").map {
            $0.split(separator: ",").compactMap { Station(rawValue: String($0)) }
        }
        mode.shape = text("demoShape").flatMap(WidgetShape.init(rawValue:))
        mode.opens = opens
        mode.forcesLandscape = flag("forceLandscape")
        return mode == DemoMode() ? nil : mode
    }

    /// An ISO 8601 moment, with or without seconds: "2026-12-16T08:14:00-05:00",
    /// "2026-12-16T13:14Z".
    static func moment(_ text: String) -> Date? {
        let full = ISO8601DateFormatter()
        if let date = full.date(from: text) { return date }
        let noSeconds = DateFormatter()
        noSeconds.locale = Locale(identifier: "en_US_POSIX")
        noSeconds.dateFormat = "yyyy-MM-dd'T'HH:mmXXXXX"
        return noSeconds.date(from: text)
    }
}

/// A sheet demo mode opens once the app is up, for a picture of it.
enum DemoOpen: String, CaseIterable, Sendable {
    /// The next train's stops, on the Trains tab.
    case stops
    /// The sample delay's sheet.
    case issue
    /// The sample suspension's sheet.
    case suspension
    /// Settings, over the Widget tab.
    case settings
    /// "Go to date", on the Trains tab.
    case date

    /// How long after launch it opens: the lists and the previews are drawn by then.
    static let delay: Duration = .seconds(1.5)

    /// The issue whose sheet opens, from the open issues: the first delay for `issue`,
    /// the first suspension for `suspension`; `nil` for the other sheets.
    func issue(in issues: [Issue]) -> Issue? {
        switch self {
        case .issue: return issues.first { $0.kind == .delay }
        case .suspension: return issues.first { $0.kind == .suspension }
        case .stops, .settings, .date: return nil
        }
    }
}
