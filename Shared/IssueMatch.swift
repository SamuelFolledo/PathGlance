import Foundation

/// Where an issue applies, read out of PATH's own wording. PATH writes alerts as free
/// text, so this only knows what the text names: a station by its name or short form,
/// a line by its code ("JSQ-33").
struct IssuePlace: Equatable, Sendable {
    var stations: Set<Station> = []
    /// Line codes, as in `PathLines.stations`.
    var lines: Set<String> = []
}

/// Why an issue is shown to someone looking at trains from one station to another.
enum IssueRelevance: Equatable, Sendable {
    /// It names the station they are at.
    case station
    /// It names a line that runs from their station to the destination on screen.
    case line
}

enum IssueMatcher {
    /// What PATH calls each station in its alerts, lowercased. Whole words only.
    static let names: [Station: [String]] = [
        .newark: ["newark", "nwk"],
        .harrison: ["harrison", "har"],
        .journalSquare: ["journal square", "journal sq", "jsq"],
        .groveStreet: ["grove street", "grove st", "grove"],
        .exchangePlace: ["exchange place", "exchange pl", "ex pl", "expl"],
        .worldTradeCenter: ["world trade center", "wtc"],
        .newport: ["newport", "nwpt"],
        .hoboken: ["hoboken", "hob"],
        .christopherStreet: ["christopher street", "christopher st", "christopher"],
        .ninthStreet: ["9th street", "9th st", "9 st", "ninth street"],
        .fourteenthStreet: ["14th street", "14th st", "14 st"],
        .twentyThirdStreet: ["23rd street", "23rd st", "23 st"],
        .thirtyThirdStreet: ["33rd street", "33rd st", "33 st"],
    ]

    /// The stations and lines an issue names. A delay the app noticed itself carries its
    /// station and destination in its id.
    static func place(of issue: Issue) -> IssuePlace {
        if issue.detected {
            let parts = issue.id.split(separator: "-")
            guard parts.count >= 3, let origin = Station(rawValue: String(parts[1])), let target = Station(rawValue: String(parts[2])) else {
                return IssuePlace()
            }
            return IssuePlace(stations: [origin], lines: Set(lines(from: origin, to: target)))
        }
        let text = ([issue.title] + issue.updates.flatMap { [$0.subject, $0.message] }).joined(
            separator: " "
        )
        return place(in: text, affectedLines: issue.affectedLines)
    }

    /// `affectedLines` are the lines PATH reports as delayed or suspended. When there are
    /// any, they are the lines; a line only mentioned as "running normally" is left out.
    static func place(in text: String, affectedLines: [String] = []) -> IssuePlace {
        var place = IssuePlace()
        var rest = text.uppercased()
        for code in PathLines.stations.keys.sorted() where rest.contains(code) {
            place.lines.insert(code)
            // "JSQ-33" must not also count as the stations Journal Square and 33rd Street.
            rest = rest.replacingOccurrences(of: code, with: " ")
        }
        if !affectedLines.isEmpty { place.lines = Set(affectedLines) }
        let lowered = withoutDirections(withoutAsides(rest.lowercased()))
        for (station, names) in names {
            for name in names where containsWord(name, in: lowered) {
                place.stations.insert(station)
                break
            }
        }
        return place
    }

    /// `text`, lowercased, with every station that is only named as a direction taken
    /// out: a station followed by "bound", with a hyphen, a dash, a space or nothing
    /// between ("JSQ-bound track", "33 St-bound track", "WTC bound", "Newark–bound").
    /// "All service at Newport runs from JSQ-bound track" is about Newport; Journal
    /// Square is only where that track leads. Until 2026-12-11 such a station was read
    /// as a place the issue was at: PATH's Newport single-tracking alert hung on Journal
    /// Square as well, and raised a banner and a sign there.
    static func withoutDirections(_ lowered: String) -> String {
        let all = names.values.flatMap { $0 }.sorted { $0.count > $1.count }.map(
            NSRegularExpression.escapedPattern(for:)
        )
        let pattern = "(?<![a-z0-9])(" + all.joined(
            separator: "|"
        ) + ")\\s*[-\u{2010}-\u{2015}]?\\s*bound\\b"
        return lowered.replacingOccurrences(of: pattern, with: " ", options: .regularExpression)
    }

    /// `text`, lowercased, without the parts of PATH's alerts that name stations which
    /// are not where the issue is (read from PATH's real alerts, 2026-12-11):
    /// - "via HOB": the way a service runs ("JSQ-33 via HOB delayed");
    /// - "(trains to 33 St and World Trade Center)": which trains an elevator serves;
    /// - from "cross honoring", "NJT", "NJ Transit", "HBLR", "alternate travel" or
    ///   "please use" to the end of the sentence: where another carrier takes PATH's
    ///   fares, and the stations PATH sends riders to instead.
    static func withoutAsides(_ lowered: String) -> String {
        let any = names.values.flatMap { $0 }.sorted { $0.count > $1.count }.map(NSRegularExpression.escapedPattern(for:)).joined(separator: "|")
        var text = lowered.replacingOccurrences(
            of: "\\bvia\\s+(" + any + ")(?![a-z0-9])",
            with: " ",
            options: .regularExpression
        )
        text = text.replacingOccurrences(
            of: "\\(trains to [^)]*\\)",
            with: " ",
            options: .regularExpression
        )
        return text.replacingOccurrences(
            of: "\\b(cross[- ]?honou?r|njt\\b|nj transit|hblr|alternate travel|please use)[^\n]*?(\\. |\n|$)",
            with: ". ",
            options: .regularExpression
        )
    }

    /// The stops a train from `origin` to `target` calls at after `origin`, `target`
    /// included, on any line that runs between the two: where an issue further down the
    /// line is. Journal Square to 33rd Street: Grove Street, Newport, (Hoboken, where
    /// the night service calls), Christopher Street … 33rd Street. Journal Square to
    /// World Trade Center: Grove Street, Exchange Place, World Trade Center, and not
    /// Newport.
    static func stops(from origin: Station, to target: Station) -> Set<Station> {
        var stops = Set<Station>()
        for code in lines(from: origin, to: target) {
            guard let line = PathLines.stations[code], let from = line.firstIndex(of: origin), let to = line.firstIndex(of: target), from != to else { continue }
            stops.formUnion(from < to ? line[(from + 1)...to] : line[to..<from])
        }
        return stops
    }

    /// The lines that run from `origin` to `target`.
    static func lines(from origin: Station, to target: Station) -> [String] {
        PathLines.stations.keys.sorted().filter { code in
            guard let stations = PathLines.stations[code] else { return false }
            return stations.contains(origin) && stations.contains(target)
        }
    }

    /// The lines one train from `origin` to `target` may be running on: its own, when
    /// the schedule recorded it (`ScheduleLine`) and that line has both stops; every
    /// line that runs between the two when it did not.
    static func lines(
        from origin: Station,
        to target: Station,
        of line: ScheduleLine?
    ) -> [String] {
        let all = lines(from: origin, to: target)
        guard let line, all.contains(line.code) else { return all }
        return [line.code]
    }

    /// Whether an issue matters to someone at `station` looking at trains to `target`.
    /// `nil` when the text names neither: the issue stays on the Issues tab only.
    static func relevance(of issue: Issue, station: Station, target: Station?) -> IssueRelevance? {
        let effect = IssueEffect(issue)
        if effect.stops.contains(station), !issue.detected { return .station }
        if let target, effect.answer(from: station, to: target) != .nothing { return .line }
        return nil
    }

    /// The same for someone at `station` who is not looking at one line: the station's
    /// own issues first, then any line from it to one of `targets`.
    static func relevance(
        of issue: Issue,
        station: Station,
        targets: [Station]
    ) -> IssueRelevance? {
        if relevance(of: issue, station: station, target: nil) == .station { return .station }
        return targets.contains { relevance(
            of: issue,
            station: station,
            target: $0
        ) == .line } ? .line : nil
    }

    private static func containsWord(_ word: String, in text: String) -> Bool {
        var start = text.startIndex
        while let range = text.range(of: word, range: start..<text.endIndex) {
            let before = range.lowerBound == text.startIndex ? nil : text[text.index(
                before: range.lowerBound
            )]
            let after = range.upperBound == text.endIndex ? nil : text[range.upperBound]
            let isWordChar: (Character?) -> Bool = { $0.map { $0.isLetter || $0.isNumber } ?? false }
            if !isWordChar(before), !isWordChar(after) { return true }
            start = range.upperBound
        }
        return false
    }
}
