import Foundation
import os

enum IssueKind: String, Codable, CaseIterable, Sendable {
    case delay
    case suspension
    case plannedWork
    case elevator
    case other

    var title: String {
        switch self {
        case .delay: return "Delay"
        case .suspension: return "Suspension"
        case .plannedWork: return "Planned work"
        case .elevator: return "Elevator or escalator"
        case .other: return "Notice"
        }
    }

    /// "Delays", "Elevator and escalator notices": the kind in the plural, for settings.
    var pluralTitle: String {
        switch self {
        case .delay: return "Delays"
        case .suspension: return "Suspensions"
        case .plannedWork: return "Planned work"
        case .elevator: return "Elevator and escalator notices"
        case .other: return "Notices"
        }
    }

    var symbolName: String {
        switch self {
        case .delay: return "hourglass"
        case .suspension: return "xmark.octagon.fill"
        case .plannedWork: return "wrench.and.screwdriver.fill"
        case .elevator: return "figure.stairs"
        case .other: return "megaphone.fill"
        }
    }
}

/// One message PATH sent about an issue.
struct IssueUpdate: Codable, Hashable, Identifiable, Sendable {
    var id: Int
    var date: Date
    var subject: String
    var message: String

    /// What PATH said, without the time it puts in front ("04:12 PM: "): the app shows
    /// the time itself. A message that is empty falls back to the subject.
    var body: String {
        let text = IssueUpdate.withoutLeadingTime(message)
        return text.isEmpty ? subject : text
    }

    /// Drops a clock time, with an optional date before it, from the start of `text`:
    /// "04:12 PM: ", "4:12PM - ", "11/21 04:12 PM: ".
    static func withoutLeadingTime(_ text: String) -> String {
        let pattern = #"^\s*(\d{1,2}/\d{1,2}(/\d{2,4})?\s+)?\d{1,2}:\d{2}\s*([AaPp]\.?[Mm]\.?)?\s*[:\-–]\s*"#
        guard let range = text.range(of: pattern, options: .regularExpression) else {
            return text.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        return String(text[range.upperBound...]).trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

/// A PATH alert thread (one incident and its updates), or a delay the app noticed itself
/// by comparing live arrivals with the timetable.
struct Issue: Codable, Hashable, Identifiable, Sendable {
    var id: String
    var kind: IssueKind
    var title: String
    /// Oldest first.
    var updates: [IssueUpdate]
    var startedAt: Date
    /// `nil` while the issue is still open.
    var endedAt: Date?
    /// Line codes ("JSQ-33") the latest update reports as delayed or suspended.
    var affectedLines: [String] = []
    /// True when the app detected this from live arrivals, not from a PATH alert.
    var detected = false

    var isActive: Bool { endedAt == nil }
    var latestMessage: String { updates.last?.message ?? "" }

    /// How heavy a warning sign the issue gets on the widgets: the filled one when PATH's
    /// latest word on it says trains are suspended, not running, bypassing a station or
    /// single-tracking (`IssueWording.saysBig`), the outline one for anything else. Only
    /// the latest update counts, so an issue that began as a suspension and is down to
    /// residual delays is a small one again.
    var severity: DelayLevel {
        let latest = updates.last.map { "\($0.subject). \($0.message)" } ?? title
        return IssueWording.saysBig(latest) ? .major : .minor
    }

    /// Whether muting `muted` kinds silences this issue: takes it off the badge, the
    /// banners and the widgets. It does when its kind is muted, with one exception: a
    /// **big** issue whose kind is only "Notice" is never silenced. "Notice" is every
    /// alert whose words name no other kind, so it holds the customer-service notes
    /// and also a station PATH says is closed; muting the small ones must not hide the
    /// big one (2026-12-11). A suspension or a delay is its own kind, and muting that
    /// kind silences it, big or small: that is what the rider asked for by name.
    func isSilenced(by muted: Set<IssueKind>) -> Bool {
        muted.contains(kind) && !(kind == .other && severity == .major)
    }

    /// Whether this issue slows or stops trains from `origin` towards `target`.
    func affects(from origin: Station, to target: Station) -> Bool {
        affectedLines.contains { code in
            guard let stations = PathLines.stations[code] else { return false }
            return stations.contains(origin) && stations.contains(target)
        }
    }
}

enum PathLines {
    /// The line codes PATH uses in its alerts.
    static let stations: [String: [Station]] = [
        "NWK-WTC": [.newark, .harrison, .journalSquare, .groveStreet, .exchangePlace, .worldTradeCenter],
        "JSQ-33": [.journalSquare, .groveStreet, .newport, .hoboken, .christopherStreet, .ninthStreet,
                   .fourteenthStreet, .twentyThirdStreet, .thirtyThirdStreet],
        "HOB-33": [.hoboken, .christopherStreet, .ninthStreet, .fourteenthStreet, .twentyThirdStreet, .thirtyThirdStreet],
        "HOB-WTC": [.hoboken, .newport, .exchangePlace, .worldTradeCenter],
    ]

    /// Codes named in the sentences of `message` that report a delay or suspension.
    static func affected(in message: String) -> [String] {
        var found: [String] = []
        for sentence in message.components(separatedBy: ". ") {
            guard IssueWording.saysDelayed(sentence) || IssueWording.saysSuspended(sentence) else { continue }
            // "JSQ-33 delays have cleared" names the line to say it is fine again.
            guard !IssueWording.saysOver(sentence) else { continue }
            let upper = sentence.uppercased()
            for code in stations.keys.sorted() where upper.contains(code) && !found.contains(code) {
                found.append(code)
            }
        }
        return found
    }
}

/// One entry from the Port Authority alert feed.
struct PathAlert: Decodable, Sendable {
    let messageID: Int
    /// Shared by every update about the same incident.
    let incidentID: String
    let subject: String
    let message: String
    let template: String
    let isOpen: Bool
    let sent: Date

    private enum CodingKeys: String, CodingKey {
        case messageid, ebid, Subject, SentMessage, TemplateName, state, sentdate2
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        messageID = try container.decode(Int.self, forKey: .messageid)
        if let number = try? container.decode(Int.self, forKey: .ebid) {
            incidentID = String(number)
        } else {
            incidentID = try container.decode(String.self, forKey: .ebid)
        }
        subject = (try? container.decode(String.self, forKey: .Subject)) ?? ""
        message = (try? container.decode(String.self, forKey: .SentMessage)) ?? ""
        template = (try? container.decode(String.self, forKey: .TemplateName)) ?? ""
        isOpen = ((try? container.decode(String.self, forKey: .state)) ?? "").lowercased() == "open"
        let stamp = try container.decode(String.self, forKey: .sentdate2)
        guard let date = PathAlert.date(fromStamp: stamp) else {
            throw DecodingError.dataCorruptedError(
                forKey: .sentdate2,
                in: container,
                debugDescription: stamp
            )
        }
        sent = date
    }

    /// "/Date(1795306769581)/" or "/Date(1795306769581-0500)/": milliseconds since 1970.
    /// Only the first run of digits is the time; an offset after it is not part of it.
    static func date(fromStamp stamp: String) -> Date? {
        let digits = stamp.drop { !$0.isNumber }.prefix { $0.isNumber }
        guard !digits.isEmpty, let milliseconds = Double(digits) else { return nil }
        return Date(timeIntervalSince1970: milliseconds / 1000)
    }
}

/// One entry of a list that may hold entries this build cannot read. A bad one becomes
/// `nil` and the rest of the list still decodes.
private struct Lossy<Value: Decodable>: Decodable {
    let value: Value?

    init(from decoder: Decoder) throws {
        value = try? Value(from: decoder)
    }
}

enum PathAlertFeed {
    static let url = URL(string: "https://www.panynj.gov/bin/portauthority/alerts")!

    /// `nil` on any failure, so a network error is never mistaken for "all clear".
    static func fetch(timeout: TimeInterval = 6) async -> [PathAlert]? {
        await fetchData(timeout: timeout).flatMap(alerts(in:))
    }

    /// The feed's answer as it came. `nil` when PATH could not be reached or said no.
    static func fetchData(timeout: TimeInterval = 6) async -> Data? {
        guard let (data, response) = try? await Net.fetch(Net.request(url, timeout: timeout)),
              (response as? HTTPURLResponse)?.statusCode == 200 else {
            Log.feed.error("Alert feed: no answer")
            return nil
        }
        return data
    }

    /// The alerts in one answer from the feed, or `nil` when it is not a list at all.
    /// An entry that cannot be read is left out; the others still count.
    static func alerts(in data: Data) -> [PathAlert]? {
        guard let entries = try? JSONDecoder().decode([Lossy<PathAlert>].self, from: data) else {
            Log.feed.error("Alert feed: answer could not be read")
            return nil
        }
        let alerts = entries.compactMap(\.value)
        if alerts.count < entries.count {
            Log.feed.error("Alert feed: skipped \(entries.count - alerts.count) unreadable entries")
        }
        return alerts
    }
}

/// Every issue the app has seen. Open ones show on the home screen; ended ones are the archive.
struct IssueLog: Codable, Sendable {
    static let fileName = "issues.json"
    /// Only the open issues, rewritten with every save: all a widget needs between fetches.
    static let activeFileName = "issues-active.json"
    /// Archived issues older than this are dropped.
    static let retention: TimeInterval = 90 * 24 * 60 * 60
    /// A delay the app measured itself is over when nothing has measured it for this long.
    static let detectedLifetime: TimeInterval = 40 * 60

    var issues: [Issue] = []

    var active: [Issue] {
        issues.filter(\.isActive).sorted { $0.startedAt > $1.startedAt }
    }

    /// Most recently ended first.
    var archived: [Issue] {
        issues.filter { !$0.isActive }.sorted { ($0.endedAt ?? .distantPast) > ($1.endedAt ?? .distantPast) }
    }

    /// The whole log, with measured delays nobody has confirmed lately closed.
    static func load(now: Date = Date()) -> IssueLog {
        var log = SharedStore.read(IssueLog.self, from: fileName) ?? IssueLog()
        log.expireDetected(now: now)
        return log
    }

    /// The open issues only, from the small file kept beside the log.
    static func loadActive(now: Date = Date()) -> [Issue] {
        guard var log = SharedStore.read(
            IssueLog.self,
            from: activeFileName
        ) else { return load(now: now).active }
        log.expireDetected(now: now)
        return log.active
    }

    func save() {
        SharedStore.write(self, to: IssueLog.fileName)
        SharedStore.write(IssueLog(issues: active), to: IssueLog.activeFileName)
    }

    /// Reads the log, changes it and writes it back as one step, so the app and a widget
    /// doing this at the same moment do not undo each other.
    @discardableResult
    static func update(now: Date = Date(), _ change: (inout IssueLog) -> Void) -> IssueLog {
        var result = IssueLog()
        SharedStore.coordinate(fileName) {
            var log = load(now: now)
            change(&log)
            log.save()
            result = log
        }
        return result
    }

    /// Brings the log in line with the alert feed. The feed lists recent closed incidents
    /// too, so ones the app never saw open still land in the archive with PATH's own times.
    mutating func merge(alerts: [PathAlert], now: Date) {
        let threads = Dictionary(grouping: alerts, by: \.incidentID)
        for (incidentID, unsorted) in threads {
            let messages = unsorted.sorted { $0.sent < $1.sent }
            guard let first = messages.first, let last = messages.last else { continue }
            let kind = IssueLog.kind(of: messages)
            let isOpen = messages.contains(where: \.isOpen)
            let issue = Issue(
                id: incidentID,
                kind: kind,
                title: IssueLog.title(of: first, kind: kind),
                updates: messages.map { IssueUpdate(
                    id: $0.messageID,
                    date: $0.sent,
                    subject: $0.subject,
                    message: $0.message
                ) },
                startedAt: first.sent,
                endedAt: isOpen ? nil : last.sent,
                affectedLines: isOpen ? PathLines.affected(in: last.message) : []
            )
            if let index = issues.firstIndex(where: { $0.id == incidentID }) {
                issues[index] = issue
            } else {
                issues.append(issue)
            }
        }
        // An open alert that has dropped out of the feed is over; the best end time is now.
        for index in issues.indices where issues[index].isActive && !issues[index].detected && threads[issues[index].id] == nil {
            issues[index].endedAt = now
            issues[index].affectedLines = []
        }
        expireDetected(now: now)
        prune(now: now)
    }

    /// Closes measured delays that nothing has measured for a while: the widget that saw
    /// one may have moved to another station, been removed, or not been run by iOS.
    mutating func expireDetected(now: Date) {
        for index in issues.indices where issues[index].isActive && issues[index].detected {
            let last = issues[index].updates.last?.date ?? issues[index].startedAt
            if now.timeIntervalSince(last) > IssueLog.detectedLifetime {
                issues[index].endedAt = last
            }
        }
    }

    /// Records delays seen in live arrivals. `delays` holds every line currently running
    /// at least `BoardPlan.smallDelay` behind. Of the lines in `checked` (the ones this
    /// look at `origin` actually measured; all of them when `nil`), those no longer late
    /// are closed. A line nobody looked at this time is left as it is.
    mutating func noteDetectedDelays(
        _ delays: [(origin: Station, target: Station, minutes: Int)],
        at origin: Station,
        checked: [Station]? = nil,
        now: Date
    ) {
        for delay in delays {
            let key = "live-\(delay.origin.rawValue)-\(delay.target.rawValue)"
            let update = IssueUpdate(
                id: IssueLog.updateID(now),
                date: now,
                subject: "Running late",
                message: "Live arrivals from \(delay.origin.name) to \(delay.target.name) are about \(delay.minutes) min behind the schedule."
            )
            if let index = issues.firstIndex(
                where: { $0.isActive && $0.detected && $0.id.hasPrefix(key) }
            ) {
                // The first measurement stays as the start; the newest replaces the one before.
                if issues[index].updates.count > 1 {
                    issues[index].updates[issues[index].updates.count - 1] = update
                } else {
                    issues[index].updates.append(update)
                }
            } else {
                issues.append(
                    Issue(
                        id: "\(key)-\(Int(now.timeIntervalSince1970))",
                        kind: .delay,
                        title: "\(delay.origin.shortName) to \(delay.target.shortName) running late",
                        updates: [update],
                        startedAt: now,
                        detected: true
                    )
                )
            }
        }
        for index in issues.indices where issues[index].isActive && issues[index].detected {
            let id = issues[index].id
            let looked = (checked ?? Station.allCases).contains { id.hasPrefix(
                "live-\(origin.rawValue)-\($0.rawValue)-"
            ) }
            guard looked else { continue }
            let stillLate = delays.contains { id.hasPrefix(
                "live-\($0.origin.rawValue)-\($0.target.rawValue)-"
            ) }
            if !stillLate { issues[index].endedAt = now }
        }
    }

    /// An id for an update the app writes itself: the time to the millisecond, so two
    /// written in the same second differ.
    static func updateID(_ now: Date) -> Int {
        Int((now.timeIntervalSince1970 * 1000).rounded())
    }

    private mutating func prune(now: Date) {
        issues.removeAll { issue in
            guard let ended = issue.endedAt else { return false }
            return now.timeIntervalSince(ended) > IssueLog.retention
        }
    }

    /// What kind of issue a thread is. A notice headed as planned work, or as an elevator
    /// or escalator notice, is that, whatever its text goes on to say. After that, trains
    /// stopped or late come before anything else the text mentions, so a suspension that
    /// names an elevator in passing is not filed with the elevator notices (which start
    /// out muted). Words are matched whole: "unplanned" is not "planned".
    static func kind(of messages: [PathAlert]) -> IssueKind {
        let headings = messages.map { "\($0.template) \($0.subject)" }.joined(separator: " ")
        let text = messages.map { "\($0.template) \($0.subject) \($0.message)" }.joined(
            separator: " "
        )
        if IssueWording.saysPlanned(headings) { return .plannedWork }
        if IssueWording.saysElevator(headings), !IssueWording.saysSuspended(headings), !IssueWording.saysDelayed(headings) { return .elevator }
        if IssueWording.saysSuspended(text) { return .suspension }
        if IssueWording.saysDelayed(text) { return .delay }
        if IssueWording.saysElevator(text) { return .elevator }
        if IssueWording.saysPlanned(text) { return .plannedWork }
        return .other
    }

    private static func title(of first: PathAlert, kind: IssueKind) -> String {
        let prefix = "PATH - "
        if kind != .elevator, kind != .plannedWork, first.template.hasPrefix(prefix) {
            return String(first.template.dropFirst(prefix.count))
        }
        return first.subject.isEmpty ? kind.title : first.subject
    }
}
