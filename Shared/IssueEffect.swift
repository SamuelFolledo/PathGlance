import Foundation

/// What one issue does, and where: read from the issue once, then asked by every
/// surface (the Trains tab's banners, tabs and rows, the stops sheet, the Issues tab's
/// stops, the widgets' signs). The one question is `answer(from:to:)`: "for a rider at
/// station S going to D, what does this issue mean?". The rule is written out for a
/// port in `docs/shared/rules-issues.md` ("What an issue does, and to whom").
///
/// PATH's alerts are free text, so every field is read from the wording
/// (`IssueMatcher.place`, `IssueWording`); none of it has been checked with PATH.
struct IssueEffect: Equatable, Sendable {
    /// What the issue does where it applies, the heaviest last.
    enum Kind: Int, Comparable, Sendable {
        /// Something to know that changes no train: an elevator, a notice, planned work.
        case information
        /// Trains run, late.
        case delayed
        /// A station is closed or trains are passing it without stopping.
        case closed
        /// A line is not running.
        case suspended

        static func < (lhs: Kind, rhs: Kind) -> Bool { lhs.rawValue < rhs.rawValue }
    }

    var kind: Kind
    /// The lines it is about: the ones PATH reports as delayed or suspended, else the
    /// ones it names.
    var lines: Set<String>
    /// The stations it is at. A station named only as a direction ("JSQ-bound") is not
    /// one; for "between X and Y" the two ends and every stop between them are.
    var stops: Set<Station>
    /// The stretch PATH gave as "between X and Y", when it did: its two ends.
    var stretch: [Station]
    /// The direction PATH gave ("33 St-bound"), when it gave exactly one. Recorded, and
    /// not used to leave a rider out: a blocked track slows both directions, and none of
    /// PATH's alerts read so far says otherwise.
    var toward: Station?

    /// The word a suspended line's stops carry.
    static let suspendedWord = LineStatus.suspendedText
    /// The word a closed or bypassed station carries.
    static let closedWord = "Closed"

    // MARK: Reading it

    init(kind: Kind, lines: Set<String> = [], stops: Set<Station> = [], stretch: [Station] = [], toward: Station? = nil) {
        self.kind = kind
        self.lines = lines
        self.stops = stops
        self.stretch = stretch
        self.toward = toward
    }

    /// What `issue` does and where.
    init(_ issue: Issue) {
        let place = IssueMatcher.place(of: issue)
        let latest = issue.updates.last.map { "\($0.subject). \($0.message)" } ?? issue.title
        let all = ([issue.title] + issue.updates.flatMap { [$0.subject, $0.message] }).joined(separator: " ")
        var stops = place.stations
        let stretch = issue.detected ? [] : IssueEffect.stretch(in: all)
        if stretch.count == 2 { stops.formUnion(IssueEffect.between(stretch[0], stretch[1], lines: place.lines)) }

        let kind: Kind
        if issue.kind == .suspension, !issue.affectedLines.isEmpty {
            // Only a sentence that reports the suspension of a line makes it one.
            kind = .suspended
        } else if !issue.detected, IssueWording.saysClosed(latest), !stops.isEmpty {
            kind = .closed
            // The stations the latest word names are the closed ones, when it names any.
            let now = IssueMatcher.place(in: latest).stations
            if !now.isEmpty { stops = now }
        } else if issue.detected || issue.kind == .delay || issue.kind == .suspension || IssueWording.saysDelayed(latest) {
            kind = .delayed
        } else {
            kind = .information
        }
        self.init(kind: kind, lines: place.lines, stops: stops, stretch: stretch, toward: issue.detected ? nil : IssueEffect.toward(in: all))
    }

    /// The two ends of "between X and Y" in `text`, in the order written; empty when the
    /// text has no such pair.
    static func stretch(in text: String) -> [Station] {
        let lowered = text.lowercased()
        let names = IssueMatcher.names.flatMap { station, names in names.map { (name: $0, station: station) } }.sorted { $0.name.count > $1.name.count }
        let any = names.map { NSRegularExpression.escapedPattern(for: $0.name) }.joined(separator: "|")
        guard let regex = try? NSRegularExpression(pattern: "\\bbetween\\s+(\(any))(?:\\s+station)?\\s+and\\s+(\(any))(?![a-z0-9])"),
              let match = regex.firstMatch(in: lowered, range: NSRange(lowered.startIndex..., in: lowered)),
              let first = Range(match.range(at: 1), in: lowered), let second = Range(match.range(at: 2), in: lowered),
              let from = names.first(where: { $0.name == lowered[first] })?.station,
              let to = names.first(where: { $0.name == lowered[second] })?.station, from != to else { return [] }
        return [from, to]
    }

    /// The one station `text` names as a direction ("33 St-bound"); `nil` for none or several.
    static func toward(in text: String) -> Station? {
        let lowered = text.lowercased()
        var found = Set<Station>()
        for (station, names) in IssueMatcher.names {
            for name in names {
                let pattern = "(?<![a-z0-9])" + NSRegularExpression.escapedPattern(for: name) + "\\s*[-\u{2010}-\u{2015}]?\\s*bound\\b"
                if lowered.range(of: pattern, options: .regularExpression) != nil { found.insert(station) }
            }
        }
        return found.count == 1 ? found.first : nil
    }

    /// `a`, `b` and every stop between them, on each of `lines` that has both (on every
    /// line that has both when `lines` is empty).
    static func between(_ a: Station, _ b: Station, lines: Set<String>) -> Set<Station> {
        var stops: Set<Station> = []
        for (code, line) in PathLines.stations where lines.isEmpty || lines.contains(code) {
            guard let i = line.firstIndex(of: a), let j = line.firstIndex(of: b) else { continue }
            stops.formUnion(line[min(i, j)...max(i, j)])
        }
        return stops.isEmpty ? [a, b] : stops
    }

    // MARK: Asking it

    /// What an issue means to a rider, the heaviest last.
    enum Answer: Int, Comparable, Sendable {
        /// Nothing for this rider.
        case nothing
        /// Something to know on their line or at their station; no train changes.
        case information
        /// Delays on their stretch.
        case delays
        /// A stop on their way is closed or passed: the train does not stop there.
        case stopClosed
        /// Where they are going is closed.
        case destinationClosed
        /// Where they are is closed: no train stops for them.
        case originClosed
        /// Their line is not running.
        case lineSuspended

        static func < (lhs: Answer, rhs: Answer) -> Bool { lhs.rawValue < rhs.rawValue }

        /// The word that stands where a wait would, when no train is to be waited for
        /// here: a suspended line, or a closed station at either end.
        var statusWord: String? {
            switch self {
            case .lineSuspended: return IssueEffect.suspendedWord
            case .originClosed, .destinationClosed: return IssueEffect.closedWord
            case .nothing, .information, .delays, .stopClosed: return nil
            }
        }

        /// Whether the trains listed are not to be counted on: the rows are greyed.
        var dimsTrains: Bool { self == .lineSuspended || self == .originClosed }
    }

    /// The stops of the trip from `origin` to `target`, both ends included, on `code`.
    static func trip(from origin: Station, to target: Station, on code: String) -> [Station] {
        guard let line = PathLines.stations[code], let from = line.firstIndex(of: origin), let to = line.firstIndex(of: target) else { return [] }
        return from <= to ? Array(line[from...to]) : Array(line[to...from].reversed())
    }

    /// What this issue means to a rider at `origin` going to `target`.
    ///
    /// 1. A suspended line that runs from `origin` to `target`: the line is suspended,
    ///    wherever along it PATH says the cause is.
    /// 2. Otherwise the issue has to be **on the rider's stretch**: the stops from
    ///    `origin` to `target`, ends included, on the lines that run between the two.
    ///    - It names lines: one of them must run from `origin` to `target`, and either
    ///      it names no stop at all (the whole line) or one of its stops is on the
    ///      stretch of that line.
    ///    - It names stops and no line: one of them must be on the stretch of any line
    ///      between the two.
    ///    - It names neither: it is about all of PATH, and is information for everyone
    ///      (the widgets put it on the station, not on a line).
    /// 3. On the stretch, a closure says which stop: `origin`, `target`, or one on the
    ///    way; anything else is delays or information by its kind.
    func answer(from origin: Station, to target: Station) -> Answer {
        let between = Set(IssueMatcher.lines(from: origin, to: target))
        guard !between.isEmpty else { return stops.contains(origin) ? here : .nothing }
        if kind == .suspended { return lines.isDisjoint(with: between) ? onStretch(origin, target, between, kind: .delayed) : .lineSuspended }
        return onStretch(origin, target, between, kind: kind)
    }

    private func onStretch(_ origin: Station, _ target: Station, _ between: Set<String>, kind: Kind) -> Answer {
        let codes = lines.isEmpty ? between : lines.intersection(between)
        guard !codes.isEmpty else { return .nothing }
        var stretch: Set<Station> = []
        for code in codes { stretch.formUnion(IssueEffect.trip(from: origin, to: target, on: code)) }
        var hit = stops.intersection(stretch)
        // A stop-only issue at the station you leave from is that station's own
        // business (its tag, its sign), not the line's, unless the station is closed.
        if lines.isEmpty, kind != .closed { hit.remove(origin) }
        if stops.isEmpty {
            // No stop named: a named line is the whole line; nothing named is all of PATH.
            return kind == .delayed && !lines.isEmpty ? .delays : (lines.isEmpty ? .nothing : .information)
        }
        guard !hit.isEmpty else { return .nothing }
        switch kind {
        case .closed:
            if hit.contains(origin) { return .originClosed }
            return hit.contains(target) ? .destinationClosed : .stopClosed
        case .delayed, .suspended: return .delays
        case .information: return .information
        }
    }

    /// What it means at a station it names, to someone not looking at one line.
    private var here: Answer {
        switch kind {
        case .closed: return .originClosed
        case .delayed, .suspended: return .delays
        case .information: return .information
        }
    }

    /// What a stop carries on a line's drawing or in a train's stops.
    enum StopStatus: Equatable, Sendable {
        case suspended
        case closed

        var word: String { self == .suspended ? IssueEffect.suspendedWord : IssueEffect.closedWord }
    }

    /// What this issue does at `stop` for a train of one of `codes`: every stop of a
    /// suspended line is suspended; a closed station is closed on every line that
    /// calls there (PATH closes a station, not a platform).
    func status(at stop: Station, on codes: Set<String>) -> StopStatus? {
        switch kind {
        case .suspended: return !lines.isDisjoint(with: codes) && codes.contains { PathLines.stations[$0]?.contains(stop) ?? false } ? .suspended : nil
        case .closed: return stops.contains(stop) ? .closed : nil
        case .delayed, .information: return nil
        }
    }

    /// Whether the whole of line `code` is suspended by this issue.
    func suspends(_ code: String) -> Bool { kind == .suspended && lines.contains(code) }
}

extension Sequence where Element == IssueEffect {
    /// The heaviest thing any of these issues means to a rider from `origin` to `target`.
    func answer(from origin: Station, to target: Station) -> IssueEffect.Answer {
        map { $0.answer(from: origin, to: target) }.max() ?? .nothing
    }

    /// The heaviest status any of them gives `stop` (suspended over closed).
    func status(at stop: Station, on codes: Set<String>) -> IssueEffect.StopStatus? {
        let all = compactMap { $0.status(at: stop, on: codes) }
        return all.contains(.suspended) ? .suspended : all.first
    }
}
