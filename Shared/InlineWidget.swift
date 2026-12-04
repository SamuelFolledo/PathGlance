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
    /// "Show a warning sign": the sign leads the line while the line or the station has
    /// a delay or an issue. (The name is from when it was "Show the issue mark".)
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
    /// "Number of lines to show", 1 or 2. Two is the next train of each in the one row:
    /// "33rd 4m · WTC 6m". When both do not fit, the line falls back to the one it
    /// follows. (A tick, "Show two lines", until 2026-12-02.)
    var lines = 1

    enum CodingKeys: String, CodingKey {
        case showsFrom, showsMinutes, skipNext, showsIssueMark, showArrival, timeFormat, maxTrains
        case showsPeriod, showsUnits, unitStyle, showsRide, lines
        /// Read from looks saved before "Number of lines to show"; never written.
        case bothLines
    }

    /// The most lines the row is ever asked to name.
    static let mostLines = 2

    /// Whether the row names two lines.
    var showsTwoLines: Bool { lines >= 2 }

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

    /// The look for a moment so long after the timeline was made that a count would be a
    /// guess: clock times. An arrival that was waiting for clock times does not appear
    /// because the entry is old.
    var stale: InlineLook {
        var look = self
        look.showArrival = showArrival && !showsMinutes
        look.showsMinutes = false
        return look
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
        // Saved before "Number of lines to show": the "Show two lines" tick.
        let both = (try? values.decodeIfPresent(Bool.self, forKey: .bothLines)) ?? false
        lines = min(max(try values.decodeIfPresent(Int.self, forKey: .lines) ?? (both ? 2 : 1), 1), InlineLook.mostLines)
    }

    func encode(to encoder: Encoder) throws {
        var values = encoder.container(keyedBy: CodingKeys.self)
        try values.encode(showsFrom, forKey: .showsFrom)
        try values.encode(showsMinutes, forKey: .showsMinutes)
        try values.encode(skipNext, forKey: .skipNext)
        try values.encode(showsIssueMark, forKey: .showsIssueMark)
        try values.encode(showArrival, forKey: .showArrival)
        try values.encode(timeFormat, forKey: .timeFormat)
        try values.encode(maxTrains, forKey: .maxTrains)
        try values.encode(showsPeriod, forKey: .showsPeriod)
        try values.encode(showsUnits, forKey: .showsUnits)
        try values.encode(unitStyle, forKey: .unitStyle)
        try values.encode(showsRide, forKey: .showsRide)
        try values.encode(lines, forKey: .lines)
    }
}

/// A named look for the one-line widget.
struct InlinePreset: Identifiable, Hashable, Sendable {
    let id: String
    let name: String
    let detail: String
    let look: InlineLook

    /// "Default" leads, as on the Rectangle: what a fresh install shows and what Restore
    /// defaults returns to. It holds the same values as Clock times, which stays, under
    /// its own id and name, so a look saved on Clock times is neither lost nor renamed
    /// (2026-12-04).
    static let builtIn: [InlinePreset] = [
        InlinePreset(id: "default", name: "Default", detail: "From, the line and its next two trains, as the widget starts",
                     look: InlineLook()),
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
        InlinePreset(id: "bothlines", name: "Two lines", detail: "No station, the next train of two lines",
                     look: InlineLook(showsFrom: false, showsMinutes: true, maxTrains: 1, unitStyle: .short, lines: 2)),
    ]
}

/// What the one line says, worked out apart from drawing it.
struct InlineFace: Hashable, Sendable {
    /// The SF Symbol before the text: the warning sign the other widgets use, outline or
    /// filled by weight, and only while there is something to warn of. Otherwise the line
    /// starts with its text: no train symbol, no check.
    var symbol: String?
    /// The same line with fewer and fewer trains, the fullest first. The widget draws the
    /// first that fits, so a train is dropped before any text is cut off.
    var candidates: [String]
    /// How many of the first candidates are the two-line form, which is not a count of trains.
    var leading = 0
    /// The sign in words, for VoiceOver. Empty with no sign.
    var spokenSign = ""

    static let noTrains = "No PATH trains"

    /// The sign a row brings to the line. A suspended line is always the filled one.
    private static func sign(of row: BoardRow) -> DelayLevel { row.status == .suspended ? .major : row.delay }

    /// The face following `line` if the board has it, and the board's first line
    /// otherwise. `nil` when the board has no trains.
    static func make(board: Board, look: InlineLook, line: Station?, now: Date) -> InlineFace? {
        let rows = board.rows.filter { !$0.times.isEmpty }
        guard let row = rows.first(where: { $0.target == line }) ?? rows.first else { return nil }
        let lead = look.showsFrom ? "\(board.station.lineLabel) → \(row.label)" : row.label
        let most = min(max(min(look.maxTrains, InlineLook.mostTrains), 1), row.times.count)
        // One sign leads the line: the heavier of the line's own and the station's. The
        // row has no second place for one, and no word such as "delays" repeats it.
        func face(sign: DelayLevel, candidates: [String], leading: Int = 0) -> InlineFace {
            let shown = look.showsIssueMark ? sign : .none
            return InlineFace(symbol: shown.symbolName, candidates: candidates, leading: leading, spokenSign: shown.spoken)
        }
        let own = max(sign(of: row), board.stationSign)
        if row.status == .suspended {
            return face(sign: own, candidates: ["\(lead) \(LineStatus.suspendedText)"])
        }
        let candidates = (1...most).reversed().map { count -> String in
            let times = Array(row.times.prefix(count))
            let text: String
            if look.showsMinutes {
                let minutes = CompactTimes.minutes(times, from: now, format: look.waitFormat, compress: look.isCompact,
                                                   ride: row.ride, arrow: look.isCompact ? "→" : " → ")
                // "in 4 min, 24", but "Now, 10 min" stands alone.
                text = minutes.first?.isNumber == true ? "in \(minutes)" : minutes
            } else {
                text = CompactTimes.string(times, arrivalOfFirst: look.showArrival ? row.arrival : nil, format: look.timeFormat,
                                           showsPeriod: look.showsPeriod, arrow: look.isCompact ? "→" : " → ")
            }
            return "\(lead) \(text)"
        }
        // "33rd 4m · WTC 6m": tried first, and given up for the followed line alone when
        // the row has no room for both.
        let ordered = [row] + rows.filter { $0.target != row.target }
        if look.showsTwoLines, let both = twoLines(rows: ordered, board: board, look: look, now: now) {
            return face(sign: ordered.prefix(2).reduce(board.stationSign) { max($0, sign(of: $1)) }, candidates: [both] + candidates, leading: 1)
        }
        return face(sign: own, candidates: candidates)
    }

    /// The first two of `rows` in one row of text, each with its next train only. `nil`
    /// with fewer than two lines. A wait and a clock time are never mixed: both lines are
    /// written the way the look says.
    private static func twoLines(rows: [BoardRow], board: Board, look: InlineLook, now: Date) -> String? {
        guard rows.count >= 2 else { return nil }
        let parts = rows.prefix(2).compactMap { row -> String? in
            guard let next = row.times.first else { return nil }
            if row.status == .suspended { return "\(row.label) Susp." }
            if look.showsMinutes {
                return "\(row.label) \(CompactTimes.minutes([next], from: now, format: look.waitFormat, compress: look.isCompact))"
            }
            return "\(row.label) \(CompactTimes.clock(next))"
        }
        guard parts.count == 2 else { return nil }
        return (look.showsFrom ? "\(board.station.lineLabel) → " : "") + parts.joined(separator: " · ")
    }

    /// For VoiceOver: the fullest line, with the arrows said as words and the sign named.
    var spokenText: String {
        (candidates.first ?? "").replacingOccurrences(of: " → ", with: " to ").replacingOccurrences(of: "→", with: " to ").replacingOccurrences(of: " · ", with: ", ")
            + (spokenSign.isEmpty ? "" : ", \(spokenSign)")
    }
}

/// The whole one-line lock screen widget. The widget and the app's preview both draw this.
struct InlineWidgetView: View {
    let face: InlineFace?
    /// Lets the app's preview color the words a change added or is about to take away.
    var decorate: ((String) -> AttributedString)?
    /// What to say when there is nothing to show.
    var emptyText = InlineFace.noTrains

    /// Only the app's preview: draws the line as separate parts, so a word that comes or
    /// goes makes the others slide (`SlidingFit`). `nil` in the widget.
    var slides: Animation?

    var body: some View {
        if let face {
            Group {
                if let slides {
                    SlidingFit(animation: slides, alignment: .center) {
                        ViewThatFits(in: .horizontal) {
                            ForEach(Array(face.candidates.enumerated()), id: \.element) { index, text in
                                line(text, symbol: face.symbol)
                                    // Says which candidate fits; nothing is drawn for it.
                                    .preference(key: FittedChoiceKey.self, value: index)
                            }
                        }
                    } parts: { index in
                        parts(face.candidates[min(index, face.candidates.count - 1)], symbol: face.symbol)
                    }
                } else {
                    // The widget: exactly what it has always handed iOS.
                    ViewThatFits(in: .horizontal) {
                        ForEach(face.candidates, id: \.self) { text in
                            line(text, symbol: face.symbol)
                        }
                    }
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

    /// The same line as `line(_:symbol:)`, drawn as its parts side by side, each a view
    /// of its own that keeps its identity from one look to the next. Only the app's
    /// preview draws it.
    private func parts(_ text: String, symbol: String?) -> some View {
        let colors = decorate.map { LineParts.colors(of: $0(text)) } ?? []
        return PartsRowLayout {
            // The line as the widget draws it, unseen: it sets the room and the baseline.
            line(text, symbol: symbol)
                .hidden()
            if let symbol {
                // A label with nothing to say: the sign and the gap a label leaves after it.
                Label { Text(verbatim: "") } icon: { Image(systemName: symbol) }
                    .transition(.opacity)
            }
            ForEach(LineParts.parts(text)) { part in
                Text(verbatim: part.text)
                    .foregroundStyle((part.offset < colors.count ? colors[part.offset] : nil).map(AnyShapeStyle.init) ?? AnyShapeStyle(.primary))
                    .fixedSize()
                    .transition(.opacity)
            }
        }
        .lineLimit(1)
    }
}
