import SwiftUI

/// Everything about how the one-line widget reads: what a one-line preset holds. iOS
/// draws the line in its own font and colour, so there is no font or size here.
struct InlineLook: Hashable, Codable, Sendable {
    /// "JSQ → " before the line: the station the trains leave from.
    var showsFrom = true
    /// "in 4, 24 min" instead of clock times.
    var showsMinutes = false
    /// Follows the line's second train: for a walk too long to catch the next one.
    var skipNext = false
    /// A warning symbol and the word "delays" when the line has a long delay or an issue.
    var showsIssueMark = true
    /// "9:20 → 9:42": when the next train reaches the end of its line.
    var showArrival = false
    var timeFormat: WidgetTimeFormat = .full
    /// The most trains the line names. Fewer show when fewer fit.
    var maxTrains = 2
    /// AM or PM after the last clock time.
    var showsPeriod = false
    /// Units after a wait: "4 min". Off, the number stands alone.
    var showsUnits = true
    /// "hr min" or "h m", while `showsUnits` is on.
    var unitStyle: WaitUnits = .long
    /// "4 min → 22 min": how long the next train takes to its last stop, after its wait.
    var showsRide = false
    /// Two lines in the one row, the next train of each: "33rd 4m · WTC 6m". When both
    /// do not fit, the line falls back to the one it follows.
    var bothLines = false

    enum CodingKeys: String, CodingKey {
        case showsFrom, showsMinutes, skipNext, showsIssueMark, showArrival, timeFormat, maxTrains
        case showsPeriod, showsUnits, unitStyle, showsRide, bothLines
    }

    /// The most trains the line above the clock is ever asked to name.
    static let mostTrains = 4

    var waitFormat: WaitFormat { WaitFormat(shows: showsUnits, units: unitStyle) }

    /// "Compact text": the hour dropped where it repeats, and no spaces in a list of waits.
    var isCompact: Bool {
        get { timeFormat == .short }
        set { timeFormat = newValue ? .short : .full }
    }

    /// What the board is built with for this look.
    var boardStyle: WidgetStyle {
        var style = WidgetStyle()
        style.skipNext = skipNext
        style.showArrival = showArrival && !showsMinutes
        style.showsRide = showsRide && showsMinutes
        return style
    }
}

extension InlineLook {
    /// A look saved before an option existed still reads, with that option at its default.
    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        self.init()
        showsFrom = try values.decodeIfPresent(Bool.self, forKey: .showsFrom) ?? showsFrom
        showsMinutes = try values.decodeIfPresent(Bool.self, forKey: .showsMinutes) ?? showsMinutes
        skipNext = try values.decodeIfPresent(Bool.self, forKey: .skipNext) ?? skipNext
        showsIssueMark = try values.decodeIfPresent(Bool.self, forKey: .showsIssueMark) ?? showsIssueMark
        showArrival = try values.decodeIfPresent(Bool.self, forKey: .showArrival) ?? showArrival
        timeFormat = try values.decodeIfPresent(WidgetTimeFormat.self, forKey: .timeFormat) ?? timeFormat
        maxTrains = try values.decodeIfPresent(Int.self, forKey: .maxTrains) ?? maxTrains
        showsPeriod = try values.decodeIfPresent(Bool.self, forKey: .showsPeriod) ?? showsPeriod
        showsUnits = try values.decodeIfPresent(Bool.self, forKey: .showsUnits) ?? showsUnits
        unitStyle = try values.decodeIfPresent(WaitUnits.self, forKey: .unitStyle) ?? unitStyle
        showsRide = try values.decodeIfPresent(Bool.self, forKey: .showsRide) ?? showsRide
        bothLines = try values.decodeIfPresent(Bool.self, forKey: .bothLines) ?? bothLines
    }
}

/// A named look for the one-line widget.
struct InlinePreset: Identifiable, Hashable, Sendable {
    let id: String
    let name: String
    let detail: String
    let look: InlineLook

    static let builtIn: [InlinePreset] = [
        InlinePreset(id: "clock", name: "Clock times", detail: "From, the line and its next two trains",
                     look: InlineLook()),
        InlinePreset(id: "arrival", name: "Arrival", detail: "When the next train leaves and arrives",
                     look: InlineLook(showArrival: true, maxTrains: 1)),
        InlinePreset(id: "minutes", name: "Minutes", detail: "Minutes until the next two trains",
                     look: InlineLook(showsMinutes: true)),
        InlinePreset(id: "packed", name: "Packed", detail: "No station, shortened times",
                     look: InlineLook(showsFrom: false, timeFormat: .short, maxTrains: 4)),
        InlinePreset(id: "three", name: "Three trains", detail: "No station, the next three trains",
                     look: InlineLook(showsFrom: false, maxTrains: 3)),
        InlinePreset(id: "bothlines", name: "Both lines", detail: "No station, the next train of two lines",
                     look: InlineLook(showsFrom: false, showsMinutes: true, maxTrains: 1, unitStyle: .short, bothLines: true)),
    ]
}

/// What the one line says, worked out apart from drawing it.
struct InlineFace: Hashable, Sendable {
    /// The SF Symbol before the text: the warning triangle the other widgets use, and only
    /// for an issue. Otherwise the line starts with its text.
    var symbol: String?
    /// The same line with fewer and fewer trains, the fullest first. The widget draws the
    /// first that fits, so a train is dropped before any text is cut off.
    var candidates: [String]
    /// How many of the first candidates are the two-line form, which is not a count of trains.
    var leading = 0

    static let issueSymbol = "exclamationmark.triangle.fill"
    static let noTrains = "No PATH trains"

    /// The face following `line` if the board has it, and the board's first line
    /// otherwise. `nil` when the board has no trains.
    static func make(board: Board, look: InlineLook, line: Station?, now: Date) -> InlineFace? {
        let rows = board.rows.filter { !$0.times.isEmpty }
        guard let row = rows.first(where: { $0.target == line }) ?? rows.first else { return nil }
        // The mark says "delays" in a word, so the "!" after the name would say it twice.
        let marked = look.showsIssueMark && row.delay == .major
        let name = row.label + (marked ? "" : row.delay.marker)
        let lead = look.showsFrom ? "\(board.station.lineLabel) → \(name)" : name
        let most = min(max(min(look.maxTrains, InlineLook.mostTrains), 1), row.times.count)
        if row.status == .suspended {
            return InlineFace(symbol: look.showsIssueMark ? issueSymbol : nil, candidates: ["\(lead) \(LineStatus.suspendedText)"])
        }
        let quiet = row.status == .noLive
        let candidates = (1...most).reversed().map { count -> String in
            let times = Array(row.times.prefix(count))
            let text: String
            if look.showsMinutes {
                let minutes = CompactTimes.minutes(times, from: now, format: look.waitFormat, compress: look.isCompact,
                                                   ride: row.ride, arrow: look.isCompact ? "→" : " → ")
                // "in 4 min, 24", but "Now, 10 min" stands alone.
                // "in ~4 min, 24": the schedule's waits alone, when live times were wanted.
                text = minutes.first?.isNumber == true ? "in \(board.isEstimate || quiet ? RoundFace.estimateMark : "")\(minutes)" : minutes
            } else {
                text = (quiet ? LineStatus.scheduleMark : "") + CompactTimes.string(times, arrivalOfFirst: look.showArrival ? row.arrival : nil, format: look.timeFormat,
                                           showsPeriod: look.showsPeriod, arrow: look.isCompact ? "→" : " → ")
            }
            return "\(lead) \(text)" + (marked ? " · delays" : "")
        }
        // "33rd 4m · WTC 6m": tried first, and given up for the followed line alone when
        // the row has no room for both.
        if look.bothLines, let both = bothLines(rows: [row] + rows.filter { $0.target != row.target }, board: board, look: look, now: now) {
            let anyMarked = look.showsIssueMark && rows.prefix(2).contains { $0.delay == .major }
            return InlineFace(symbol: marked || anyMarked || (look.showsIssueMark && board.hasAlert) ? issueSymbol : nil, candidates: [both] + candidates, leading: 1)
        }
        // The triangle alone, with no word: an issue that names no line shown, or a
        // holiday whose schedule is a guess, as the Rectangle's top row marks them.
        return InlineFace(symbol: marked || (look.showsIssueMark && board.hasAlert) ? issueSymbol : nil, candidates: candidates)
    }

    /// The first two of `rows` in one row of text, each with its next train only. `nil`
    /// with fewer than two lines. A wait and a clock time are never mixed: both lines are
    /// written the way the look says.
    private static func bothLines(rows: [BoardRow], board: Board, look: InlineLook, now: Date) -> String? {
        guard rows.count >= 2 else { return nil }
        let parts = rows.prefix(2).compactMap { row -> String? in
            guard let next = row.times.first else { return nil }
            let name = row.label + row.delay.marker
            if row.status == .suspended { return "\(name) Susp." }
            let quiet = board.isEstimate || row.status == .noLive
            if look.showsMinutes {
                let wait = CompactTimes.minutes([next], from: now, format: look.waitFormat, compress: look.isCompact)
                return "\(name) \(quiet && wait.first?.isNumber == true ? RoundFace.estimateMark : "")\(wait)"
            }
            return "\(name) \(row.status == .noLive ? LineStatus.scheduleMark : "")\(CompactTimes.clock(next))"
        }
        guard parts.count == 2 else { return nil }
        return (look.showsFrom ? "\(board.station.lineLabel) → " : "") + parts.joined(separator: " · ")
    }

    /// For VoiceOver: the fullest line, with the arrows said as words.
    var spokenText: String {
        (candidates.first ?? "").replacingOccurrences(of: " → ", with: " to ").replacingOccurrences(of: "→", with: " to ").replacingOccurrences(of: " · ", with: ", ")
    }
}

/// The whole one-line lock screen widget. The widget and the app's preview both draw this.
struct InlineWidgetView: View {
    let face: InlineFace?
    /// Lets the app's preview color the words a change added or is about to take away.
    var decorate: ((String) -> AttributedString)?
    /// What to say when there is nothing to show.
    var emptyText = InlineFace.noTrains

    var body: some View {
        if let face {
            ViewThatFits(in: .horizontal) {
                ForEach(face.candidates, id: \.self) { text in
                    line(text, symbol: face.symbol)
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(face.spokenText)
        } else {
            Text(emptyText)
        }
    }

    @ViewBuilder
    private func line(_ text: String, symbol: String?) -> some View {
        let styled = decorate?(text) ?? AttributedString(text)
        if let symbol {
            Label { Text(styled) } icon: { Image(systemName: symbol) }
                .lineLimit(1)
        } else {
            Text(styled)
                .lineLimit(1)
        }
    }
}
