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
        case .inline: return "One line"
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
    /// The wait and the clock time together.
    case waitAndTime

    var id: String { rawValue }

    /// Reads what an older build saved: its countdown ring is now "Minutes".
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
    /// AM or PM under a clock time.
    var showsPeriod = false
    /// Minutes until the train instead of when it leaves. Every preset but "Clock time"
    /// starts with it on; turned off, any of them writes clock times.
    var showsMinutes = true
    /// The station the trains leave from, small above the number. Two lines has no room for it.
    var showsFrom = true

    enum CodingKeys: String, CodingKey {
        case content, font, skipNext, showsPeriod, showsMinutes, showsFrom
    }

    /// What `showsFrom` is for a look saved before the option existed.
    static func fromDefault(_ content: RoundContent) -> Bool {
        switch content {
        case .twoLines, .bigNumber, .waitAndTime: return false
        case .minutes, .clock, .nextTwo, .arrival: return true
        }
    }

    /// Whether the circle has anywhere to put the "From" station.
    var canShowFrom: Bool { content != .twoLines }

    /// Whether `showsPeriod` changes anything: only the one large clock time has room
    /// for an AM or PM under it, and only while the "From" station is not taking the room.
    var hasClock: Bool { !showsMinutes && !showsFrom && (content == .clock || content == .minutes) }

    /// What the board is built with for this look.
    var boardStyle: WidgetStyle {
        var style = WidgetStyle()
        style.skipNext = skipNext
        style.showArrival = content == .arrival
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
        RoundPreset(id: "waitandtime", name: "Wait and time", detail: "The wait and the clock time together",
                    look: RoundLook(content: .waitAndTime, font: .standard, showsFrom: false)),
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
    /// The large text: "4", "Now", "9:20" or "4, 14".
    var value = ""
    /// "min" under minutes, "PM" under a clock time set to show it; empty otherwise.
    var unit = ""
    var pairs: [Pair] = []
    /// The station the trains leave from ("JSQ"), when the look shows it; empty otherwise.
    var from = ""
    /// The small text above the large one, and the small text under it.
    var top = ""
    var bottom = ""

    /// Whole minutes until `time`. Zero once it is under a minute away.
    static func minutes(until time: Date, now: Date) -> Int {
        max(0, Int(time.timeIntervalSince(now) / 60))
    }

    /// "Now" under a minute, the minutes under an hour, then the clock time.
    private static func wait(_ time: Date, now: Date) -> (value: String, isMinutes: Bool) {
        let minutes = minutes(until: time, now: now)
        if time.timeIntervalSince(now) < 60 { return ("Now", false) }
        if minutes < 60 { return ("\(minutes)", true) }
        return (CompactTimes.clock(time), false)
    }

    /// The face for `content`, following `line` if the board has it and the board's first
    /// line otherwise. `nil` when the board has no trains.
    static func make(board: Board, look: RoundLook, line: Station?, now: Date) -> RoundFace? {
        // "Minutes" and "Clock time" are one layout; the option says which it writes.
        let content: RoundContent = look.content == .clock || look.content == .minutes ? (look.showsMinutes ? .minutes : .clock) : look.content
        return make(board: board, content: content, line: line, now: now, showsPeriod: look.hasClock && look.showsPeriod,
                    showsMinutes: look.showsMinutes, showsFrom: look.showsFrom && look.canShowFrom)
    }

    static func make(board: Board, content: RoundContent, line: Station?, now: Date, showsPeriod: Bool = false, showsMinutes: Bool = true,
                     showsFrom: Bool = false) -> RoundFace? {
        let rows = board.rows.filter { !$0.times.isEmpty }
        guard let row = rows.first(where: { $0.target == line }) ?? rows.first, let next = row.times.first else { return nil }
        var face = RoundFace(label: row.label + row.delay.marker)
        let first = wait(next, now: now)
        if showsFrom { face.from = board.station.lineLabel }
        switch content {
        case .minutes:
            face.value = first.value
            face.unit = first.isMinutes ? "min" : ""
        case .clock:
            face.value = CompactTimes.clock(next)
            if showsPeriod { face.unit = PathTime.calendar.component(.hour, from: next) < 12 ? "AM" : "PM" }
        case .bigNumber:
            face.value = showsMinutes ? first.value : CompactTimes.clock(next)
        case .arrival:
            face.value = showsMinutes ? first.value + (first.isMinutes ? " min" : "") : CompactTimes.clock(next)
            if let arrival = row.arrival { face.unit = "→" + CompactTimes.clock(arrival) }
        case .waitAndTime:
            // Always both: the wait large, the clock time under it.
            face.value = first.value + (first.isMinutes ? " min" : "")
            face.unit = first.value == CompactTimes.clock(next) ? "" : CompactTimes.clock(next)
        case .nextTwo where !showsMinutes:
            // "9:20 :40": the hour once when both trains share it.
            face.value = CompactTimes.string(Array(row.times.prefix(2)), format: .short)
        case .nextTwo:
            if first.isMinutes, row.times.count > 1, case let second = wait(row.times[1], now: now), second.isMinutes {
                face.value = "\(first.value), \(second.value)"
            } else {
                face.value = first.value
            }
            face.unit = first.isMinutes ? "min" : ""
        case .twoLines:
            // The followed line first, then the board's other line.
            let ordered = [row] + rows.filter { $0.target != row.target }
            face.pairs = ordered.prefix(2).compactMap { row in
                row.times.first.map { Pair(label: row.label + row.delay.marker, value: showsMinutes ? wait($0, now: now).value : CompactTimes.clock($0)) }
            }
        }
        // With the station shown it goes on top and the line moves under the number,
        // where "min" was. Where the bottom is already a time, the two share the top.
        if face.from.isEmpty {
            face.top = content == .bigNumber ? "" : face.label
            face.bottom = content == .bigNumber ? face.label : face.unit
        } else if content == .arrival || content == .waitAndTime {
            face.top = "\(face.from)→\(face.label)"
            face.bottom = face.unit
        } else {
            face.top = face.from
            face.bottom = face.label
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

    /// For VoiceOver: "33rd, 4 min", or "From JSQ, 33rd, 4 min".
    var spokenText: String {
        if !pairs.isEmpty { return pairs.map { "\($0.label) \($0.value)" }.joined(separator: ", ") }
        return ((from.isEmpty ? [] : ["From \(from)"]) + [label, [value, unit].filter { !$0.isEmpty }.joined(separator: " ")]).joined(separator: ", ")
    }
}

/// The whole round lock screen widget. The widget and the app's preview both draw this.
/// Line names are heavier than the numbers, as on the rectangle.
struct RoundWidgetView: View {
    let face: RoundFace?
    let look: RoundLook

    private func font(_ size: CGFloat, _ weight: Font.Weight = .medium) -> Font {
        look.font.font(size: size, weight: weight)
    }

    var body: some View {
        Group {
            if let face {
                switch look.content {
                case .twoLines: twoLines(face)
                case .minutes, .clock, .nextTwo, .arrival, .bigNumber, .waitAndTime: stacked(face)
                }
            } else {
                Text("No trains")
                    .font(font(11))
                    .multilineTextAlignment(.center)
            }
        }
        .lineLimit(1)
        .minimumScaleFactor(0.5)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(face?.spokenText ?? "No upcoming trains")
    }

    /// The large text's size: as big as its length allows, and bigger still when
    /// nothing sits above it.
    private func valueSize(_ face: RoundFace) -> CGFloat {
        let count = face.value.count
        if face.top.isEmpty { return count > 5 ? 16 : (count > 2 ? 24 : 38) }
        return count > 5 ? 14 : (count > 2 ? 18 : 26)
    }

    private func stacked(_ face: RoundFace) -> some View {
        VStack(spacing: -2) {
            if !face.top.isEmpty {
                Text(face.top)
                    .font(font(face.top.count > 5 ? 9 : 11, WidgetFontStyle.nameWeight))
            }
            Text(face.value)
                .font(font(valueSize(face), .semibold))
                .contentTransition(.numericText())
            if !face.bottom.isEmpty {
                // The line's name is heavy wherever it sits; "min" and times are not.
                Text(face.bottom)
                    .font(font(face.bottom == face.label ? 11 : 10, face.bottom == face.label ? WidgetFontStyle.nameWeight : .medium))
            }
        }
        .padding(.horizontal, 7)
    }

    private func twoLines(_ face: RoundFace) -> some View {
        VStack(spacing: 0) {
            ForEach(face.pairs, id: \.self) { pair in
                (Text(pair.label).font(font(13, WidgetFontStyle.nameWeight)) + Text(" \(pair.value)").font(font(13)))
            }
        }
        .padding(.horizontal, 7)
    }
}
