import SwiftUI

/// The three lock screen widgets: the rectangle that takes two slots, the circle that
/// takes one, and the one line above the clock. iOS offers nothing wider than the rectangle.
enum WidgetShape: String, CaseIterable, Identifiable, Codable, Sendable {
    case rectangle, round, inline

    var id: String { rawValue }

    var name: String {
        switch self {
        case .rectangle: return "Rectangle"
        case .round: return "Round"
        case .inline: return "Inline"
        }
    }
}

/// The kinds of round face older builds had. Each is now only a set of ordinary
/// settings (`RoundLook.init(content:)`): the name is kept to read what those builds
/// saved, and as shorthand in tests.
enum RoundContent: String, CaseIterable, Identifiable, Codable, Sendable {
    /// The line and the minutes until its next train: every setting at its default.
    case minutes
    /// The same face; the "Clock time" preset turns "Show minutes left" off.
    case clock
    /// Number of trains to show at 2.
    case nextTwo
    /// Number of lines to show at 2.
    case twoLines
    /// Clock times with "Show the arrival at the last stop" on.
    case arrival
    /// "Show the line under the number" on.
    case bigNumber

    var id: String { rawValue }

    /// Reads what an older build saved: its countdown ring, its "Wait and time", and the
    /// "Badge" and "There by" faces removed on 2026-12-02 are now "Minutes".
    init(from decoder: Decoder) throws {
        self = RoundContent(rawValue: try decoder.singleValueContainer().decode(String.self)) ?? .minutes
    }
}

/// Everything about how the round widget looks: what a round preset holds. Every field
/// is a setting the Widget tab shows on every preset, so a preset is only a saved set of
/// values (the owner, 2026-12-03; until then a look also had a kind of face,
/// `RoundContent`, that no setting could change).
///
/// A setting keeps what the user chose even while the circle has no room for it. What is
/// drawn is worked out here (`lineCount`, `trainCount`, `drawsArrival`, `drawsRide`,
/// `drawsPeriod`, `drawsLineBelow`), in this order of priority: the station, then the
/// arrival or the ride, then the number of lines, then the number of trains.
struct RoundLook: Hashable, Codable, Sendable {
    var font: WidgetFontStyle = .standard
    /// Follows the line's second train: for a walk too long to catch the next one.
    var skipNext = false
    /// AM or PM with a clock time.
    var showsPeriod = false
    /// Minutes until the train instead of when it leaves.
    var showsMinutes = true
    /// The station the trains leave from, small on top. It takes priority for the row it
    /// needs: with it shown the circle holds one line.
    var showsFrom = true
    /// Units with a wait: "4 min". Off, the number stands alone.
    var showsUnit = true
    /// "min" or "m", while `showsUnit` is on.
    var unitStyle: WaitUnits = .long
    /// "→22m" under a single wait: how long the train takes to its last stop.
    var showsRide = false
    /// "Number of trains to show": one train or two in the circle, as the user set it.
    /// What is drawn is `trainCount`.
    var maxTrains = 1
    /// "Number of lines to show": 1 or 2, as the user set it. What is drawn is `lineCount`.
    var lines = 1
    /// "Show the arrival at the last stop", with clock times: "9:20" over "→9:42".
    var showsArrival = false
    /// "Show the line under the number": nothing above the number, so it is as large as
    /// it goes. (What the "Big number" face was.)
    var lineBelow = false
    /// The text's size. The circle is small, so every size still shrinks to fit.
    var density: WidgetDensity = .regular
    /// Take the font, or the size, from the Rectangle widget instead of this look's own.
    var usesRectangleFont = false
    var usesRectangleSize = false
    /// Font style: the station and the line's name drawn bold. On is how it has always looked.
    var boldStations = true
    /// Font style: the time or the wait drawn bold instead of semibold.
    var boldTimes = false
    /// The dim circle iOS draws behind the widget. Off, the text stands on the wallpaper,
    /// at the same size as with it (it was drawn a tenth larger until 2026-12-03).
    var showsCircle = true

    enum CodingKeys: String, CodingKey {
        case font, skipNext, showsPeriod, showsMinutes, showsFrom, showsUnit
        case unitStyle, showsRide, maxTrains, lines, showsArrival, lineBelow, density, usesRectangleFont, usesRectangleSize
        case boldStations, boldTimes, showsCircle
        /// Read from looks saved while a look had a kind of face; never written.
        case content
    }

    var fontStyleSummary: String { FontEmphasis.summary(stations: boldStations, times: boldTimes) }

    /// The weight of a station or line name, and of the large time or wait.
    var nameWeight: Font.Weight { boldStations ? WidgetFontStyle.nameWeight : .medium }
    var valueWeight: Font.Weight { boldTimes ? .bold : .semibold }

    /// The most trains and the most lines any circle holds.
    static let mostTrains = 2
    static let mostLines = 2

    /// What `showsFrom` is for a look saved before the option existed.
    static func fromDefault(_ content: RoundContent) -> Bool {
        switch content {
        case .twoLines, .bigNumber: return false
        case .minutes, .clock, .nextTwo, .arrival: return true
        }
    }

    /// What `maxTrains` is for a look saved before the option existed.
    static func trainsDefault(_ content: RoundContent) -> Int { content == .nextTwo ? 2 : 1 }

    // MARK: What is drawn, against what is set

    /// Whether the face counts minutes.
    var countsMinutes: Bool { showsMinutes }

    /// The trains asked for, within what the stepper offers.
    var trains: Int {
        get { min(max(maxTrains, 1), RoundLook.mostTrains) }
        set { maxTrains = min(max(newValue, 1), RoundLook.mostTrains) }
    }

    /// The lines asked for, within what the stepper offers.
    var linesSet: Int { min(max(lines, 1), RoundLook.mostLines) }

    /// Whether the arrival at the last stop is drawn: it belongs to clock times, since a
    /// wait is never mixed with a clock time.
    var drawsArrival: Bool { showsArrival && !showsMinutes }

    /// Whether the ride time is drawn. It needs the row under a single wait: the station
    /// moves the line there, "Show the line under the number" puts the line there, and a
    /// ride belongs to one train.
    var drawsRide: Bool { showsRide && showsMinutes && !showsFrom && !lineBelow && trains == 1 }

    /// Why one line is drawn although two were asked for.
    enum LinesLimit: Hashable, Sendable {
        case station, arrival, ride
    }

    var linesLimit: LinesLimit? {
        guard linesSet == 2 else { return nil }
        if showsFrom { return .station }
        if drawsArrival { return .arrival }
        return drawsRide ? .ride : nil
    }

    /// How many lines the circle draws. Two lines take both of its rows, so the station
    /// (which takes priority), the arrival and the ride each keep it at one. The number
    /// set is kept.
    var lineCount: Int { linesSet == 2 && linesLimit == nil ? 2 : 1 }

    /// Why one train is drawn although two were asked for.
    enum TrainsLimit: Hashable, Sendable {
        case twoLines, arrival
    }

    var trainsLimit: TrainsLimit? {
        guard trains == 2 else { return nil }
        if lineCount == 2 { return .twoLines }
        return drawsArrival ? .arrival : nil
    }

    /// How many trains the circle names for a line: beside a line's name there is room
    /// for one, and an arrival follows one train to the end of its line.
    var trainCount: Int { trainsLimit == nil ? trains : 1 }

    /// Whether AM or PM is drawn: with clock times, and not beside a line's name.
    var drawsPeriod: Bool { showsPeriod && !showsMinutes && lineCount == 1 }

    /// Whether the unit's long form can be drawn. Beside a line's name there is room for "m" only.
    var drawsUnitStyle: Bool { showsMinutes && showsUnit && lineCount == 1 }

    /// Whether the line's name is drawn under the number: only while nothing else has
    /// the rows (the station puts it there anyway, and the arrival takes that row).
    var drawsLineBelow: Bool { lineBelow && !showsFrom && lineCount == 1 && !drawsArrival }

    /// How a wait is written on this face.
    var waitFormat: WaitFormat { WaitFormat(shows: showsUnit, units: lineCount == 2 ? .short : unitStyle) }

    /// The look for a moment so long after the timeline was made that a count would be a
    /// guess: clock times, with the same rows as the look draws now.
    var stale: RoundLook {
        var look = self
        look.lines = lineCount
        look.showsArrival = drawsArrival
        look.showsMinutes = false
        return look
    }

    /// The look with whatever it takes from the Rectangle widget filled in.
    func resolved(rectangle: WidgetLook) -> RoundLook {
        var look = self
        if usesRectangleFont { look.font = rectangle.font }
        if usesRectangleSize { look.density = rectangle.style.density }
        return look
    }

    /// How much the base sizes are scaled for `density`.
    var textScale: CGFloat {
        switch density {
        case .compact: return 0.86
        case .regular: return 1
        case .large: return 1.14
        }
    }

    /// The size a piece of text given as `base` points is drawn at. The background has
    /// no say in it: with "Show a background" off the text is the same size.
    func fontSize(_ base: CGFloat) -> CGFloat { base * textScale }

    /// What the board is built with for this look.
    var boardStyle: WidgetStyle {
        var style = WidgetStyle()
        style.skipNext = skipNext
        style.showArrival = drawsArrival
        style.showsRide = drawsRide
        return style
    }
}

extension RoundLook {
    /// The look an older build's kind of face stands for, with the settings given.
    /// "Arrival" always wrote clock times, whatever `showsMinutes` said.
    init(content: RoundContent, font: WidgetFontStyle = .standard, skipNext: Bool = false, showsPeriod: Bool = false,
         showsMinutes: Bool = true, showsFrom: Bool = true, showsUnit: Bool = true, maxTrains: Int? = nil) {
        self.init(font: font, skipNext: skipNext, showsPeriod: showsPeriod, showsMinutes: showsMinutes && content != .arrival,
                  showsFrom: showsFrom, showsUnit: showsUnit, maxTrains: maxTrains ?? RoundLook.trainsDefault(content),
                  lines: content == .twoLines ? 2 : 1, showsArrival: content == .arrival, lineBelow: content == .bigNumber)
    }

    /// A look saved before an option existed still reads, with that option at its
    /// default. A look saved while it had a kind of face (`content`) reads as the
    /// settings that face stood for, so it draws as it did.
    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        self.init()
        let content = (try? values.decodeIfPresent(RoundContent.self, forKey: .content)) ?? nil
        let face = content ?? .minutes
        font = try values.decodeIfPresent(WidgetFontStyle.self, forKey: .font) ?? font
        skipNext = try values.decodeIfPresent(Bool.self, forKey: .skipNext) ?? skipNext
        showsPeriod = try values.decodeIfPresent(Bool.self, forKey: .showsPeriod) ?? showsPeriod
        // Saved before the option existed: only "Clock time" wrote clock times. "Arrival"
        // always did, whatever was stored.
        let storedMinutes = try values.decodeIfPresent(Bool.self, forKey: .showsMinutes) ?? (face != .clock)
        showsMinutes = face != .arrival && storedMinutes
        showsFrom = try values.decodeIfPresent(Bool.self, forKey: .showsFrom) ?? RoundLook.fromDefault(face)
        // Saved before the option existed: "Big number" had no "min".
        showsUnit = try values.decodeIfPresent(Bool.self, forKey: .showsUnit) ?? (face != .bigNumber)
        unitStyle = try values.decodeIfPresent(WaitUnits.self, forKey: .unitStyle) ?? unitStyle
        showsRide = try values.decodeIfPresent(Bool.self, forKey: .showsRide) ?? showsRide
        trains = try values.decodeIfPresent(Int.self, forKey: .maxTrains) ?? RoundLook.trainsDefault(face)
        lines = min(max(try values.decodeIfPresent(Int.self, forKey: .lines) ?? (face == .twoLines ? 2 : 1), 1), RoundLook.mostLines)
        showsArrival = try values.decodeIfPresent(Bool.self, forKey: .showsArrival) ?? (face == .arrival)
        lineBelow = try values.decodeIfPresent(Bool.self, forKey: .lineBelow) ?? (face == .bigNumber)
        density = try values.decodeIfPresent(WidgetDensity.self, forKey: .density) ?? density
        usesRectangleFont = try values.decodeIfPresent(Bool.self, forKey: .usesRectangleFont) ?? usesRectangleFont
        usesRectangleSize = try values.decodeIfPresent(Bool.self, forKey: .usesRectangleSize) ?? usesRectangleSize
        boldStations = try values.decodeIfPresent(Bool.self, forKey: .boldStations) ?? boldStations
        boldTimes = try values.decodeIfPresent(Bool.self, forKey: .boldTimes) ?? boldTimes
        showsCircle = try values.decodeIfPresent(Bool.self, forKey: .showsCircle) ?? showsCircle
    }

    func encode(to encoder: Encoder) throws {
        var values = encoder.container(keyedBy: CodingKeys.self)
        try values.encode(font, forKey: .font)
        try values.encode(skipNext, forKey: .skipNext)
        try values.encode(showsPeriod, forKey: .showsPeriod)
        try values.encode(showsMinutes, forKey: .showsMinutes)
        try values.encode(showsFrom, forKey: .showsFrom)
        try values.encode(showsUnit, forKey: .showsUnit)
        try values.encode(unitStyle, forKey: .unitStyle)
        try values.encode(showsRide, forKey: .showsRide)
        try values.encode(maxTrains, forKey: .maxTrains)
        try values.encode(lines, forKey: .lines)
        try values.encode(showsArrival, forKey: .showsArrival)
        try values.encode(lineBelow, forKey: .lineBelow)
        try values.encode(density, forKey: .density)
        try values.encode(usesRectangleFont, forKey: .usesRectangleFont)
        try values.encode(usesRectangleSize, forKey: .usesRectangleSize)
        try values.encode(boldStations, forKey: .boldStations)
        try values.encode(boldTimes, forKey: .boldTimes)
        try values.encode(showsCircle, forKey: .showsCircle)
    }
}

/// A named look for the round widget: a saved set of values and nothing more.
struct RoundPreset: Identifiable, Hashable, Sendable {
    let id: String
    let name: String
    let detail: String
    let look: RoundLook

    /// "Default" leads, as on the Rectangle: what a fresh install shows and what Restore
    /// defaults returns to. It holds the same values as Minutes, which stays, under its
    /// own id and name, so a look saved on Minutes is neither lost nor renamed (2026-12-04).
    static let builtIn: [RoundPreset] = [
        RoundPreset(id: "default", name: "Default", detail: "Minutes until the next train, as the widget starts",
                    look: RoundLook()),
        RoundPreset(id: "minutes", name: "Minutes", detail: "Minutes until the next train",
                    look: RoundLook()),
        RoundPreset(id: "clock", name: "Clock time", detail: "When the next train leaves",
                    look: RoundLook(showsMinutes: false)),
        RoundPreset(id: "nexttwo", name: "Next two", detail: "This train and the one after",
                    look: RoundLook(font: .rounded, maxTrains: 2)),
        RoundPreset(id: "twolines", name: "Two lines", detail: "Minutes for two lines",
                    look: RoundLook(font: .condensed, showsFrom: false, lines: 2)),
        RoundPreset(id: "arrival", name: "Arrival", detail: "When the next train leaves and arrives",
                    look: RoundLook(showsMinutes: false, showsArrival: true)),
        RoundPreset(id: "bignumber", name: "Big number", detail: "The wait as large as it goes",
                    look: RoundLook(showsFrom: false, lineBelow: true)),
        RoundPreset(id: "bare", name: "Bare", detail: "Minutes, with no circle behind them",
                    look: RoundLook(showsCircle: false)),
    ]

    static func matching(_ look: RoundLook) -> RoundPreset? {
        builtIn.first { $0.look == look }
    }
}

/// What the circle says, worked out apart from drawing it.
struct RoundFace: Hashable, Sendable {
    /// One line's name beside its minutes, for `twoLines`.
    struct Pair: Hashable, Sendable {
        var label: String
        var value: String
    }

    /// The line's name: "33rd".
    var label = ""
    /// The large text: "4", "Now", "9:20", "4, 14" or "1h 5m".
    var value = ""
    /// What the value is counted in or read with: "min", "m", "PM"; for "Arrival", "→9:42".
    var unit = ""
    /// The unit drawn smaller on the same line as the number, when nothing under it is free.
    var suffix = ""
    var pairs: [Pair] = []
    /// The station the trains leave from ("JSQ"), when the look shows it; empty otherwise.
    var from = ""
    /// The small text above the large one, and the small text under it.
    var top = ""
    var bottom = ""
    /// The warning sign at the top of the circle: the heavier of the line's own and the
    /// station's. The circle has one place for a sign, so it carries both.
    var sign: DelayLevel = .none
    /// The line is suspended: its name stands where the number would, "Suspended" under it.
    var isSuspended = false

    /// The sign a row brings to the face. A suspended line is always the filled one.
    private static func sign(of row: BoardRow) -> DelayLevel { row.status == .suspended ? .major : row.delay }

    /// Whole minutes until `time`. Zero once it is under a minute away.
    static func minutes(until time: Date, now: Date) -> Int {
        max(0, Int(time.timeIntervalSince(now) / 60))
    }

    /// "Now" under a minute, the minutes under an hour, then hours and minutes: "1h 5m".
    /// The circle has no room for "1 hr 5 min", and a wait is never written as a clock time.
    private static func wait(_ time: Date, now: Date, format: WaitFormat) -> (value: String, isMinutes: Bool) {
        let minutes = minutes(until: time, now: now)
        if time.timeIntervalSince(now) < 60 { return ("Now", false) }
        if minutes < 60 || format == .bare { return ("\(minutes)", true) }
        return (CompactTimes.duration(minutes, format: .short), false)
    }

    private static func period(_ time: Date) -> String {
        PathTime.calendar.component(.hour, from: time) < 12 ? "AM" : "PM"
    }

    /// The face for a look given piece by piece, as tests and older callers do.
    static func make(board: Board, content: RoundContent, line: Station?, now: Date, showsPeriod: Bool = false, showsMinutes: Bool = true,
                     showsFrom: Bool = false, showsUnit: Bool = true) -> RoundFace? {
        make(board: board, look: RoundLook(content: content, showsPeriod: showsPeriod, showsMinutes: showsMinutes && content != .clock,
                                           showsFrom: showsFrom, showsUnit: showsUnit),
             line: line, now: now)
    }

    /// The face for `look`, following `line` if the board has it and the board's first
    /// line otherwise. `nil` when the board has no trains.
    static func make(board: Board, look asked: RoundLook, line: Station?, now: Date) -> RoundFace? {
        let rows = board.rows.filter { !$0.times.isEmpty }
        guard let row = rows.first(where: { $0.target == line }) ?? rows.first, let next = row.times.first else { return nil }
        // A station with one line has one line to show, whatever number is set: the
        // circle is then the one-line face, with everything else the look asks for.
        var look = asked
        if rows.count < 2 { look.lines = 1 }
        var face = RoundFace(label: row.label)
        face.sign = max(sign(of: row), board.stationSign)
        let format = look.waitFormat
        if row.status == .suspended {
            // The same on every preset: the filled sign on top, the line's name where the
            // number would be, and the word small under it. The station gives up its row,
            // so the word has the room to be read whole.
            face.isSuspended = true
            face.value = face.label
            face.bottom = LineStatus.suspendedText
            return face
        }
        if look.showsFrom { face.from = board.station.lineLabel }

        if look.lineCount == 2 {
            // The followed line first, then the board's other line.
            let ordered = [row] + rows.filter { $0.target != row.target }
            let shown = Array(ordered.prefix(2))
            // One sign for both lines, the heaviest of them.
            face.sign = shown.reduce(face.sign) { max($0, sign(of: $1)) }
            face.pairs = shown.compactMap { row in
                // The other line suspended: beside its name there is room for the short form only.
                if row.status == .suspended { return Pair(label: row.label, value: "Susp.") }
                return row.times.first.map { time in
                    let waited = wait(time, now: now, format: format)
                    let value = look.countsMinutes ? waited.value + (waited.isMinutes ? format.minuteSuffix : "") : CompactTimes.clock(time)
                    return Pair(label: row.label, value: value)
                }
            }
            return face
        }

        if look.drawsArrival {
            // Two clock times: a wait is never mixed with a clock time.
            face.value = CompactTimes.clock(next)
            if let arrival = row.arrival {
                face.unit = "→" + CompactTimes.clock(arrival) + (look.drawsPeriod ? " " + period(arrival) : "")
                // Leaving before noon and arriving after it: each time says its own.
                if look.drawsPeriod, period(arrival) != period(next) { face.suffix = period(next) }
            } else if look.drawsPeriod {
                face.suffix = period(next)
            }
        } else {
            let trains = Array(row.times.prefix(look.trainCount))
            if look.countsMinutes {
                let first = wait(next, now: now, format: format)
                face.value = first.value
                if first.isMinutes, trains.count > 1, case let second = wait(trains[1], now: now, format: format), second.isMinutes {
                    // The unit goes with the first wait, as on the other widgets; beside a
                    // second wait the circle only has room for the letter: "4m, 14".
                    face.value = "\(first.value)\(format == .bare ? "" : "m"), \(second.value)"
                } else if !first.isMinutes, trains.count > 1, next.timeIntervalSince(now) < 60,
                          case let second = wait(trains[1], now: now, format: format), second.isMinutes {
                    // A train leaving now does not push the one after it off the face:
                    // "Now, 14m". "Now" counts nothing, so the unit goes with the wait that
                    // does. (Until 2026-12-02 the circle said only "Now" here.)
                    face.value = "\(first.value), \(second.value)\(format == .bare ? "" : "m")"
                } else if first.isMinutes {
                    face.unit = format.minuteSuffix.trimmingCharacters(in: .whitespaces)
                }
            } else {
                // "9:20 :40": the hour once when both trains share it.
                face.value = trains.count > 1 ? CompactTimes.string(trains, format: .short) : CompactTimes.clock(next)
                if look.drawsPeriod, let last = trains.last { face.unit = period(last) }
            }
        }

        // Where each piece goes. With the station shown it takes the top and the line
        // moves under the number, so the unit sits beside the number instead.
        let ride = look.drawsRide ? row.ride.map { "→" + CompactTimes.duration($0, format: format == .bare ? .bare : .short) } : nil
        if look.drawsArrival {
            face.top = face.from.isEmpty ? face.label : "\(face.from)→\(face.label)"
            face.bottom = face.unit
        } else if !face.from.isEmpty {
            face.top = face.from
            face.bottom = face.label
            face.suffix = face.unit
        } else if look.drawsLineBelow {
            face.bottom = face.label
            face.suffix = face.unit
        } else if let ride {
            face.top = face.label
            face.suffix = face.unit
            face.bottom = ride
        } else {
            face.top = face.label
            // "min" and "PM" have the row under the number to themselves; "m" belongs to the number.
            if face.unit == "m" { face.suffix = face.unit } else { face.bottom = face.unit }
        }
        return face
    }

    /// When the round widget redraws: `now`, then every whole minute after it up to `end`.
    static func minuteDates(from now: Date, until end: Date) -> [Date] {
        var dates = [now]
        var next = Date(timeIntervalSinceReferenceDate: (now.timeIntervalSinceReferenceDate / 60).rounded(.down) * 60 + 60)
        while next <= end {
            dates.append(next)
            next = next.addingTimeInterval(60)
        }
        return dates
    }

    /// The value with the unit that is written beside it: "4 min", "4m", "9:20 PM".
    var valueText: String {
        suffix.isEmpty ? value : (suffix == "m" ? value + suffix : "\(value) \(suffix)")
    }

    /// For VoiceOver: "33rd, 4 min", or "From JSQ, 33rd, 4 min". The warning sign is
    /// said in words at the end.
    var spokenText: String {
        let warning = sign == .none ? [] : [sign.spoken]
        if isSuspended { return "\(label), suspended" }
        if !pairs.isEmpty { return (pairs.map { "\($0.label) \($0.value)" } + warning).joined(separator: ", ") }
        let unit = suffix.isEmpty ? self.unit : suffix
        let said = ([[value, unit == "m" ? "min" : unit].filter { !$0.isEmpty }.joined(separator: " ")] + warning).joined(separator: ", ")
        let ride = bottom.hasPrefix("→") && bottom != self.unit ? ["\(bottom.dropFirst()) to the last stop"] : []
        return ((from.isEmpty ? [] : ["From \(from)"]) + [label, said] + ride).joined(separator: ", ")
    }

    /// Every piece of text on the face, in reading order, for showing what a change did.
    var parts: [String] {
        pairs.isEmpty ? [top, valueText, bottom].filter { !$0.isEmpty } : pairs.map { "\($0.label) \($0.value)" }
    }
}

/// Colors laid over parts of the round face while a change is shown: what an option
/// added, or what it is about to take away.
struct RoundTint: Hashable, Sendable {
    var top: Color?
    var value: Color?
    var bottom: Color?

    /// The parts of `face` that differ from `other`, in `color`.
    init(face: RoundFace?, differingFrom other: RoundFace?, color: Color) {
        guard let face else { return }
        if face.pairs != other?.pairs, !face.pairs.isEmpty { value = color }
        if face.top != other?.top { top = color }
        if face.valueText != other?.valueText { value = color }
        if face.bottom != other?.bottom { bottom = color }
    }

    init() {}
}

/// The whole round lock screen widget. The widget and the app's preview both draw this.
/// Line names are heavier than the numbers, as on the rectangle.
struct RoundWidgetView: View {
    let face: RoundFace?
    let look: RoundLook
    /// Only the app's preview colors anything.
    var tint = RoundTint()
    /// What to say when there is nothing to show.
    var emptyText = "No trains"

    private func font(_ size: CGFloat, _ weight: Font.Weight = .medium) -> Font {
        look.font.font(size: look.fontSize(size), weight: weight)
    }

    var body: some View {
        Group {
            if let face {
                // Rows of a line's name beside its train, or one line stacked in the circle.
                if face.pairs.isEmpty { stacked(face) } else { twoLines(face) }
            } else {
                Text(emptyText)
                    .font(font(11))
                    .multilineTextAlignment(.center)
            }
        }
        .lineLimit(1)
        .minimumScaleFactor(0.5)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        // The warning sign, as small as it reads, at the top of the circle: outline for a
        // small issue or a short delay, filled for a big one. Nothing when all is well.
        .overlay(alignment: .top) {
            if let symbol = face?.sign.symbolName {
                Image(systemName: symbol)
                    .font(.system(size: 7, weight: .bold))
                    .padding(.top, 4)
                    .accessibilityHidden(true)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(face?.spokenText ?? "No upcoming trains")
    }

    /// The large text's size: as big as its length allows, and bigger still when
    /// nothing sits above it.
    private func valueSize(_ face: RoundFace) -> CGFloat {
        // A unit beside the number takes about two digits' room, "m" about one.
        let count = face.value.count + (face.suffix.isEmpty ? 0 : (face.suffix.count > 1 ? 2 : 1))
        if face.top.isEmpty { return count > 5 ? 16 : (count > 3 ? 20 : (count > 2 ? 24 : (count > 1 ? 32 : 38))) }
        return count > 5 ? 14 : (count > 2 ? 18 : 26)
    }

    private func stacked(_ face: RoundFace) -> some View {
        VStack(spacing: -2) {
            if !face.top.isEmpty {
                Text(face.top)
                    .font(font(face.top.count > 5 ? 9 : 11, look.nameWeight))
                    .foregroundStyle(tint.top.map(AnyShapeStyle.init) ?? AnyShapeStyle(.primary))
                    // Where the view is animated (the app's preview), a row slides in
                    // and the rows beside it make room.
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
            Text("\(Text(face.value).font(font(valueSize(face), face.isSuspended ? look.nameWeight : look.valueWeight)))\(Text(face.suffix.isEmpty ? "" : (face.suffix == "m" ? face.suffix : " \(face.suffix)")).font(font(10, look.boldTimes ? .semibold : .medium)))")
                .contentTransition(.numericText())
                .foregroundStyle(tint.value.map(AnyShapeStyle.init) ?? AnyShapeStyle(.primary))
                // The circle is narrower at the top and bottom than its frame: the large
                // text shrinks to the width it really has instead of running over the edge.
                .lineLimit(1)
                .minimumScaleFactor(0.4)
                .padding(.horizontal, face.top.isEmpty || face.bottom.isEmpty ? 3 : 0)
            if !face.bottom.isEmpty {
                // The line's name is heavy wherever it sits; units and times are not.
                let isName = face.bottom == face.label
                Text(face.bottom)
                    .font(font(isName ? 11 : 10, isName ? look.nameWeight : (look.boldTimes ? .semibold : .medium)))
                    .foregroundStyle(tint.bottom.map(AnyShapeStyle.init) ?? AnyShapeStyle(.primary))
                    .padding(.horizontal, 4)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .padding(.horizontal, 7)
    }

    /// Two lines take both of the circle's rows: the station is never drawn with them.
    private func twoLines(_ face: RoundFace) -> some View {
        VStack(spacing: 0) {
            ForEach(face.pairs, id: \.self) { pair in
                Text("\(Text(pair.label).font(font(13, look.nameWeight)))\(Text(" \(pair.value)").font(font(13, look.boldTimes ? .bold : .medium)))")
                    .foregroundStyle(tint.value.map(AnyShapeStyle.init) ?? AnyShapeStyle(.primary))
            }
        }
        .padding(.horizontal, 7)
    }
}
