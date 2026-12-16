import WidgetKit
import SwiftUI
import CoreLocation
import AppIntents

struct BoardEntry: TimelineEntry {
    let date: Date
    let board: Board?
    /// When PATH's live feed last answered, shown in the header. `nil` when it has not
    /// lately: the header then says the times are the schedule's.
    let fetchedAt: Date?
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
            board: Board(
                station: .journalSquare,
                rows: [
                    BoardRow(
                        label: "33rd",
                        target: .thirtyThirdStreet,
                        times: times([4, 14, 24, 34, 44, 54, 64, 74])
                    ),
                    BoardRow(
                        label: "WTC",
                        target: .worldTradeCenter,
                        times: times([2, 8, 14, 20, 26, 32, 38, 44])
                    ),
                ]
            ),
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
            let entry = BoardEntry(
                date: now,
                board: nil,
                fetchedAt: now,
                message: WidgetTimeline.noSchedule,
                fontStyle: fontStyle,
                style: style
            )
            return ([entry], WidgetTimeline.retryDate(from: now))
        }
        // With live times off the header says when the widget was drawn, as before.
        let shownAt = WidgetTimeline.shownAt(
            usesRealtime: SharedStore.useRealtime,
            liveAt: plan.liveAt,
            now: now
        )
        // Counting minutes, the widget redraws every minute, as the round one does.
        let entries = WidgetTimeline.frames(
            plan: plan,
            now: now,
            everyMinute: style.showsMinutes
        ).map { frame in
            BoardEntry(
                date: frame.date,
                board: frame.board,
                fetchedAt: WidgetTimeline.fetchedAt(frame, shownAt: shownAt),
                message: frame.isLast ? WidgetTimeline.openApp : nil,
                fontStyle: fontStyle,
                style: style
            )
        }
        return (entries, reloadDate(from: now))
    }

    /// Reload regularly to pick up a new station and fresh predictions.
    /// The app also reloads the widgets whenever the station changes.
    static func reloadDate(from now: Date) -> Date {
        WidgetTimeline.reloadDate(from: now, usesRealtime: SharedStore.useRealtime)
    }

    /// The trains from the current station with live times and issues applied: what every
    /// widget draws from. `nil` until the app has downloaded a schedule.
    static func plan(now: Date, style: WidgetStyle) async -> BoardPlan? {
        await WidgetPlanner.plan(now: now, style: style, station: await currentStation())
    }

    /// Manual choice first, then whichever is newer: the widget's own location fix
    /// or the station the app last saved.
    @MainActor
    private static func currentStation() -> Station {
        let manager = CLLocationManager()
        let location = manager.isAuthorizedForWidgetUpdates ? manager.location : nil
        return WidgetPlanner.station(
            manual: SharedStore.manualStation,
            saved: SharedStore.autoStation,
            savedAt: SharedStore.autoStationDate,
            fix: location.map { WidgetPlanner.Fix(
                latitude: $0.coordinate.latitude,
                longitude: $0.coordinate.longitude,
                timestamp: $0.timestamp,
                accuracy: $0.horizontalAccuracy
            ) }
        )
    }
}

struct BoardView: View {
    let entry: BoardEntry

    var body: some View {
        ZStack {
            // The whole room iOS gives the view, measured by a layer that fills it: the
            // content under it is centred in it as before. (Until 2026-12-13 the note was
            // the content's background and measured the content: 158 × 36 for two lines.)
            RoomNote(shape: .rectangle)
            content
        }
        .containerBackground(.clear, for: .widget)
    }

    @ViewBuilder private var content: some View {
        Group {
            if let board = entry.board {
                BoardWidgetView(
                    board: board,
                    fetchedAt: entry.fetchedAt,
                    fontStyle: entry.fontStyle,
                    style: entry.style
                ) { headerRow in
                    // The whole header row refreshes: station, live times and alerts are all
                    // read again. Inactive while the phone is locked; works once it is unlocked.
                    Button(intent: RefreshBoardIntent()) { headerRow }
                        .buttonStyle(.plain)
                        .accessibilityLabel(
                            BoardHeader.spoken(
                                station: board.station,
                                fetchedAt: entry.fetchedAt,
                                sign: board.stationSign
                            )
                        )
                } tapArea: { line in
                    // Each line opens its own list of trains in the app.
                    if let target = line.target {
                        Link(destination: AppLink.line(from: board.station, to: target)) {
                            Color.clear.contentShape(.rect)
                        }
                    }
                }
            } else {
                Text(entry.message ?? BoardHeader.noSchedule)
                    .font(entry.fontStyle.bodyFont(entry.style.density))
                    .lineLimit(3)
                    .minimumScaleFactor(0.6)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }
}

struct PathGlanceWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: SharedStore.widgetKind, provider: BoardProvider()) { entry in
            BoardView(entry: entry)
        }
        .configurationDisplayName("Next PATH trains")
        .description("Upcoming departures from the nearest PATH station.")
        .supportedFamilies([.accessoryRectangular])
    }
}

// MARK: Round widget

struct RoundEntry: TimelineEntry {
    let date: Date
    let board: Board?
    var look = RoundLook()
    var line: Station?
    /// What the circle says when there is no board.
    var message: String?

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
            // Before the app has ever been opened there is no schedule: say what to do.
            return ([RoundEntry(
                date: now,
                board: nil,
                look: look,
                line: line,
                message: WidgetTimeline.openAppShort
            )], WidgetTimeline.retryDate(from: now))
        }
        // Past the horizon a count would be a guess: the circle writes the clock time.
        let clockLook = look.stale
        let entries = WidgetTimeline.frames(
            plan: plan,
            now: now,
            everyMinute: look.countsMinutes
        ).map { frame in
            RoundEntry(
                date: frame.date,
                board: frame.board,
                look: frame.isStale && !frame.isLast ? clockLook : look,
                line: line,
                message: frame.isLast ? WidgetTimeline.openAppShort : nil
            )
        }
        return (entries, BoardProvider.reloadDate(from: now))
    }
}

struct RoundView: View {
    let entry: RoundEntry

    var body: some View {
        let face = entry.board.flatMap { RoundFace.make(
            board: $0,
            look: entry.look,
            line: entry.line,
            now: entry.date
        ) }
        ZStack {
            // The whole room iOS gives the view, whatever is drawn in it.
            RoomNote(shape: .round)
            // "Show a background" off: the text stands straight on the wallpaper.
            if entry.look.showsCircle { AccessoryWidgetBackground() }
            RoundWidgetView(face: face, look: entry.look, emptyText: entry.message ?? "No trains")
        }
        // Tapping the circle opens its line's trains in the app.
        .widgetURL(AppLink.line(board: entry.board, following: entry.line))
        .containerBackground(.clear, for: .widget)
    }
}

/// Notes the room iOS gave a lock screen widget's view, for the app's previews: Apple
/// publishes the slot but not the margin inside it (`LockScreenRoom`). It fills all the
/// room it is offered, laid under the content in a `ZStack`, and draws nothing. The size is noted as the view is laid out, since a
/// widget's view has no life after that.
private struct RoomNote: View {
    let shape: WidgetShape

    var body: some View {
        GeometryReader { proxy in
            let _ = SharedStore.noteRoom(shape, size: proxy.size)
            Color.clear
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .accessibilityHidden(true)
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
    /// What the line says when there is no board.
    var message: String?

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
            return ([InlineEntry(
                date: now,
                board: nil,
                look: look,
                line: line,
                message: WidgetTimeline.openAppInline
            )], WidgetTimeline.retryDate(from: now))
        }
        let clockLook = look.stale
        let entries = WidgetTimeline.frames(
            plan: plan,
            now: now,
            everyMinute: look.showsMinutes
        ).map { frame in
            InlineEntry(
                date: frame.date,
                board: frame.board,
                look: frame.isStale && !frame.isLast ? clockLook : look,
                line: line,
                message: frame.isLast ? WidgetTimeline.openAppInline : nil
            )
        }
        return (entries, BoardProvider.reloadDate(from: now))
    }
}

struct InlineView: View {
    let entry: InlineEntry

    var body: some View {
        InlineWidgetView(
            face: entry.board.flatMap { InlineFace.make(
                board: $0,
                look: entry.look,
                line: entry.line,
                now: entry.date
            ) },
            emptyText: entry.message ?? InlineFace.noTrains
        )
            // Tapping the line opens its trains in the app.
            .widgetURL(AppLink.line(board: entry.board, following: entry.line))
            .containerBackground(.clear, for: .widget)
    }
}

struct PathGlanceInlineWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(
            kind: SharedStore.inlineWidgetKind,
            provider: InlineProvider()
        ) { entry in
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
