import Foundation
import Testing
@testable import PathGlance

@Suite("Closed banners")
struct BannerRulesTests {
    private let today = 20261129

    private func issue(_ messages: [String], detected: Bool = false) -> PathGlance.Issue {
        let start = Fixture.date("2026-11-29 08:00")
        return PathGlance.Issue(
            id: "signal",
            kind: .delay,
            title: "Signal Problem",
            updates: messages.enumerated().map { index, message in
                IssueUpdate(
                    id: index + 1,
                    date: start.addingTimeInterval(Double(index) * 600),
                    subject: "PATHAlert Update",
                    message: message
                )
            },
            startedAt: start,
            detected: detected
        )
    }

    @Test func aClosedBannerStaysAwayForTheDay() {
        let open = issue(["JSQ-33 delayed."])
        #expect(
            BannerRules.isHidden(BannerDismissal(day: today, update: 1), issue: open, today: today)
        )
        #expect(
            !BannerRules.isHidden(
                BannerDismissal(day: today - 1, update: 1),
                issue: open,
                today: today
            ),
            "Back the next day"
        )
        #expect(!BannerRules.isHidden(nil, issue: open, today: today))
        // A holiday note has no issue behind it.
        #expect(
            BannerRules.isHidden(BannerDismissal(day: today, update: nil), issue: nil, today: today)
        )
    }

    @Test func newsBringsItBack() {
        let updated = issue(["JSQ-33 delayed.", "JSQ-33 delayed up to 20 min. Crews on site."])
        #expect(
            !BannerRules.isHidden(
                BannerDismissal(day: today, update: 1),
                issue: updated,
                today: today
            )
        )
        // Closed again after the news: away again.
        #expect(
            BannerRules.isHidden(
                BannerDismissal(day: today, update: 2),
                issue: updated,
                today: today
            )
        )
    }

    @Test func wordThatItIsOverDoesNot() {
        let over = issue(["JSQ-33 delayed.", "JSQ-33 service has resumed."])
        #expect(
            BannerRules.isHidden(BannerDismissal(day: today, update: 1), issue: over, today: today)
        )
        // Resumed, but trains are still late: that is news.
        let residual = issue(
            ["JSQ-33 delayed.", "JSQ-33 service has resumed with residual delays."]
        )
        #expect(
            !BannerRules.isHidden(
                BannerDismissal(day: today, update: 1),
                issue: residual,
                today: today
            )
        )
    }

    @Test func aDelayTheAppMeasuresAgainIsNotNews() {
        let measured = issue(["About 12 min behind.", "About 14 min behind."], detected: true)
        #expect(
            BannerRules.isHidden(
                BannerDismissal(day: today, update: 1),
                issue: measured,
                today: today
            )
        )
    }

    @Test func readingThatAnIssueIsOver() {
        for text in ["PATHAlert Final Update: Signal Problem", "The earlier signal problem has been resolved.", "NWK-WTC service has resumed.",
                     "Trains are operating on or close to schedule.", "JSQ-33 resuming normal service.", "The elevator is back in service."] {
            #expect(BannerRules.saysOver(text), "\(text)")
        }
        for text in ["JSQ-33 delayed up to 15 min. Crews on site.", "NWK-WTC running normally, JSQ-33 delayed.",
                     "Service has resumed with residual delays.", "HOB-33 remains suspended."] {
            #expect(!BannerRules.saysOver(text), "\(text)")
        }
        // The subject counts too.
        #expect(
            BannerRules.saysOver(
                IssueUpdate(
                    id: 1,
                    date: Date(),
                    subject: "PATHAlert Final Update: Signal Problem",
                    message: "JSQ-33."
                )
            )
        )
    }
}
