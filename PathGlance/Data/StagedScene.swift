import Foundation

/// A made-up state of PATH, for pictures and UI tests of the cases that cannot be waited
/// for: a whole line suspended, a stop closed, your own station closed. Chosen with the
/// launch argument `-stagedScene suspended` (or `stopClosed`, `stationClosed`), read in
/// debug builds only, and never saved: the issues exist in memory, and the live trains
/// are only filtered on their way to the screen.
///
/// The issues are worded as PATH words its alerts, so they go through the same reading
/// as real ones (`IssueMatcher`, `IssueWording`): the pictures show what the app would
/// really do with those words, not a drawing of it.
enum StagedScene: String, CaseIterable, Sendable {
    /// Journal Square – 33rd Street is suspended, and the live feed has none of its trains.
    case suspended
    /// A stop along the line, Christopher Street, is closed; trains run and bypass it.
    case stopClosed
    /// The station you leave from, Journal Square, is closed.
    case stationClosed

    /// The scene a launch argument names, if it names one.
    static func named(_ argument: String?) -> StagedScene? {
        argument.flatMap(StagedScene.init(rawValue:))
    }

    /// The open issue PATH would have posted, with two updates so its sheet has a history.
    func issues(now: Date) -> [Issue] {
        func update(
            _ id: Int,
            _ minutesAgo: Double,
            _ subject: String,
            _ message: String
        ) -> IssueUpdate {
            IssueUpdate(
                id: id,
                date: now.addingTimeInterval(-minutesAgo * 60),
                subject: subject,
                message: message
            )
        }
        switch self {
        case .suspended:
            return [Issue(
                id: "staged-suspended",
                kind: .suspension,
                title: "Service Suspended",
                updates: [update(
                    901,
                    26,
                    "PATHAlert: Police Activity",
                    "JSQ-33 delayed due to police activity at 14th Street."
                ),
                          update(
                              902,
                              12,
                              "PATHAlert Update: Service Suspended",
                              "JSQ-33 service is suspended in both directions due to police activity at 14th Street. NJ Transit is cross-honoring PATH fares."
                          )],
                startedAt: now.addingTimeInterval(-26 * 60),
                affectedLines: ["JSQ-33"]
            )]
        case .stopClosed:
            return [Issue(
                id: "staged-stop-closed",
                kind: .other,
                title: "Station Closed",
                updates: [update(
                    911,
                    34,
                    "PATHAlert: Station Closed",
                    "Christopher Street station is closed due to a water main break."
                ),
                          update(
                              912,
                              15,
                              "PATHAlert Update: Station Closed",
                              "Christopher Street station remains closed. JSQ-33 and HOB-33 trains are bypassing Christopher Street."
                          )],
                startedAt: now.addingTimeInterval(-34 * 60)
            )]
        case .stationClosed:
            return [Issue(
                id: "staged-station-closed",
                kind: .other,
                title: "Station Closed",
                updates: [update(
                    921,
                    40,
                    "PATHAlert: Station Closed",
                    "Journal Square station is closed due to police activity."
                ),
                          update(
                              922,
                              18,
                              "PATHAlert Update: Station Closed",
                              "Journal Square station remains closed. Trains are bypassing Journal Square."
                          )],
                startedAt: now.addingTimeInterval(-40 * 60)
            )]
        }
    }

    /// The live trains as the scene has them: a suspended line's are not in the feed
    /// (every train at one of its stations bound for either of its ends; at the stops it
    /// shares, Hoboken – 33rd Street's go too, since the feed's head sign cannot tell
    /// them apart). The other scenes leave the feed as PATH sent it.
    func arrivals(_ live: [RealtimeArrival]) -> [RealtimeArrival] {
        guard self == .suspended, let line = PathLines.stations["JSQ-33"] else { return live }
        return live.filter { arrival in
            !(
                line.contains(arrival.station)
                && (RealtimeFeed.serves(
                    headSign: arrival.headSign,
                    from: arrival.station,
                    to: .thirtyThirdStreet
                )
                    || RealtimeFeed.serves(
                        headSign: arrival.headSign,
                        from: arrival.station,
                        to: .journalSquare
                    ))
            )
        }
    }
}
