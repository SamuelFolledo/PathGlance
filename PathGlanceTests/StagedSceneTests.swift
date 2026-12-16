import Foundation
import Testing
@testable import PathGlance

/// The made-up scenes for pictures go through the same reading as PATH's real alerts.
@Suite("Staged scenes of PATH")
struct StagedSceneTests {
    private let now = Date(timeIntervalSince1970: 1_797_000_000)

    @Test func aLaunchArgumentNamesAScene() {
        #expect(
            StagedScene.named("suspended") == .suspended && StagedScene.named("stopClosed") == .stopClosed && StagedScene.named("stationClosed") == .stationClosed
        )
        #expect(StagedScene.named(nil) == nil && StagedScene.named("earthquake") == nil)
    }

    @Test func aSuspendedLineIsPATHsOwnSuspensionAndItsTrainsLeaveTheFeed() {
        let issue = StagedScene.suspended.issues(now: now)[0]
        #expect(issue.kind == .suspension && issue.isActive && issue.severity == .major)
        #expect(
            issue.affects(
                from: .journalSquare,
                to: .thirtyThirdStreet
            ) && !issue.affects(from: .journalSquare, to: .worldTradeCenter)
        )
        let live = [RealtimeArrival(
            station: .journalSquare,
            headSign: "33rd Street",
            arrival: now.addingTimeInterval(120)
        ),
                    RealtimeArrival(
                        station: .journalSquare,
                        headSign: "World Trade Center",
                        arrival: now.addingTimeInterval(300)
                    ),
                    RealtimeArrival(
                        station: .groveStreet,
                        headSign: "Journal Square",
                        arrival: now.addingTimeInterval(200)
                    ),
                    RealtimeArrival(
                        station: .harrison,
                        headSign: "World Trade Center",
                        arrival: now.addingTimeInterval(240)
                    )]
        let left = StagedScene.suspended.arrivals(live)
        #expect(
            left.map(\.headSign) == ["World Trade Center", "World Trade Center"],
            "The suspended line has no live train; the other line keeps its own"
        )
        #expect(
            TrainsBoard.status(
                of: .thirtyThirdStreet,
                origin: .journalSquare,
                arrivals: left,
                issues: [issue],
                quiet: [],
                now: now
            ) == .suspended
        )
        #expect(
            TrainsBoard.status(
                of: .thirtyThirdStreet,
                origin: .journalSquare,
                arrivals: live,
                issues: [issue],
                quiet: [],
                now: now
            ) == nil,
            "With PATH's real trains left in, a live train outweighs the alert: which is why the scene takes them out"
        )
        #expect(
            TrainsBoard.status(
                of: .worldTradeCenter,
                origin: .journalSquare,
                arrivals: left,
                issues: [issue],
                quiet: [],
                now: now
            ) == nil
        )
    }

    @Test func aClosedStopOrStationIsABigIssueThatSuspendsNothingAndLeavesTheFeedAlone() {
        let live = [RealtimeArrival(
            station: .journalSquare,
            headSign: "33rd Street",
            arrival: now.addingTimeInterval(120)
        )]
        for scene in [StagedScene.stopClosed, .stationClosed] {
            let issue = scene.issues(now: now)[0]
            #expect(
                issue.severity == .major && issue.kind != .suspension && issue.updates.count == 2
            )
            #expect(scene.arrivals(live).count == 1)
            #expect(
                TrainsBoard.status(
                    of: .thirtyThirdStreet,
                    origin: .journalSquare,
                    arrivals: live,
                    issues: [issue],
                    quiet: [],
                    now: now
                ) == nil
            )
        }
        #expect(
            IssueMatcher.relevance(
                of: StagedScene.stationClosed.issues(now: now)[0],
                station: .journalSquare,
                target: .thirtyThirdStreet
            ) == .station
        )
        #expect(
            IssueMatcher.relevance(
                of: StagedScene.stopClosed.issues(now: now)[0],
                station: .journalSquare,
                target: .thirtyThirdStreet
            ) != nil,
            "A closed stop along your line is your line's issue"
        )
    }

    @Test func everySceneHasItsOwnIssue() {
        #expect(
            Set(
                StagedScene.allCases.flatMap { $0.issues(now: now) }.map(\.id)
            ).count == StagedScene.allCases.count
        )
    }
}

extension StoredState {
    @MainActor @Suite("A staged scene on the model")
    struct StagedSceneModelTests {
        @Test func theScenesIssuesAreOpenIssuesWhileTheAppRunsAndNothingIsSaved() {
            StoredState.fresh {
                #expect(AppModel().stagedScene == nil && AppModel().stagedIssues.isEmpty)
                UserDefaults.standard.set("suspended", forKey: "stagedScene")
                let model = AppModel()
                #expect(
                    model.stagedScene == .suspended && model.openIssues.contains { $0.id == "staged-suspended" }
                )
                #expect(
                    model.badgeIssues.contains { $0.id == "staged-suspended" } && model.boardIssues.contains { $0.id == "staged-suspended" }
                )
                #expect(
                    !IssueLog.load().active.contains { $0.id == "staged-suspended" },
                    "Never written to the issue log"
                )
                let live = [RealtimeArrival(
                    station: .journalSquare,
                    headSign: "33rd Street",
                    arrival: Date().addingTimeInterval(120)
                )]
                #expect(model.staged(live).isEmpty && AppModel.init().staged(live).isEmpty)
                let requests = model.stopsRequests
                model.showNextStops()
                #expect(model.stopsRequests == requests + 1)
                let settings = model.settingsRequests
                model.showSettings()
                #expect(
                    model.settingsRequests == settings + 1,
                    "Settings opens for a picture the same way"
                )
                UserDefaults.standard.removeObject(forKey: "stagedScene")
                #expect(AppModel().staged(live).count == 1)
            }
        }
    }
}
