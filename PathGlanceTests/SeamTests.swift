import Foundation
import CoreLocation
import Testing
@testable import PathGlance

/// Stands in for PATH's website: each request is answered from `routes`, by a piece of
/// its address. A request nothing answers fails like a dropped connection.
final class FakeNet {
    struct Answer {
        var status = 200
        var body = Data()
    }

    var routes: [String: Answer]
    /// The two feeds are asked at the same moment from different threads, so the list of
    /// what was asked is kept behind a lock.
    private let lock = NSLock()
    private var log: [String] = []
    var asked: [String] { lock.withLock { log } }

    init(_ routes: [String: Answer] = [:]) { self.routes = routes }

    /// Runs `body` with this in place of the network, then puts the real one back.
    func run<Result>(_ body: () async throws -> Result) async rethrows -> Result {
        Net.fetch = { [self] request in
            let address = request.url?.absoluteString ?? ""
            lock.withLock { log.append(address) }
            guard let answer = routes.first(
                where: { address.contains($0.key) }
            )?.value, let url = request.url else {
                throw URLError(.notConnectedToInternet)
            }
            return (answer.body, HTTPURLResponse(
                url: url,
                statusCode: answer.status,
                httpVersion: nil,
                headerFields: nil
            )!)
        }
        defer { Net.fetch = Net.live }
        return try await body()
    }

    static let schedulePage = "schedules-maps.model.json"
    static let liveFeed = "ridepath.json"
    static let alertFeed = "portauthority/alerts"

    /// The live feed's shape, as PATH sends it: seconds as text, one message per train.
    static func live(
        _ trains: [(code: String, sign: String, seconds: Int)],
        written: Date = Date()
    ) -> Data {
        let stamp = ISO8601DateFormatter.string(
            from: written,
            timeZone: PathTime.calendar.timeZone,
            formatOptions: [.withInternetDateTime, .withFractionalSeconds]
        )
        let results = Dictionary(grouping: trains, by: \.code).map { code, list -> [String: Any] in
            ["consideredStation": code, "destinations": [["label": "ToNY", "messages": list.map {
                ["target": "X", "secondsToArrival": String($0.seconds), "arrivalTimeMessage": "\($0.seconds / 60) min",
                 "lineColor": "FF9900", "headSign": $0.sign, "lastUpdated": stamp]
            }]]]
        }
        return try! JSONSerialization.data(withJSONObject: ["results": results])
    }

    /// The alert feed's shape.
    static func alerts(
        _ list: [(id: Int, incident: Int, subject: String, message: String, open: Bool, sent: Date)]
    ) -> Data {
        try! JSONSerialization.data(
            withJSONObject: list.map {
                ["messageid": $0.id, "ebid": $0.incident, "Subject": $0.subject, "SentMessage": $0.message, "TemplateName": "PATHAlert",
                 "state": $0.open ? "Open" : "Closed", "sentdate2": "/Date(\(Int($0.sent.timeIntervalSince1970 * 1000)))/"] as [String: Any]
            }
        )
    }
}

/// A Core Location that only remembers what it was asked.
final class FakeLocationManager: LocationManaging {
    weak var delegate: CLLocationManagerDelegate?
    var desiredAccuracy: CLLocationAccuracy = 0
    var authorizationStatus: CLAuthorizationStatus
    var monitoredRegions: Set<CLRegion> = []
    private(set) var calls: [String] = []

    init(_ status: CLAuthorizationStatus) { authorizationStatus = status }

    func requestWhenInUseAuthorization() { calls.append("whenInUse") }
    func requestAlwaysAuthorization() { calls.append("always") }
    func requestLocation() { calls.append("location") }
    func startMonitoringSignificantLocationChanges() { calls.append("significant") }
    func startMonitoring(for region: CLRegion) { monitoredRegions.insert(region) }
}

extension StoredState {
    /// Runs `body`, then puts the App Group's files back as they were found.
    static func keepingFiles<Result>(_ body: () async throws -> Result) async throws -> Result {
        let names = ["schedule.json", "issues.json", "daytypes.json", "timetables/index.json", IssueLog.activeFileName, SharedFeed.fileName]
        let urls = names.compactMap(SharedStore.fileURL)
        let saved = urls.map { try? Data(contentsOf: $0) }
        let folder = SharedStore.fileURL("timetables")
        let before = Set(
            folder.flatMap { try? FileManager.default.contentsOfDirectory(atPath: $0.path) } ?? []
        )
        defer {
            for (url, data) in zip(urls, saved) {
                if let data { try? data.write(to: url, options: .atomic) } else { try? FileManager.default.removeItem(at: url) }
            }
            if let folder {
                for name in (try? FileManager.default.contentsOfDirectory(atPath: folder.path)) ?? [] where !before.contains(name) {
                    try? FileManager.default.removeItem(at: folder.appendingPathComponent(name))
                }
            }
        }
        return try await body()
    }

/// Everything that reaches PATH's website or Core Location, with a stand-in for each, so
/// no test here makes a request or shows a permission prompt.
@MainActor @Suite struct SeamTests {
    private let now = Fixture.date("2026-11-24 07:00")

    private func wipeLogs() {
        SharedStore.remove("issues.json")
        SharedStore.remove(IssueLog.activeFileName)
        SharedStore.remove("daytypes.json")
        SharedFeed.reset()
    }

    // MARK: The feeds

    @Test func theLiveFeedIsReadAndAFailureGivesNoTrains() async {
        let net = FakeNet(
            [FakeNet.liveFeed: .init(
                body: FakeNet.live(
                    [("JSQ", "33rd Street", 120), ("HOB", "World Trade Center", 600)]
                )
            )]
        )
        let arrivals = await net.run { await RealtimeFeed.fetch() }
        #expect(arrivals.count == 2)
        #expect(Set(arrivals.map(\.station)) == [.journalSquare, .hoboken])
        #expect(net.asked.count == 1 && net.asked[0].contains("ridepath.json"))

        // Nothing answers: the schedule stands alone.
        #expect(await FakeNet().run { await RealtimeFeed.fetch() }.isEmpty)
        // A web page where the feed should be.
        let page = FakeNet(
            [FakeNet.liveFeed: .init(body: Data("<html>Service unavailable</html>".utf8))]
        )
        #expect(await page.run { await RealtimeFeed.fetch() }.isEmpty)
    }

    @Test func everyRequestAsksForAFreshAnswerWithItsTimeout() {
        let request = Net.request(RealtimeFeed.url, timeout: 6)
        #expect(
            request.timeoutInterval == 6 && request.cachePolicy == .reloadIgnoringLocalCacheData
        )
        #expect(
            Net.request(WebTimetableImporter.pageURL).timeoutInterval == 60,
            "The default when none is given"
        )
    }

    @Test func theIssueFeedSaysNothingRatherThanAllClearWhenItFails() async {
        let sent = Fixture.date("2026-11-24 06:40")
        let body = FakeNet.alerts(
            [(1, 900, "PATHAlert: Signal Problem", "JSQ-33 delayed.", true, sent)]
        )
        let good = await FakeNet(
            [FakeNet.alertFeed: .init(body: body)]
        ).run { await PathAlertFeed.fetch() }
        #expect(good?.count == 1 && good?.first?.isOpen == true && good?.first?.sent == sent)

        #expect(await FakeNet().run { await PathAlertFeed.fetch() } == nil, "No connection")
        #expect(
            await FakeNet(
                [FakeNet.alertFeed: .init(status: 503, body: body)]
            ).run { await PathAlertFeed.fetch() } == nil,
            "An error page"
        )
        #expect(
            await FakeNet(
                [FakeNet.alertFeed: .init(body: Data("<html>".utf8))]
            ).run { await PathAlertFeed.fetch() } == nil,
            "Not the feed"
        )
        #expect(
            await FakeNet(
                [FakeNet.alertFeed: .init(body: Data("[]".utf8))]
            ).run { await PathAlertFeed.fetch() }?.isEmpty == true,
            "Really all clear"
        )
    }

    @Test func theScheduleDownloadReadsThePageOrSaysWhyNot() async throws {
        let good = try await FakeNet(
            [FakeNet.schedulePage: .init(body: Fixture.pageModel())]
        ).run { try await WebTimetableImporter.download() }
        #expect(good.feedVersion == "Effective November 16, 2026")
        #expect(good.departures.count == Station.allCases.count)

        await #expect(throws: WebTimetableError.self) {
            try await FakeNet(
                [FakeNet.schedulePage: .init(status: 503, body: Fixture.pageModel())]
            ).run { try await WebTimetableImporter.download() }
        }
        do {
            _ = try await FakeNet(
                [FakeNet.schedulePage: .init(status: 404)]
            ).run { try await WebTimetableImporter.download() }
            Issue.record("A missing page must not read as a schedule")
        } catch {
            #expect(error.localizedDescription == "Schedule download failed (HTTP 404).")
        }
        await #expect(
            throws: URLError.self
        ) { try await FakeNet().run { try await WebTimetableImporter.download() } }
    }

    @Test func twoDownloadsOfOnePageAreTheSameSchedule() throws {
        // The page is read through dictionaries, in no fixed order. The result must not show it.
        let prints = try (0..<4).map { _ in try #require(
            TimetableArchive.fingerprint(
                of: try WebTimetableImporter.build(pageModel: Fixture.pageModel())
            )
        ) }
        #expect(Set(prints).count == 1)
        var shuffled = Fixture.schedule
        shuffled.departures = shuffled.departures.mapValues { $0.reversed() }
        #expect(
            TimetableArchive.fingerprint(of: shuffled) == prints[0],
            "The same trains in another order"
        )
        var fewer = Fixture.schedule
        fewer.departures[Station.newark.rawValue]?.removeLast()
        #expect(TimetableArchive.fingerprint(of: fewer) != prints[0])
        // Ties on the minute are settled by day type, then routing.
        let list = [Departure(minute: 5, service: 1, downstream: 2), Departure(minute: 5, service: 0, downstream: 9), Departure(minute: 5, service: 0, downstream: 3), Departure(minute: 1, service: 2, downstream: 1)]
        #expect(
            list.sorted(by: Departure.inScheduleOrder).map { [$0.minute, $0.service, $0.downstream] } == [[1, 2, 1], [5, 0, 3], [5, 0, 9], [5, 1, 2]]
        )
    }

    // MARK: The app's downloads

    @Test func downloadingTheScheduleSavesItOnceAndAFailureKeepsTheOld() async throws {
        try await StoredState.keepingFiles {
            await StoredState.freshAsync {
                SharedStore.remove("schedule.json")
                let known = Set(TimetableArchive.entries().map(\.id))
                let model = AppModel()
                #expect(model.schedule == nil)

                await FakeNet(
                    [FakeNet.schedulePage: .init(body: Fixture.pageModel())]
                ).run { await model.downloadSchedule() }
                #expect(model.schedule?.feedVersion == "Effective November 16, 2026")
                #expect(model.errorMessage == nil && !model.isImporting)
                #expect(SharedStore.loadSchedule() != nil, "The widgets read the same file")
                #expect(TimetableArchive.entries().filter { !known.contains($0.id) }.count == 1)

                // The same page again tomorrow: still one schedule on the list.
                await FakeNet(
                    [FakeNet.schedulePage: .init(body: Fixture.pageModel())]
                ).run { await model.downloadSchedule() }
                #expect(TimetableArchive.entries().filter { !known.contains($0.id) }.count == 1)

                // The page breaks: the message says so and the schedule in use stays.
                await FakeNet(
                    [FakeNet.schedulePage: .init(body: Data("{}".utf8))]
                ).run { await model.downloadSchedule() }
                #expect(model.errorMessage == "PATH's schedule page has changed (no pages).")
                #expect(model.schedule?.feedVersion == "Effective November 16, 2026")
                await FakeNet().run { await model.downloadSchedule() }
                #expect(model.errorMessage != nil && model.schedule != nil && !model.isImporting)
            }
        }
    }

    @Test func refreshingIssuesMergesThemAndAFailedFetchChangesNothing() async throws {
        try await StoredState.keepingFiles {
            await StoredState.freshAsync {
                wipeLogs()
                let model = AppModel()
                let sent = Date().addingTimeInterval(-600)
                let open = FakeNet.alerts(
                    [(1, 901, "PATHAlert: Signal Problem", "JSQ-33 delayed. Signal problem at Grove St.", true, sent)]
                )
                await FakeNet(
                    [FakeNet.alertFeed: .init(body: open)]
                ).run { await model.refreshIssues() }
                #expect(model.issues.active.count == 1)
                #expect(IssueLog.load().active.count == 1, "Saved for the widgets")

                // The feed is down: the issue is not mistaken for over.
                await FakeNet().run { await model.refreshIssues() }
                #expect(model.issues.active.count == 1)

                // PATH closes it.
                let closed = FakeNet.alerts(
                    [(1, 901, "PATHAlert: Signal Problem", "JSQ-33 delayed.", false, sent),
                    (2, 901, "PATHAlert Final Update: Signal Problem", "JSQ-33 resuming normal service.", false, sent.addingTimeInterval(300))]
                )
                await FakeNet(
                    [FakeNet.alertFeed: .init(body: closed)]
                ).run { await model.refreshIssues() }
                #expect(model.issues.active.isEmpty && model.issues.archived.count == 1)
            }
        }
    }

    @Test func theBackgroundCheckStillReadsIssuesWhenTheSchedulePageFails() async throws {
        try await StoredState.keepingFiles {
            await StoredState.freshAsync {
                wipeLogs()
                SharedStore.remove("schedule.json")
                let open = FakeNet.alerts(
                    [(1, 902, "PATHAlert: Delay", "NWK-WTC delayed.", true, Date().addingTimeInterval(-300))]
                )

                let broken = FakeNet(
                    [FakeNet.schedulePage: .init(status: 500), FakeNet.alertFeed: .init(body: open)]
                )
                await broken.run { await AppModel.backgroundRefresh() }
                #expect(SharedStore.loadSchedule() == nil, "A failed page saves nothing")
                #expect(IssueLog.load().active.count == 1)
                #expect(
                    broken.asked.contains { $0.contains(FakeNet.schedulePage) } && broken.asked.contains { $0.contains(FakeNet.alertFeed) }
                )

                let working = FakeNet(
                    [FakeNet.schedulePage: .init(
                        body: Fixture.pageModel()
                    ), FakeNet.alertFeed: .init(body: Data("[]".utf8))]
                )
                await working.run { await AppModel.backgroundRefresh() }
                #expect(SharedStore.loadSchedule()?.feedVersion == "Effective November 16, 2026")
                #expect(IssueLog.load().active.isEmpty, "PATH no longer lists it")
            }
        }
    }

    // MARK: What the widgets draw from

    @Test func aWidgetStartsFromTheChosenStationThenTheNewestFix() {
        let saved = Fixture.date("2026-11-24 06:00")
        let hoboken = WidgetPlanner.Fix(
            latitude: Station.hoboken.latitude,
            longitude: Station.hoboken.longitude,
            timestamp: saved.addingTimeInterval(60)
        )
        #expect(
            WidgetPlanner.station(
                manual: nil,
                saved: nil,
                savedAt: nil,
                fix: nil
            ) == .journalSquare
        )
        #expect(
            WidgetPlanner.station(
                manual: .newport,
                saved: .harrison,
                savedAt: saved,
                fix: hoboken
            ) == .newport,
            "A station picked by hand wins"
        )
        #expect(
            WidgetPlanner.station(
                manual: nil,
                saved: .harrison,
                savedAt: saved,
                fix: hoboken
            ) == .hoboken,
            "The widget's fix is newer"
        )
        var old = hoboken
        old.timestamp = saved.addingTimeInterval(-60)
        #expect(
            WidgetPlanner.station(
                manual: nil,
                saved: .harrison,
                savedAt: saved,
                fix: old
            ) == .harrison,
            "The app's station is newer"
        )
        #expect(
            WidgetPlanner.station(
                manual: nil,
                saved: .harrison,
                savedAt: saved,
                fix: nil
            ) == .harrison
        )
        #expect(
            WidgetPlanner.station(
                manual: nil,
                saved: nil,
                savedAt: nil,
                fix: hoboken
            ) == .hoboken,
            "No saved station to compare with"
        )
    }

    @Test func thePlanFollowsLinesPreferredAndMarksAnIssue() async throws {
        try await StoredState.keepingFiles {
            try await StoredState.freshAsync {
                wipeLogs()
                let quiet = WidgetPlanner.plan(
                    now: now,
                    style: WidgetStyle(),
                    station: .journalSquare,
                    schedule: Fixture.schedule,
                    arrivals: [],
                    alerts: nil
                )
                #expect(
                    quiet.groups.map(\.target) == [.worldTradeCenter, .thirtyThirdStreet] || quiet.groups.map(\.target) == [.thirtyThirdStreet, .worldTradeCenter]
                )
                #expect(
                    quiet.groups.allSatisfy { !$0.trains.isEmpty && $0.trains.allSatisfy { !$0.isLive } }
                )
                #expect(DayTypeLog.load().days.isEmpty, "No live trains, nothing learned")
                #expect(IssueLog.load().issues.isEmpty)

                // The first line is the one preferred, and a hidden line leaves the plan.
                SharedStore.lineOrder = [.thirtyThirdStreet, .worldTradeCenter, .newark, .hoboken, .journalSquare]
                SharedStore.hiddenTargets = [.worldTradeCenter]
                let preferred = WidgetPlanner.plan(
                    now: now,
                    style: WidgetStyle(),
                    station: .journalSquare,
                    schedule: Fixture.schedule,
                    arrivals: [],
                    alerts: nil
                )
                #expect(preferred.groups.first?.target == .thirtyThirdStreet)
                #expect(!preferred.groups.contains { $0.target == .worldTradeCenter })

                // An issue PATH posts is saved for the app to read, and reaches the board.
                let alert = try #require(
                    PathAlertFeed.alerts(
                        in: FakeNet.alerts(
                            [(1, 903, "PATHAlert: Signal Problem", "JSQ-33 delayed. Signal problem.", true, now.addingTimeInterval(-300))]
                        )
                    )
                )
                let flagged = WidgetPlanner.plan(
                    now: now,
                    style: WidgetStyle(),
                    station: .journalSquare,
                    schedule: Fixture.schedule,
                    arrivals: [],
                    alerts: alert
                )
                #expect(IssueLog.load().active.count == 1)
                #expect(flagged.groups.contains { $0.target == .thirtyThirdStreet })
            }
        }
    }

    @Test func liveTrainsTeachTheDayAndALateOneBecomesAnIssue() async throws {
        try await StoredState.keepingFiles {
            try await StoredState.freshAsync {
                wipeLogs()
                // Saturdays run every 20 minutes, so a train 12 minutes late is not taken for the next one.
                let saturday = Fixture.date("2026-11-28 07:15")
                let arrivals = [Fixture.arrival(
                    .journalSquare,
                    "33rd Street",
                    at: Fixture.date("2026-11-28 07:35")
                )]
                let plan = WidgetPlanner.plan(
                    now: saturday,
                    style: WidgetStyle(),
                    station: .journalSquare,
                    schedule: Fixture.schedule,
                    arrivals: arrivals,
                    alerts: []
                )
                let line = try #require(plan.groups.first { $0.target == .thirtyThirdStreet })
                #expect(line.trains.first?.isLive == true)
                #expect(line.delay == .minor && line.delayMinutes >= 10)
                let noticed = IssueLog.load(now: saturday).active
                #expect(noticed.count == 1 && noticed.first?.detected == true)
                // Nobody measures it again: forty minutes on it is over, without a widget saying so.
                #expect(IssueLog.load(now: saturday.addingTimeInterval(41 * 60)).active.isEmpty)
                #expect(
                    DayTypeLog.load().days[String(
                        PathTime.ymd(of: saturday)
                    )]?.samples == arrivals.count
                )

                // With live times switched off the delay is not measured at all.
                wipeLogs()
                _ = WidgetPlanner.plan(
                    now: saturday,
                    style: WidgetStyle(),
                    station: .journalSquare,
                    schedule: Fixture.schedule,
                    arrivals: arrivals,
                    alerts: [],
                    usesRealtime: false
                )
                #expect(IssueLog.load().active.isEmpty)
            }
        }
    }

    @Test func aWidgetHasNothingToPlanUntilTheAppHasASchedule() async throws {
        try await StoredState.keepingFiles {
            try await StoredState.freshAsync {
                wipeLogs()
                SharedStore.remove("schedule.json")
                let net = FakeNet(
                    [FakeNet.liveFeed: .init(
                        body: FakeNet.live([("JSQ", "33rd Street", 180)])
                    ), FakeNet.alertFeed: .init(body: Data("[]".utf8))]
                )
                #expect(
                    await net.run { await WidgetPlanner.plan(
                        now: Date(),
                        style: WidgetStyle(),
                        station: .journalSquare
                    ) } == nil
                )
                #expect(net.asked.isEmpty, "Nothing is fetched for a board that cannot be drawn")

                try SharedStore.save(Fixture.schedule)
                let plan = try #require(
                    await net.run { await WidgetPlanner.plan(
                        now: Date(),
                        style: WidgetStyle(),
                        station: .journalSquare
                    ) }
                )
                #expect(plan.station == .journalSquare && !plan.groups.isEmpty)
                #expect(net.asked.count == 2)

                // A second widget a moment later reads the first one's look: PATH is not asked again.
                #expect(
                    await net.run { await WidgetPlanner.plan(
                        now: Date(),
                        style: WidgetStyle(),
                        station: .journalSquare
                    ) } != nil
                )
                #expect(net.asked.count == 2)

                // Live times switched off: only issues are fetched.
                SharedFeed.reset()
                SharedStore.useRealtime = false
                let quiet = FakeNet([FakeNet.alertFeed: .init(body: Data("[]".utf8))])
                #expect(
                    await quiet.run { await WidgetPlanner.plan(
                        now: Date(),
                        style: WidgetStyle(),
                        station: .journalSquare
                    ) } != nil
                )
                #expect(quiet.asked.count == 1 && quiet.asked[0].contains(FakeNet.alertFeed))
            }
        }
    }

    // MARK: Location

    private func fix(_ station: Station) -> CLLocation {
        CLLocation(latitude: station.latitude, longitude: station.longitude)
    }

    @Test func locationIsOnlyAskedForWhenTheUserAsks() {
        StoredState.fresh {
            let unasked = FakeLocationManager(.notDetermined)
            let service = LocationService(manager: unasked)
            #expect(service.authorization == .notDetermined)
            service.start()
            service.refresh()
            #expect(
                unasked.calls.isEmpty && unasked.monitoredRegions.isEmpty,
                "Opening the app asks for nothing"
            )
            service.requestPermission()
            #expect(unasked.calls == ["whenInUse"])

            // Granted while using: the next ask is for Always.
            let using = FakeLocationManager(.authorizedWhenInUse)
            let second = LocationService(manager: using)
            second.start()
            #expect(
                using.calls == ["location"] && using.monitoredRegions.isEmpty,
                "No station regions without Always"
            )
            second.requestPermission()
            #expect(using.calls == ["location", "always"])
            second.refresh()
            #expect(using.calls.last == "location")

            // Denied or already Always: nothing more to ask.
            for status in [CLAuthorizationStatus.denied, .restricted, .authorizedAlways] {
                let manager = FakeLocationManager(status)
                LocationService(manager: manager).requestPermission()
                #expect(manager.calls.isEmpty)
            }
            let denied = FakeLocationManager(.denied)
            LocationService(manager: denied).refresh()
            #expect(denied.calls.isEmpty)
        }
    }

    @Test func alwaysWatchesEveryStationOnce() {
        StoredState.fresh {
            let manager = FakeLocationManager(.authorizedAlways)
            let service = LocationService(manager: manager)
            service.start()
            #expect(
                Set(
                    manager.monitoredRegions.map(\.identifier)
                ) == Set(Station.allCases.map(\.rawValue))
            )
            #expect(manager.calls == ["significant", "location"])
            service.start()
            #expect(
                manager.monitoredRegions.count == Station.allCases.count,
                "Starting again adds none twice"
            )

            // A phone that cannot watch regions still follows significant moves.
            let limited = FakeLocationManager(.authorizedAlways)
            LocationService(manager: limited, canMonitor: false).start()
            #expect(
                limited.monitoredRegions.isEmpty && limited.calls == ["significant", "location"]
            )
        }
    }

    @Test func aFixOrAStationRegionSetsTheStationForTheWidgets() {
        StoredState.fresh {
            let manager = FakeLocationManager(.authorizedAlways)
            let service = LocationService(manager: manager)
            let system = CLLocationManager()
            #expect(service.station == nil && SharedStore.autoStation == nil)

            service.locationManager(system, didUpdateLocations: [])
            #expect(service.station == nil, "No fix, no change")
            service.locationManager(system, didUpdateLocations: [fix(.harrison), fix(.groveStreet)])
            #expect(service.station == .groveStreet, "The newest fix")
            #expect(SharedStore.autoStation == .groveStreet && SharedStore.autoStationDate != nil)

            let region = CLCircularRegion(
                center: fix(.hoboken).coordinate,
                radius: 200,
                identifier: Station.hoboken.rawValue
            )
            service.locationManager(system, didEnterRegion: region)
            #expect(service.station == .hoboken && SharedStore.autoStation == .hoboken)
            service.locationManager(
                system,
                didEnterRegion: CLCircularRegion(
                    center: fix(.hoboken).coordinate,
                    radius: 200,
                    identifier: "elsewhere"
                )
            )
            #expect(service.station == .hoboken, "A region the app did not set is ignored")

            // A failed fix keeps the last station.
            service.locationManager(system, didFailWithError: URLError(.timedOut))
            #expect(service.station == .hoboken)

            // The user turns access on in Settings: the service starts watching.
            manager.authorizationStatus = .authorizedWhenInUse
            service.locationManagerDidChangeAuthorization(system)
            #expect(
                service.authorization == .authorizedWhenInUse && manager.calls.last == "location"
            )
        }
    }
}
}
