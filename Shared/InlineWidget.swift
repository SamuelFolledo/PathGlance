import SwiftUI

/// Everything about how the one-line widget reads: what a one-line preset holds. iOS
/// draws the line in its own font and colour, so there is no font or size here.
struct InlineLook: Hashable, Codable, Sendable {
    /// "JSQ → " before the line: the station the trains leave from.
    var showsFrom = true
    /// "in 4 min, 14" instead of clock times: the unit on the first wait.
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
        showsIssueMark = try values.decodeIfPresent(
            Bool.self,
            forKey: .showsIssueMark
        ) ?? showsIssueMark
        showArrival = try values.decodeIfPresent(Bool.self, forKey: .showArrival) ?? showArrival
        timeFormat = try values.decodeIfPresent(
            WidgetTimeFormat.self,
            forKey: .timeFormat
        ) ?? timeFormat
        maxTrains = try values.decodeIfPresent(Int.self, forKey: .maxTrains) ?? maxTrains
        showsPeriod = try values.decodeIfPresent(Bool.self, forKey: .showsPeriod) ?? showsPeriod
        showsUnits = try values.decodeIfPresent(Bool.self, forKey: .showsUnits) ?? showsUnits
        unitStyle = try values.decodeIfPresent(WaitUnits.self, forKey: .unitStyle) ?? unitStyle
        showsRide = try values.decodeIfPresent(Bool.self, forKey: .showsRide) ?? showsRide
        // Saved before "Number of lines to show": the "Show two lines" tick.
        let both = (try? values.decodeIfPresent(Bool.self, forKey: .bothLines)) ?? false
        lines = min(
            max(try values.decodeIfPresent(Int.self, forKey: .lines) ?? (both ? 2 : 1), 1),
            InlineLook.mostLines
        )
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
    /// defaults returns to. "Clock times", which held the same values, was removed on
    /// 2026-12-04 (`retired`).
    static let builtIn: [InlinePreset] = PresetOrder.ordered(all, id: \.id, name: \.name)

    /// Every preset, in any order: `builtIn` puts Default first and the rest by name.
    private static let all: [InlinePreset] = [
        InlinePreset(
            id: "default",
            name: "Default",
            detail: "From, the line and its next two trains, as the widget starts",
            look: InlineLook()
        ),
        InlinePreset(
            id: "arrival",
            name: "Arrival",
            detail: "When the next train leaves and arrives",
            look: InlineLook(showArrival: true, maxTrains: 1)
        ),
        InlinePreset(
            id: "minutes",
            name: "Minutes",
            detail: "Minutes until the next two trains",
            look: InlineLook(showsMinutes: true)
        ),
        // Both lines, then as many trains on each as fit (the owner, 2026-12-10: until then
        // it named one line only, whatever was changed).
        InlinePreset(
            id: "packed",
            name: "Packed",
            detail: "No station, shortened times, both lines",
            look: InlineLook(
                showsFrom: false,
                timeFormat: .short,
                maxTrains: 4,
                lines: 2
            )
        ),
        InlinePreset(
            id: "three",
            name: "Three trains",
            detail: "No station, the next three trains",
            look: InlineLook(showsFrom: false, maxTrains: 3)
        ),
        InlinePreset(
            id: "bothlines",
            name: "Two lines",
            detail: "No station, the next train of two lines",
            look: InlineLook(
                showsFrom: false,
                showsMinutes: true,
                maxTrains: 1,
                unitStyle: .short,
                lines: 2
            )
        ),
        // Added 2026-12-10: combinations no other preset draws.
        InlinePreset(
            id: "ridetime",
            name: "Ride time",
            detail: "The wait, then how long the ride is",
            look: InlineLook(
                showsFrom: false,
                showsMinutes: true,
                maxTrains: 2,
                unitStyle: .short,
                showsRide: true
            )
        ),
        InlinePreset(
            id: "nightowl",
            name: "Night owl",
            detail: "AM or PM after the times",
            look: InlineLook(showsPeriod: true)
        ),
    ]

    /// Presets that were removed because another draws the same, by id, with the id of
    /// that other. "Clock times" held Default's values (removed 2026-12-04): a phone on
    /// it moves to Default with its edits (`PresetBook.retiring`).
    static let retired = ["clock": "default"]
}

/// What the one line says, worked out apart from drawing it.
struct InlineFace: Hashable, Sendable {
    /// The SF Symbol before the text: the warning sign the other widgets use, outline or
    /// filled by weight, and only while there is something to warn of. Otherwise the line
    /// starts with its text: no train symbol, no check. With two lines in the row it is
    /// the sign of the station or of the first line; the second line's own sign stands in
    /// front of that line instead (`middleSymbol`).
    var symbol: String?
    /// The same line with fewer and fewer trains, the fullest first. The widget draws the
    /// first that fits, so a train is dropped before any text is cut off.
    var candidates: [String]
    /// How many of the first candidates are the two-line form, which is not a count of trains.
    var leading = 0
    /// The sign in words, for VoiceOver. Empty with no sign.
    var spokenSign = ""
    /// In the two-line form, the second line's own sign, drawn just before its name:
    /// "33rd 2:40 · ⚠ WTC 2:41", so the sign is never read as the first line's (the
    /// owner, 2026-12-10). `nil` when the second line has nothing to warn of.
    var middleSymbol: String?
    /// The sign that leads the one-line candidates after the two-line ones: the followed
    /// line's own and the station's. Only read when `leading` is above 0.
    var fallbackSymbol: String?

    static let noTrains = "No PATH trains"
    /// Between the two lines of the two-line form. The middle sign goes after it.
    static let lineSeparator = " · "

    /// The sign that leads candidate `index`.
    func leadSymbol(at index: Int) -> String? {
        leading > 0 && index >= leading ? fallbackSymbol : symbol
    }

    /// The sign drawn before the second line of candidate `index`, if it has one.
    func middleSymbol(at index: Int) -> String? {
        index < leading ? middleSymbol : nil
    }

    /// Candidate `index` cut where the middle sign goes: the text up to and including
    /// the separator, and the rest. `nil` when the candidate has no middle sign.
    func split(at index: Int) -> (before: String, after: String)? {
        guard middleSymbol(at: index) != nil, index < candidates.count,
              let range = candidates[index].range(of: InlineFace.lineSeparator) else { return nil }
        let text = candidates[index]
        return (String(text[..<range.upperBound]), String(text[range.upperBound...]))
    }

    /// The sign a row brings to the line. A suspended line is always the filled one.
    private static func sign(
        of row: BoardRow
    ) -> DelayLevel { row.status == .suspended ? .major : row.delay }

    /// The face following `line` if the board has it, and the board's first line
    /// otherwise. `nil` when the board has no trains.
    static func make(
        board: Board,
        look: InlineLook,
        line: Station?,
        now: Date
    ) -> InlineFace? {
        let rows = board.rows.filter { !$0.times.isEmpty }
        guard let row = rows.first(where: { $0.target == line }) ?? rows.first else { return nil }
        let lead = look.showsFrom ? "\(board.station.lineLabel) → \(row.label)" : row.label
        let most = min(max(min(look.maxTrains, InlineLook.mostTrains), 1), row.times.count)
        func shown(_ sign: DelayLevel) -> DelayLevel { look.showsIssueMark ? sign : .none }
        // One sign leads the line: the heavier of the line's own and the station's. No
        // word such as "delays" repeats it.
        let own = shown(max(sign(of: row), board.stationSign))
        if row.status == .suspended {
            return InlineFace(
                symbol: own.symbolName,
                candidates: ["\(lead) \(LineStatus.suspendedText)"],
                spokenSign: own.spoken
            )
        }
        let candidates = (1...most).reversed().map { count -> String in
            let times = Array(row.times.prefix(count))
            let text: String
            if look.showsMinutes {
                let minutes = CompactTimes.minutes(
                    times,
                    from: now,
                    format: look.waitFormat,
                    compress: look.isCompact,
                    ride: row.ride,
                    arrow: look.isCompact ? "→" : " → "
                )
                // "in 4 min, 24", but "Now, 10 min" stands alone.
                text = minutes.first?.isNumber == true ? "in \(minutes)" : minutes
            } else {
                text = CompactTimes.string(
                    times,
                    arrivalOfFirst: look.showArrival ? row.arrival : nil,
                    format: look.timeFormat,
                    showsPeriod: look.showsPeriod,
                    arrow: look.isCompact ? "→" : " → "
                )
            }
            return "\(lead) \(text)"
        }
        // "33rd 4m · WTC 6m": both lines first, with as many trains each as set and then
        // fewer, given up for the followed line alone when the row has no room for both.
        // Lines come before trains (the owner, 2026-12-10).
        let ordered = [row] + rows.filter { $0.target != row.target }
        if look.showsTwoLines {
            let most = max(min(look.maxTrains, InlineLook.mostTrains), 1)
            let both = (1...most).reversed().compactMap { twoLines(
                rows: ordered,
                board: board,
                look: look,
                now: now,
                trains: $0
            ) }
                .reduce(into: [String]()) { if !$0.contains($1) { $0.append($1) } }
            if !both.isEmpty {
                // The station's sign and the first line's lead; the second line's own sign
                // stands in front of that line, unless the station's already says as much.
                let first = shown(max(board.stationSign, sign(of: ordered[0])))
                let second = shown(sign(of: ordered[1]))
                let middle: DelayLevel = second > shown(board.stationSign) ? second : .none
                return InlineFace(
                    symbol: first.symbolName,
                    candidates: both + candidates,
                    leading: both.count,
                    spokenSign: max(first, middle).spoken,
                    middleSymbol: middle.symbolName,
                    fallbackSymbol: own.symbolName
                )
            }
        }
        return InlineFace(symbol: own.symbolName, candidates: candidates, spokenSign: own.spoken)
    }

    /// The first two of `rows` in one row of text, each with up to `trains` trains. `nil`
    /// with fewer than two lines. A wait and a clock time are never mixed: both lines are
    /// written the way the look says.
    private static func twoLines(
        rows: [BoardRow],
        board: Board,
        look: InlineLook,
        now: Date,
        trains: Int
    ) -> String? {
        guard rows.count >= 2 else { return nil }
        let parts = rows.prefix(2).compactMap { row -> String? in
            guard !row.times.isEmpty else { return nil }
            if row.status == .suspended { return "\(row.label) Susp." }
            let times = Array(row.times.prefix(trains))
            if look.showsMinutes {
                return "\(row.label) \(CompactTimes.minutes(times, from: now, format: look.waitFormat, compress: look.isCompact))"
            }
            return "\(row.label) \(CompactTimes.string(times, format: look.timeFormat, compress: look.isCompact))"
        }
        guard parts.count == 2 else { return nil }
        return (look.showsFrom ? "\(board.station.lineLabel) → " : "") + parts.joined(
            separator: lineSeparator
        )
    }

    /// For VoiceOver: the fullest line, with the arrows said as words and the sign named.
    var spokenText: String {
        (candidates.first ?? "").replacingOccurrences(of: " → ", with: " to ").replacingOccurrences(of: "→", with: " to ").replacingOccurrences(of: " · ", with: ", ")
            + (spokenSign.isEmpty ? "" : ", \(spokenSign)")
    }
}
