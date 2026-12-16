import Foundation

/// Made-up issues, for screenshots and UI tests (`-sampleBanners YES`). Never saved.
extension Issue {
    /// Two made-up issues, for screenshots and UI tests.
    static func samples(now: Date) -> [Issue] {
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
        return [
            Issue(
                id: "sample-signal",
                kind: .delay,
                title: "Signal Problem",
                updates: [update(
                    1,
                    42,
                    "PATHAlert: Signal Problem",
                    "JSQ-33 delayed. Dispatch has reported a signal problem at Grove St."
                ),
                          update(
                              2,
                              30,
                              "PATHAlert Update: Signal Problem",
                              "JSQ-33 delayed up to 15 min. Maintenance dispatched."
                          ),
                          update(
                              3,
                              17,
                              "PATHAlert Update: Signal Problem",
                              "JSQ-33 delayed up to 15 min. Crews on site, trains holding at Newport."
                          )],
                startedAt: now.addingTimeInterval(-42 * 60),
                affectedLines: ["JSQ-33"]
            ),
            Issue(
                id: "sample-track",
                kind: .other,
                title: "Track Change",
                updates: [update(
                    4,
                    95,
                    "PATHAlert: Track Change",
                    "NWK-WTC trains are leaving from Harrison track H."
                )],
                startedAt: now.addingTimeInterval(-95 * 60)
            ),
        ]
    }

    /// A made-up issue that ended two days ago, for the archive.
    static func archivedSample(now: Date) -> Issue {
        let start = now.addingTimeInterval(-50 * 3600)
        return Issue(
            id: "sample-ended",
            kind: .delay,
            title: "Switch Problem",
            updates: [IssueUpdate(
                id: 6,
                date: start,
                subject: "PATHAlert: Switch Problem",
                message: "HOB-33 delayed. Switch problem at Hoboken."
            ),
                      IssueUpdate(
                          id: 7,
                          date: start.addingTimeInterval(1800),
                          subject: "PATHAlert Final Update: Switch Problem",
                          message: "HOB-33 service has resumed."
                      )],
            startedAt: start,
            endedAt: start.addingTimeInterval(1800)
        )
    }

    /// A made-up notice that names no line and no station, for the Issues tab's "Other" block.
    static func unplacedSample(now: Date) -> Issue {
        Issue(
            id: "sample-notice",
            kind: .other,
            title: "Customer Service",
            updates: [IssueUpdate(
                id: 5,
                date: now.addingTimeInterval(-3 * 3600),
                subject: "PATHAlert: Customer Service",
                message: "The customer service line is closed for the holiday."
            )],
            startedAt: now.addingTimeInterval(-3 * 3600)
        )
    }
}
