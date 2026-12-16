import Foundation
import os

struct RealtimeArrival: Codable, Sendable {
    let station: Station
    let headSign: String
    let arrival: Date
}

/// The Port Authority feed behind the PATH schedules page. It only covers the next
/// train or two per direction, so it adjusts the schedule and never replaces it.
enum RealtimeFeed {
    static let url = URL(string: "https://www.panynj.gov/bin/portauthority/ridepath.json")!

    /// A prediction older than this is dropped: the train it counted down to has gone.
    static let oldestMessage: TimeInterval = 3 * 60

    /// Returns an empty list on any failure so callers fall back to the schedule.
    static func fetch(timeout: TimeInterval = 6) async -> [RealtimeArrival] {
        await fetchResult(timeout: timeout) ?? []
    }

    /// `nil` when the feed could not be reached or read, so a failure can be told from
    /// a quiet hour with no trains listed.
    static func fetchResult(timeout: TimeInterval = 6) async -> [RealtimeArrival]? {
        guard let (data, _) = try? await Net.fetch(Net.request(url, timeout: timeout)) else {
            Log.feed.error("Live feed: no answer")
            return nil
        }
        guard let found = parse(data, now: Date()) else {
            Log.feed.error("Live feed: answer could not be read")
            return nil
        }
        return found
    }

    /// The arrivals in one answer from the feed. An answer that cannot be read gives none.
    /// A station the app does not know, and a train with no sign or no time, are left out.
    static func arrivals(in data: Data, now: Date) -> [RealtimeArrival] {
        parse(data, now: now) ?? []
    }

    /// When a message was written, from its "lastUpdated" stamp ("2026-11-24T07:00:00.000-05:00").
    static func stamp(_ text: String?) -> Date? {
        guard let text else { return nil }
        // Fractions of a second come in any length; none of them matter here.
        let whole = text.replacingOccurrences(of: #"\.\d+"#, with: "", options: .regularExpression)
        return ISO8601DateFormatter().date(from: whole)
    }

    /// `nil` when the answer is not the feed. Each message counts down from the moment it
    /// was written, when it says so; one written more than a few minutes ago is left out.
    static func parse(_ data: Data, now: Date) -> [RealtimeArrival]? {
        guard let payload = try? JSONDecoder().decode(Payload.self, from: data) else {
            return nil
        }
        var arrivals: [RealtimeArrival] = []
        for result in payload.results {
            guard let station = Station.allCases.first(
                where: { $0.realtimeCode == result.consideredStation }
            ) else {
                continue
            }
            for destination in result.destinations ?? [] {
                for message in destination.messages ?? [] {
                    guard let headSign = message.headSign, let seconds = message.secondsToArrival?.value else {
                        continue
                    }
                    // A stamp from the future is a clock disagreement, not information.
                    var written = now
                    if let stamped = stamp(
                        message.lastUpdated
                    ), stamped <= now.addingTimeInterval(60) {
                        guard now.timeIntervalSince(stamped) <= oldestMessage else { continue }
                        written = min(stamped, now)
                    }
                    arrivals.append(
                        RealtimeArrival(
                            station: station,
                            headSign: headSign,
                            arrival: written.addingTimeInterval(TimeInterval(max(seconds, 0)))
                        )
                    )
                }
            }
        }
        return arrivals
    }

    // MARK: Head sign matching

    private static let lines: [[Station]] = [
        [.newark, .harrison, .journalSquare, .groveStreet, .exchangePlace, .worldTradeCenter],
        [.journalSquare, .groveStreet, .newport, .christopherStreet, .ninthStreet, .fourteenthStreet, .twentyThirdStreet, .thirtyThirdStreet],
        [.hoboken, .christopherStreet, .ninthStreet, .fourteenthStreet, .twentyThirdStreet, .thirtyThirdStreet],
        [.hoboken, .newport, .exchangePlace, .worldTradeCenter],
    ]

    /// Nights and weekends: Journal Square to 33rd Street by way of Hoboken.
    private static let viaHobokenLine: [Station] = [
        .journalSquare, .groveStreet, .newport, .hoboken, .christopherStreet, .ninthStreet,
        .fourteenthStreet, .twentyThirdStreet, .thirtyThirdStreet,
    ]

    /// Whether a train with this head sign, boarding at `origin`, stops at `target`.
    static func serves(headSign: String, from origin: Station, to target: Station) -> Bool {
        let sign = headSign.lowercased()
        let terminal: Station
        if sign.contains("world trade") || sign.contains("wtc") {
            terminal = .worldTradeCenter
        } else if sign.contains("33") {
            terminal = .thirtyThirdStreet
        } else if sign.contains("journal") {
            terminal = .journalSquare
        } else if sign.contains("newark") {
            terminal = .newark
        } else if sign.contains("hoboken") {
            terminal = .hoboken
        } else {
            return false
        }
        let viaHoboken = sign.contains("via hob")

        func reaches(on line: [Station]) -> Bool {
            for path in [line, Array(line.reversed())] {
                guard path.last == terminal,
                      let originIndex = path.firstIndex(of: origin),
                      let targetIndex = path.firstIndex(of: target) else { continue }
                if targetIndex > originIndex { return true }
            }
            return false
        }

        func runs(on line: [Station]) -> Bool {
            line.contains(origin) && (line.first == terminal || line.last == terminal)
        }

        if viaHoboken {
            return reaches(on: viaHobokenLine)
        }
        let regular = lines.filter(runs(on:))
        if !regular.isEmpty {
            return regular.contains(where: reaches(on:))
        }
        // The feed sometimes drops "via Hoboken" from the sign at intermediate stations.
        return reaches(on: viaHobokenLine)
    }

    // MARK: Decoding

    private struct Payload: Decodable {
        let results: [StationResult]
    }

    private struct StationResult: Decodable {
        let consideredStation: String
        let destinations: [Destination]?
    }

    private struct Destination: Decodable {
        let messages: [Message]?
    }

    private struct Message: Decodable {
        let headSign: String?
        let secondsToArrival: FlexibleInt?
        let lastUpdated: String?
    }

    /// The feed sends numbers as strings ("68"). Accept either form.
    private struct FlexibleInt: Decodable {
        let value: Int?

        init(from decoder: Decoder) throws {
            let container = try decoder.singleValueContainer()
            if let int = try? container.decode(Int.self) {
                value = int
            } else if let string = try? container.decode(String.self) {
                value = Int(string.trimmingCharacters(in: .whitespaces))
            } else {
                value = nil
            }
        }
    }
}
