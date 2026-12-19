#if DEBUG
import Foundation

/// The offline feed of demo mode (`DemoMode`, `-offlineFeed YES` or `-demo YES`): a sample
/// schedule, live trains and issues made up in the repo, so every screen worth showing can
/// be pictured with no network and the same on every run. **Sample data, not PATH's**: the
/// lines and stations are PATH's, the times and the issues are invented, and the schedule
/// says so in Settings ("Sample schedule"). Debug builds only; nothing here is stored.
///
/// What it holds, at the demo's moment (Wednesday 8:14 AM, `DemoMode.defaultMoment`):
/// - **a weekday schedule** with a morning and evening rush, every line in both
///   directions; Saturdays and Sundays run the weekend service (Journal Square – 33rd
///   Street by way of Hoboken);
/// - **live trains** for the next 40 minutes at every station, the first two each way;
///   Newark – World Trade Center's run `delayMinutes` late, Hoboken – World Trade
///   Center's are missing (suspended);
/// - **four open issues**: a delay on NWK-WTC (a banner from Journal Square), HOB-WTC
///   suspended (from Hoboken its tab reads "Suspended"), planned work closing Exchange
///   Place the coming weekend, and an elevator notice (a kind muted from the start);
///   and one ended issue for the archive.
enum DemoFeed {
    /// How late Newark – World Trade Center's live trains run.
    static let delayMinutes = 4
    /// What Settings › Schedule shows for the sample schedule.
    static let scheduleName = "Sample schedule"
    /// How far ahead the live feed predicts.
    static let liveReach: TimeInterval = 40 * 60

    // MARK: Schedule

    /// One line in one direction: its stations as the page heads them, minutes from
    /// the first, and when trains leave the first station on each kind of day.
    struct Line {
        var stations: [String]
        var offsets: [Int]
        var weekday: [Window]
        var weekend: [Window]

        /// The same line the other way.
        var reversed: Line {
            let total = offsets.last ?? 0
            return Line(
                stations: stations.reversed(),
                offsets: offsets.reversed().map { total - $0 },
                weekday: weekday,
                weekend: weekend
            )
        }
    }

    /// Trains leave every `every` minutes from `from` to `to` (minutes after midnight).
    struct Window {
        var from: Int
        var to: Int
        var every: Int

        var starts: [Int] { Array(stride(from: from, through: to, by: every)) }
    }

    private static func hour(_ hour: Int, _ minute: Int = 0) -> Int { hour * 60 + minute }

    /// PATH's five services with made-up but typical spacing: about every 6 minutes in the
    /// rush (8 on Newark – World Trade Center, so a late train reads as late), 12 midday,
    /// half-hourly overnight.
    static let lines: [Line] = {
        let rush = [
            Window(from: hour(6), to: hour(9, 30), every: 6),
            Window(from: hour(9, 42), to: hour(15, 54), every: 12),
            Window(from: hour(16), to: hour(19), every: 6),
            Window(from: hour(19, 12), to: hour(22, 48), every: 12),
        ]
        let newark = Line(
            stations: ["Newark", "Harrison", "JSQ", "Grove St", "Exchange", "WTC"],
            offsets: [0, 3, 11, 15, 19, 23],
            weekday: [
                Window(from: hour(0, 10), to: hour(5, 40), every: 30),
                Window(from: hour(6), to: hour(9, 36), every: 8),
                Window(from: hour(9, 46), to: hour(15, 56), every: 10),
                Window(from: hour(16), to: hour(19, 12), every: 8),
                Window(from: hour(19, 25), to: hour(23, 40), every: 15),
            ],
            weekend: [
                Window(from: hour(0, 10), to: hour(5, 40), every: 30),
                Window(from: hour(6), to: hour(21, 50), every: 10),
                Window(from: hour(22, 5), to: hour(23, 50), every: 15),
            ]
        )
        let direct = Line(
            stations: ["JSQ", "Grove St", "Newport", "Chris St", "9 St", "14 St", "23 St", "33 St"],
            offsets: [0, 4, 8, 15, 16, 18, 20, 23],
            weekday: rush,
            weekend: []
        )
        let viaHoboken = Line(
            stations: ["JSQ", "Grove St", "Newport", "Hoboken", "Chris St", "9 St", "14 St", "23 St", "33 St"],
            offsets: [0, 4, 8, 12, 20, 21, 23, 24, 27],
            weekday: [
                Window(from: hour(0, 5), to: hour(5, 35), every: 30),
                Window(from: hour(23, 5), to: hour(23, 35), every: 30),
            ],
            weekend: [
                Window(from: hour(0, 5), to: hour(5, 35), every: 30),
                Window(from: hour(6, 5), to: hour(21, 53), every: 12),
                Window(from: hour(22, 10), to: hour(23, 40), every: 15),
            ]
        )
        let hoboken33 = Line(
            stations: ["Hoboken", "Chris St", "9 St", "14 St", "23 St", "33 St"],
            offsets: [0, 8, 9, 11, 12, 15],
            weekday: rush.map { Window(from: $0.from + 3, to: $0.to + 3, every: $0.every) },
            weekend: []
        )
        let hobokenWTC = Line(
            stations: ["Hoboken", "Newport", "Exchange", "WTC"],
            offsets: [0, 3, 6, 10],
            weekday: rush.map { Window(from: $0.from + 2, to: $0.to + 2, every: $0.every) },
            weekend: [Window(from: hour(9), to: hour(20), every: 20)]
        )
        return [newark, direct, viaHoboken, hoboken33, hobokenWTC].flatMap { [$0, $0.reversed] }
    }()

    /// "7:05 AM" for a minute after midnight, past midnight wrapping round.
    static func clock(_ minute: Int) -> String {
        let wrapped = minute % (24 * 60)
        let hour = wrapped / 60
        let twelve = hour % 12 == 0 ? 12 : hour % 12
        return String(
            format: "%d:%02d %@",
            twelve,
            wrapped % 60,
            hour < 12 ? "AM" : "PM"
        )
    }

    /// One line's table as PATH's page writes it: a header of stations, a row a train.
    static func table(_ line: Line, starts: [Int]) -> String {
        let last = line.stations.count - 1
        let header = line.stations.enumerated().map { index, name in
            "<td><b>\(index == last ? "Arrival at \(name)" : "\(name) Departure")</b></td>"
        }
        let rows = starts.map { start in
            "<tr>" + line.offsets.map { "<td>\(clock(start + $0))</td>" }.joined() + "</tr>"
        }
        return "<table><tbody><tr>" + header.joined() + "</tr>" + rows.joined() + "</tbody></table>"
    }

    private static func accordionList(title: String?, weekend: Bool) -> [String: Any] {
        var items: [String: Any] = [:]
        for (index, line) in lines.enumerated() {
            let starts = (weekend ? line.weekend : line.weekday).flatMap(\.starts)
            guard !starts.isEmpty else { continue }
            items["accordion_\(index)"] = [
                ":type": "portauthority/components/Accordion",
                ":items": ["text": [":type": "portauthority/components/Text", "text": table(
                    line,
                    starts: starts
                )]],
            ]
        }
        var list: [String: Any] = [":type": "portauthority/components/AccordionList", ":items": items]
        if let title { list["title"] = title }
        return list
    }

    /// The sample schedule in the shape of the page PATH's website serves, so it goes
    /// through the real importer.
    static func pageModel() -> Data {
        let weekday: [String: Any] = [
            ":items": ["root": [":items": ["list": accordionList(title: nil, weekend: false)]]],
        ]
        let weekend: [String: Any] = [
            ":items": ["root": [":items": [
                "saturday": accordionList(title: "Saturday Schedule:", weekend: true),
                "sunday": accordionList(title: "Sunday Schedule:", weekend: true),
            ]]],
        ]
        let root: [String: Any] = [":children": [
            "/path/en/schedules-maps/weekday-schedules": weekday,
            "/path/en/schedules-maps/weekend-schedules": weekend,
        ]]
        return (try? JSONSerialization.data(withJSONObject: root)) ?? Data()
    }

    /// The sample schedule, read by the real importer once.
    private static let built: ScheduleData? = try? WebTimetableImporter.build(
        pageModel: pageModel()
    )

    /// The sample schedule as if downloaded an hour before `now`, named as a sample.
    static func schedule(now: Date) -> ScheduleData? {
        guard var schedule = built else { return nil }
        schedule.importedAt = now.addingTimeInterval(-60 * 60)
        schedule.feedVersion = scheduleName
        return schedule
    }

    // MARK: Live trains

    /// The sign a train shows: where it ends, read from the stations still ahead of it.
    /// A line's far end is never passed through, so the first end it reaches in this order
    /// is its last stop; the night service says "via Hoboken".
    static func headSign(downstream: Int, line: ScheduleLine?) -> String? {
        let ends: [(Station, String)] = [
            (.worldTradeCenter, "World Trade Center"), (.thirtyThirdStreet, "33rd Street"), (.newark, "Newark"),
            (.journalSquare, "Journal Square"), (.hoboken, "Hoboken"),
        ]
        guard let end = ends.first(where: { downstream & $0.0.bit != 0 }) else { return nil }
        let viaHoboken = line == .journalSquare33ViaHoboken && end.0 != .hoboken
        return viaHoboken ? "\(end.1) via Hoboken" : end.1
    }

    /// The live feed at `now`: at every station, the next two trains to each end in the
    /// next 40 minutes. Newark – World Trade Center runs late; Hoboken – World Trade
    /// Center, suspended, has none.
    static func arrivals(schedule: ScheduleData, now: Date) -> [RealtimeArrival] {
        var found: [RealtimeArrival] = []
        // Every train ends at one of these, so asking for them finds every train.
        let ends: [Station] = [.worldTradeCenter, .thirtyThirdStreet, .newark, .journalSquare, .hoboken]
        for station in Station.allCases {
            var perSign: [String: Int] = [:]
            var seen = Set<String>()
            let trains = ends
                .filter { $0 != station }
                .flatMap { schedule.departures(
                    from: station,
                    to: $0,
                    after: now.addingTimeInterval(-10 * 60),
                    limit: 4
                ) }
                .sorted { $0.time < $1.time }
            for train in trains where train.line != .hobokenWorldTrade {
                guard seen.insert(
                    "\(train.time.timeIntervalSince1970) \(train.downstream)"
                ).inserted,
                      let sign = headSign(
                          downstream: train.downstream,
                          line: train.line
                      ) else { continue }
                let late = train.line == .newarkWorldTrade ? delayMinutes : 0
                let arrival = train.time.addingTimeInterval(TimeInterval(late * 60))
                guard arrival > now, arrival <= now.addingTimeInterval(liveReach), perSign[sign, default: 0] < 2 else { continue }
                perSign[sign, default: 0] += 1
                found.append(RealtimeArrival(station: station, headSign: sign, arrival: arrival))
            }
        }
        return found
    }

    /// One look as the shared feed would give it: live, just answered, nothing to learn.
    static func look(schedule: ScheduleData?, now: Date) -> SharedFeed.Look {
        var look = SharedFeed.Look()
        look.arrivals = schedule.map { arrivals(schedule: $0, now: now) } ?? []
        look.liveAt = now
        return look
    }

    // MARK: Issues

    /// The open sample issues at `now`, worded as PATH words its alerts.
    static func issues(now: Date) -> [Issue] {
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
        let weekend = comingWeekend(after: now)
        return [
            Issue(
                id: "demo-delay",
                kind: .delay,
                title: "Signal Problem",
                updates: [
                    update(
                        9101,
                        31,
                        "PATHAlert: Signal Problem",
                        "NWK-WTC delayed. Dispatch has reported a signal problem."
                    ),
                    update(
                        9102,
                        14,
                        "PATHAlert Update: Signal Problem",
                        "NWK-WTC delayed up to 10 min in both directions. Crews are on site."
                    ),
                ],
                startedAt: now.addingTimeInterval(-31 * 60),
                affectedLines: ["NWK-WTC"]
            ),
            Issue(
                id: "demo-suspended",
                kind: .suspension,
                title: "Service Suspended",
                updates: [
                    update(
                        9111,
                        48,
                        "PATHAlert: Disabled Train",
                        "HOB-WTC delayed due to a disabled train at Exchange Place."
                    ),
                    update(
                        9112,
                        22,
                        "PATHAlert Update: Service Suspended",
                        "HOB-WTC service is suspended in both directions due to a disabled train at Exchange Place. Customers may use HOB-33 or NWK-WTC."
                    ),
                ],
                startedAt: now.addingTimeInterval(-48 * 60),
                affectedLines: ["HOB-WTC"]
            ),
            Issue(
                id: "demo-planned",
                kind: .plannedWork,
                title: "Planned Weekend Service",
                updates: [
                    update(
                        9121,
                        26 * 60,
                        "PATH \(weekend.short) Planned Weekend Service",
                        "Exchange Place station will be closed \(weekend.long) for track work. NWK-WTC and HOB-WTC trains will bypass Exchange Place."
                    ),
                ],
                startedAt: now.addingTimeInterval(-26 * 60 * 60)
            ),
            Issue(
                id: "demo-elevator",
                kind: .elevator,
                title: "Elevator Out of Service",
                updates: [
                    update(
                        9131,
                        5 * 60,
                        "PATHAlert: Elevator Out of Service",
                        "The street to mezzanine elevator at Grove Street is out of service for maintenance."
                    ),
                ],
                startedAt: now.addingTimeInterval(-5 * 60 * 60)
            ),
        ]
    }

    /// A sample issue that ended yesterday, for the archive.
    static func archived(now: Date) -> [Issue] {
        let start = now.addingTimeInterval(-26 * 60 * 60)
        return [
            Issue(
                id: "demo-ended",
                kind: .delay,
                title: "Switch Problem",
                updates: [
                    IssueUpdate(
                        id: 9141,
                        date: start,
                        subject: "PATHAlert: Switch Problem",
                        message: "HOB-33 delayed. Switch problem at Hoboken."
                    ),
                    IssueUpdate(
                        id: 9142,
                        date: start.addingTimeInterval(40 * 60),
                        subject: "PATHAlert Final Update: Switch Problem",
                        message: "HOB-33 service has resumed with residual delays."
                    ),
                ],
                startedAt: start,
                endedAt: start.addingTimeInterval(40 * 60)
            ),
        ]
    }

    /// The Saturday and Sunday after `now`, as PATH writes them in a title ("Sat 12/19 &
    /// Sun 12/20") and in a closure ("Sat, Dec 19, 12 AM to Sun, Dec 20, 11:59 PM").
    static func comingWeekend(after now: Date) -> (short: String, long: String) {
        let calendar = PathTime.calendar
        let saturday = calendar.nextDate(
            after: now,
            matching: DateComponents(weekday: 7),
            matchingPolicy: .nextTime
        ) ?? now
        let sunday = calendar.date(byAdding: .day, value: 1, to: saturday) ?? saturday
        func parts(_ date: Date) -> (month: Int, day: Int) {
            (calendar.component(.month, from: date), calendar.component(.day, from: date))
        }
        let months = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
        let sat = parts(saturday), sun = parts(sunday)
        return ("Sat \(sat.month)/\(sat.day) & Sun \(sun.month)/\(sun.day)",
                "Sat, \(months[sat.month - 1]) \(sat.day), 12 AM to Sun, \(months[sun.month - 1]) \(sun.day), 11:59 PM")
    }
}
#endif
