import Foundation

/// One line on the lock screen, for example "33rd 7:10 :30 :50 8:00 :10".
/// How much is wrong on a line or at a station, and so which warning sign it gets.
/// One sign in two weights (decided 2026-12-02; it replaced "33rd?" and "33rd!"):
///
/// - `minor`, the outline sign: the line is 10 to 29 minutes late, PATH's live feed has
///   none of its trains, or PATH has posted an issue about it that is not a big one.
/// - `major`, the filled sign: 30 minutes late or more, or an issue whose words say
///   trains are not running as usual (`IssueWording.saysBig`).
/// - `none`: no sign at all.
enum DelayLevel: Int, Comparable, Sendable {
    case none, minor, major

    /// The SF Symbol drawn for this weight. `nil` when all is well.
    var symbolName: String? {
        switch self {
        case .none: return nil
        case .minor: return WarningSign.small
        case .major: return WarningSign.big
        }
    }

    /// The sign in words, for VoiceOver. Empty when all is well.
    var spoken: String {
        switch self {
        case .none: return ""
        case .minor: return "small issue or short delay"
        case .major: return "big issue or long delay"
        }
    }

    static func < (lhs: DelayLevel, rhs: DelayLevel) -> Bool { lhs.rawValue < rhs.rawValue }
}

/// The one warning sign every widget draws, in its two weights.
enum WarningSign {
    static let small = "exclamationmark.triangle"
    static let big = "exclamationmark.triangle.fill"
}

/// Something about a whole line that the times alone do not say.
///
/// PATH has no field that says a line is suspended, so the app has two signals, worded
/// differently because one is PATH's statement and the other a guess. Proposed
/// 2026-11-30 and confirmed by the owner 2026-12-02. Both are written up, with what to
/// change if PATH changes its feeds, in docs/shared/data.md, "Two signals that a line is
/// not running".
enum LineStatus: String, Hashable, Sendable {
    /// SIGNAL 1, from PATH's alert feed. An open alert thread of the suspension kind
    /// (its text says "suspend…" or "suspension": `IssueWording.saysSuspended`) names a
    /// line code ("JSQ-33") that serves both the rider's station and this destination,
    /// the user has not muted suspensions, and the live feed lists no train for the line.
    /// Set in `BoardPlan.apply(issues:)`, decided in `BoardPlan.Group.status`.
    /// The line then reads "Suspended" where its times would be: listing trains that will
    /// not come sends a rider to an empty platform.
    case suspended
    /// SIGNAL 2, inferred from PATH's live feed by `LiveGap`: the feed is answering for
    /// this station and lists none of this line's trains although the schedule has them
    /// due. Softer than `suspended`: the times stay, and the line gets the outline
    /// warning sign (the times were marked "~" until 2026-12-02).
    case noLive

    static let suspendedText = "Suspended"
    static let noLiveText = "No live trains"
}

struct BoardLine: Hashable, Sendable {
    /// Empty for the second line when one destination fills both lines.
    var label: String
    var times: [Date]
    var delay: DelayLevel = .none
    /// The destination this line lists, for opening its full list in the app.
    var target: Station?
    /// When the first train reaches `target`, if the widget is set to show it.
    var arrival: Date?
    var timeFormat: WidgetTimeFormat = .full
    /// "7:16 PM, 7:30": AM or PM after the line's first time.
    var showsPeriod = false
    /// AM or PM after every time, not only the last: "11:50 PM, 12:10 AM".
    var periodOnEvery = false
    /// No space after the commas, to fit one more train.
    var compress = false
    /// Set when the line counts minutes from this moment instead of writing clock times.
    var minutesFrom: Date?
    /// How a wait is written: "4 min", "4m" or "4".
    var waitFormat: WaitFormat = .long
    /// Minutes the first train takes to the end of its line, when the widget shows it.
    var ride: Int?
    var status: LineStatus?

    /// "7:16, 7:30, 7:50" or "7:16 :30 :50". With the first train's arrival time:
    /// "7:16→7:35, 7:30". Counting minutes: "4 min, 14, 24", and with the ride time
    /// "4 min→22 min, 14". Compact text takes the spaces out: "4m→22m,14".
    var timesText: String {
        // A suspended line has no times to give. One with no live trains keeps the
        // schedule's; its warning sign says the rest.
        if status == .suspended { return LineStatus.suspendedText }
        if let minutesFrom {
            return CompactTimes.minutes(
                times,
                from: minutesFrom,
                format: waitFormat,
                compress: isCompact,
                ride: ride
            )
        }
        return CompactTimes.string(
            times,
            arrivalOfFirst: arrival,
            format: timeFormat,
            showsPeriod: showsPeriod,
            compress: compress,
            periodOnEvery: periodOnEvery
        )
    }

    /// "33rd 7:16 :30 :50 8:00 :10". The warning sign is drawn before it, not written in it.
    var text: String {
        label.isEmpty ? timesText : "\(label) \(timesText)"
    }

    /// Compact text: the hour dropped where it repeats, or the letters set closer.
    var isCompact: Bool { compress || timeFormat == .short }

    /// How many characters at the start of `text` are the destination ("33rd"), which the
    /// widget draws heavier than the times. Zero on a line of times only.
    var nameLength: Int { label.count }
}

/// One destination's upcoming trains, before they are cut to what fits on a line.
struct BoardRow: Hashable, Sendable {
    var label: String
    var target: Station
    var delay: DelayLevel = .none
    /// More than a line holds, so the widget can show as many as fit.
    var times: [Date]
    var arrival: Date?
    var timeFormat: WidgetTimeFormat = .full
    var showsPeriod = false
    var periodOnEvery = false
    var compress = false
    var minutesFrom: Date?
    var waitFormat: WaitFormat = .long
    /// Minutes the first train takes to `target`, when the look asks for it.
    var ride: Int?
    var status: LineStatus?
}

struct Board: Hashable, Sendable {
    /// The most times a line is ever given.
    static let mostPerLine = 8

    var station: Station
    /// Zero to three destinations.
    var rows: [BoardRow]
    /// How many times a line shows when nothing measures what fits.
    var perLine = 5
    /// The sign for the station the trains leave from: an open PATH issue that names the
    /// station (or names no place at all), or a day whose schedule the app is not sure of.
    var stationSign: DelayLevel = .none
    /// Whether anything is flagged at the station.
    var hasAlert: Bool { stationSign != .none }
    /// The times are the schedule's alone although live ones were wanted: PATH's live
    /// feed did not answer, or this was drawn long after it last did.
    var isEstimate = false
    /// "Fill the room with more trains" is off: every line stays on its own row and the
    /// user's cap on how many trains it names stands. Without it, rows left free are
    /// filled by the first line carrying on (`fillRows`).
    var singleLine = false
    /// How many rows the lines may take in all. With fewer lines than that, the first
    /// line carries on over the rows left free: one line asked for runs on over every
    /// row there is (two, or three with the station row hidden), and at a station with
    /// fewer lines than were asked for, over the rows the missing lines would have had.
    var fillRows = 2
    /// The most trains the line that carries on names over all its rows: the user's
    /// "Number of trains to show" when they asked for one line. `nil` is as many as fit,
    /// which is what a station with fewer lines than were asked for gets.
    var fillCap: Int?
    /// The most trains a line that stays on its one row names while another line
    /// carries on beside it. `nil` leaves it to `counts(cap:)`.
    var lineCap: Int?

    /// The lines at the usual number of times each.
    var lines: [BoardLine] { lines(perLine: perLine) }

    /// How many rows are free for the first line to carry on over.
    var freeRows: Int { singleLine || rows.isEmpty ? 0 : max(fillRows - rows.count, 0) }

    /// The lines with `count` times each: every destination gets a line. While rows are
    /// free, the first destination runs on across them, all but its first row without a
    /// label. A suspended line has no trains to carry on with.
    func lines(perLine count: Int) -> [BoardLine] {
        let free = freeRows
        var result: [BoardLine] = []
        for (index, row) in rows.enumerated() {
            let carriesOn = index == 0 && free > 0
            var left = carriesOn ? Array(row.times.prefix(fillCap ?? row.times.count)) : row.times
            let most = carriesOn || free == 0 ? count : min(count, lineCap ?? count)
            let first = Array(left.prefix(most))
            left.removeFirst(first.count)
            result.append(
                BoardLine(
                    label: row.label,
                    times: first,
                    delay: row.delay,
                    target: row.target,
                    arrival: row.arrival,
                    timeFormat: row.timeFormat,
                    showsPeriod: row.showsPeriod,
                    periodOnEvery: row.periodOnEvery,
                    compress: row.compress,
                    minutesFrom: row.minutesFrom,
                    waitFormat: row.waitFormat,
                    ride: row.ride,
                    status: row.status
                )
            )
            guard carriesOn, row.status != .suspended else { continue }
            var extra = 0
            while !left.isEmpty, extra < free {
                let more = Array(left.prefix(count))
                left.removeFirst(more.count)
                extra += 1
                result.append(
                    BoardLine(
                        label: "",
                        times: more,
                        target: row.target,
                        timeFormat: row.timeFormat,
                        showsPeriod: row.showsPeriod,
                        periodOnEvery: row.periodOnEvery,
                        compress: row.compress,
                        minutesFrom: row.minutesFrom,
                        waitFormat: row.waitFormat
                    )
                )
            }
        }
        return result
    }

    /// The numbers of times per line worth trying, most first. Lines on a row each stop
    /// at the user's cap. While a line carries on over free rows the cap is not per row:
    /// the space is there to be filled, and `fillCap` and `lineCap` limit the trains.
    func counts(cap: Int) -> [Int] {
        let most = freeRows > 0 ? Board.mostPerLine : min(max(cap, 1), Board.mostPerLine)
        return Array((1...most).reversed())
    }

    /// The warning sign drawn at the left of each of `lines`, in order.
    ///
    /// A line carries its own sign. A suspended line carries none: the word says it. A
    /// row that only continues the line above has none either. With the station row
    /// hidden, the station's sign has nowhere of its own, so it goes on the first line
    /// that can carry one, the heavier of the two when that line has its own.
    func signs(for lines: [BoardLine], showsStation: Bool) -> [DelayLevel] {
        var signs = lines.map { $0.label.isEmpty || $0.status == .suspended ? DelayLevel.none : $0.delay }
        let carriesSign = { (line: BoardLine) in !line.label.isEmpty && line.status != .suspended }
        if !showsStation, stationSign != .none, let first = lines.firstIndex(where: carriesSign) {
            signs[first] = max(signs[first], stationSign)
        }
        return signs
    }
}

enum BoardRules {
    /// Which destinations to show from each station.
    static func targets(from station: Station) -> [Station] {
        switch station {
        case .journalSquare:
            return [.thirtyThirdStreet, .worldTradeCenter]
        case .groveStreet, .newport, .christopherStreet, .ninthStreet, .fourteenthStreet, .twentyThirdStreet:
            return [.thirtyThirdStreet, .journalSquare]
        case .thirtyThirdStreet:
            return [.journalSquare, .hoboken]
        case .worldTradeCenter:
            return [.newark]
        case .hoboken:
            return [.thirtyThirdStreet, .worldTradeCenter]
        case .exchangePlace:
            return [.worldTradeCenter, .journalSquare]
        case .newark, .harrison:
            return [.worldTradeCenter]
        }
    }
}

extension BoardRules {
    /// The ends of the lines, which is what a destination tab or widget line can be.
    static let terminals: [Station] = [.thirtyThirdStreet, .worldTradeCenter, .journalSquare, .hoboken, .newark]

    /// `order` with anything that is not a terminal dropped and every missing terminal
    /// added at the end, so a stored order survives a change to the list.
    static func completed(_ order: [Station]) -> [Station] {
        var result: [Station] = []
        for station in order + terminals where terminals.contains(
            station
        ) && !result.contains(station) {
            result.append(station)
        }
        return result
    }

    /// `stations` in the user's preferred order. The standard order changes nothing.
    static func arranged(_ stations: [Station], by order: [Station]) -> [Station] {
        let order = completed(order)
        guard order != terminals else { return stations }
        return stations.sorted { (order.firstIndex(of: $0) ?? order.count) < (order.firstIndex(of: $1) ?? order.count) }
    }

    /// The widget's lines: the station's rules without the destinations the user has
    /// turned off, in the user's order. If that would leave nothing, the rules stand.
    static func widgetTargets(
        from station: Station,
        hidden: Set<Station>,
        order: [Station] = terminals
    ) -> [Station] {
        let rules = targets(from: station)
        let kept = rules.filter { !hidden.contains($0) }
        return arranged(kept.isEmpty ? rules : kept, by: order)
    }

    /// The widget's lines when it has room for `count` of them: the usual ones, then the
    /// other stations where trains from `station` end, in the user's order.
    static func widgetTargets(
        from station: Station,
        hidden: Set<Station>,
        order: [Station] = terminals,
        schedule: ScheduleData,
        count: Int
    ) -> [Station] {
        let usual = widgetTargets(from: station, hidden: hidden, order: order)
        guard count > usual.count else { return usual }
        let more = destinations(
            from: station,
            hidden: hidden,
            order: order,
            schedule: schedule
        ).filter { !usual.contains($0) }
        return Array((usual + more).prefix(count))
    }

    /// The destination tabs in the app: the widget's lines, then the other stations where
    /// trains from `station` end, without the ones turned off. Hoboken is not a tab at
    /// Journal Square: trains only pass through it there. A preferred order of the user's
    /// own sorts all of them together.
    static func destinations(
        from station: Station,
        hidden: Set<Station>,
        order: [Station] = terminals,
        schedule: ScheduleData
    ) -> [Station] {
        var result = widgetTargets(from: station, hidden: hidden)
        let ends = schedule.terminals(from: station)
        for terminal in terminals where !result.contains(terminal) && !hidden.contains(terminal) && ends.contains(terminal) {
            result.append(terminal)
        }
        return arranged(result, by: order)
    }
}

/// How the widget writes its times.
enum WidgetTimeFormat: String, CaseIterable, Identifiable, Codable, Sendable {
    /// "10:16, 10:35, 10:55"
    case full
    /// "10:16 :35 :55"
    case short

    var id: String { rawValue }
    var name: String { self == .full ? "Full" : "Shortened" }
    var example: String { self == .full ? "10:16, 10:35, 10:55" : "10:16 :35 :55" }
}

/// How the units of a wait are written when they are shown.
enum WaitUnits: String, CaseIterable, Identifiable, Codable, Sendable {
    /// "4 min", "1 hr 5 min"
    case long
    /// "4m", "1h 5m"
    case short

    var id: String { rawValue }
    var name: String { self == .long ? "hr min" : "h m" }
    var example: String { self == .long ? "20 min, 50, 1 hr 20 min" : "20m, 50, 1h 20m" }
}

/// How a wait is written: with long units, short units, or as a bare number.
enum WaitFormat: Hashable, Sendable {
    case long, short, bare

    init(shows: Bool, units: WaitUnits) {
        self = shows ? (units == .long ? .long : .short) : .bare
    }

    /// What follows a count of minutes: " min", "m" or nothing.
    var minuteSuffix: String {
        switch self {
        case .long: return " min"
        case .short: return "m"
        case .bare: return ""
        }
    }
}

/// How much the widget fits in.
enum WidgetDensity: String, CaseIterable, Identifiable, Codable, Sendable {
    case compact, regular, large

    var id: String { rawValue }
    var name: String {
        switch self {
        case .compact: return "Compact"
        case .regular: return "Regular"
        case .large: return "Extra large"
        }
    }
    var detail: String {
        switch self {
        case .compact: return "Smaller text, more trains"
        case .regular: return "Larger text, fewer trains"
        case .large: return "The largest text, fewest trains"
        }
    }
}

struct WidgetStyle: Hashable, Codable, Sendable {
    var density: WidgetDensity = .compact
    var timeFormat: WidgetTimeFormat = .full
    var showArrival = false
    /// "Number of trains to show": the most times a line may show, 1 to 8. The widget
    /// shows fewer when fewer fit, and 8, the most, means as many as fit.
    var maxTimes = Board.mostPerLine
    /// Each line starts from its second train: for a walk too long to catch the next one.
    var skipNext = false
    /// AM or PM after each line's first time.
    var showsPeriod = false
    /// Compact text: tighter letters and no spaces after the commas, to fit one more train.
    var compress = false
    /// The "From J Sq: 9:04 PM" row above the lines.
    var showsHeader = true
    /// Minutes until each train ("4 min, 14, 24": the unit on the first) instead of clock times.
    var showsMinutes = false
    /// "Number of lines to show", 1 to 3 on every preset, as the user set it. What is
    /// drawn is `lineCount`: the station row takes priority for the room it needs, so
    /// three only fit while it is hidden. The number set is kept either way. (Until
    /// 2026-12-02 this was two ticks, "Show only my first line" and "Show a third line
    /// of trains".)
    var lines = 2
    /// "Fill the room with more trains": rows left free are filled by the first line
    /// carrying on. One line asked for runs on over every row there is; at a station with
    /// fewer lines than were asked for, over the rows those would have had. Off, every
    /// line stays on one row.
    var fillsRoom = true
    /// Units after a wait: "4 min". Off, the number stands alone.
    var showsUnits = true
    /// "hr min" or "h m", while `showsUnits` is on.
    var unitStyle: WaitUnits = .long
    /// "4 min→22 min": how long the first train takes to its last stop, after its wait.
    var showsRide = false
    /// Font style: station and line names drawn bold. On is how the widget has always looked.
    var boldStations = true
    /// Font style: clock times and waits drawn bold too.
    var boldTimes = false
    /// AM or PM after every clock time, while `showsPeriod` is on: "11:50 PM, 12:10 AM".
    var periodOnEvery = false

    enum CodingKeys: String, CodingKey {
        case density, timeFormat, showArrival, maxTimes, skipNext, showsPeriod, compress, showsHeader, showsMinutes
        case showsUnits, unitStyle, showsRide, boldStations, boldTimes, periodOnEvery, lines, fillsRoom
        /// Read from looks saved before "Number of lines to show"; never written.
        case thirdLine, onlyFirstLine
    }

    /// The most lines the Rectangle ever draws.
    static let mostLines = 3

    /// "Stations", "Stations and times", "Times" or "None": what the Font Style section is set to.
    var fontStyleSummary: String { FontEmphasis.summary(stations: boldStations, times: boldTimes) }

    var waitFormat: WaitFormat { WaitFormat(shows: showsUnits, units: unitStyle) }

    /// "Compact text" as the Widget tab shows it: the hour dropped where it repeats, the
    /// letters closer and no spaces. A look saved with only one of the two still reads as on.
    var isCompact: Bool {
        get { compress || timeFormat == .short }
        set {
            compress = newValue
            timeFormat = newValue ? .short : .full
        }
    }

    /// Whether there is room for a third row: it needs the room of the "From" row, and
    /// text small enough for three rows to fit.
    var hasRoomForThree: Bool { !showsHeader && density != .large }

    /// The most lines there is room to draw as things stand: the rows there are. Any
    /// number up to `mostLines` can be asked for whatever this is.
    var mostLinesNow: Int { hasRoomForThree ? WidgetStyle.mostLines : 2 }

    /// How many lines of trains the widget draws. A stored 3 draws as 2 while the
    /// station row is shown, and is kept, so hiding the station brings the third back.
    var lineCount: Int { min(max(lines, 1), mostLinesNow) }

    /// Why fewer lines are drawn than were asked for, when that is so.
    enum LinesLimit: Hashable, Sendable {
        /// The station row takes the room the third line needs.
        case station
        /// Extra large text leaves room for two rows.
        case size
    }

    var linesLimit: LinesLimit? {
        guard lineCount < min(max(lines, 1), WidgetStyle.mostLines) else { return nil }
        return showsHeader ? .station : .size
    }

    /// Whether the one line shown carries on over the other rows.
    var fillsOneLine: Bool { lineCount == 1 && fillsRoom }

    /// How many rows that one line may run on over.
    var fillRows: Int { hasRoomForThree ? 3 : 2 }

    /// The most trains it names over all its rows. `nil` at the top of the stepper: as many as fit.
    var fillCap: Int? { maxTimes >= Board.mostPerLine ? nil : max(maxTimes, 1) }

    /// Train times on each line where nothing measures what fits (VoiceOver, tests).
    var timesPerLine: Int {
        switch (timeFormat, density) {
        case (.short, .compact): return 5
        case (.short, .regular): return 4
        case (.full, .compact): return 4
        case (.full, .regular): return 3
        case (.short, .large): return 3
        case (.full, .large): return 2
        }
    }
}

extension WidgetStyle {
    /// Every option is optional in the stored form, so a look saved before an option
    /// existed still reads, with that option at its default.
    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        self.init()
        density = try values.decodeIfPresent(WidgetDensity.self, forKey: .density) ?? density
        timeFormat = try values.decodeIfPresent(
            WidgetTimeFormat.self,
            forKey: .timeFormat
        ) ?? timeFormat
        showArrival = try values.decodeIfPresent(Bool.self, forKey: .showArrival) ?? showArrival
        maxTimes = try values.decodeIfPresent(Int.self, forKey: .maxTimes) ?? maxTimes
        skipNext = try values.decodeIfPresent(Bool.self, forKey: .skipNext) ?? skipNext
        showsPeriod = try values.decodeIfPresent(Bool.self, forKey: .showsPeriod) ?? showsPeriod
        compress = try values.decodeIfPresent(Bool.self, forKey: .compress) ?? compress
        showsHeader = try values.decodeIfPresent(Bool.self, forKey: .showsHeader) ?? showsHeader
        showsMinutes = try values.decodeIfPresent(Bool.self, forKey: .showsMinutes) ?? showsMinutes
        showsUnits = try values.decodeIfPresent(Bool.self, forKey: .showsUnits) ?? showsUnits
        unitStyle = try values.decodeIfPresent(WaitUnits.self, forKey: .unitStyle) ?? unitStyle
        showsRide = try values.decodeIfPresent(Bool.self, forKey: .showsRide) ?? showsRide
        // Saved before Font style existed: names bold, times not, as it was drawn then.
        boldStations = try values.decodeIfPresent(Bool.self, forKey: .boldStations) ?? boldStations
        boldTimes = try values.decodeIfPresent(Bool.self, forKey: .boldTimes) ?? boldTimes
        periodOnEvery = try values.decodeIfPresent(
            Bool.self,
            forKey: .periodOnEvery
        ) ?? periodOnEvery
        // Saved before "Number of lines to show": the two ticks it replaced. "Show only my
        // first line" was one row, so such a look does not start filling the room.
        let onlyFirst = (try? values.decodeIfPresent(Bool.self, forKey: .onlyFirstLine)) ?? false
        let third = (try? values.decodeIfPresent(Bool.self, forKey: .thirdLine)) ?? false
        let stored = try values.decodeIfPresent(Int.self, forKey: .lines) ?? WidgetStyle.lines(
            onlyFirstLine: onlyFirst,
            thirdLine: third
        )
        lines = min(max(stored, 1), WidgetStyle.mostLines)
        fillsRoom = try values.decodeIfPresent(Bool.self, forKey: .fillsRoom) ?? !onlyFirst
    }

    func encode(to encoder: Encoder) throws {
        var values = encoder.container(keyedBy: CodingKeys.self)
        try values.encode(density, forKey: .density)
        try values.encode(timeFormat, forKey: .timeFormat)
        try values.encode(showArrival, forKey: .showArrival)
        try values.encode(maxTimes, forKey: .maxTimes)
        try values.encode(skipNext, forKey: .skipNext)
        try values.encode(showsPeriod, forKey: .showsPeriod)
        try values.encode(compress, forKey: .compress)
        try values.encode(showsHeader, forKey: .showsHeader)
        try values.encode(showsMinutes, forKey: .showsMinutes)
        try values.encode(showsUnits, forKey: .showsUnits)
        try values.encode(unitStyle, forKey: .unitStyle)
        try values.encode(showsRide, forKey: .showsRide)
        try values.encode(boldStations, forKey: .boldStations)
        try values.encode(boldTimes, forKey: .boldTimes)
        try values.encode(periodOnEvery, forKey: .periodOnEvery)
        try values.encode(lines, forKey: .lines)
        try values.encode(fillsRoom, forKey: .fillsRoom)
    }

    /// What "Number of lines to show" is for a look that only has the two older ticks.
    static func lines(onlyFirstLine: Bool, thirdLine: Bool) -> Int {
        onlyFirstLine ? 1 : (thirdLine ? 3 : 2)
    }
}

/// Which parts of a widget's text are drawn bold: the "Font Style" section.
enum FontEmphasis {
    static func summary(stations: Bool, times: Bool) -> String {
        switch (stations, times) {
        case (true, true): return "Stations and times"
        case (true, false): return "Stations"
        case (false, true): return "Times"
        case (false, false): return "None"
        }
    }
}

enum CompactTimes {
    /// "7:05" in New York time, 12-hour, no AM/PM.
    static func clock(_ date: Date) -> String {
        let parts = PathTime.calendar.dateComponents([.hour, .minute], from: date)
        return "\(hour12(parts.hour ?? 0)):\(twoDigits(parts.minute ?? 0))"
    }

    /// "7:05 AM" in New York time.
    static func clockWithPeriod(_ date: Date) -> String {
        let hour = PathTime.calendar.component(.hour, from: date)
        return "\(clock(date)) \(hour < 12 ? "AM" : "PM")"
    }

    /// "7:10 :30 :50 8:00 :10". The hour is dropped when it repeats.
    ///
    /// `showsPeriod` puts AM or PM after the last time, and before that after the last
    /// time on each side of noon or midnight: "11:50 PM, 12:10, 12:30 AM". Every time
    /// reads with the next AM or PM to its right. `compress` drops the space after each
    /// comma of the full form. `arrow` joins the first time to its arrival. `periodOnEvery`
    /// writes AM or PM after every time instead: "11:50 PM, 12:10 AM".
    static func string(
        _ times: [Date],
        arrivalOfFirst: Date? = nil,
        format: WidgetTimeFormat = .short,
        showsPeriod: Bool = false,
        compress: Bool = false,
        arrow: String = "→",
        periodOnEvery: Bool = false
    ) -> String {
        guard !times.isEmpty else { return "" }
        // The hour is dropped only for the very same hour of the same day: 1:05 AM is
        // never written ":05" after 1:50 PM, nor 12:39 after 12:10 the day before.
        var lastHour: DateComponents?
        func written(_ time: Date) -> String {
            guard format == .short else { return clock(time) }
            let components = PathTime.calendar.dateComponents(
                [.year, .month, .day, .hour, .minute],
                from: time
            )
            let hour = DateComponents(
                year: components.year,
                month: components.month,
                day: components.day,
                hour: components.hour
            )
            defer { lastHour = hour }
            return hour == lastHour ? ":\(twoDigits(components.minute ?? 0))" : clock(time)
        }
        // Every time in reading order, the first train's arrival straight after it.
        var moments: [(time: Date, joiner: String)] = []
        for (index, time) in times.enumerated() {
            moments.append(
                (time, index == 0 ? "" : (format == .short ? " " : (compress ? "," : ", ")))
            )
            if index == 0, let arrivalOfFirst { moments.append((arrivalOfFirst, arrow)) }
        }
        func isMorning(_ time: Date) -> Bool { PathTime.calendar.component(.hour, from: time) < 12 }
        var text = ""
        for (index, moment) in moments.enumerated() {
            text += moment.joiner + written(moment.time)
            let closesRun = index == moments.count - 1 || isMorning(
                moments[index + 1].time
            ) != isMorning(moment.time)
            if showsPeriod, closesRun || periodOnEvery { text += isMorning(
                moment.time
            ) ? " AM" : " PM" }
        }
        return text
    }

    /// One wait: "Now" under a minute, then "4 min", "4m" or "4", and from an hour on
    /// "1 hr 5 min", "1h 5m" or "65". A wait is never written as a clock time.
    static func wait(_ seconds: TimeInterval, format: WaitFormat = .long) -> String {
        guard seconds >= 60 else { return "Now" }
        return duration(Int(seconds / 60), format: format)
    }

    /// A length of time in whole minutes: "22 min", "1 hr 5 min", "1h 5m", "65".
    static func duration(_ minutes: Int, format: WaitFormat = .long) -> String {
        let hours = minutes / 60, rest = minutes % 60
        switch format {
        case .bare: return "\(minutes)"
        case .long where hours > 0: return rest == 0 ? "\(hours) hr" : "\(hours) hr \(rest) min"
        case .short where hours > 0: return rest == 0 ? "\(hours)h" : "\(hours)h \(rest)m"
        case .long, .short: return "\(minutes)\(format.minuteSuffix)"
        }
    }

    /// The waits until each train from `now`, in whole minutes. Under a minute is "Now".
    ///
    /// The unit is said once for each kind of wait, on the first: "20 min, 50, 1 hr 20 min,
    /// 1 hr 50" or "20m, 50, 1h 20m, 1h 50". Without units the minutes stand alone, an hour
    /// or more included: "20, 50, 80". A wait is never written as a clock time. `ride` is
    /// how long the first train takes to its last stop, joined to its wait by `arrow`:
    /// "20m→23m, 50". `compress` takes every space out: "20m,50,1h20m,1h50".
    static func minutes(
        _ times: [Date],
        from now: Date,
        format: WaitFormat = .long,
        compress: Bool = false,
        ride: Int? = nil,
        arrow: String = "→"
    ) -> String {
        var saidMinutes = false, saidHours = false
        var parts: [String] = []
        for (index, time) in times.enumerated() {
            let wait = time.timeIntervalSince(now)
            let minutes = Int(wait / 60)
            var text: String
            if wait < 60 {
                text = "Now"
            } else if format == .bare {
                text = "\(minutes)"
            } else if minutes < 60 {
                text = saidMinutes ? "\(minutes)" : duration(minutes, format: format)
                saidMinutes = true
            } else if saidHours {
                let hours = duration(minutes / 60 * 60, format: format)
                text = minutes % 60 == 0 ? hours : "\(hours) \(minutes % 60)"
            } else {
                text = duration(minutes, format: format)
                saidHours = true
            }
            if index == 0, let ride { text += arrow + duration(ride, format: format) }
            parts.append(text)
        }
        let joined = parts.joined(separator: ", ")
        return compress ? joined.replacingOccurrences(of: " ", with: "") : joined
    }

    private static func hour12(_ hour: Int) -> Int {
        let h = hour % 12
        return h == 0 ? 12 : h
    }

    private static func twoDigits(_ value: Int) -> String {
        value < 10 ? "0\(value)" : "\(value)"
    }
}

/// Departure lists for one station over the next few hours. Built once per widget
/// reload, then sliced into a `Board` for each timeline entry.
struct BoardPlan: Sendable {
    struct Group: Sendable {
        var target: Station
        var trains: [TrainTime]
        /// Timetable times from shortly before now onwards, kept to measure delays against.
        var timetable: [Date] = []
        var delay: DelayLevel = .none
        /// Minutes the next live train is behind the timetable.
        var delayMinutes = 0
        /// PATH has an open, unmuted suspension that names this line.
        var isSuspended = false
        /// The live feed answers for this station and has none of this line's trains.
        var hasNoLive = false

        /// What the line says beyond its times.
        ///
        /// A live train is better evidence than an alert: PATH's alerts often stay open
        /// after service is back, so a suspended line with a live train coming shows its
        /// trains as usual. Only with no live train does the alert take the times away.
        /// If PATH's alerts ever became prompt enough to trust over the feed, this is the
        /// one line to change.
        var status: LineStatus? {
            if isSuspended, !trains.contains(where: \.isLive) { return .suspended }
            return hasNoLive ? .noLive : nil
        }

        /// The line's warning sign: its delay or issue, and at least the outline sign
        /// when the live feed has none of its trains.
        var sign: DelayLevel { status == .noLive ? max(delay, .minor) : delay }
    }

    /// A train stays on the board for this long after its departure time.
    static let grace: TimeInterval = 60
    /// Minutes behind the schedule from which a line gets the outline sign. PATH says
    /// trains may run three minutes either side of the schedule, and on a line with a
    /// train every ten minutes anything less reads as the next train on time. (5 until
    /// 2026-12-02, with a second step at 10.)
    static let smallDelay = 10
    /// Minutes behind from which it gets the filled sign.
    static let bigDelay = 30

    /// The sign for a train `minutes` behind the schedule.
    static func delayLevel(minutes: Int) -> DelayLevel {
        minutes >= bigDelay ? .major : (minutes >= smallDelay ? .minor : .none)
    }

    let station: Station
    var groups: [Group]
    /// The sign for the station itself: see `Board.stationSign`.
    var stationSign: DelayLevel = .none
    var style = WidgetStyle()
    /// When PATH's live feed last answered, if it has lately.
    var liveAt: Date?
    /// Live times were wanted and none could be had.
    var liveMissing = false
    /// Today is a holiday whose schedule is a guess. A major holiday taken to run the
    /// weekend schedule is not one: see `DayResolution.Source.assumedWeekend`.
    var dayIsUnsure = false
    private let schedule: ScheduleData

    /// `targets` defaults to the station's board rules.
    init(
        station: Station,
        targets: [Station]? = nil,
        schedule: ScheduleData,
        now: Date,
        limit: Int = 60
    ) {
        self.station = station
        self.schedule = schedule
        self.groups = (targets ?? BoardRules.targets(from: station)).map { target in
            let all = schedule.departures(
                from: station,
                to: target,
                after: now.addingTimeInterval(-30 * 60),
                limit: limit + 40
            )
            let visibleFrom = now.addingTimeInterval(-BoardPlan.grace)
            return Group(
                target: target,
                trains: Array(all.filter { $0.time > visibleFrom }.prefix(limit)),
                timetable: all.map(\.time)
            )
        }
    }

    /// A prediction further out than this is not believed: the feed only knows the next
    /// train or two, so anything beyond is a fault in it.
    static let furthestPrediction: TimeInterval = 90 * 60
    /// A live train stands in for a scheduled one at most this far before it.
    static let latestMatch: TimeInterval = 10 * 60
    /// Trains rarely run more than this early.
    static let earliestMatch: TimeInterval = 3 * 60

    /// Puts live predictions in place of the scheduled trains they are.
    ///
    /// Each live train takes the place of one scheduled train: the latest one it could be
    /// (up to ten minutes before it, three after). Scheduled trains before the first
    /// live one go too, since the feed says nothing leaves sooner. Every other scheduled
    /// train stays, so a second service to the same stop is not hidden by the first.
    mutating func apply(realtime arrivals: [RealtimeArrival], now: Date) {
        let targets = groups.map(\.target)
        let here = arrivals.filter {
            $0.station == station && $0.arrival > now.addingTimeInterval(-30)
                && $0.arrival <= now.addingTimeInterval(BoardPlan.furthestPrediction)
        }
        for index in groups.indices {
            let target = groups[index].target
            let live: [TrainTime] = here
                .filter { RealtimeFeed.serves(headSign: $0.headSign, from: station, to: target) }
                .map { arrival in
                    var downstream = 0
                    for other in targets where RealtimeFeed.serves(
                        headSign: arrival.headSign,
                        from: station,
                        to: other
                    ) {
                        downstream |= other.bit
                    }
                    // The feed has no stop list, so borrow the routing (direct or via
                    // Hoboken) of the scheduled train this prediction is closest to.
                    let nearest = groups[index].trains.min {
                        abs(
                            $0.time.timeIntervalSince(arrival.arrival)
                        ) < abs($1.time.timeIntervalSince(arrival.arrival))
                    }
                    // Its line is borrowed the same way: the feed's head sign is where the
                    // train ends, which two lines can share.
                    var line: ScheduleLine?
                    if let nearest, abs(
                        nearest.time.timeIntervalSince(arrival.arrival)
                    ) <= 15 * 60 {
                        downstream |= nearest.downstream
                        line = nearest.line
                    }
                    // The latest timetable time it could be: trains rarely run more than three
                    // minutes early, and half an hour or more is a gap, not a late train.
                    let scheduled = groups[index].timetable
                        .last { $0 <= arrival.arrival.addingTimeInterval(3 * 60) }
                        .flatMap { arrival.arrival.timeIntervalSince($0) < 30 * 60 ? $0 : nil }
                    return TrainTime(
                        time: arrival.arrival,
                        downstream: downstream,
                        isLive: true,
                        scheduled: scheduled,
                        line: line
                    )
                }
                .sorted { $0.time < $1.time }
                // Two signs can predict the same second; one row is enough.
                .reduce(into: [TrainTime]()) { kept, train in
                    if let last = kept.last, abs(
                        train.time.timeIntervalSince(last.time)
                    ) < 1 { return }
                    kept.append(train)
                }
            guard let firstLive = live.first else { continue }

            // The next live train is the latest scheduled one it could be: trains rarely
            // run more than three minutes early. On a frequent line a long delay looks
            // like the following train on time, which is why PATH's alerts count as well.
            if let scheduled = groups[index].timetable.last(
                where: { $0 <= firstLive.time.addingTimeInterval(3 * 60) }
            ) {
                let minutes = Int(firstLive.time.timeIntervalSince(scheduled) / 60)
                // Half an hour or more used to be left unmarked as "a break in service, not
                // a late train". To a rider it is the same thing, only worse: the train the
                // schedule promised has not come. So it gets the filled sign (2026-12-02).
                // It can be wrong where the schedule itself has a gap this long and the
                // live train is simply the next one, running more than three minutes early.
                if minutes >= BoardPlan.smallDelay {
                    groups[index].delayMinutes = minutes
                    groups[index].delay = BoardPlan.delayLevel(minutes: minutes)
                }
            }

            // Nothing leaves before the first live train, bar one that is running early.
            var scheduled = groups[index].trains.filter { $0.time > firstLive.time.addingTimeInterval(-1) }
            for train in live {
                let window = train.time.addingTimeInterval(-BoardPlan.latestMatch)...train.time.addingTimeInterval(BoardPlan.earliestMatch)
                if let match = scheduled.lastIndex(where: { window.contains($0.time) }) {
                    scheduled.remove(at: match)
                }
            }
            groups[index].trains = (live + scheduled).sorted { $0.time < $1.time }
        }
    }

    /// Puts PATH's open issues on the lines and the station they are about. Issues of a
    /// muted kind change nothing here. Muting delays also clears the signs worked out
    /// from live arrivals.
    ///
    /// PATH's alerts are free text with no field for where they apply, so the place is
    /// read from the wording, the same way the Issues tab sorts them (`IssueMatcher.place`):
    ///
    /// - a LINE issue names a line code ("JSQ-33") that runs from this station to a
    ///   destination shown, **or a station that line's trains call at after this one**
    ///   (the owner, 2026-12-11: single-tracking at Newport, seen from Journal Square,
    ///   is the 33rd line's warning): that line gets the sign (`IssueEffect.answer(from:to:)`: an issue that names a line and stops none of which is on the way from here to there is not this line's);
    /// - a STATION issue names this station ("Grove St"): the station gets the sign.
    ///   One issue can be both ("JSQ-33 trains bypassing Grove St"). A station named
    ///   only as a direction ("JSQ-bound track") is not named at all;
    /// - an issue that names no line and no station is taken to be about all of PATH,
    ///   this station included;
    /// - an issue that only names other lines, or stations none of this station's
    ///   trains shown call at, is not shown here.
    ///
    /// How heavy the sign is comes from the words (`Issue.severity`).
    mutating func apply(issues: [Issue], muted: Set<IssueKind>) {
        if muted.contains(.delay) {
            for index in groups.indices {
                groups[index].delay = .none
            }
        }
        for issue in issues where issue.isActive && !issue.detected && !issue.isSilenced(
            by: muted
        ) {
            let weight = issue.severity
            // One reading of the issue for every surface (`IssueEffect`).
            let effect = IssueEffect(issue)
            for index in groups.indices {
                let answer = effect.answer(from: station, to: groups[index].target)
                // The station you leave from being closed is the station's sign, below,
                // not every line's, unless PATH names the line with it.
                guard answer != .nothing, !(
                    answer == .originClosed && effect.lines.isEmpty
                ) else { continue }
                groups[index].delay = max(groups[index].delay, weight)
                // Only a sentence that reports the suspension itself takes the times away.
                if answer == .lineSuspended { groups[index].isSuspended = true }
            }
            if effect.stops.contains(station) || (effect.stops.isEmpty && effect.lines.isEmpty) {
                stationSign = max(stationSign, weight)
            }
        }
    }

    /// The board at `date`. `stale` is for a moment so long after the plan was made that a
    /// count of minutes can no longer be trusted: the trains are written as clock times,
    /// which stay true however late they are read.
    func board(at date: Date, stale: Bool = false, estimate: Bool = false) -> Board {
        var board = freshBoard(at: date)
        if dayIsUnsure { board.stationSign = max(board.stationSign, .minor) }
        board.isEstimate = liveMissing || estimate || stale
        if stale {
            for index in board.rows.indices { board.rows[index].minutesFrom = nil }
        }
        return board
    }

    private func freshBoard(at date: Date) -> Board {
        let visibleFrom = date.addingTimeInterval(-BoardPlan.grace)
        let upcoming = groups
            .map { group -> Group in
                var copy = group
                let trains = group.trains.filter { $0.time > visibleFrom }
                // "Skip the next train" means the next one still to leave, not one that has
                // just gone. The last train of the night still shows: nothing follows it.
                let ahead = trains.filter { $0.time >= date }
                copy.trains = style.skipNext && ahead.count > 1 ? Array(ahead.dropFirst()) : trains
                return copy
            }
            .filter { !$0.trains.isEmpty }

        guard let first = upcoming.first else {
            return Board(
                station: station,
                rows: [],
                perLine: style.timesPerLine,
                stationSign: stationSign
            )
        }

        func row(
            _ group: Group,
            label: String? = nil,
            delay: DelayLevel? = nil,
            count: Int
        ) -> BoardRow {
            BoardRow(
                label: label ?? group.target.lineLabel,
                target: group.target,
                delay: delay ?? group.sign,
                times: group.trains.prefix(count).map(\.time),
                arrival: arrival(in: group),
                timeFormat: style.timeFormat,
                showsPeriod: style.showsPeriod,
                periodOnEvery: style.periodOnEvery,
                compress: style.compress,
                minutesFrom: style.showsMinutes ? date : nil,
                waitFormat: style.waitFormat,
                ride: ride(in: group),
                status: group.status
            )
        }

        // One line asked for: the first line with a train coming, alone. It runs on over
        // the other rows up to the number of trains set, or stays on one row.
        if style.lineCount == 1 {
            if style.fillsRoom {
                return Board(
                    station: station,
                    rows: [row(first, count: Board.mostPerLine * WidgetStyle.mostLines)],
                    perLine: style.timesPerLine,
                    stationSign: stationSign,
                    fillRows: style.fillRows,
                    fillCap: style.fillCap
                )
            }
            return Board(
                station: station,
                rows: [row(first, count: Board.mostPerLine)],
                perLine: style.timesPerLine,
                stationSign: stationSign,
                singleLine: true
            )
        }

        if upcoming.count >= 2 {
            let second = upcoming[1]
            let a = Array(first.trains.prefix(style.timesPerLine))
            let b = Array(second.trains.prefix(style.timesPerLine))
            // The same trains serve both destinations (for example Journal Square via Hoboken
            // late at night): list them once across both lines, named for both, as in "JSQ+HOB".
            let sameTrains = a.map(\.time) == b.map(\.time)
                && a.allSatisfy { $0.serves(second.target) }
                && b.allSatisfy { $0.serves(first.target) }
            if sameTrains {
                let both = row(
                    first,
                    label: "\(first.target.lineLabel)+\(second.target.lineLabel)",
                    delay: max(first.sign, second.sign),
                    count: Board.mostPerLine * 2
                )
                return Board(
                    station: station,
                    rows: [both],
                    perLine: style.timesPerLine,
                    stationSign: stationSign,
                    singleLine: !style.fillsRoom
                )
            }
            // A station with fewer lines than were asked for: the first line carries on
            // over the rows the missing ones would have had, while "Fill the room" is on.
            let shown = upcoming.prefix(style.lineCount).enumerated().map { index, group in
                row(
                    group,
                    count: index == 0 ? Board.mostPerLine * WidgetStyle.mostLines : Board.mostPerLine
                )
            }
            return Board(
                station: station,
                rows: shown,
                perLine: style.timesPerLine,
                stationSign: stationSign,
                singleLine: !style.fillsRoom,
                fillRows: style.lineCount,
                lineCap: style.maxTimes >= Board.mostPerLine ? nil : max(style.maxTimes, 1)
            )
        }

        // The station has one line with a train coming and more were asked for: it runs
        // on over the rows asked for with as many as fit, or stays on its row.
        return Board(
            station: station,
            rows: [row(first, count: Board.mostPerLine * WidgetStyle.mostLines)],
            perLine: style.timesPerLine,
            stationSign: stationSign,
            singleLine: !style.fillsRoom,
            fillRows: style.lineCount
        )
    }

    private func arrival(in group: Group) -> Date? {
        // Minutes count down to leaving, so an arrival time has no place beside them.
        guard style.showArrival, !style.showsMinutes, let train = group.trains.first else { return nil }
        return schedule.arrival(of: train, from: station, to: group.target)
    }

    /// Minutes the group's first train takes to the end of its line, when the look shows it.
    private func ride(in group: Group) -> Int? {
        guard style.showsRide, let train = group.trains.first,
              let arrival = schedule.arrival(
                  of: train,
                  from: station,
                  to: group.target
              ) else { return nil }
        return max(0, Int((arrival.timeIntervalSince(train.time) / 60).rounded()))
    }

    /// Moments at which the board changes: now, then one minute after each departure.
    func refreshDates(
        from now: Date,
        horizon: TimeInterval = 2 * 60 * 60,
        maxCount: Int = 200
    ) -> [Date] {
        var moments = Set<Date>()
        for group in groups {
            for train in group.trains {
                let moment = train.time.addingTimeInterval(BoardPlan.grace)
                if moment > now && moment <= now.addingTimeInterval(horizon) {
                    moments.insert(moment)
                }
            }
        }
        return [now] + moments.sorted().prefix(maxCount)
    }
}
