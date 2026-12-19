import SwiftUI
import Combine

/// The live times every preview on the Widget tab draws from, fetched once for all of them.
@MainActor
final class PreviewFeed: ObservableObject {
    @Published private(set) var arrivals: [RealtimeArrival] = []
    /// The moment the live previews are drawn for. It moves on with the clock (`tick`),
    /// so a preview left open never keeps saying "Now" about a train that has gone.
    @Published private(set) var liveNow = AppClock.now()
    @Published private(set) var isRefreshing = false
    /// Draw `SampleBoard` instead of this phone's trains: "Show live data" is off.
    @Published var usesSample = false
    /// What has been learned about which schedule the days around now run.
    private var overrides: [Int: Int] = [:]
    private var refreshedAt = Date.distantPast

    /// How often PATH is asked again while the tab stays open.
    nonisolated static let refreshEvery: TimeInterval = 2 * 60
    /// How often the previews are redrawn for the present moment.
    nonisolated static let tickEvery: TimeInterval = 15

    /// The moment every preview is drawn for: the present, or for the sample the present
    /// minute, which its trains are counted from (2026-12-14; a fixed morning until then).
    var now: Date { usesSample ? SampleBoard.moment(liveNow) : liveNow }

    /// Moves the live previews on to the present, and asks PATH again now and then.
    func tick(to date: Date = AppClock.now()) async {
        liveNow = date
        if PreviewFeed.isDue(at: date, since: refreshedAt) { await refresh() }
    }

    /// Whether PATH should be asked again: the last answer is `refreshEvery` old.
    nonisolated static func isDue(at date: Date, since last: Date) -> Bool {
        date.timeIntervalSince(last) >= refreshEvery
    }

    func refresh() async {
        isRefreshing = true
        liveNow = AppClock.now()
        refreshedAt = liveNow
        let moment = liveNow
        let look = await SharedFeed.look(
            now: moment,
            maxAge: SharedFeed.appAge,
            usesRealtime: SharedStore.useRealtime
        )
        arrivals = look.arrivals
        overrides = await Task.detached { DayTypeLog.load().overrides(around: moment) }.value
        isRefreshing = false
    }

    /// The board the widgets would draw right now from `station`.
    func board(model: AppModel, station: Station, style: WidgetStyle) -> Board? {
        // The sample counted from the same moment, through the same board and faces.
        if usesSample { return SampleBoard.board(style: style, now: now) }
        guard var schedule = model.schedule else { return nil }
        if !overrides.isEmpty { schedule.dayOverrides = overrides }
        let targets = BoardRules.widgetTargets(
            from: station,
            hidden: model.hiddenTargets,
            order: model.lineOrder,
            schedule: schedule,
            count: style.lineCount
        )
        var plan = BoardPlan(
            station: station,
            targets: targets,
            schedule: schedule,
            now: now
        )
        plan.style = style
        plan.apply(realtime: model.staged(arrivals), now: now)
        plan.apply(issues: model.openIssues, muted: model.mutedKinds)
        return plan.board(at: now)
    }
}

extension PreviewFeed {
    /// What each preview says for a look, as lines of plain text. The long-press
    /// explanations compare two of these to show what an option does.
    func lines(model: AppModel, station: Station, look: WidgetLook) -> [String] {
        board(
            model: model,
            station: station,
            style: look.style
        ).map { PreviewLines.rectangle(board: $0, style: look.style, now: now) } ?? []
    }

    func lines(model: AppModel, station: Station, look: RoundLook) -> [String] {
        let face = board(model: model, station: station, style: look.boardStyle)
            .flatMap { RoundFace.make(
                board: $0,
                look: look,
                line: model.roundLine,
                now: now
            ) }
        return PreviewLines.round(face)
    }

    func lines(model: AppModel, station: Station, look: InlineLook) -> [String] {
        let face = board(model: model, station: station, style: look.boardStyle)
            .flatMap { InlineFace.make(
                board: $0,
                look: look,
                line: model.inlineLine,
                now: now
            ) }
        return PreviewLines.inline(face)
    }
}

/// What a preview says for a look, as lines of plain text, and whether a change from one
/// look to another takes anything away (the red step of `LookChange`).
enum PreviewLines {
    /// The Rectangle: its top row when it has one, then each line with as many times as
    /// the look asks for and the board has.
    static func rectangle(board: Board, style: WidgetStyle, now: Date) -> [String] {
        let header = style.showsHeader ? ["\(BoardHeader.from(board.station))  \(BoardHeader.updated(now))"] : []
        return header + board.lines(perLine: min(board.perLine, max(style.maxTimes, 1))).map(\.text)
    }

    /// The circle, read in a row: "JSQ · 33rd · 4 · min".
    static func round(_ face: RoundFace?) -> [String] {
        face.map { [$0.parts.joined(separator: " · ")] } ?? []
    }

    /// The line above the clock at its fullest.
    static func inline(_ face: InlineFace?) -> [String] {
        face?.candidates.first.map { [$0] } ?? []
    }

    /// The Rectangle loses something: its top row, words from a line that stays, or a
    /// whole line.
    static func rectangleLoses(
        hadHeader: Bool,
        hasHeader: Bool,
        old: [String],
        new: [String]
    ) -> Bool {
        (hadHeader && !hasHeader) || zip(old, new).contains { TextDiff.removesText(from: $0, to: $1) } || old.count > new.count
    }

    /// The circle loses something: a part it drew is no longer drawn.
    static func roundLoses(old: RoundFace?, new: RoundFace?) -> Bool {
        let kept = Set(new?.parts ?? [])
        return !(old?.parts ?? []).allSatisfy(kept.contains)
    }

    /// The line above the clock loses words.
    static func inlineLoses(old: InlineFace?, new: InlineFace?) -> Bool {
        TextDiff.removesText(from: old?.candidates.first ?? "", to: new?.candidates.first ?? "")
    }

    /// The text of line `index`, or nothing where the other look has no such line.
    static func text(of lines: [BoardLine], at index: Int) -> String {
        index < lines.count ? lines[index].text : ""
    }
}

extension LookChange.Phase {
    /// The look on the other side of the change being shown, and whether what differs
    /// is being taken away (red) or has just come (green). `nil` at rest.
    var other: (look: Look, isRemoval: Bool)? {
        switch self {
        case .idle: return nil
        case .removing(let next): return (next, true)
        case .inserting(let previous): return (previous, false)
        }
    }
}

extension TextDiff {
    /// The color for what differs while a change is shown.
    static func color(isRemoval: Bool) -> Color {
        isRemoval ? removedColor : addedColor
    }
}
