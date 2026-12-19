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
        /// A line, or a stretch of one, is not running.
        case suspended

        static func < (lhs: Kind, rhs: Kind) -> Bool { lhs.rawValue < rhs.rawValue }
    }

    var kind: Kind
    /// The lines it is about: the ones PATH reports as delayed or suspended, else the
    /// ones it names; for a stretch that is suspended, the lines that run along it.
    var lines: Set<String>
    /// The stations it is at. A station named only as a direction ("JSQ-bound") is not
    /// one; for a stretch the two ends and every stop between them are.
    var stops: Set<Station>
    /// The stretches PATH gave ("between X and Y", "X to Y", "NWK-HAR"…): the two ends
    /// of each, in the order written.
    var stretches: [[Station]]
    /// A suspension of a stretch and not of whole lines ("NWK-HAR suspended"): only the
    /// trips that run along part of the stretch are suspended.
    var isPartial: Bool
    /// The direction PATH gave ("33 St-bound"), when it gave exactly one. Recorded, and
    /// not used to leave a rider out: a blocked track slows both directions, and none of
    /// PATH's alerts read so far says otherwise.
    var toward: Station?

    /// The ends of the first stretch, or nothing.
    var stretch: [Station] { stretches.first ?? [] }

    /// The word a suspended line's stops carry.
    static let suspendedWord = LineStatus.suspendedText
    /// The word a closed or bypassed station carries.
    static let closedWord = "Closed"

    // MARK: Reading it

    init(
        kind: Kind,
        lines: Set<String> = [],
        stops: Set<Station> = [],
        stretches: [[Station]] = [],
        isPartial: Bool = false,
        toward: Station? = nil
    ) {
        self.kind = kind
        self.lines = lines
        self.stops = stops
        self.stretches = stretches
        self.isPartial = isPartial
        self.toward = toward
    }

    /// What `issue` does and where, now.
    init(_ issue: Issue) {
        self.init(issue, now: AppClock.now())
    }

    /// What `issue` does and where at `now`: a closure PATH has announced with a date
    /// closes its station only while that date's window is open (`ClosureDates`).
    init(_ issue: Issue, now: Date) {
        let place = IssueMatcher.place(of: issue)
        guard !issue.detected else {
            self.init(kind: .delayed, lines: place.lines, stops: place.stations)
            return
        }
        let latest = issue.updates.last.map { "\($0.subject). \($0.message)" } ?? issue.title
        let all = ([issue.title] + issue.updates.flatMap { [$0.subject, $0.message] }).joined(
            separator: ". "
        )
        let toward = IssueEffect.toward(in: all)

        // A stretch PATH says is suspended, in its latest word: only that stretch.
        let suspending = IssueEffect.sentences(of: latest).filter { IssueWording.saysSuspended($0) && !IssueWording.saysOver($0) }
        let cut = suspending.flatMap(IssueEffect.stretches(in:))
        if issue.isActive, !cut.isEmpty {
            var stops: Set<Station> = [], lines: Set<String> = []
            for ends in cut {
                stops.formUnion(IssueEffect.between(ends[0], ends[1], lines: []))
                lines.formUnion(IssueMatcher.lines(from: ends[0], to: ends[1]))
            }
            self.init(
                kind: .suspended,
                lines: lines,
                stops: stops,
                stretches: cut,
                isPartial: true,
                toward: toward
            )
            return
        }

        // The stretches of the latest word when it has any, else of everything said.
        let recent = IssueEffect.stretches(in: latest)
        let stretches = recent.isEmpty ? IssueEffect.stretches(in: all) : recent
        var stops = place.stations
        for ends in stretches { stops.formUnion(
            IssueEffect.between(ends[0], ends[1], lines: place.lines)
        ) }

        let kind: Kind
        if issue.kind == .suspension, !issue.affectedLines.isEmpty, !suspending.isEmpty || issue.updates.isEmpty {
            // Only a sentence of PATH's latest word that reports the suspension of a
            // line makes it one: "resuming with delays" after a suspension is delays.
            kind = .suspended
        } else if IssueWording.saysClosed(latest), !stops.isEmpty,
                  !IssueWording.namesDate(latest) || ClosureDates.isOn(
                      latest,
                      posted: issue.updates.last?.date ?? issue.startedAt,
                      now: now
                  ) {
            kind = .closed
            // The stations the latest word names are the closed ones, when it names any.
            let now = IssueMatcher.place(in: latest).stations
            if !now.isEmpty { stops = now }
        } else if issue.kind == .delay || issue.kind == .suspension || IssueWording.saysDelayed(
            latest
        ) {
            kind = .delayed
        } else {
            kind = .information
        }
        self.init(
            kind: kind,
            lines: place.lines,
            stops: stops,
            stretches: stretches,
            toward: toward
        )
    }

    /// `text` cut where a sentence ends: a full stop and a space, or a line break.
    static func sentences(of text: String) -> [String] {
        text.replacingOccurrences(of: "\n", with: ". ").components(separatedBy: ". ").filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
    }

    /// Every station name PATH uses, lowercased, the longest first, as one alternation.
    private static let anyName: String = {
        IssueMatcher.names.values.flatMap { $0 }.sorted { $0.count > $1.count }.map(NSRegularExpression.escapedPattern(for:)).joined(separator: "|")
    }()

    private static func station(named name: Substring) -> Station? {
        IssueMatcher.names.first { $0.value.contains(String(name)) }?.key
    }

    /// `pattern` compiled; one that cannot be is a pattern that finds no stretch.
    static func regex(_ pattern: String) -> NSRegularExpression {
        let compiled = try? NSRegularExpression(pattern: pattern)
        return compiled ?? NSRegularExpression()
    }

    /// The stretches `text` gives, each as its two ends in the order written, each pair
    /// once:
    /// - "between X and Y", "between X, Y", "between X & Y" ("all stations between…" too);
    /// - "from X to Y", "X to Y", "X through Y", "X thru Y";
    /// - "X-Y", "X – Y" with a hyphen or a dash, when it is not one of the four line
    ///   codes ("NWK-HAR suspended");
    /// - "X-bound from Y": from Y towards X.
    /// The word "station" may follow the first name. Line codes, directions and asides
    /// (`IssueMatcher.withoutAsides`) are taken out first, so "JSQ-33", "33 St-bound"
    /// and "cross honoring at HOB, NWK" give nothing.
    static func stretches(in text: String) -> [[Station]] {
        var found: [[Station]] = []
        func add(_ a: Station?, _ b: Station?) {
            guard let a, let b, a != b, !found.contains(
                [a, b]
            ), !found.contains([b, a]) else { return }
            found.append([a, b])
        }
        func pairs(_ pattern: String, in source: String, swapped: Bool = false) {
            for match in IssueEffect.regex(pattern).matches(
                in: source,
                range: NSRange(source.startIndex..., in: source)
            ) {
                let a = Range(match.range(at: 1), in: source).flatMap { station(named: source[$0]) }
                let b = Range(match.range(at: 2), in: source).flatMap { station(named: source[$0]) }
                if swapped { add(b, a) } else { add(a, b) }
            }
        }
        var raw = text.uppercased()
        for code in PathLines.stations.keys { raw = raw.replacingOccurrences(of: code, with: " ") }
        let lowered = IssueMatcher.withoutAsides(raw.lowercased())
        let name = "(?<![a-z0-9])(\(anyName))(?![a-z0-9])"
        pairs(
            name + "\\s*[-\u{2010}-\u{2015}]?\\s*bound\\s+(?:trains?\\s+|service\\s+)?from\\s+" + name,
            in: lowered,
            swapped: true
        )
        let plain = IssueMatcher.withoutDirections(lowered)
        pairs(
            "\\bbetween\\s+" + name + "(?:\\s+stations?)?\\s*(?:,|\\band\\b|&)\\s*" + name,
            in: plain
        )
        pairs(name + "(?:\\s+stations?)?\\s+(?:to|through|thru)\\s+" + name, in: plain)
        pairs(name + "\\s*[-\u{2010}-\u{2015}]\\s*" + name, in: plain)
        return found
    }

    /// The one station `text` names as a direction ("33 St-bound"); `nil` for none or several.
    static func toward(in text: String) -> Station? {
        let lowered = text.lowercased()
        var found = Set<Station>()
        for (station, names) in IssueMatcher.names {
            for name in names {
                let pattern = "(?<![a-z0-9])" + NSRegularExpression.escapedPattern(for: name) + "\\s*[-\u{2010}-\u{2015}]?\\s*bound\\b"
                if lowered.range(
                    of: pattern,
                    options: .regularExpression
                ) != nil { found.insert(station) }
            }
        }
        return found.count == 1 ? found.first : nil
    }

    /// `a`, `b` and every stop between them, on each of `lines` that has both (on every
    /// line that has both when `lines` is empty, or when none of `lines` has both).
    /// Two stations no line joins are just the two.
    static func between(_ a: Station, _ b: Station, lines: Set<String>) -> Set<Station> {
        func stops(on codes: Set<String>?) -> Set<Station> {
            var stops: Set<Station> = []
            for (code, line) in PathLines.stations where codes?.contains(code) ?? true {
                guard let i = line.firstIndex(
                    of: a
                ), let j = line.firstIndex(of: b) else { continue }
                stops.formUnion(line[min(i, j)...max(i, j)])
            }
            return stops
        }
        let named = lines.isEmpty ? [] : stops(on: lines)
        let found = named.isEmpty ? stops(on: nil) : named
        return found.isEmpty ? [a, b] : found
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
        /// Their line is not running, or not along their way.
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

    /// What this issue means to a rider at `origin` going to `target`. The steps are
    /// written out in `docs/shared/rules-issues.md`.
    func answer(from origin: Station, to target: Station) -> Answer {
        let between = Set(IssueMatcher.lines(from: origin, to: target))
        guard !between.isEmpty else { return stops.contains(origin) ? here : .nothing }
        guard kind == .suspended else { return onStretch(
            origin,
            target,
            between,
            kind: kind
        ) }
        if isPartial {
            // Suspended along a stretch: a trip that runs over two stops of it in a row
            // cannot be made; one that only touches it has delays to expect.
            let runs = lines.intersection(between).contains { code in
                let trip = IssueEffect.trip(from: origin, to: target, on: code)
                return zip(
                    trip,
                    trip.dropFirst()
                ).contains { stops.contains($0) && stops.contains($1) }
            }
            return runs ? .lineSuspended : onStretch(
                origin,
                target,
                between,
                kind: .delayed
            )
        }
        return lines.isDisjoint(with: between) ? onStretch(
            origin,
            target,
            between,
            kind: .delayed
        ) : .lineSuspended
    }

    private func onStretch(
        _ origin: Station,
        _ target: Station,
        _ between: Set<String>,
        kind: Kind
    ) -> Answer {
        let codes = lines.isEmpty ? between : lines.intersection(between)
        guard !codes.isEmpty else { return .nothing }
        var stretch: Set<Station> = []
        for code in codes { stretch.formUnion(
            IssueEffect.trip(from: origin, to: target, on: code)
        ) }
        var hit = stops.intersection(stretch)
        // A stop-only issue at the station you leave from is that station's own
        // business (its tag, its sign), not the line's, unless the station is closed.
        if lines.isEmpty, kind != .closed { hit.remove(origin) }
        if stops.isEmpty {
            // No stop named: a named line is the whole line; nothing named is all of PATH.
            return lines.isEmpty ? .nothing : (kind == .delayed ? .delays : .information)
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
    /// suspended line is suspended (of a suspended stretch, only its own stops); a
    /// closed station is closed on every line that calls there (PATH closes a
    /// station, not a platform).
    func status(at stop: Station, on codes: Set<String>) -> StopStatus? {
        switch kind {
        case .suspended:
            let onLine = !lines.isDisjoint(with: codes) && codes.contains { PathLines.stations[$0]?.contains(stop) ?? false }
            return onLine && (!isPartial || stops.contains(stop)) ? .suspended : nil
        case .closed: return stops.contains(stop) ? .closed : nil
        case .delayed, .information: return nil
        }
    }

    /// Whether the whole of line `code` is suspended by this issue.
    func suspends(
        _ code: String
    ) -> Bool { kind == .suspended && !isPartial && lines.contains(code) }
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
