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

/// What the round widget puts in its circle.
enum RoundContent: String, CaseIterable, Identifiable, Codable, Sendable {
    /// The line and the minutes until its next train.
    case minutes
    /// The line and when its next train leaves.
    case clock
    /// The line and the minutes until its next two trains.
    case nextTwo
    /// Two lines, the minutes until each one's next train.
    case twoLines
    /// When the next train leaves and when it reaches the end of its line.
    case arrival
    /// The wait as large as it goes, the line under it.
    case bigNumber
    /// The line's name and its next train on one row: "33rd · 4m".
    case badge
    /// Only when the next train reaches the end of its line: "→9:42".
    case thereBy

    var id: String { rawValue }

    /// Reads what an older build saved: its countdown ring and its "Wait and time" are now "Minutes".
    init(from decoder: Decoder) throws {
        self = RoundContent(rawValue: try decoder.singleValueContainer().decode(String.self)) ?? .minutes
    }
}

/// Everything about how the round widget looks: what a round preset holds.
struct RoundLook: Hashable, Codable, Sendable {
    var content: RoundContent = .minutes
    var font: WidgetFontStyle = .standard
    /// Follows the line's second train: for a walk too long to catch the next one.
    var skipNext = false
    /// AM or PM with a clock time.
    var showsPeriod = false
    /// Minutes until the train instead of when it leaves. Every preset but "Clock time"
    /// starts with it on; turned off, any of them writes clock times.
    var showsMinutes = true
    /// The station the trains leave from, small above the number. Two lines has no room for it.
    var showsFrom = true
    /// Units with a wait: "4 min". Off, the number stands alone.
    var showsUnit = true
    /// "min" or "m", while `showsUnit` is on.
    var unitStyle: WaitUnits = .long
    /// "→22m" under a single wait: how long the train takes to its last stop.
    var showsRide = false
    /// One train or two in the circle. `nil` is what the face starts with: two for
    /// "Next two", one for the rest.
    var maxTrains: Int?
    /// The text's size. The circle is small, so every size still shrinks to fit.
    var density: WidgetDensity = .regular
    /// Take the font, or the size, from the Rectangle widget instead of this look's own.
    var usesRectangleFont = false
    var usesRectangleSize = false
    /// Font style: the station and the line's name drawn bold. On is how it has always looked.
    var boldStations = true
    /// Font style: the time or the wait drawn bold instead of semibold.
    var boldTimes = false
    /// The dim circle iOS draws behind the widget. Off, the text stands on the wallpaper
    /// and is a little larger. An exploration (2026-12-02): the default and the name
    /// await the owner.
    var showsCircle = true

    enum CodingKeys: String, CodingKey {
        case content, font, skipNext, showsPeriod, showsMinutes, showsFrom, showsUnit
        case unitStyle, showsRide, maxTrains, density, usesRectangleFont, usesRectangleSize
        case boldStations, boldTimes, showsCircle
    }

    var fontStyleSummary: String { FontEmphasis.summary(stations: boldStations, times: boldTimes) }

    /// The weight of a station or line name, and of the large time or wait.
    var nameWeight: Font.Weight { boldStations ? WidgetFontStyle.nameWeight : .medium }
    var valueWeight: Font.Weight { boldTimes ? .bold : .semibold }

    /// The most trains any circle holds.
    static let mostTrains = 2

    /// What `showsFrom` is for a look saved before the option existed.
    static func fromDefault(_ content: RoundContent) -> Bool {
        switch content {
        case .twoLines, .bigNumber, .badge, .thereBy: return false
        case .minutes, .clock, .nextTwo, .arrival: return true
        }
    }

    /// What `maxTrains` is for a look saved before the option existed.
    static func trainsDefault(_ content: RoundContent) -> Int { content == .nextTwo ? 2 : 1 }

    /// Whether the circle has anywhere to put the "From" station.
    var canShowFrom: Bool { content != .twoLines }

    /// Whether the number of trains can be chosen. "Two lines" gives each line one train,
    /// and "Arrival" follows one train to the end of its line.
    var canChooseTrains: Bool { content != .twoLines && content != .arrival && content != .badge && content != .thereBy }

    /// How many trains the circle names: one or two.
    var trainCount: Int { canChooseTrains ? min(max(maxTrains ?? RoundLook.trainsDefault(content), 1), RoundLook.mostTrains) : 1 }

    /// `trainCount` for the stepper. Setting it back to what the face starts with leaves
    /// the look as built, so the preset does not read as edited.
    var trains: Int {
        get { trainCount }
        set { maxTrains = newValue == RoundLook.trainsDefault(content) ? nil : newValue }
    }

    /// Whether `showsPeriod` changes anything: every face that writes clock times has
    /// room for AM or PM except "Two lines".
    var canShowPeriod: Bool { !countsMinutes && content != .twoLines && content != .badge }

    /// Whether the look can count minutes. "Arrival" ends in a clock time, and a face never
    /// mixes a wait with a clock time, so it always writes when the train leaves.
    var canShowMinutes: Bool { content != .arrival && content != .thereBy }

    /// Whether the face counts minutes.
    var countsMinutes: Bool { showsMinutes && canShowMinutes }

    /// Whether `showsUnit` changes anything: every face that counts minutes can say so.
    var hasUnit: Bool { countsMinutes }

    /// Whether the unit can be written long. Beside a line's name there is room for "m" only.
    var canChooseUnitStyle: Bool { hasUnit && content != .twoLines && content != .badge }

    /// Whether the ride time has a row to itself: under a single wait, with the station hidden.
    var canShowRide: Bool {
        countsMinutes && trainCount == 1 && (content == .minutes || content == .clock || content == .nextTwo) && !(showsFrom && canShowFrom)
    }

    /// How a wait is written on this face.
    var waitFormat: WaitFormat { WaitFormat(shows: showsUnit, units: content == .twoLines || content == .badge ? .short : unitStyle) }

    /// Whether the face is rows of a line's name beside its train, with nothing else.
    var isPairs: Bool { content == .twoLines || content == .badge }

    /// Whether the face ends in when the train reaches its last stop.
    var showsArrival: Bool { content == .arrival || content == .thereBy }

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

    /// How much larger the text is drawn without the circle behind it: its corners are free.
    static let bareScale: CGFloat = 1.1

    /// What the board is built with for this look.
    var boardStyle: WidgetStyle {
        var style = WidgetStyle()
        style.skipNext = skipNext
        style.showArrival = showsArrival
        style.showsRide = showsRide && canShowRide
        return style
    }
}

extension RoundLook {
    /// A look saved before an option existed still reads, with that option at its default.
    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        self.init()
        content = try values.decodeIfPresent(RoundContent.self, forKey: .content) ?? content
        font = try values.decodeIfPresent(WidgetFontStyle.self, forKey: .font) ?? font
        skipNext = try values.decodeIfPresent(Bool.self, forKey: .skipNext) ?? skipNext
        showsPeriod = try values.decodeIfPresent(Bool.self, forKey: .showsPeriod) ?? showsPeriod
        // Saved before the option existed: only "Clock time" wrote clock times.
        showsMinutes = try values.decodeIfPresent(Bool.self, forKey: .showsMinutes) ?? (content != .clock)
        showsFrom = try values.decodeIfPresent(Bool.self, forKey: .showsFrom) ?? RoundLook.fromDefault(content)
        // Saved before the option existed: "Big number" had no "min".
        showsUnit = try values.decodeIfPresent(Bool.self, forKey: .showsUnit) ?? (content != .bigNumber)
        unitStyle = try values.decodeIfPresent(WaitUnits.self, forKey: .unitStyle) ?? unitStyle
        showsRide = try values.decodeIfPresent(Bool.self, forKey: .showsRide) ?? showsRide
        maxTrains = try values.decodeIfPresent(Int.self, forKey: .maxTrains)
        density = try values.decodeIfPresent(WidgetDensity.self, forKey: .density) ?? density
        usesRectangleFont = try values.decodeIfPresent(Bool.self, forKey: .usesRectangleFont) ?? usesRectangleFont
        usesRectangleSize = try values.decodeIfPresent(Bool.self, forKey: .usesRectangleSize) ?? usesRectangleSize
        boldStations = try values.decodeIfPresent(Bool.self, forKey: .boldStations) ?? boldStations
        boldTimes = try values.decodeIfPresent(Bool.self, forKey: .boldTimes) ?? boldTimes
        showsCircle = try values.decodeIfPresent(Bool.self, forKey: .showsCircle) ?? showsCircle
    }
}

/// A named look for the round widget.
struct RoundPreset: Identifiable, Hashable, Sendable {
    let id: String
    let name: String
    let detail: String
    let look: RoundLook

    static let builtIn: [RoundPreset] = [
        RoundPreset(id: "minutes", name: "Minutes", detail: "Minutes until the next train",
                    look: RoundLook(content: .minutes, font: .standard)),
        RoundPreset(id: "clock", name: "Clock time", detail: "When the next train leaves",
                    look: RoundLook(content: .clock, font: .standard, showsMinutes: false)),
        RoundPreset(id: "nexttwo", name: "Next two", detail: "This train and the one after",
                    look: RoundLook(content: .nextTwo, font: .rounded)),
        RoundPreset(id: "twolines", name: "Two lines", detail: "Minutes for two lines",
                    look: RoundLook(content: .twoLines, font: .condensed, showsFrom: false)),
        RoundPreset(id: "arrival", name: "Arrival", detail: "When the next train leaves and arrives",
                    look: RoundLook(content: .arrival, font: .standard, showsMinutes: false)),
        RoundPreset(id: "bignumber", name: "Big number", detail: "The wait as large as it goes",
                    look: RoundLook(content: .bigNumber, font: .standard, showsFrom: false)),
        RoundPreset(id: "badge", name: "Badge", detail: "The line and its wait on one row",
                    look: RoundLook(content: .badge, font: .standard, showsFrom: false)),
        RoundPreset(id: "thereby", name: "There by", detail: "Only when the next train arrives",
                    look: RoundLook(content: .thereBy, font: .standard, showsMinutes: false, showsFrom: false)),
        RoundPreset(id: "bare", name: "Bare", detail: "Minutes, with no circle behind them",
                    look: RoundLook(content: .minutes, font: .standard, showsCircle: false)),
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

    /// The line's name with its delay mark: "33rd?".
    var label = ""
    /// The large text: "4", "Now", "9:20", "4, 14" or "1h 5m".
    var value = ""
    /// What the value is counted in or read with: "min", "m", "PM"; for "Arrival", "→9:42".
    var unit = ""
    /// The unit drawn smaller on the same line as the number, when nothing under it is free.
    var suffix = ""
    var pairs: [Pair] = []
    /// What stands between a pair's name and its train: a space, or " · " on "Badge".
    var pairSeparator = " "
    /// The station the trains leave from ("JSQ"), when the look shows it; empty otherwise.
    var from = ""
    /// The small text above the large one, and the small text under it.
    var top = ""
    var bottom = ""
    /// An open PATH issue that names none of the lines shown, or a holiday whose schedule
    /// is a guess: the small triangle the Rectangle shows in its top row.
    var hasAlert = false

    /// Written before a wait that is the schedule's alone although live times were wanted.
    static let estimateMark = "~"
    static let alertSymbol = "exclamationmark.triangle.fill"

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
    static func make(board: Board, look: RoundLook, line: Station?, now: Date) -> RoundFace? {
        let rows = board.rows.filter { !$0.times.isEmpty }
        guard let row = rows.first(where: { $0.target == line }) ?? rows.first, let next = row.times.first else { return nil }
        var face = RoundFace(label: row.label + row.delay.marker)
        face.hasAlert = board.hasAlert
        if look.showsFrom, look.canShowFrom { face.from = board.station.lineLabel }
        let format = look.waitFormat
        let showsPeriod = look.canShowPeriod && look.showsPeriod
        // "~4": a wait worked out from the schedule alone, when live times were wanted.
        let estimate = board.isEstimate || row.status == .noLive ? RoundFace.estimateMark : ""
        if row.status == .suspended {
            // The line's name stays where the look puts it; the word takes the number's place.
            face.value = LineStatus.suspendedText
            if look.isPairs {
                face.pairs = [Pair(label: face.label, value: "Susp.")]
                if look.content == .badge {
                    face.top = face.from
                    face.pairSeparator = " · "
                }
            } else if face.from.isEmpty {
                face.top = face.label
            } else {
                face.top = face.from
                face.bottom = face.label
            }
            return face
        }

        switch look.content {
        case .twoLines:
            // The followed line first, then the board's other line.
            let ordered = [row] + rows.filter { $0.target != row.target }
            face.pairs = ordered.prefix(2).compactMap { row in
                row.times.first.map { time in
                    let waited = wait(time, now: now, format: format)
                    let value = look.countsMinutes ? (waited.isMinutes ? estimate : "") + waited.value + (waited.isMinutes ? format.minuteSuffix : "") : CompactTimes.clock(time)
                    return Pair(label: row.label + row.delay.marker, value: value)
                }
            }
        case .badge:
            // One row: the line, a dot, its next train. A wait and a clock time never share it.
            let waited = wait(next, now: now, format: format)
            let value = look.countsMinutes ? (waited.isMinutes ? estimate : "") + waited.value + (waited.isMinutes ? format.minuteSuffix : "") : CompactTimes.clock(next)
            face.pairs = [Pair(label: face.label, value: value)]
            face.pairSeparator = " · "
        case .thereBy:
            // Only the arrival, which is a clock time; with none known, when the train leaves.
            face.value = row.arrival.map { "→" + CompactTimes.clock($0) } ?? CompactTimes.clock(next)
            if showsPeriod { face.unit = period(row.arrival ?? next) }
        case .arrival:
            // Two clock times: a wait is never mixed with a clock time.
            face.value = CompactTimes.clock(next)
            if let arrival = row.arrival {
                face.unit = "→" + CompactTimes.clock(arrival) + (showsPeriod ? " " + period(arrival) : "")
                // Leaving before noon and arriving after it: each time says its own.
                if showsPeriod, period(arrival) != period(next) { face.suffix = period(next) }
            } else if showsPeriod {
                face.suffix = period(next)
            }
        case .minutes, .clock, .nextTwo, .bigNumber:
            let trains = Array(row.times.prefix(look.trainCount))
            if look.countsMinutes {
                let first = wait(next, now: now, format: format)
                face.value = (first.isMinutes ? estimate : "") + first.value
                if first.isMinutes, trains.count > 1, case let second = wait(trains[1], now: now, format: format), second.isMinutes {
                    // The unit goes with the first wait, as on the other widgets; beside a
                    // second wait the circle only has room for the letter: "4m, 14".
                    face.value = "\(estimate)\(first.value)\(format == .bare ? "" : "m"), \(second.value)"
                } else if !first.isMinutes, trains.count > 1, next.timeIntervalSince(now) < 60,
                          case let second = wait(trains[1], now: now, format: format), second.isMinutes {
                    // A train leaving now does not push the one after it off the face:
                    // "Now, 14m". "Now" counts nothing, so the unit goes with the wait that
                    // does. (Until 2026-12-02 the circle said only "Now" here.)
                    face.value = "\(first.value), \(estimate)\(second.value)\(format == .bare ? "" : "m")"
                } else if first.isMinutes {
                    face.unit = format.minuteSuffix.trimmingCharacters(in: .whitespaces)
                }
            } else {
                // "9:20 :40": the hour once when both trains share it.
                face.value = trains.count > 1 ? CompactTimes.string(trains, format: .short) : CompactTimes.clock(next)
                if showsPeriod, let last = trains.last { face.unit = period(last) }
            }
        }

        // Where each piece goes. With the station shown it takes the top and the line
        // moves under the number, so the unit sits beside the number instead.
        let ride = look.canShowRide && look.showsRide ? row.ride.map { "→" + CompactTimes.duration($0, format: format == .bare ? .bare : .short) } : nil
        if look.content == .twoLines {
            // Nothing but the pairs.
        } else if look.content == .badge {
            // The station, if shown, small above the row.
            face.top = face.from
        } else if look.showsArrival {
            face.top = face.from.isEmpty ? face.label : "\(face.from)→\(face.label)"
            face.bottom = face.unit
        } else if !face.from.isEmpty {
            face.top = face.from
            face.bottom = face.label
            face.suffix = face.unit
        } else if look.content == .bigNumber {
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

    /// For VoiceOver: "33rd, 4 min", or "From JSQ, 33rd, 4 min".
    var spokenText: String {
        if !pairs.isEmpty { return ((from.isEmpty ? [] : ["From \(from)"]) + pairs.map { "\($0.label) \($0.value)" }).joined(separator: ", ") }
        if value.hasPrefix("→") { return [top, "arrives \(value.dropFirst())", bottom].filter { !$0.isEmpty }.joined(separator: " ") }
        let unit = suffix.isEmpty ? self.unit : suffix
        let said = [value, unit == "m" ? "min" : unit].filter { !$0.isEmpty }.joined(separator: " ") + (hasAlert ? ", there is a PATH issue or an unconfirmed holiday schedule" : "")
        let ride = bottom.hasPrefix("→") && bottom != self.unit ? ["\(bottom.dropFirst()) to the last stop"] : []
        return ((from.isEmpty ? [] : ["From \(from)"]) + [label, said] + ride).joined(separator: ", ")
    }

    /// Every piece of text on the face, in reading order, for showing what a change did.
    var parts: [String] {
        pairs.isEmpty ? [top, valueText, bottom].filter { !$0.isEmpty } : ([top].filter { !$0.isEmpty } + pairs.map { "\($0.label)\(pairSeparator)\($0.value)" })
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
        look.font.font(size: size * look.textScale * (look.showsCircle ? 1 : RoundLook.bareScale), weight: weight)
    }

    var body: some View {
        Group {
            if let face {
                switch look.content {
                case .twoLines: twoLines(face)
                case .badge: badge(face)
                case .minutes, .clock, .nextTwo, .arrival, .bigNumber, .thereBy: stacked(face)
                }
            } else {
                Text(emptyText)
                    .font(font(11))
                    .multilineTextAlignment(.center)
            }
        }
        .lineLimit(1)
        .minimumScaleFactor(0.5)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        // The Rectangle's warning triangle, as small as it reads, at the top of the circle.
        .overlay(alignment: .top) {
            if face?.hasAlert == true {
                Image(systemName: RoundFace.alertSymbol)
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
            }
            Text("\(Text(face.value).font(font(valueSize(face), look.valueWeight)))\(Text(face.suffix.isEmpty ? "" : (face.suffix == "m" ? face.suffix : " \(face.suffix)")).font(font(10, look.boldTimes ? .semibold : .medium)))")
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
            }
        }
        .padding(.horizontal, 7)
    }

    /// "33rd · 4m" on one row, as large as the circle's middle allows.
    private func badge(_ face: RoundFace) -> some View {
        VStack(spacing: 0) {
            if !face.top.isEmpty {
                Text(face.top)
                    .font(font(10, look.nameWeight))
                    .foregroundStyle(tint.top.map(AnyShapeStyle.init) ?? AnyShapeStyle(.primary))
            }
            ForEach(face.pairs, id: \.self) { pair in
                Text("\(Text(pair.label).font(font(15, look.nameWeight)))\(Text("\(face.pairSeparator)\(pair.value)").font(font(15, look.valueWeight)))")
                    .lineLimit(1)
                    .minimumScaleFactor(0.4)
            }
        }
        .foregroundStyle(tint.value.map(AnyShapeStyle.init) ?? AnyShapeStyle(.primary))
        // The widest row of the circle is its middle; keep clear of the edge.
        .padding(.horizontal, 5)
    }

    private func twoLines(_ face: RoundFace) -> some View {
        VStack(spacing: 0) {
            ForEach(face.pairs, id: \.self) { pair in
                Text("\(Text(pair.label).font(font(13, look.nameWeight)))\(Text(" \(pair.value)").font(font(13, look.boldTimes ? .bold : .medium)))")
            }
        }
        .foregroundStyle(tint.value.map(AnyShapeStyle.init) ?? AnyShapeStyle(.primary))
        .padding(.horizontal, 7)
    }
}
