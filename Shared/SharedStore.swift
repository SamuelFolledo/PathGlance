import Foundation
import os

/// State shared between the app and the widget through the App Group container.
enum SharedStore {
    /// Must match the App Group in both .entitlements files.
    static let appGroup = "group.com.samuelfolledo.PathGlance"
    static let widgetKind = "PathBoard"
    static let roundWidgetKind = "PathRound"
    static let inlineWidgetKind = "PathInline"

    /// The App Group's defaults, opened once. Without the App Group the app and the
    /// widgets would each keep their own settings and never agree, so that is a build
    /// fault: it stops a debug build and is logged in a release one.
    static let defaults: UserDefaults = {
        guard let shared = UserDefaults(suiteName: appGroup) else {
            Log.store.fault("App Group defaults unavailable; settings will not reach the widgets")
            assertionFailure("App Group \(appGroup) is not available")
            return .standard
        }
        return shared
    }()

    // MARK: Files

    static func fileURL(_ name: String) -> URL? {
        FileManager.default
            .containerURL(forSecurityApplicationGroupIdentifier: appGroup)?
            .appendingPathComponent(name)
    }

    static func read<Value: Decodable>(_ type: Value.Type, from name: String) -> Value? {
        guard let url = fileURL(name), let data = try? Data(contentsOf: url) else { return nil }
        do {
            return try JSONDecoder().decode(type, from: data)
        } catch {
            Log.store.error(
                "Could not read \(name, privacy: .public): \(String(describing: error), privacy: .public)"
            )
            return nil
        }
    }

    /// Best effort: the logs written this way can be rebuilt, so a failed write is dropped.
    static func write<Value: Encodable>(_ value: Value, to name: String) {
        guard let url = fileURL(name), let data = try? JSONEncoder().encode(value) else { return }
        try? FileManager.default.createDirectory(
            at: url.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        do {
            try data.write(to: url, options: .atomic)
        } catch {
            Log.store.error(
                "Could not write \(name, privacy: .public): \(String(describing: error), privacy: .public)"
            )
        }
    }

    /// Runs `body` while holding the file named `name` for writing, across the app and
    /// the widgets. A read, a change and a write done inside it cannot interleave with
    /// another process doing the same, so neither loses the other's change. If the file
    /// cannot be coordinated the work still runs.
    static func coordinate(_ name: String, _ body: () -> Void) {
        guard let url = fileURL(name) else { return body() }
        try? FileManager.default.createDirectory(
            at: url.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        var failure: NSError?
        var ran = false
        NSFileCoordinator().coordinate(writingItemAt: url, options: [], error: &failure) { _ in
            ran = true
            body()
        }
        if !ran {
            Log.store.error("Could not coordinate \(name, privacy: .public)")
            body()
        }
    }

    static func remove(_ name: String) {
        guard let url = fileURL(name) else { return }
        try? FileManager.default.removeItem(at: url)
    }

    // MARK: Schedule

    /// The stored timetable, with the day-type overrides learned so far applied.
    static func loadSchedule(now: Date = Date()) -> ScheduleData? {
        guard var schedule = read(ScheduleData.self, from: "schedule.json") else { return nil }
        schedule.dayOverrides = DayTypeLog.load().overrides(around: now)
        return schedule
    }

    static func save(_ schedule: ScheduleData) throws {
        guard let url = fileURL("schedule.json") else {
            throw CocoaError(.fileNoSuchFile)
        }
        let data = try JSONEncoder().encode(schedule)
        try data.write(to: url, options: .atomic)
    }

    // MARK: Station

    /// Station picked by hand in the app. `nil` means follow location.
    static var manualStation: Station? {
        get { defaults.string(forKey: "manualStation").flatMap(Station.init(rawValue:)) }
        set { defaults.set(newValue?.rawValue, forKey: "manualStation") }
    }

    /// Last station the app worked out from location.
    static var autoStation: Station? {
        defaults.string(forKey: "autoStation").flatMap(Station.init(rawValue:))
    }

    static var autoStationDate: Date? {
        defaults.object(forKey: "autoStationDate") as? Date
    }

    static func setAutoStation(_ station: Station, at date: Date = Date()) {
        defaults.set(station.rawValue, forKey: "autoStation")
        defaults.set(date, forKey: "autoStationDate")
    }

    // MARK: Options

    /// Adjust the first few times with the Port Authority real-time feed. On by default.
    static var useRealtime: Bool {
        get { defaults.object(forKey: "useRealtime") as? Bool ?? true }
        set { defaults.set(newValue, forKey: "useRealtime") }
    }

    /// Kinds of issue the user has silenced: still listed in the app, but not counted on
    /// the Issues badge and not shown on the widget. Elevator notices start out muted.
    static let defaultMutedKinds: Set<IssueKind> = [.elevator]

    static var mutedKinds: Set<IssueKind> {
        get {
            guard let stored = defaults.stringArray(
                forKey: "mutedIssueKinds"
            ) else { return defaultMutedKinds }
            return Set(stored.compactMap(IssueKind.init(rawValue:)))
        }
        set { defaults.set(newValue.map(\.rawValue).sorted(), forKey: "mutedIssueKinds") }
    }

    /// Every setting kept here, for "Restore defaults".
    static let preferenceKeys = ["manualStation", "useRealtime", "mutedIssueKinds", "favoriteStops", "hiddenTargets",
                                 "widgetDensity", "widgetTimeFormat", "showArrivalOnWidget", "widgetMaxTimes", "fontStyle",
                                 "widgetSkipNext", "widgetShowsPeriod", "widgetCompress", "widgetShowsHeader", "widgetShowsMinutes", "widgetThirdLine", "widgetShowsUnits", "widgetUnitStyle", "widgetShowsRide", "widgetBoldStations", "widgetBoldTimes", "widgetOnlyFirstLine", "widgetPeriodOnEvery", "widgetLines", "widgetFillsRoom",
                                 "roundContent", "roundFont", "roundSkipNext", "roundShowsPeriod", "roundShowsMinutes", "roundShowsFrom", "roundShowsUnit", "roundUnitStyle", "roundShowsRide", "roundMaxTrains", "roundLines", "roundShowsArrival", "roundLineBelow", "roundDensity", "roundUsesRectangleFont", "roundUsesRectangleSize", "roundBoldStations", "roundBoldTimes", "roundShowsCircle", "roundLine", "inlineLook", "inlineLine", "lineOrder"]

    /// What "Restore defaults" can be told to leave alone.
    enum Kept: String, CaseIterable, Sendable {
        case favoriteStops, mutedIssues, presets

        /// The keys here that hold it.
        var keys: Set<String> {
            switch self {
            // Favorite stops, and with them the lines preferred: their order and which are hidden.
            case .favoriteStops: return ["favoriteStops", "lineOrder", "hiddenTargets"]
            case .mutedIssues: return ["mutedIssueKinds"]
            case .presets: return ["widgetDensity", "widgetTimeFormat", "showArrivalOnWidget", "widgetMaxTimes", "fontStyle",
                                   "widgetSkipNext", "widgetShowsPeriod", "widgetCompress", "widgetShowsHeader", "widgetShowsMinutes", "widgetThirdLine", "widgetShowsUnits", "widgetUnitStyle", "widgetShowsRide", "widgetBoldStations", "widgetBoldTimes", "widgetOnlyFirstLine", "widgetPeriodOnEvery", "widgetLines", "widgetFillsRoom",
                                   "roundContent", "roundFont", "roundSkipNext", "roundShowsPeriod", "roundShowsMinutes", "roundShowsFrom", "roundShowsUnit", "roundUnitStyle", "roundShowsRide", "roundMaxTrains", "roundLines", "roundShowsArrival", "roundLineBelow", "roundDensity", "roundUsesRectangleFont", "roundUsesRectangleSize", "roundBoldStations", "roundBoldTimes", "roundShowsCircle", "roundLine", "inlineLook", "inlineLine"]
            }
        }
    }

    /// The room a lock screen widget's view was given the last time iOS drew it on this
    /// phone (`MeasuredRoom`). A fact about the phone, not a preference: Restore
    /// defaults leaves it.
    static func measuredRoom(_ shape: WidgetShape) -> MeasuredRoom? {
        defaults.data(
            forKey: "measuredRoom-\(shape.rawValue)"
        ).flatMap { try? JSONDecoder().decode(MeasuredRoom.self, from: $0) }
    }

    /// The phone's screen width held upright, in points, as the app last saw it. A
    /// widget has no screen to ask, and a measurement is only good for the phone it was
    /// taken on. Zero until the app has been opened on this phone.
    static var screenWidth: CGFloat {
        get { CGFloat(defaults.double(forKey: "screenWidth")) }
        set { if newValue > 0, newValue != screenWidth { defaults.set(
            Double(newValue),
            forKey: "screenWidth"
        ) } }
    }

    /// Called by a widget's view with the size it was laid out in. Written only when it
    /// is a size, the app has said how wide this phone's screen is, and it differs from
    /// what is kept.
    static func noteRoom(_ shape: WidgetShape, size: CGSize) {
        guard let found = MeasuredRoom.noting(
            size: size,
            screenWidth: screenWidth,
            previous: measuredRoom(shape)
        ) else { return }
        defaults.set(try? JSONEncoder().encode(found), forKey: "measuredRoom-\(shape.rawValue)")
    }

    static func restoreDefaults(keeping kept: Set<Kept> = []) {
        let spared = kept.reduce(into: Set<String>()) { $0.formUnion($1.keys) }
        for key in preferenceKeys where !spared.contains(key) {
            defaults.removeObject(forKey: key)
        }
    }

    /// The lines in the order the user prefers them, every terminal once. It orders the
    /// destination tabs, the widget's rows and the round widget's first line.
    static var lineOrder: [Station] {
        get { BoardRules.completed(
            (defaults.stringArray(forKey: "lineOrder") ?? []).compactMap(Station.init(rawValue:))
        ) }
        set { defaults.set(newValue.map(\.rawValue), forKey: "lineOrder") }
    }

    /// Stops the user cares about. The Trains tab shows a column of arrival times for each.
    static var favoriteStops: [Station] {
        get { (defaults.stringArray(
            forKey: "favoriteStops"
        ) ?? []).compactMap(Station.init(rawValue:)) }
        set { defaults.set(newValue.map(\.rawValue), forKey: "favoriteStops") }
    }

    /// Destinations the user has turned off, on the widget and in the app's tabs.
    static var hiddenTargets: Set<Station> {
        get { Set(
            (defaults.stringArray(
                forKey: "hiddenTargets"
            ) ?? []).compactMap(Station.init(rawValue:))
        ) }
        set { defaults.set(newValue.map(\.rawValue).sorted(), forKey: "hiddenTargets") }
    }

    /// The look the widget draws with: what was last saved in the app.
    static var widgetLook: WidgetLook {
        get { WidgetLook(font: fontStyle, style: widgetStyle) }
        set {
            fontStyle = newValue.font
            widgetStyle = newValue.style
        }
    }

    static var widgetStyle: WidgetStyle {
        get {
            // Saved before "Number of lines to show": the two ticks it replaced are read
            // once more. "Show only my first line" was one row, so it does not fill the room.
            let onlyFirst = defaults.bool(forKey: "widgetOnlyFirstLine")
            let lines = defaults.object(forKey: "widgetLines") as? Int
                ?? WidgetStyle.lines(
                    onlyFirstLine: onlyFirst,
                    thirdLine: defaults.bool(forKey: "widgetThirdLine")
                )
            return WidgetStyle(
                density: defaults.string(forKey: "widgetDensity").flatMap(
                    WidgetDensity.init(rawValue:)
                ) ?? .compact,
                timeFormat: defaults.string(forKey: "widgetTimeFormat").flatMap(
                    WidgetTimeFormat.init(rawValue:)
                ) ?? .full,
                showArrival: defaults.bool(forKey: "showArrivalOnWidget"),
                maxTimes: defaults.object(forKey: "widgetMaxTimes") as? Int ?? Board.mostPerLine,
                skipNext: defaults.bool(forKey: "widgetSkipNext"),
                showsPeriod: defaults.bool(forKey: "widgetShowsPeriod"),
                compress: defaults.bool(forKey: "widgetCompress"),
                showsHeader: defaults.object(forKey: "widgetShowsHeader") as? Bool ?? true,
                showsMinutes: defaults.bool(forKey: "widgetShowsMinutes"),
                lines: min(max(lines, 1), WidgetStyle.mostLines),
                fillsRoom: defaults.object(forKey: "widgetFillsRoom") as? Bool ?? !onlyFirst,
                showsUnits: defaults.object(forKey: "widgetShowsUnits") as? Bool ?? true,
                unitStyle: defaults.string(
                    forKey: "widgetUnitStyle"
                ).flatMap(WaitUnits.init(rawValue:)) ?? .long,
                showsRide: defaults.bool(forKey: "widgetShowsRide"),
                boldStations: defaults.object(forKey: "widgetBoldStations") as? Bool ?? true,
                boldTimes: defaults.bool(forKey: "widgetBoldTimes"),
                periodOnEvery: defaults.bool(forKey: "widgetPeriodOnEvery")
            )
        }
        set {
            defaults.set(newValue.skipNext, forKey: "widgetSkipNext")
            defaults.set(newValue.showsPeriod, forKey: "widgetShowsPeriod")
            defaults.set(newValue.compress, forKey: "widgetCompress")
            defaults.set(newValue.showsHeader, forKey: "widgetShowsHeader")
            defaults.set(newValue.showsMinutes, forKey: "widgetShowsMinutes")
            defaults.set(newValue.lines, forKey: "widgetLines")
            defaults.set(newValue.fillsRoom, forKey: "widgetFillsRoom")
            // The older keys have been read into the two above and must not be read again.
            defaults.removeObject(forKey: "widgetThirdLine")
            defaults.removeObject(forKey: "widgetOnlyFirstLine")
            defaults.set(newValue.showsUnits, forKey: "widgetShowsUnits")
            defaults.set(newValue.unitStyle.rawValue, forKey: "widgetUnitStyle")
            defaults.set(newValue.showsRide, forKey: "widgetShowsRide")
            defaults.set(newValue.boldStations, forKey: "widgetBoldStations")
            defaults.set(newValue.boldTimes, forKey: "widgetBoldTimes")
            defaults.set(newValue.periodOnEvery, forKey: "widgetPeriodOnEvery")
            defaults.set(newValue.density.rawValue, forKey: "widgetDensity")
            defaults.set(newValue.timeFormat.rawValue, forKey: "widgetTimeFormat")
            defaults.set(newValue.showArrival, forKey: "showArrivalOnWidget")
            defaults.set(newValue.maxTimes, forKey: "widgetMaxTimes")
        }
    }

    static var fontStyle: WidgetFontStyle {
        get { defaults.string(forKey: "fontStyle").flatMap(
            WidgetFontStyle.init(rawValue:)
        ) ?? .standard }
        set { defaults.set(newValue.rawValue, forKey: "fontStyle") }
    }

    // MARK: Round widget

    /// The look the round widget draws with: what was last saved in the app.
    ///
    /// Builds before 2026-12-03 stored a kind of face (`roundContent`) beside the
    /// settings. It is read as the settings that face stood for (two lines, the arrival,
    /// the line under the number, two trains), so the widget draws as it did, and the key
    /// is removed the next time a look is saved.
    static var roundLook: RoundLook {
        get {
            let content = defaults.string(forKey: "roundContent").flatMap(
                RoundContent.init(rawValue:)
            ) ?? .minutes
            var look = RoundLook(
                font: defaults.string(forKey: "roundFont").flatMap(
                    WidgetFontStyle.init(rawValue:)
                ) ?? .standard,
                skipNext: defaults.bool(forKey: "roundSkipNext"),
                showsPeriod: defaults.bool(forKey: "roundShowsPeriod"),
                showsMinutes: content != .arrival && (defaults.object(forKey: "roundShowsMinutes") as? Bool ?? (content != .clock)),
                showsFrom: defaults.object(
                    forKey: "roundShowsFrom"
                ) as? Bool ?? RoundLook.fromDefault(content),
                showsUnit: defaults.object(
                    forKey: "roundShowsUnit"
                ) as? Bool ?? (content != .bigNumber),
                unitStyle: defaults.string(forKey: "roundUnitStyle").flatMap(
                    WaitUnits.init(rawValue:)
                ) ?? .long,
                showsRide: defaults.bool(forKey: "roundShowsRide"),
                lines: min(
                    max(
                        defaults.object(
                            forKey: "roundLines"
                        ) as? Int ?? (content == .twoLines ? 2 : 1),
                        1
                    ),
                    RoundLook.mostLines
                ),
                showsArrival: defaults.object(
                    forKey: "roundShowsArrival"
                ) as? Bool ?? (content == .arrival),
                lineBelow: defaults.object(
                    forKey: "roundLineBelow"
                ) as? Bool ?? (content == .bigNumber),
                density: defaults.string(forKey: "roundDensity").flatMap(
                    WidgetDensity.init(rawValue:)
                ) ?? .regular,
                usesRectangleFont: defaults.bool(forKey: "roundUsesRectangleFont"),
                usesRectangleSize: defaults.bool(forKey: "roundUsesRectangleSize"),
                boldStations: defaults.object(forKey: "roundBoldStations") as? Bool ?? true,
                boldTimes: defaults.bool(forKey: "roundBoldTimes"),
                showsCircle: defaults.object(forKey: "roundShowsCircle") as? Bool ?? true
            )
            look.trains = defaults.object(
                forKey: "roundMaxTrains"
            ) as? Int ?? RoundLook.trainsDefault(content)
            return look
        }
        set {
            defaults.set(newValue.skipNext, forKey: "roundSkipNext")
            defaults.set(newValue.showsPeriod, forKey: "roundShowsPeriod")
            defaults.set(newValue.showsMinutes, forKey: "roundShowsMinutes")
            defaults.set(newValue.showsFrom, forKey: "roundShowsFrom")
            defaults.set(newValue.showsUnit, forKey: "roundShowsUnit")
            defaults.set(newValue.unitStyle.rawValue, forKey: "roundUnitStyle")
            defaults.set(newValue.showsRide, forKey: "roundShowsRide")
            defaults.set(newValue.maxTrains, forKey: "roundMaxTrains")
            defaults.set(newValue.lines, forKey: "roundLines")
            defaults.set(newValue.showsArrival, forKey: "roundShowsArrival")
            defaults.set(newValue.lineBelow, forKey: "roundLineBelow")
            defaults.set(newValue.density.rawValue, forKey: "roundDensity")
            defaults.set(newValue.usesRectangleFont, forKey: "roundUsesRectangleFont")
            defaults.set(newValue.usesRectangleSize, forKey: "roundUsesRectangleSize")
            defaults.set(newValue.boldStations, forKey: "roundBoldStations")
            defaults.set(newValue.boldTimes, forKey: "roundBoldTimes")
            defaults.set(newValue.showsCircle, forKey: "roundShowsCircle")
            // The kind of face has been read into the settings above and must not be read again.
            defaults.removeObject(forKey: "roundContent")
            defaults.set(newValue.font.rawValue, forKey: "roundFont")
        }
    }

    /// The line the round widget follows. `nil` is the station's first line shown.
    static var roundLine: Station? {
        get { defaults.string(forKey: "roundLine").flatMap(Station.init(rawValue:)) }
        set { defaults.set(newValue?.rawValue, forKey: "roundLine") }
    }

    // MARK: One line widget

    /// The look the one-line widget draws with: what was last saved in the app.
    static var inlineLook: InlineLook {
        get { defaults.data(forKey: "inlineLook").flatMap { try? JSONDecoder().decode(InlineLook.self, from: $0) } ?? InlineLook() }
        set { defaults.set(try? JSONEncoder().encode(newValue), forKey: "inlineLook") }
    }

    /// The line the one-line widget follows. `nil` is the station's first line shown.
    static var inlineLine: Station? {
        get { defaults.string(forKey: "inlineLine").flatMap(Station.init(rawValue:)) }
        set { defaults.set(newValue?.rawValue, forKey: "inlineLine") }
    }
}
