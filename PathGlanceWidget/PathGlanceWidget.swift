import WidgetKit
import SwiftUI
import CoreLocation
import AppIntents

struct BoardEntry: TimelineEntry {
    let date: Date
    let board: Board?
    /// When this timeline was built, shown in the header.
    let fetchedAt: Date
    var message: String?
    var fontStyle: WidgetFontStyle = .standard
    var style = WidgetStyle()

    static var sample: BoardEntry {
        let now = Date()
        func times(_ minutes: [Double]) -> [Date] {
            minutes.map { now.addingTimeInterval($0 * 60) }
        }
        return BoardEntry(
            date: now,
            board: Board(station: .journalSquare, rows: [
                BoardRow(label: "33rd", target: .thirtyThirdStreet, times: times([4, 14, 24, 34, 44, 54, 64, 74])),
                BoardRow(label: "WTC", target: .worldTradeCenter, times: times([2, 8, 14, 20, 26, 32, 38, 44])),
            ]),
            fetchedAt: now
        )
    }
}

struct BoardProvider: TimelineProvider {
    func placeholder(in context: Context) -> BoardEntry {
        .sample
    }

    func getSnapshot(in context: Context, completion: @escaping (BoardEntry) -> Void) {
        if context.isPreview {
            completion(.sample)
            return
        }
        Task {
            let result = await BoardProvider.build()
            completion(result.entries.first ?? .sample)
        }
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<BoardEntry>) -> Void) {
        Task {
            let result = await BoardProvider.build()
            completion(Timeline(entries: result.entries, policy: .after(result.reload)))
        }
    }

    private static func build() async -> (entries: [BoardEntry], reload: Date) {
        let now = Date()
        let fontStyle = SharedStore.fontStyle
        let style = SharedStore.widgetStyle
        guard let plan = await plan(now: now, style: style) else {
            let entry = BoardEntry(date: now, board: nil, fetchedAt: now, message: BoardProvider.noTimetable, fontStyle: fontStyle, style: style)
            return ([entry], now.addingTimeInterval(30 * 60))
        }
        // Counting minutes, the widget redraws every minute, as the round one does.
        let dates = style.showsMinutes
            ? Array(Set(plan.refreshDates(from: now) + RoundFace.minuteDates(from: now, until: reloadDate(from: now).addingTimeInterval(10 * 60)))).sorted()
            : plan.refreshDates(from: now)
        let entries = dates.map { date in
            BoardEntry(date: date, board: plan.board(at: date), fetchedAt: now, fontStyle: fontStyle, style: style)
        }
        return (entries, reloadDate(from: now))
    }

    static let noTimetable = "Open PathGlance to download the timetable"

    /// Reload regularly to pick up a new station and fresh predictions.
    /// The app also reloads the widgets whenever the station changes.
    static func reloadDate(from now: Date) -> Date {
        now.addingTimeInterval(SharedStore.useRealtime ? 20 * 60 : 60 * 60)
    }

    /// The trains from the current station with live times and issues applied: what both
    /// widgets draw from. `nil` until the app has downloaded a timetable.
    static func plan(now: Date, style: WidgetStyle) async -> BoardPlan? {
        guard var schedule = SharedStore.loadSchedule(now: now) else { return nil }

        let station = await currentStation()
        let useRealtime = SharedStore.useRealtime
        async let alertFetch = PathAlertFeed.fetch()
        let arrivals = useRealtime ? await RealtimeFeed.fetch() : []
        let alerts = await alertFetch

        // Learn which timetable today is running before the board is built from it.
        if !arrivals.isEmpty {
            var dayTypes = DayTypeLog.load()
            dayTypes.record(arrivals: arrivals, schedule: schedule, now: now)
            dayTypes.save()
            schedule.dayOverrides = dayTypes.overrides(around: now)
        }

        let targets = BoardRules.widgetTargets(from: station, hidden: SharedStore.hiddenTargets, order: SharedStore.lineOrder,
                                               schedule: schedule, count: style.lineCount)
        var plan = BoardPlan(station: station, targets: targets, schedule: schedule, now: now)
        plan.style = style
        plan.apply(realtime: arrivals, now: now)

        var issues = IssueLog.load()
        if let alerts {
            issues.merge(alerts: alerts, now: now)
        }
        if useRealtime, !arrivals.isEmpty {
            let late = plan.groups
                .filter { $0.delay == .major }
                .map { (origin: station, target: $0.target, minutes: $0.delayMinutes) }
            issues.noteDetectedDelays(late, at: station, now: now)
        }
        issues.save()
        plan.apply(issues: issues.active, muted: SharedStore.mutedKinds)
        return plan
    }

    /// Manual choice first, then whichever is newer: the widget's own location fix
    /// or the station the app last saved.
    @MainActor
    private static func currentStation() -> Station {
        if let manual = SharedStore.manualStation {
            return manual
        }
        let manager = CLLocationManager()
        if manager.isAuthorizedForWidgetUpdates,
           let location = manager.location,
           location.timestamp > (SharedStore.autoStationDate ?? .distantPast) {
            return Station.nearest(latitude: location.coordinate.latitude, longitude: location.coordinate.longitude)
        }
        return SharedStore.autoStation ?? .journalSquare
    }
}

struct BoardView: View {
    let entry: BoardEntry

    var body: some View {
        Group {
            if let board = entry.board {
                BoardWidgetView(board: board, fetchedAt: entry.fetchedAt, fontStyle: entry.fontStyle, style: entry.style) { headerRow in
                    // The whole header row refreshes: station, live times and alerts are all
                    // read again. Inactive while the phone is locked; works once it is unlocked.
                    Button(intent: RefreshBoardIntent()) { headerRow }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Trains from \(board.station.name), updated \(CompactTimes.clockWithPeriod(entry.fetchedAt)). Refresh.")
                } tapArea: { line in
                    // Each line opens its own list of trains in the app.
                    if let target = line.target {
                        Link(destination: AppLink.line(from: board.station, to: target)) {
                            Color.clear.contentShape(.rect)
                        }
                    }
                }
            } else {
                Text(entry.message ?? "No schedule")
                    .font(entry.fontStyle.bodyFont(entry.style.density))
                    .lineLimit(3)
                    .minimumScaleFactor(0.6)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .containerBackground(.clear, for: .widget)
    }
}

struct PathGlanceWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: SharedStore.widgetKind, provider: BoardProvider()) { entry in
            BoardView(entry: entry)
        }
        .configurationDisplayName("Next PATH trains")
        .description("Upcoming departures from the nearest PATH station.")
        .supportedFamilies([.accessoryRectangular, .systemMedium])
    }
}

// MARK: Round widget

struct RoundEntry: TimelineEntry {
    let date: Date
    let board: Board?
    var look = RoundLook()
    var line: Station?

    static var sample: RoundEntry {
        RoundEntry(date: BoardEntry.sample.date, board: BoardEntry.sample.board)
    }
}

/// The round widget counts minutes, so its timeline has an entry for every minute until
/// the next reload.
struct RoundProvider: TimelineProvider {
    func placeholder(in context: Context) -> RoundEntry {
        .sample
    }

    func getSnapshot(in context: Context, completion: @escaping (RoundEntry) -> Void) {
        if context.isPreview {
            completion(.sample)
            return
        }
        Task {
            let result = await RoundProvider.build()
            completion(result.entries.first ?? .sample)
        }
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<RoundEntry>) -> Void) {
        Task {
            let result = await RoundProvider.build()
            completion(Timeline(entries: result.entries, policy: .after(result.reload)))
        }
    }

    private static func build() async -> (entries: [RoundEntry], reload: Date) {
        let now = Date()
        // The font and size it takes from the Rectangle widget, if it is set to.
        let look = SharedStore.roundLook.resolved(rectangle: SharedStore.widgetLook)
        let line = SharedStore.roundLine
        guard let plan = await BoardProvider.plan(now: now, style: look.boardStyle) else {
            return ([RoundEntry(date: now, board: nil, look: look, line: line)], now.addingTimeInterval(30 * 60))
        }
        let reload = BoardProvider.reloadDate(from: now)
        return (RoundFace.minuteDates(from: now, until: reload.addingTimeInterval(10 * 60)).map { date in
            RoundEntry(date: date, board: plan.board(at: date), look: look, line: line)
        }, reload)
    }
}

struct RoundView: View {
    let entry: RoundEntry

    var body: some View {
        let face = entry.board.flatMap { RoundFace.make(board: $0, look: entry.look, line: entry.line, now: entry.date) }
        ZStack {
            AccessoryWidgetBackground()
            RoundWidgetView(face: face, look: entry.look)
        }
        .widgetURL(link)
        .containerBackground(.clear, for: .widget)
    }

    /// Tapping the circle opens its line's trains in the app.
    private var link: URL? {
        guard let board = entry.board else { return nil }
        let row = board.rows.first { $0.target == entry.line } ?? board.rows.first
        return row.map { AppLink.line(from: board.station, to: $0.target) }
    }
}

struct PathGlanceRoundWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: SharedStore.roundWidgetKind, provider: RoundProvider()) { entry in
            RoundView(entry: entry)
        }
        .configurationDisplayName("Next PATH train")
        .description("One line's next train, in a single lock screen slot.")
        .supportedFamilies([.accessoryCircular])
    }
}

// MARK: One line widget

struct InlineEntry: TimelineEntry {
    let date: Date
    let board: Board?
    var look = InlineLook()
    var line: Station?

    static var sample: InlineEntry {
        InlineEntry(date: BoardEntry.sample.date, board: BoardEntry.sample.board)
    }
}

/// The one line above the clock. Counting minutes it has an entry for every minute;
/// writing clock times it changes only when a train leaves.
struct InlineProvider: TimelineProvider {
    func placeholder(in context: Context) -> InlineEntry {
        .sample
    }

    func getSnapshot(in context: Context, completion: @escaping (InlineEntry) -> Void) {
        if context.isPreview {
            completion(.sample)
            return
        }
        Task {
            let result = await InlineProvider.build()
            completion(result.entries.first ?? .sample)
        }
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<InlineEntry>) -> Void) {
        Task {
            let result = await InlineProvider.build()
            completion(Timeline(entries: result.entries, policy: .after(result.reload)))
        }
    }

    private static func build() async -> (entries: [InlineEntry], reload: Date) {
        let now = Date()
        let look = SharedStore.inlineLook
        let line = SharedStore.inlineLine
        guard let plan = await BoardProvider.plan(now: now, style: look.boardStyle) else {
            return ([InlineEntry(date: now, board: nil, look: look, line: line)], now.addingTimeInterval(30 * 60))
        }
        let reload = BoardProvider.reloadDate(from: now)
        let dates = look.showsMinutes ? RoundFace.minuteDates(from: now, until: reload.addingTimeInterval(10 * 60)) : plan.refreshDates(from: now)
        return (dates.map { InlineEntry(date: $0, board: plan.board(at: $0), look: look, line: line) }, reload)
    }
}

struct InlineView: View {
    let entry: InlineEntry

    var body: some View {
        InlineWidgetView(face: entry.board.flatMap { InlineFace.make(board: $0, look: entry.look, line: entry.line, now: entry.date) })
            .widgetURL(link)
            .containerBackground(.clear, for: .widget)
    }

    /// Tapping the line opens its trains in the app.
    private var link: URL? {
        guard let board = entry.board else { return nil }
        let row = board.rows.first { $0.target == entry.line } ?? board.rows.first
        return row.map { AppLink.line(from: board.station, to: $0.target) }
    }
}

struct PathGlanceInlineWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: SharedStore.inlineWidgetKind, provider: InlineProvider()) { entry in
            InlineView(entry: entry)
        }
        .configurationDisplayName("PATH trains inline")
        .description("The next trains of one PATH line, in the line of text above the clock.")
        .supportedFamilies([.accessoryInline])
    }
}

@main
struct PathGlanceWidgets: WidgetBundle {
    var body: some Widget {
        PathGlanceWidget()
        PathGlanceRoundWidget()
        PathGlanceInlineWidget()
    }
}
