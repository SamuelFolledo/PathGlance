import XCTest

/// Drives the real app against PATH's live data, so these need a network connection.
/// They check that the screens open and respond, not what the trains are.
/// Set `TEST_RUNNER_SHOT_DIR` to a folder to keep a screenshot of each step.
final class PathGlanceUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    private func launch(
        tab: String? = "trains",
        extra: [String] = [],
        keepsLook: Bool = false,
        remembers: Bool = false
    ) {
        // The welcome note has a test of its own; everywhere else it would be in the way.
        // The train list starts in its default look, whatever a test that failed half way
        // left chosen, unless the test is about the look being remembered. Every screen
        // opens on its default segment, whatever the last test left showing, unless the
        // test is about that being remembered (`remembers`; `tab` nil then opens on the tab last showing).
        app.launchArguments = (tab.map { ["-startTab", $0] } ?? []) + ["-skipWelcome", "YES"] + (keepsLook ? [] : ["-trainsLook", "plain"])
            + (remembers ? [] : ["-forgetChoices", "YES"]) + extra
        app.launch()
    }

    private func shot(_ name: String) {
        let screenshot = XCUIScreen.main.screenshot()
        let attachment = XCTAttachment(screenshot: screenshot)
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
        if let folder = ProcessInfo.processInfo.environment["SHOT_DIR"] {
            try? screenshot.pngRepresentation.write(
                to: URL(fileURLWithPath: folder).appendingPathComponent("\(name).png")
            )
        }
    }

    private var picker: XCUIElement { app.otherElements["destinationPicker"] }

    /// 8:14 AM today in New York, as `-fixedNow` takes it: a morning's trains
    /// whatever hour the tests run at.
    private static func thisMorning() -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/New_York")!
        let moment = ISO8601DateFormatter()
        moment.timeZone = calendar.timeZone
        return moment.string(
            from: calendar.date(
                bySettingHour: 8,
                minute: 14,
                second: 0,
                of: Date()
            )!
        )
    }

    /// "Now" is offered: it is in the tree, out beside the tab bar. Hidden, it is taken
    /// out of the hierarchy once it has slid behind the bar (2026-12-20), so VoiceOver and
    /// XCTest do not find it; until then it was found there, transparent (2026-12-18).
    private func nowIsOffered() -> Bool {
        let now = app.buttons["backToNow"], last = app.buttons["tab-widget"]
        guard now.exists else { return false }
        XCTAssertTrue(
            last.exists && now.frame.minX >= last.frame.maxX - 1,
            "Now, when it is in the tree, stands out beside the tab bar"
        )
        return true
    }

    /// Only the trains that can be seen are in the accessibility tree: none under the
    /// header and the column names, none behind the tab bar, none drawn beyond the screen
    /// (the owner, 2026-12-20: "VoiceOver should only say the currently visible trains").
    /// A row counts as seen with its middle in that room (`ListFrame.heard`).
    private func onlyTheTrainsSeenAreInTheTree(_ context: String) {
        let rows = app.buttons.matching(
            NSPredicate(format: "label BEGINSWITH 'Depart'")
        ).allElementsBoundByIndex
        let names = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'column-'"))
        let headerBottom = names.firstMatch.frame.maxY
        let barTop = app.buttons["tab-trains"].frame.minY
        XCTAssertFalse(rows.isEmpty, "\(context): trains are in the tree")
        for row in rows {
            XCTAssertGreaterThanOrEqual(
                row.frame.midY,
                headerBottom,
                "\(context): \(row.label) is under the header"
            )
            XCTAssertLessThanOrEqual(
                row.frame.midY,
                barTop,
                "\(context): \(row.label) is behind the tab bar"
            )
        }
    }

    /// Guides explain an action the first time. Accept one if it is showing.
    private func confirmGuideIfShown() {
        let confirm = app.buttons["guideConfirm"]
        if confirm.waitForExistence(timeout: 2) {
            confirm.tap()
            _ = confirm.waitForNonExistence(timeout: 3)
        }
    }

    /// Scrolls until `element` can be tapped.
    private func reveal(_ element: XCUIElement) {
        for _ in 0..<8 where !element.isHittable { app.swipeUp() }
    }

    /// The same inside Settings, dragging by the sheet's left margin: a swipe from the
    /// middle of the screen can start on the Text size slider and move that instead, and
    /// the last rows come to rest behind the tab bar, where they still count as hittable.
    private func revealInSettings(_ element: XCUIElement) {
        let low = app.coordinate(withNormalizedOffset: CGVector(dx: 0.02, dy: 0.75))
        let high = app.coordinate(withNormalizedOffset: CGVector(dx: 0.02, dy: 0.45))
        let floor = app.buttons["tab-trains"].frame.minY - 8
        /// A frame read while the list still coasts is already out of date, so each look waits.
        func settle() { _ = app.buttons["no-such-button"].waitForExistence(timeout: 0.4) }
        // A tap meant to close a popover can close the sheet under it too. Say so plainly
        // instead of scrolling a sheet that is not there.
        let title = app.staticTexts["Settings"].firstMatch
        if !title.exists, !element.exists {
            XCTFail("The Settings sheet was closed before \(element) was looked for")
            app.buttons["settingsButton"].tap()
            _ = title.waitForExistence(timeout: 5)
        }
        for _ in 0..<16 where !element.exists || element.frame.maxY > floor {
            low.press(forDuration: 0.05, thenDragTo: high)
            settle()
        }
        XCTAssertTrue(element.exists, "\(element) is not in Settings")
        for _ in 0..<16 where element.frame.minY < title.frame.maxY + 8 {
            high.press(forDuration: 0.05, thenDragTo: low)
            settle()
        }
        settle()
    }

    /// On the Widget tab the options scroll under the pinned preview and the tab bar, and a
    /// row behind either still counts as hittable. Drag until it is in the clear between them.
    private func revealBelowPreview(
        _ element: XCUIElement,
        preview name: String = "lockScreenPreview"
    ) {
        let preview = app.descendants(matching: .any)[name].firstMatch
        let tabBarTop = app.buttons["tab-trains"].frame.minY
        let middle = (preview.frame.maxY + tabBarTop) / 2
        for _ in 0..<12 {
            let frame = element.frame
            // With an edit in hand, Save and Cancel float above the tab bar and would take the tap.
            let save = app.buttons["saveLook"]
            let floor = save.exists ? min(save.frame.minY, tabBarTop) : tabBarTop
            if frame.minY > preview.frame.maxY + 8 && frame.maxY < floor - 8 { return }
            let start = app.coordinate(withNormalizedOffset: .zero).withOffset(
                CGVector(dx: 60, dy: middle)
            )
            let distance = max(-220, min(220, middle - frame.midY))
            start.press(
                forDuration: 0.05,
                thenDragTo: start.withOffset(CGVector(dx: 0, dy: distance))
            )
            // Look again only once the list has stopped: a frame read while it coasts is
            // already out of date, and the row can end up under the preview after all.
            _ = app.buttons["no-such-button"].waitForExistence(timeout: 0.5)
        }
    }

    /// Whether `element` lies wholly between the pinned preview (with the header's fade
    /// under it) and the tab bar or the Save bar, where a tap reaches it and nothing else.
    private func clearOfPreview(
        _ element: XCUIElement,
        preview name: String = "lockScreenPreview"
    ) -> Bool {
        let preview = app.descendants(matching: .any)[name].firstMatch
        let tabBarTop = app.buttons["tab-trains"].frame.minY
        let save = app.buttons["saveLook"]
        let floor = save.exists ? min(save.frame.minY, tabBarTop) : tabBarTop
        let frame = element.frame
        return frame.minY > preview.frame.maxY + 8 && frame.maxY < floor - 8
    }

    /// A preset's card, by the name under it.
    private func presetCard(_ id: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: "preset-\(id)").firstMatch
    }

    /// The strip a preset's card is in: each shape has its own.
    private func strip(of id: String) -> XCUIElement {
        let name = id.hasPrefix("round-") ? "roundPreview" : (id.hasPrefix("inline-") ? "inlinePreview" : "lockScreenPreview")
        return app.descendants(matching: .any)[name].firstMatch
    }

    /// One slow swipe along a preset strip, by about one Rectangle card's width; the strip
    /// snaps to cards. The finger goes down near the strip's top, on the cards themselves.
    private func swipeStrip(_ strip: XCUIElement, forward: Bool) {
        let frame = strip.frame
        let from = app.coordinate(withNormalizedOffset: .zero).withOffset(
            CGVector(dx: frame.midX + (forward ? 60 : -60), dy: frame.minY + 24)
        )
        from.press(
            forDuration: 0.05,
            thenDragTo: from.withOffset(
                CGVector(dx: (forward ? -1 : 1) * frame.width * 0.55, dy: 0)
            )
        )
        _ = app.buttons["no-such-button"].waitForExistence(timeout: 0.8)
        closeStripExplanationIfOpen()
    }

    /// A strip explains itself when pressed and held. When the app is busy as the finger
    /// lands (the lists are rebuilt every minute), the press before a drag can last long
    /// enough to count as a hold: the explanation then opens over the strip and the next
    /// tap only closes it. Suspected on 2026-12-04, when `testEveryPresetInItsCard`
    /// twice found a card whole on screen that could not be tapped; not proven.
    private func closeStripExplanationIfOpen() {
        for title in ["Lock screen preview", "Round widget preview", "Inline preview"] where app.staticTexts[title].exists {
            XCTContext.runActivity(
                named: "The strip's explanation opened during a swipe: closing it"
            ) { _ in
                app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.97)).tap()
                _ = app.staticTexts[title].waitForNonExistence(timeout: 3)
            }
        }
    }

    /// Chooses a preset the way a person does: swipes the strip until its card is whole
    /// on screen, then taps it. Several cards show at once and the rest are off screen,
    /// where a tap cannot land.
    private func choosePreset(
        _ id: String,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        let card = presetCard(id)
        XCTAssertTrue(
            card.waitForExistence(timeout: 5),
            "No card for \(id)",
            file: file,
            line: line
        )
        let width = app.frame.width
        let strip = strip(of: id)
        for _ in 0..<20 {
            let frame = card.frame
            if frame.minX >= 0, frame.maxX <= width { break }
            swipeStrip(strip, forward: frame.minX >= 0)
        }
        if !card.isSelected { card.tap() }
        // A tap that lands while the strip is still settling is lost: once more.
        if !card.waitForSelected(timeout: 3) { card.tap() }
        XCTAssertTrue(
            card.waitForSelected(timeout: 3),
            "\(id) can be chosen",
            file: file,
            line: line
        )
    }

    /// One press on a stepper's plus or minus. SwiftUI names the two buttons after the
    /// stepper ("linesStepper-Increment") on some systems and leaves them as plain
    /// "Increment" and "Decrement" inside it on others.
    private func step(_ id: String, up: Bool) {
        let direction = up ? "Increment" : "Decrement"
        let named = app.buttons["\(id)-\(direction)"]
        let button = named.exists ? named : app.descendants(matching: .any)[id].firstMatch.buttons[direction].firstMatch
        XCTAssertTrue(button.exists, "\(id) has a \(direction) button")
        button.tap()
    }

    /// What a stepper on the Widget tab is set to, as it reads: "2".
    private func stepperValue(_ id: String) -> String {
        app.descendants(matching: .any)[id].firstMatch.value as? String ?? ""
    }

    // MARK: Trains

    func testTrainsTabSwitchesDestinationByTapAndSwipe() {
        launch()
        XCTAssertTrue(
            picker.waitForExistence(timeout: 30),
            "The timetable should download and the destination tabs appear"
        )
        shot("01-trains")

        let second = picker.buttons.element(boundBy: 1)
        second.tap()
        XCTAssertTrue(second.isSelected)

        // A sideways swipe on the list turns to the next destination.
        let right = app.coordinate(withNormalizedOffset: CGVector(dx: 0.85, dy: 0.7))
        let left = app.coordinate(withNormalizedOffset: CGVector(dx: 0.15, dy: 0.7))
        right.press(
            forDuration: 0.05,
            thenDragTo: left,
            withVelocity: .fast,
            thenHoldForDuration: 0
        )
        XCTAssertTrue(
            picker.buttons.element(boundBy: 2).waitForSelected(),
            "Swiping left should select the third destination"
        )
        left.press(
            forDuration: 0.05,
            thenDragTo: right,
            withVelocity: .fast,
            thenHoldForDuration: 0
        )
        XCTAssertTrue(second.waitForSelected())
    }

    /// At rest the station is the title with the date under it. Scrolled on, the title
    /// leaves and the date stays; back at now, the title returns. The same at large text.
    func testHeaderGivesWayToTheDateWhenScrolled() {
        for (name, extra) in [("09-header", []), ("10-header-large", ["-textSizeOffset", "<integer>\(largestTextOffset)</integer>"])] {
            launch(extra: extra)
            XCTAssertTrue(picker.waitForExistence(timeout: 30))
            let title = app.buttons["originMenu"].firstMatch
            let date = app.buttons["dayBar"].firstMatch
            XCTAssertTrue(
                app.buttons.matching(
                    NSPredicate(format: "label BEGINSWITH 'Departs'")
                ).firstMatch.waitForExistence(timeout: 10)
            )
            XCTAssertTrue(title.exists, "The station title shows at rest")
            XCTAssertTrue(date.exists && date.label.hasPrefix("Today"), "The date shows at rest")
            XCTAssertLessThan(
                title.frame.maxY,
                date.frame.maxY,
                "The date sits under the title"
            )
            shot("\(name)-rest")

            let from = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.7))
            from.press(forDuration: 0.05, thenDragTo: from.withOffset(CGVector(dx: 0, dy: -260)))
            _ = title.waitForNonExistence(timeout: 5)
            shot("\(name)-scrolled")
            XCTAssertTrue(
                title.waitForNonExistence(timeout: 5),
                "Scrolled on, the station title leaves"
            )
            XCTAssertTrue(date.exists && date.isHittable, "The date is always there")
            XCTAssertEqual(
                picker.buttons.count,
                3,
                "The tabs stay"
            )
            shot("\(name)-scrolled")

            // Back up past the next train: the title returns.
            from.press(forDuration: 0.05, thenDragTo: from.withOffset(CGVector(dx: 0, dy: 420)))
            XCTAssertTrue(
                title.waitForExistence(timeout: 5),
                "Back at now or earlier, the station title returns"
            )
            XCTAssertTrue(date.exists)
            app.terminate()
        }
    }

    /// The top of Settings > Text size: as far above the phone's own size as the slider goes.
    private let largestTextOffset = 3

    func testFavoriteStopAddsAColumn() {
        launch()
        XCTAssertTrue(picker.waitForExistence(timeout: 30))
        // A favorite stop is starred in the station list, which stays open for it.
        let origin = app.buttons["originMenu"].firstMatch
        XCTAssertTrue(
            origin.waitForExistence(timeout: 10),
            "The station title can take a moment after the tabs"
        )
        origin.tap()
        let star = app.buttons["star-newport"]
        XCTAssertTrue(star.waitForExistence(timeout: 5))
        reveal(star)
        if !star.isSelected { star.tap() }
        XCTAssertTrue(star.waitForSelected(), "The star fills in")
        XCTAssertTrue(app.buttons["station-newport"].exists, "Starring a stop leaves the list open")
        XCTAssertTrue(
            app.buttons["menuClearFavorites"].waitForExistence(timeout: 3),
            "With a favorite, the list offers to clear them"
        )
        shot("02-station-stars")
        // Picking a station closes the list. (It also pins that station: the test below it in
        // this file, testStationButtonChangesTheStation, is the one about changing it.)
        let current = app.buttons["station-journalSquare"]
        for _ in 0..<4 where !current.isHittable { app.swipeDown() }
        current.tap()
        confirmGuideIfShown()
        // The tab an earlier run or test left showing may be another line: this is about 33rd.
        let uptown = picker.buttons["33rd Street"]
        XCTAssertTrue(uptown.waitForExistence(timeout: 5))
        uptown.tap()
        // And an earlier run may have been stopped with the column hidden: bring it back.
        let leftHidden = app.buttons["showColumn-newport"]
        if leftHidden.waitForExistence(timeout: 2) { leftHidden.tap() }
        let column = app.buttons["column-newport"]
        XCTAssertTrue(
            column.waitForExistence(timeout: 5),
            "Journal Square to 33rd passes Newport, so it gets a column"
        )
        XCTAssertTrue(
            app.buttons.matching(
                NSPredicate(format: "label BEGINSWITH 'Departs'")
            ).firstMatch.waitForExistence(timeout: 10),
            "The list comes back with the new column"
        )
        shot("03-columns")

        // Tapping a column's name hides it; it waits above the names until tapped again.
        column.tap()
        let hidden = app.buttons["showColumn-newport"]
        XCTAssertTrue(hidden.waitForExistence(timeout: 5), "A hidden column stays in reach")
        XCTAssertTrue(column.waitForNonExistence(timeout: 5))
        shot("03b-column-hidden")

        // Two columns are the least there can be: the last one beside your station stays.
        let destination = app.buttons["column-thirtyThirdStreet"]
        XCTAssertTrue(destination.exists)
        destination.tap()
        XCTAssertFalse(
            app.buttons["showColumn-thirtyThirdStreet"].waitForExistence(timeout: 2),
            "The second column cannot be hidden"
        )
        XCTAssertTrue(destination.exists)

        hidden.tap()
        XCTAssertTrue(column.waitForExistence(timeout: 5), "Tapping it brings the column back")

        // Unstarring takes the column away again, and leaves later runs as they began.
        origin.tap()
        XCTAssertTrue(star.waitForExistence(timeout: 5))
        reveal(star)
        star.tap()
        XCTAssertFalse(star.waitForSelected(timeout: 2), "The star empties")
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.97)).tap()
        XCTAssertTrue(column.waitForNonExistence(timeout: 5), "No favorite, no column")
    }

    func testIssueBannersPageOpenAndDismiss() {
        // Two made-up issues, and nothing put away from an earlier run.
        launch(extra: ["-sampleBanners", "YES", "-bannerDismissals", "none"])
        XCTAssertTrue(picker.waitForExistence(timeout: 30))
        let banner = app.buttons["issueBanner"].firstMatch
        XCTAssertTrue(
            banner.waitForExistence(timeout: 10),
            "An issue on this line shows above the trains"
        )
        let dots = app.descendants(matching: .any)["issueBannerDots"].firstMatch
        XCTAssertTrue(dots.exists, "More than one notice: the dots say so")
        XCTAssertTrue(dots.label.hasPrefix("Notice 1 of"), "label is \(dots.label)")
        shot("21-banner")

        // Sideways for the next one, and back.
        // Fixed points on the screen: the first banner itself moves away with the swipe.
        let frame = banner.frame
        let origin = app.coordinate(withNormalizedOffset: .zero)
        let right = origin.withOffset(CGVector(dx: frame.minX + frame.width * 0.8, dy: frame.midY))
        let left = origin.withOffset(CGVector(dx: frame.minX + frame.width * 0.1, dy: frame.midY))
        right.press(
            forDuration: 0.05,
            thenDragTo: left,
            withVelocity: .fast,
            thenHoldForDuration: 0
        )
        XCTAssertTrue(dots.waitForLabel(prefix: "Notice 2 of"), "label is \(dots.label)")
        shot("22-banner-second")
        left.press(
            forDuration: 0.05,
            thenDragTo: right,
            withVelocity: .fast,
            thenHoldForDuration: 0
        )
        XCTAssertTrue(dots.waitForLabel(prefix: "Notice 1 of"), "label is \(dots.label)")

        // A tap opens the issue with its updates on a rail.
        app.buttons["issueBanner"].firstMatch.tap()
        XCTAssertTrue(app.buttons["muteRow"].waitForExistence(timeout: 5))
        XCTAssertFalse(
            app.buttons["muteButton"].exists,
            "Muting is the row at the bottom, not a bell beside the X"
        )
        shot("23-issue-detail")
        app.buttons["Close"].firstMatch.tap()
        _ = app.buttons["muteRow"].waitForNonExistence(timeout: 3)

        // The X puts one away for the day.
        let before = app.buttons.matching(identifier: "issueBannerDismiss").count
        app.buttons["issueBannerDismiss"].firstMatch.tap()
        let fewer = NSPredicate { _, _ in self.app.buttons.matching(
            identifier: "issueBannerDismiss"
        ).count == before - 1 }
        XCTAssertEqual(
            XCTWaiter().wait(
                for: [XCTNSPredicateExpectation(predicate: fewer, object: nil)],
                timeout: 5
            ),
            .completed
        )
        shot("24-banner-dismissed")

        // The stops sheet carries the same notices.
        let trains = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Departs'"))
        XCTAssertTrue(trains.firstMatch.waitForExistence(timeout: 10))
        let onScreen = trains.allElementsBoundByIndex.filter { $0.frame.minY > 400 && $0.frame.maxY < 700 }.filter(\.isHittable)
        XCTAssertFalse(onScreen.isEmpty)
        onScreen[0].tap()
        XCTAssertTrue(app.buttons["laterTrain"].waitForExistence(timeout: 5))
        XCTAssertGreaterThan(app.buttons.matching(identifier: "issueBanner").count, 0)
        shot("25-stops-banner")
        app.buttons["Close"].firstMatch.tap()
    }

    func testTrainOpensItsStopsAndStepsToTheNext() {
        launch()
        XCTAssertTrue(picker.waitForExistence(timeout: 30))
        let trains = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Departs'"))
        XCTAssertTrue(trains.firstMatch.waitForExistence(timeout: 10))
        // Rows above and below the screen exist too; take one that can be tapped.
        let onScreen = trains.allElementsBoundByIndex.filter { $0.frame.minY > 300 && $0.frame.maxY < 700 }.filter(\.isHittable)
        XCTAssertFalse(onScreen.isEmpty)
        onScreen[0].tap()
        let time = app.descendants(matching: .any)["stopsTime"].firstMatch
        XCTAssertTrue(app.buttons["laterTrain"].waitForExistence(timeout: 5))
        shot("04-stops-sheet")
        // The arrow turns to the next train without closing the sheet. Tapped first: once
        // the content is pushed up, the arrows' row has passed up under the sheet's title
        // with the rest, and a tap where it was lands at the sheet's top edge or above it,
        // which closes the sheet (seen 2026-12-24).
        let before = time.label
        app.buttons["laterTrain"].tap()
        XCTAssertTrue(
            time.waitForLabelChange(from: before),
            "The later-train arrow should show another time"
        )
        XCTAssertTrue(app.buttons["Close"].exists)
        shot("05-next-train")
        // Pushing the content up shows the last stop whole, above the tab bar.
        let stopsStart = time.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        stopsStart.press(
            forDuration: 0.05,
            thenDragTo: stopsStart.withOffset(CGVector(dx: 0, dy: -250))
        )
        shot("04b-stops-scrolled")
        XCTAssertTrue(app.buttons["Close"].exists, "Pushed up, the sheet is still open")
        app.buttons["Close"].tap()
    }

    /// The train whose stops are showing is the first row of the list, right under the
    /// column names, where it shows above the sheet; it follows the sheet's arrows; and
    /// when the sheet closes the list stays where it is, with that train marked.
    func testTheChosenTrainLeadsTheListWhileItsStopsShow() {
        launch()
        XCTAssertTrue(picker.waitForExistence(timeout: 30))
        func pause(
            _ seconds: TimeInterval = 0.8
        ) { _ = app.buttons["no-such-button"].waitForExistence(timeout: seconds) }
        let trains = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Depart'"))
        let marked = app.buttons.matching(
            NSPredicate(format: "label BEGINSWITH 'Depart' AND isSelected == true")
        )
        XCTAssertTrue(trains.firstMatch.waitForExistence(timeout: 10))
        XCTAssertEqual(
            marked.count,
            0,
            "Nothing is marked before a train is opened"
        )
        let columnNames = app.buttons.matching(
            NSPredicate(format: "identifier BEGINSWITH 'column-'")
        ).firstMatch
        XCTAssertTrue(columnNames.waitForExistence(timeout: 10))
        let top = columnNames.frame.maxY, bottom = app.buttons["tab-trains"].frame.minY
        func row(near y: CGFloat) -> XCUIElement? {
            for index in 0..<min(trains.count, 80) {
                let row = trains.element(boundBy: index)
                if row.exists, row.frame.minY > y, row.frame.maxY < bottom, row.isHittable { return row }
            }
            return nil
        }
        // A train a few rows down is tapped: the list scrolls it up to the first row.
        let first = row(near: top + 130)
        XCTAssertNotNil(first)
        let firstLabel = first?.label ?? ""
        first?.tap()
        let later = app.buttons["laterTrain"]
        XCTAssertTrue(later.waitForExistence(timeout: 5))
        pause(1.2)
        XCTAssertEqual(marked.count, 1)
        XCTAssertEqual(marked.firstMatch.label, firstLabel)
        XCTAssertEqual(
            marked.firstMatch.frame.minY,
            top,
            accuracy: 12,
            "The train whose stops show is the first row under the column names"
        )
        shot("E1-chosen-train-first-with-its-stops")
        // One step on: the next train is marked and takes the first row.
        later.tap()
        pause(1.2)
        XCTAssertEqual(marked.count, 1)
        XCTAssertNotEqual(
            marked.firstMatch.label,
            firstLabel,
            "The mark is on the train the sheet shows now"
        )
        XCTAssertEqual(
            marked.firstMatch.frame.minY,
            top,
            accuracy: 12,
            "And that train is the first row"
        )
        shot("E2-chosen-train-follows-the-arrow")
        // Far on, and closed: the list stays where it is.
        for _ in 0..<12 where later.isEnabled { later.tap() }
        pause(1.5)
        let time = app.descendants(matching: .any)["stopsTime"].firstMatch.label
        let restY = marked.firstMatch.frame.minY
        XCTAssertEqual(
            restY,
            top,
            accuracy: 12
        )
        app.buttons["Close"].tap()
        XCTAssertTrue(later.waitForNonExistence(timeout: 5))
        pause(1.2)
        XCTAssertEqual(
            marked.count,
            1,
            "One row is marked once the sheet has closed"
        )
        let far = marked.firstMatch
        XCTAssertEqual(
            far.frame.minY,
            restY,
            accuracy: 0.5,
            "Closing the sheet does not move the list"
        )
        XCTAssertTrue(
            time.contains(
                far.label.replacingOccurrences(
                    of: "Departs ",
                    with: ""
                ).components(separatedBy: ",")[0]
            ),
            "The marked row (\(far.label)) is the train the sheet showed last (\(time))"
        )
        XCTAssertTrue(
            app.buttons["backToNow"].waitForExistence(timeout: 3),
            "Thirteen trains on, the way back is offered"
        )
        shot("E3-chosen-train-sheet-closed-list-stays")

        // Another destination: the mark does not follow there, and is gone on the way back.
        let tabs = picker.buttons.allElementsBoundByIndex
        if tabs.count > 1 {
            tabs[1].tap()
            pause(1.2)
            XCTAssertEqual(
                marked.count,
                0,
                "Another destination's list has no marked row"
            )
            tabs[0].tap()
            pause(1.2)
            XCTAssertEqual(
                marked.count,
                0,
                "And the mark does not come back"
            )
        }
    }

    /// "Now" (beside the tab bar) comes when the next train is out of view and the list is six rows
    /// on (or three fifths of what can be seen of it), and goes inside that.
    func testBackToNowComesSixRowsOnAndGoesInsideThat() {
        // At 8:14 AM today (`-fixedNow`): late at night a few rows on is already tomorrow,
        // and the rows and their spacing are not the ones counted here.
        launch(extra: ["-sampleBanners", "NO", "-fixedNow", Self.thisMorning()])
        XCTAssertTrue(picker.waitForExistence(timeout: 30))
        func pause(
            _ seconds: TimeInterval = 0.8
        ) { _ = app.buttons["no-such-button"].waitForExistence(timeout: seconds) }
        let back = app.buttons["backToNow"]
        // Hidden, "Now" is not in the accessibility tree at all (2026-12-20), so VoiceOver
        // cannot read it: offered is in the tree.
        func offered(within seconds: TimeInterval = 0) -> Bool {
            let deadline = Date().addingTimeInterval(seconds)
            repeat {
                if nowIsOffered() { return true }
                if seconds > 0 { pause(0.3) }
            } while Date() < deadline
            return false
        }
        pause()
        XCTAssertFalse(
            back.exists,
            "At the next train there is nothing to go back to: Now is not there"
        )
        onlyTheTrainsSeenAreInTheTree("At the next train")
        let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.7))
        // Three rows of 44 on: not yet.
        start.press(
            forDuration: 0.3,
            thenDragTo: start.withOffset(CGVector(dx: 0, dy: -132)),
            withVelocity: .slow,
            thenHoldForDuration: 0.3
        )
        pause()
        XCTAssertFalse(back.exists, "Three rows on is not far enough: Now is not there")
        shot("H1-back-to-now-three-rows-on-hidden")
        // Four more: seven rows on.
        start.press(
            forDuration: 0.3,
            thenDragTo: start.withOffset(CGVector(dx: 0, dy: -176)),
            withVelocity: .slow,
            thenHoldForDuration: 0.3
        )
        XCTAssertTrue(offered(within: 3), "Seven rows on it is offered")
        shot("H2-back-to-now-seven-rows-on-shown")
        // Seven rows on, the next train and the rows after it are under the header: they
        // are drawn, and not in the tree. Asked once the list has come to rest: while it
        // still coasts, the tree XCTest reads can be a frame behind the rows' places.
        pause(1.5)
        onlyTheTrainsSeenAreInTheTree("Seven rows on")
        // In Cards the same train leads the list: seven rows of 72, still offered.
        app.buttons["trainsLookButton"].tap()
        app.buttons["trainsLook-cards"].tap()
        pause(1.2)
        XCTAssertTrue(offered(within: 1), "Cards: seven rows on")
        app.buttons["trainsLookButton"].tap()
        app.buttons["trainsLook-plain"].tap()
        pause(1.2)
        back.tap()
        XCTAssertTrue(
            back.waitForNonExistence(timeout: 5),
            "Back at the next train it goes, out of the tree once it has slid away"
        )
        XCTAssertTrue(app.buttons["dayBar"].label.hasPrefix("Today"))
    }

    /// "Now" and the station button are the tab bar's accessories: both hide while a sheet
    /// is up and come back when it closes; the tab bar itself stays (2026-12-13).
    func testTheTabBarsAccessoriesHideUnderASheet() {
        launch(extra: ["-sampleBanners", "NO"])
        XCTAssertTrue(picker.waitForExistence(timeout: 30))
        let back = app.buttons["backToNow"], station = app.buttons["stationButton"].firstMatch
        let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.7))
        start.press(
            forDuration: 0.3,
            thenDragTo: start.withOffset(CGVector(dx: 0, dy: -400)),
            withVelocity: .slow,
            thenHoldForDuration: 0.3
        )
        XCTAssertTrue(back.waitForExistence(timeout: 3), "Far from the next train, Now is offered")
        XCTAssertTrue(station.exists)
        let trains = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Departs'"))
        trains.allElementsBoundByIndex.first(where: \.isHittable)?.tap()
        XCTAssertTrue(
            app.buttons["Close"].firstMatch.waitForExistence(timeout: 5),
            "A train's stops are open"
        )
        XCTAssertTrue(back.waitForNonExistence(timeout: 3), "Now hides under the sheet")
        XCTAssertFalse(station.exists, "and so does the station button")
        XCTAssertTrue(app.buttons["tab-trains"].isHittable, "The tab bar stays over the sheet")
        shot("H3-accessories-hidden-under-a-sheet")
        app.buttons["Close"].firstMatch.tap()
        XCTAssertTrue(station.waitForExistence(timeout: 3), "Closed: the station button is back")
        XCTAssertTrue(back.exists, "and Now, the list still away")
        back.tap()
        XCTAssertTrue(back.waitForNonExistence(timeout: 5))
    }

    /// The menu at the Trains header's top right chooses one of four looks for the list.
    /// Every look keeps the station, the date, the tabs, the column names and rows that
    /// open their stops; the choice is remembered. A picture of each, at rest and
    /// scrolled, dark and light.
    func testEveryLookOfTheTrainList() {
        let looks = ["plain", "timeline", "countdown", "cards"]
        launch(extra: ["-sampleBanners", "NO"])
        XCTAssertTrue(picker.waitForExistence(timeout: 30))
        func pause(
            _ seconds: TimeInterval = 0.8
        ) { _ = app.buttons["no-such-button"].waitForExistence(timeout: seconds) }
        let button = app.buttons["trainsLookButton"]
        XCTAssertTrue(button.waitForExistence(timeout: 10), "The look button is in the header")
        // Where the other tabs have their round button: the top right, level with the title.
        let title = app.buttons["originMenu"]
        XCTAssertGreaterThan(button.frame.minX, title.frame.midX)
        XCTAssertLessThan(
            abs(button.frame.midY - title.frame.midY),
            14,
            "Level with the station title"
        )
        // The very place and size of the Widget tab's Settings button and the Issues tab's.
        let place = button.frame
        app.buttons["tab-widget"].tap()
        let settings = app.buttons["settingsButton"]
        XCTAssertTrue(settings.waitForExistence(timeout: 10))
        XCTAssertEqual(
            settings.frame.minY,
            place.minY,
            accuracy: 1,
            "As high as the Widget tab's button"
        )
        XCTAssertEqual(
            settings.frame.maxX,
            place.maxX,
            accuracy: 1,
            "And as far right"
        )
        XCTAssertEqual(
            settings.frame.size.width,
            place.size.width,
            accuracy: 1
        )
        app.buttons["tab-trains"].tap()
        XCTAssertTrue(button.waitForExistence(timeout: 10))
        let trains = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Depart'"))
        let later = app.buttons["laterTrain"]
        func choose(_ look: String) {
            button.tap()
            let row = app.buttons["trainsLook-\(look)"]
            XCTAssertTrue(row.waitForExistence(timeout: 5), "\(look) is in the menu")
            if look == "plain" { shot("F0-look-menu") }
            row.tap()
            XCTAssertTrue(row.waitForNonExistence(timeout: 5), "Choosing closes the menu")
            pause(1.2)
        }
        func drag(_ distance: CGFloat) {
            // A drag down starts higher up, so the finger stays on the screen.
            let start = app.coordinate(
                withNormalizedOffset: CGVector(dx: 0.5, dy: distance < 0 ? 0.7 : 0.4)
            )
            start.press(
                forDuration: 0.05,
                thenDragTo: start.withOffset(CGVector(dx: 0, dy: distance))
            )
            pause(1.2)
        }
        for (number, look) in looks.enumerated() {
            choose(look)
            shot("F\(number + 1)-\(look)-dark-rest")
            // Everything the tab has is still there.
            XCTAssertTrue(title.exists, "\(look): the station title")
            XCTAssertTrue(app.buttons["dayBar"].exists && picker.exists, "\(look): date and tabs")
            XCTAssertTrue(
                app.buttons.matching(
                    NSPredicate(format: "identifier BEGINSWITH 'column-'")
                ).firstMatch.exists,
                "\(look): column names"
            )
            XCTAssertTrue(trains.firstMatch.waitForExistence(timeout: 10), "\(look): trains")
            // A row opens its stops, and is marked afterwards.
            var onScreen: XCUIElement?
            for index in 0..<min(trains.count, 80) {
                let row = trains.element(boundBy: index)
                if row.exists, row.frame.minY > 420, row.frame.maxY < 700, row.frame.minX >= 0, row.frame.maxX <= app.frame.width, row.isHittable {
                    onScreen = row
                    break
                }
            }
            XCTAssertNotNil(onScreen, "\(look): a row to tap")
            // The rows stand between the page's margins, as wide at the left as at the right.
            let margin: CGFloat = look == "plain" ? 4 : 16
            let rowFrame = onScreen?.frame ?? .zero
            XCTAssertEqual(
                rowFrame.minX,
                margin,
                accuracy: 1,
                "\(look): the rows start at the page's margin"
            )
            XCTAssertEqual(
                rowFrame.maxX,
                app.frame.width - margin,
                accuracy: 1,
                "\(look): and end at it"
            )
            onScreen?.tap()
            XCTAssertTrue(later.waitForExistence(timeout: 5), "\(look): a row opens its stops")
            app.buttons["Close"].tap()
            XCTAssertTrue(later.waitForNonExistence(timeout: 5))
            pause()
            XCTAssertEqual(
                app.buttons.matching(
                    NSPredicate(format: "label BEGINSWITH 'Depart' AND isSelected == true")
                ).count,
                1,
                "\(look): the opened train is marked"
            )
            shot("F\(number + 1)-\(look)-dark-chosen")
            drag(-330)
            XCTAssertTrue(
                app.buttons["dayBar"].exists && picker.exists,
                "\(look): the header stays when scrolled"
            )
            shot("F\(number + 1)-\(look)-dark-scrolled")
            // Back past the next train, so the station title returns for the next look.
            // The opened train leads the list since 2026-12-11, so the list may stand
            // several rows past the next train: "Now" takes it back when it is offered.
            let now = app.buttons["backToNow"]
            // Hidden, it is not in the tree: tap it only when it is.
            if nowIsOffered() {
                now.tap()
                pause(1.2)
            }
            drag(380)
            XCTAssertTrue(title.waitForExistence(timeout: 5), "\(look): the title is back")
        }
        // The choice is remembered by the next launch.
        XCTAssertEqual(button.value as? String, "Cards")
        app.terminate()
        launch(extra: ["-sampleBanners", "NO"], keepsLook: true)
        XCTAssertTrue(button.waitForExistence(timeout: 30))
        XCTAssertEqual(
            button.value as? String,
            "Cards",
            "The look is remembered"
        )

        // The same four in light mode.
        XCUIDevice.shared.appearance = .light
        defer { XCUIDevice.shared.appearance = .dark }
        pause(1.5)
        for (number, look) in looks.enumerated() {
            choose(look)
            XCTAssertTrue(trains.firstMatch.waitForExistence(timeout: 10), "\(look): trains")
            shot("F\(number + 1)-\(look)-light-rest")
            drag(-330)
            shot("F\(number + 1)-\(look)-light-scrolled")
            drag(380)
        }
        choose("plain")
        XCTAssertEqual(button.value as? String, "Default")
    }

    /// Where one day ends and the next begins, in each look: the last trains of the night,
    /// the day's heading, the first trains of the morning, and "Now" beside the tab bar.
    func testEveryLookWhereADayBegins() {
        // Today at 8:14 AM in New York (`-fixedNow`): late in the evening the night's last
        // trains are within six rows of the next one, and "Now" is rightly not offered.
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/New_York")!
        let today = calendar.date(
            bySettingHour: 8,
            minute: 14,
            second: 0,
            of: Date()
        )!
        launch(extra: ["-sampleBanners", "NO", "-fixedNow", Self.thisMorning()])
        XCTAssertTrue(picker.waitForExistence(timeout: 30))
        func pause(
            _ seconds: TimeInterval = 0.8
        ) { _ = app.buttons["no-such-button"].waitForExistence(timeout: seconds) }
        let dayBar = app.buttons["dayBar"].firstMatch
        XCTAssertTrue(dayBar.waitForExistence(timeout: 10))
        // Tomorrow, or yesterday on the month's last day: the calendar shows one month.
        let tomorrow = calendar.date(
            byAdding: .day,
            value: 1,
            to: today
        )!
        let sameMonth = calendar.component(
            .month,
            from: tomorrow
        ) == calendar.component(.month, from: today)
        let other = sameMonth ? tomorrow : calendar.date(
            byAdding: .day,
            value: -1,
            to: today
        )!
        let spoken = DateFormatter()
        spoken.calendar = calendar
        spoken.timeZone = calendar.timeZone
        spoken.locale = Locale(identifier: "en_US")
        spoken.dateFormat = "EEEE, MMMM d"
        dayBar.tap()
        let cell = app.buttons.matching(
            NSPredicate(format: "label BEGINSWITH %@", spoken.string(from: other))
        ).firstMatch
        XCTAssertTrue(
            cell.waitForExistence(timeout: 5),
            "The calendar has a cell for \(spoken.string(from: other))"
        )
        cell.tap()
        XCTAssertTrue(
            dayBar.waitForLabel(prefix: sameMonth ? "Tomorrow" : "Yesterday", timeout: 8),
            "label is \(dayBar.label)"
        )
        pause()
        let button = app.buttons["trainsLookButton"]
        for (number, look) in ["plain", "timeline", "countdown", "cards"].enumerated() {
            button.tap()
            let row = app.buttons["trainsLook-\(look)"]
            XCTAssertTrue(row.waitForExistence(timeout: 5))
            row.tap()
            XCTAssertTrue(row.waitForNonExistence(timeout: 5))
            pause(1.2)
            // The day's first train leads the list; a pull down shows its heading and the night before.
            let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.45))
            start.press(forDuration: 0.05, thenDragTo: start.withOffset(CGVector(dx: 0, dy: 230)))
            pause(1.2)
            XCTAssertTrue(nowIsOffered(), "\(look): Now is offered a day away")
            shot("G\(number + 1)-\(look)-where-a-day-begins")
            start.withOffset(CGVector(dx: 0, dy: 230)).press(forDuration: 0.05, thenDragTo: start)
            pause(1.2)
        }
        button.tap()
        app.buttons["trainsLook-plain"].tap()
        app.buttons["backToNow"].tap()
        XCTAssertTrue(dayBar.waitForLabel(prefix: "Today", timeout: 8))
    }

    func testDateJumpAndBackToNow() {
        launch()
        XCTAssertTrue(picker.waitForExistence(timeout: 30))
        let dayBar = app.buttons["dayBar"].firstMatch
        XCTAssertTrue(dayBar.waitForExistence(timeout: 10))
        XCTAssertTrue(dayBar.label.hasPrefix("Today"), "label is \(dayBar.label)")
        dayBar.tap()
        let calendarNow = app.buttons["calendarBackToNow"]
        XCTAssertTrue(calendarNow.waitForExistence(timeout: 5))
        shot("06-date-popup")

        // Staying on the day already showing closes the calendar and changes nothing.
        app.buttons["stayOnDay"].tap()
        XCTAssertTrue(calendarNow.waitForNonExistence(timeout: 5))
        XCTAssertTrue(dayBar.label.hasPrefix("Today"))

        // Another day of this month: tomorrow, or yesterday on the month's last day.
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/New_York")!
        let today = Date()
        let tomorrow = calendar.date(
            byAdding: .day,
            value: 1,
            to: today
        )!
        let sameMonth = calendar.component(
            .month,
            from: tomorrow
        ) == calendar.component(.month, from: today)
        let other = sameMonth ? tomorrow : calendar.date(
            byAdding: .day,
            value: -1,
            to: today
        )!
        let spoken = DateFormatter()
        spoken.calendar = calendar
        spoken.timeZone = calendar.timeZone
        spoken.locale = Locale(identifier: "en_US")
        spoken.dateFormat = "EEEE, MMMM d"
        dayBar.tap()
        XCTAssertTrue(calendarNow.waitForExistence(timeout: 5))
        let cell = app.buttons.matching(
            NSPredicate(format: "label BEGINSWITH %@", spoken.string(from: other))
        ).firstMatch
        XCTAssertTrue(
            cell.waitForExistence(timeout: 5),
            "The calendar has a cell for \(spoken.string(from: other))"
        )
        cell.tap()
        XCTAssertTrue(
            calendarNow.waitForNonExistence(timeout: 5),
            "Picking a day closes the calendar"
        )
        XCTAssertTrue(
            dayBar.waitForLabel(prefix: sameMonth ? "Tomorrow" : "Yesterday", timeout: 8),
            "label is \(dayBar.label)"
        )
        shot("06b-another-day")

        // The calendar's own way back.
        dayBar.tap()
        XCTAssertTrue(calendarNow.waitForExistence(timeout: 5))
        calendarNow.tap()
        XCTAssertTrue(dayBar.waitForLabel(prefix: "Today", timeout: 8), "label is \(dayBar.label)")

        // Scroll a long way down; the way back appears.
        for _ in 0..<6 { app.swipeUp(velocity: .fast) }
        let back = app.buttons["backToNow"]
        XCTAssertTrue(
            back.waitForExistence(timeout: 5),
            "Scrolling hours ahead should offer a way back to now"
        )
        back.tap()
        XCTAssertTrue(back.waitForNonExistence(timeout: 8))
        XCTAssertTrue(dayBar.waitForLabel(prefix: "Today", timeout: 8))
    }

    /// "Favorite stops" in a train's menu opens the station list, where the stars are.
    func testTrainMenuOpensTheStationListForFavorites() {
        launch()
        XCTAssertTrue(picker.waitForExistence(timeout: 30))
        let trains = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Departs'"))
        XCTAssertTrue(trains.firstMatch.waitForExistence(timeout: 10))
        let onScreen = trains.allElementsBoundByIndex.filter { $0.frame.minY > 300 && $0.frame.maxY < 700 }.filter(\.isHittable)
        XCTAssertFalse(onScreen.isEmpty)
        onScreen[0].press(forDuration: 1.0)
        let item = app.buttons["Favorite stops"]
        XCTAssertTrue(item.waitForExistence(timeout: 5), "The menu offers the favorite stops")
        XCTAssertTrue(app.buttons["Report a wrong time"].exists)
        shot("05b-train-menu")
        item.tap()
        XCTAssertTrue(
            app.buttons["star-newport"].waitForExistence(timeout: 5),
            "The station list opens, with a star on each stop"
        )
        XCTAssertFalse(app.buttons["favorite-newport"].exists, "The old list of checks is gone")
        shot("05c-stars-from-menu")
    }

    /// Tapping the tab already showing closes what lies over it.
    func testTappingTheTrainsTabAgainClosesItsSheet() {
        launch()
        XCTAssertTrue(picker.waitForExistence(timeout: 30))
        let trains = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Departs'"))
        XCTAssertTrue(trains.firstMatch.waitForExistence(timeout: 10))
        // The list redraws when live times arrive, so a row is looked up one at a time and
        // only read if it is still there: a list of all of them goes stale mid-read.
        var onScreen: XCUIElement?
        for index in 0..<min(trains.count, 60) {
            let row = trains.element(boundBy: index)
            if row.exists, row.frame.minY > 300, row.frame.maxY < 700, row.isHittable {
                onScreen = row
                break
            }
        }
        XCTAssertNotNil(onScreen)
        onScreen?.tap()
        let later = app.buttons["laterTrain"]
        XCTAssertTrue(later.waitForExistence(timeout: 5))
        app.buttons["tab-trains"].tap()
        XCTAssertTrue(later.waitForNonExistence(timeout: 5), "The stops sheet closes")
        XCTAssertTrue(app.buttons["dayBar"].firstMatch.label.hasPrefix("Today"))
    }

    func testStationButtonBringsTheTrainsTabForward() {
        launch(tab: "issues")
        let button = app.buttons["stationButton"].firstMatch
        XCTAssertTrue(button.waitForExistence(timeout: 30))
        XCTAssertTrue(
            app.buttons["tab-issues"].isSelected,
            "The Issues tab should be the one showing"
        )
        button.tap()
        XCTAssertTrue(
            app.buttons["station-hoboken"].waitForExistence(timeout: 5),
            "The station list should open"
        )
        XCTAssertTrue(
            app.buttons["tab-trains"].isSelected,
            "The Trains tab should be behind the list"
        )
        shot("20-station-from-issues")
    }

    func testStationButtonChangesTheStation() {
        launch()
        XCTAssertTrue(picker.waitForExistence(timeout: 30))
        app.buttons["stationButton"].firstMatch.tap()
        let hoboken = app.buttons["station-hoboken"]
        XCTAssertTrue(hoboken.waitForExistence(timeout: 5))
        shot("07-station-popover")
        hoboken.tap()
        // Without location the first change is explained and stored at once. With it,
        // the pick shows at once and Cancel and Save slide up above the tab bar.
        confirmGuideIfShown()
        XCTAssertTrue(
            app.buttons["From Hoboken. Change station"].firstMatch.waitForExistence(timeout: 5)
        )
        let save = app.buttons["saveStation"], cancel = app.buttons["cancelStation"]
        if save.waitForExistence(timeout: 2) {
            shot("07a-station-picked-save-offered")
            XCTAssertTrue(cancel.exists)
            cancel.tap()
            XCTAssertTrue(save.waitForNonExistence(timeout: 5), "Cancel takes the pair away")
            XCTAssertFalse(
                app.buttons["From Hoboken. Change station"].firstMatch.exists,
                "and goes back to the station before"
            )
            app.buttons["stationButton"].firstMatch.tap()
            XCTAssertTrue(hoboken.waitForExistence(timeout: 5))
            hoboken.tap()
            XCTAssertTrue(save.waitForExistence(timeout: 5))
            save.tap()
            XCTAssertTrue(save.waitForNonExistence(timeout: 5))
            XCTAssertTrue(
                app.buttons["From Hoboken. Change station"].firstMatch.exists,
                "Saved: it stays on Hoboken"
            )
        }
        // Put it back so later runs start from the default.
        app.buttons["stationButton"].firstMatch.tap()
        app.buttons["station-journalSquare"].tap()
        confirmGuideIfShown()
        if save.waitForExistence(timeout: 2) { save.tap() }
    }

    func testLandscapeKeepsTheList() {
        launch()
        XCTAssertTrue(picker.waitForExistence(timeout: 30))
        let trains = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Departs'"))
        XCTAssertTrue(trains.firstMatch.waitForExistence(timeout: 10))
        XCUIDevice.shared.orientation = .landscapeLeft
        XCTAssertTrue(picker.waitForExistence(timeout: 5))
        XCTAssertEqual(
            picker.buttons.count,
            3,
            "Every tab is still there"
        )
        XCTAssertTrue(trains.firstMatch.waitForExistence(timeout: 5), "And so are the trains")
        XCTAssertTrue(
            trains.allElementsBoundByIndex.contains(where: \.isHittable),
            "A train can be tapped in landscape"
        )
        XCTAssertTrue(app.buttons["stationButton"].firstMatch.isHittable)
        shot("08-landscape")
        XCUIDevice.shared.orientation = .portrait
    }

    // MARK: Widget

    func testWidgetLookIsEditedThenSaved() {
        launch(tab: "widget", extra: ["-resetWidgetLooks", "YES"])
        let picker = app.descendants(matching: .any)["shapePicker"].firstMatch
        XCTAssertTrue(picker.waitForExistence(timeout: 30))
        let save = app.buttons["saveLook"]
        func preset(_ id: String) -> XCUIElement {
            app.descendants(matching: .any).matching(identifier: "preset-\(id)").firstMatch
        }
        XCTAssertTrue(preset("default").waitForExistence(timeout: 10))
        let restore = app.buttons["restorePreset"]
        // An earlier run that failed may have left another preset saved, or Default edited.
        func backToDefault() {
            choosePreset("default")
            expectSelected(preset("default"))
            revealBelowPreview(restore)
            if restore.isEnabled { restore.tap() }
            if save.waitForExistence(timeout: 2) { save.tap() }
            XCTAssertTrue(save.waitForNonExistence(timeout: 5))
        }
        backToDefault()
        XCTAssertFalse(
            app.descendants(matching: .any).matching(identifier: "preset-custom").firstMatch.exists,
            "There is no Custom card"
        )
        shot("09-widget-tab")

        // Two cards are whole on screen, as two widgets are on the lock screen, the first
        // leading with nothing peeking in at its left; the third only peeks in at the right.
        let width = app.frame.width
        XCTAssertTrue(
            preset("default").frame.minX > 0 && preset("boldtimes").frame.maxX < width,
            "Default and Bold times are both whole on screen"
        )
        XCTAssertLessThan(
            preset("default").frame.maxX,
            preset("boldtimes").frame.minX,
            "side by side"
        )
        XCTAssertGreaterThan(
            preset("commuter").frame.maxX,
            width,
            "Commuter only peeks in"
        )
        XCTAssertGreaterThanOrEqual(preset("commuter").frame.minX, preset("boldtimes").frame.maxX)

        // Tapping a card in the strip chooses it and offers Save; Cancel puts it back.
        preset("boldtimes").tap()
        XCTAssertTrue(
            save.waitForExistence(timeout: 5),
            "Choosing another preset should offer Save"
        )
        XCTAssertTrue(preset("commuter").waitForExistence(timeout: 5))
        choosePreset("commuter")
        expectSelected(preset("commuter"))
        shot("10-presets")
        app.buttons["cancelLook"].tap()
        XCTAssertTrue(
            save.waitForNonExistence(timeout: 5),
            "Cancel should revert to the saved look"
        )
        expectSelected(preset("default"))

        // Swiped one card on, Default leaves the screen at the left and the leftmost card
        // still whole on it, Bold times, is chosen in its place. Save sends it to the widget.
        let rectangles = app.descendants(matching: .any)["lockScreenPreview"].firstMatch
        swipeStrip(rectangles, forward: true)
        // A swipe that lands while the strip is still settling from Cancel is lost.
        if !preset("boldtimes").waitForSelected(timeout: 3), preset("default").isSelected, preset("default").frame.minX > 0 { swipeStrip(rectangles, forward: true) }
        expectSelected(preset("boldtimes"))
        XCTAssertLessThan(
            preset("default").frame.minX,
            0,
            "Default has left the screen"
        )
        XCTAssertTrue(save.waitForExistence(timeout: 5))
        save.tap()
        XCTAssertTrue(save.waitForNonExistence(timeout: 5))

        // An edit stays with the preset in hand, which says so once it differs.
        XCTAssertFalse(preset("boldtimes").label.contains("edited"))
        let serif = app.buttons["font-serif"]
        revealBelowPreview(serif)
        serif.tap()
        XCTAssertTrue(save.waitForExistence(timeout: 5))
        expectSelected(preset("boldtimes"))
        XCTAssertTrue(
            preset("boldtimes").label.contains("edited"),
            "label is \(preset("boldtimes").label)"
        )
        save.tap()
        XCTAssertTrue(save.waitForNonExistence(timeout: 5))
        shot("11-edited-preset")

        // The edit waits with its preset while another is looked at.
        choosePreset("default")
        expectSelected(preset("default"))
        XCTAssertTrue(preset("boldtimes").label.contains("edited"))
        app.buttons["cancelLook"].tap()
        expectSelected(preset("boldtimes"))

        // Restore preset undoes it, on Save like any other change.
        revealBelowPreview(restore)
        XCTAssertTrue(restore.isEnabled)
        restore.tap()
        XCTAssertTrue(save.waitForExistence(timeout: 5))
        XCTAssertFalse(preset("boldtimes").label.contains("edited"))
        save.tap()
        XCTAssertTrue(save.waitForNonExistence(timeout: 5))
        XCTAssertFalse(restore.isEnabled, "Nothing left to restore")

        // The Round tab has its own presets and keeps its own edits.
        picker.buttons["Round widget"].tap()
        XCTAssertTrue(preset("round-default").waitForExistence(timeout: 5))
        shot("12-round-tab")
        // Every preset has every row: AM and PM is here on Default too, waiting for clock times.
        XCTAssertTrue(app.buttons["roundShowsPeriod"].exists, "Show AM and PM is on every preset")
        preset("round-clock").tap()
        expectSelected(preset("round-clock"))
        XCTAssertTrue(save.waitForExistence(timeout: 5))
        // A clock time can say AM or PM whether or not the station is on top.
        XCTAssertTrue(
            app.buttons["roundShowsPeriod"].waitForExistence(timeout: 5),
            "A clock time can show AM or PM"
        )
        let roundFrom = app.buttons["roundShowsFrom"]
        revealBelowPreview(roundFrom, preview: "roundPreview")
        XCTAssertTrue(roundFrom.isSelected, "The station starts on")
        shot("13-round-clock")
        roundFrom.tap()
        XCTAssertTrue(app.buttons["roundShowsPeriod"].exists)
        shot("13a-round-clock-no-station")
        // The same option on the round widget: Clock time counting minutes has no AM or PM.
        let roundMinutes = app.buttons["roundTimesMinutes"]
        let roundClock = app.buttons["roundTimesClock"]
        revealBelowPreview(roundMinutes, preview: "roundPreview")
        XCTAssertFalse(roundMinutes.isSelected, "Clock time starts with clock times")
        XCTAssertTrue(roundClock.isSelected)
        XCTAssertTrue(
            app.buttons["roundShowsUnit"].exists,
            "The options for minutes stay in view under clock times"
        )
        roundMinutes.tap()
        XCTAssertTrue(roundMinutes.waitForSelected())
        XCTAssertTrue(
            app.buttons["roundShowsPeriod"].exists && app.buttons["roundShowsArrival"].exists,
            "and those for clock times under minutes"
        )
        // How the units are written is listed under them whether they are on or off.
        let roundUnits = app.buttons["roundShowsUnit"]
        XCTAssertTrue(roundUnits.isSelected, "A wait says what it counts")
        XCTAssertTrue(
            app.buttons["roundShowsUnit-long"].isSelected && app.buttons["roundShowsUnit-short"].exists
        )
        // The station is off here, so there is a row for the ride time.
        XCTAssertTrue(app.buttons["roundShowsRide"].exists)
        shot("13b-round-clock-as-minutes")
        revealBelowPreview(roundUnits, preview: "roundPreview")
        roundUnits.tap()
        XCTAssertFalse(roundUnits.isSelected)
        XCTAssertTrue(
            app.buttons["roundShowsUnit-long"].exists && app.buttons["roundShowsUnit-short"].exists,
            "The two ways stay while units are off"
        )
        revealBelowPreview(roundUnits, preview: "roundPreview")
        roundUnits.tap()
        XCTAssertTrue(
            roundUnits.waitForSelected(),
            "The second tap on roundShowsUnit turns it back on"
        )
        revealBelowPreview(roundClock, preview: "roundPreview")
        roundClock.tap()
        XCTAssertTrue(roundClock.waitForSelected())
        // Round keeps its own font unless told to follow the Rectangle's.
        let sameFont = app.buttons["roundFontSource-same"]
        let ownFont = app.buttons["roundFontSource-own"]
        revealBelowPreview(ownFont, preview: "roundPreview")
        XCTAssertTrue(ownFont.isSelected && !sameFont.isSelected)
        let roundSerif = app.buttons["roundFont-serif"]
        XCTAssertTrue(roundSerif.exists)
        // The row above the one just revealed: it can still lie under the pinned strip.
        revealBelowPreview(sameFont, preview: "roundPreview")
        XCTAssertTrue(
            clearOfPreview(sameFont, preview: "roundPreview"),
            "roundFontSource-same is in the clear at \(sameFont.frame)"
        )
        sameFont.tap()
        XCTAssertTrue(sameFont.waitForSelected(), "The tap on roundFontSource-same took")
        XCTAssertTrue(roundSerif.exists, "Its own fonts stay listed while it follows the Rectangle")
        XCTAssertFalse(app.buttons["roundFont-standard"].isSelected, "and none of them is marked")
        shot("14a-round-font-same-as-rectangle")
        revealBelowPreview(ownFont, preview: "roundPreview")
        ownFont.tap()
        XCTAssertTrue(ownFont.waitForSelected())
        XCTAssertTrue(
            app.buttons["roundSizeSource-own"].exists && app.buttons["roundLine-first"].exists && app.descendants(matching: .any)["roundMaxTrains"].firstMatch.exists
        )
        revealBelowPreview(roundSerif, preview: "roundPreview")
        roundSerif.tap()
        expectSelected(preset("round-clock"))
        XCTAssertTrue(preset("round-clock").label.contains("edited"))
        shot("14-round-edited")
        app.buttons["cancelLook"].tap()
        XCTAssertTrue(save.waitForNonExistence(timeout: 5))
        expectSelected(preset("round-default"))

        // A swipe under the carousel goes back to the rectangle.
        let low = app.coordinate(withNormalizedOffset: CGVector(dx: 0.25, dy: 0.7))
        low.press(
            forDuration: 0.05,
            thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.7))
        )
        XCTAssertTrue(picker.buttons["Rectangle widget"].waitForExistence(timeout: 5))
        let rectangle = picker.buttons["Rectangle widget"]
        let selected = NSPredicate(format: "isSelected == true")
        wait(for: [XCTNSPredicateExpectation(predicate: selected, object: rectangle)], timeout: 5)

        // Back to the default for later runs.
        backToDefault()
    }

    /// A line PATH has suspended (staged, debug builds): its tab offers no wait and says
    /// "Suspended", and the banner over its list and the one in a train's stops are the
    /// same banner under the same title. (`S1-` pictures.)
    func testASuspendedLineSaysSoOnItsTabAndInBothBanners() {
        launch(extra: ["-stagedScene", "suspended"])
        XCTAssertTrue(picker.waitForExistence(timeout: 30))
        let saysSuspended = NSPredicate(
            format: "label CONTAINS[c] 'Suspended' OR value CONTAINS[c] 'Suspended'"
        )
        XCTAssertTrue(
            picker.descendants(
                matching: .any
            ).matching(saysSuspended).firstMatch.waitForExistence(timeout: 20),
            "The 33rd tab reads Suspended in place of a wait"
        )
        XCTAssertTrue(
            app.staticTexts["Suspended"].firstMatch.waitForExistence(timeout: 10),
            "The banner over the list is titled Suspended"
        )
        XCTAssertFalse(
            app.staticTexts["Service Suspended"].exists,
            "PATH's own title is on the issue's sheet, not on the line's banner"
        )
        shot("S1-01-suspended-tab-and-banner")
        let train = app.buttons.matching(
            NSPredicate(format: "label BEGINSWITH 'Departs'")
        ).firstMatch
        XCTAssertTrue(train.waitForExistence(timeout: 10))
        train.tap()
        XCTAssertTrue(
            app.staticTexts.matching(
                NSPredicate(format: "label BEGINSWITH 'Today'")
            ).firstMatch.waitForExistence(timeout: 10),
            "The stops sheet is open"
        )
        XCTAssertFalse(
            app.staticTexts["Service Suspended"].exists,
            "The stops sheet's banner is the same one, under the same title"
        )
        XCTAssertGreaterThanOrEqual(
            app.staticTexts.matching(identifier: "Suspended").count,
            2,
            "Suspended on the tab's banner and on the sheet's"
        )
        shot("S1-02-suspended-stops-sheet")
    }

    /// The app opens the way it was left: the main tab, the shape on the Widget tab and
    /// the line on the Issues tab come back after a relaunch.
    func testTheAppOpensWhereItWasLeft() {
        launch(
            tab: "widget",
            extra: ["-sampleWidgetData", "YES"],
            remembers: true
        )
        let shapes = app.descendants(matching: .any)["shapePicker"].firstMatch
        XCTAssertTrue(shapes.waitForExistence(timeout: 30))
        shapes.buttons["Inline widget"].tap()
        XCTAssertTrue(shapes.buttons["Inline widget"].waitForSelected(timeout: 5))
        app.buttons["tab-issues"].tap()
        let lines = app.descendants(matching: .any)["issueTabs"].firstMatch
        XCTAssertTrue(lines.waitForExistence(timeout: 10))
        let last = lines.buttons.element(boundBy: lines.buttons.count - 1)
        last.tap()
        XCTAssertTrue(last.waitForSelected(timeout: 5))
        let lastLabel = last.label
        app.terminate()

        // No tab named: the one last showing, on the line last showing.
        launch(
            tab: nil,
            extra: ["-sampleWidgetData", "YES"],
            remembers: true
        )
        XCTAssertTrue(
            lines.waitForExistence(timeout: 30),
            "The app opens on Issues, where it was left"
        )
        XCTAssertTrue(
            lines.buttons[lastLabel].waitForSelected(timeout: 5),
            "on the line last looked at"
        )
        shot("Q1-01-issues-reopened-on-the-last-line")
        app.buttons["tab-widget"].tap()
        XCTAssertTrue(
            shapes.buttons["Inline widget"].waitForSelected(timeout: 10),
            "The Widget tab is on Inline, as it was left"
        )
        XCTAssertTrue(
            app.descendants(matching: .any)["inlinePreview"].firstMatch.waitForExistence(timeout: 5)
        )
        shot("Q1-02-widget-reopened-on-inline")
        // Put back for later runs.
        shapes.buttons["Rectangle widget"].tap()
        app.buttons["tab-trains"].tap()
    }

    /// The owner's scenario of 2026-12-11: a preset keeps its unsaved changes while another
    /// is viewed and is marked "Unsaved"; Cancel and Save belong to the preset being
    /// viewed on the shape showing; Save sends only that. (`P1-` pictures.)
    func testPresetDraftsStayWithTheirPresetUntilSaved() {
        launch(
            tab: "widget",
            extra: ["-sampleWidgetData", "YES", "-resetWidgetLooks", "YES", "-widgetLegendHidden", "YES", "-foldedSections", "()"]
        )
        let picker = app.descendants(matching: .any)["shapePicker"].firstMatch
        XCTAssertTrue(picker.waitForExistence(timeout: 30))
        let save = app.buttons["saveLook"], cancel = app.buttons["cancelLook"]
        picker.buttons["Round widget"].tap()
        XCTAssertTrue(presetCard("round-default").waitForSelected(timeout: 10))
        XCTAssertFalse(save.exists, "Nothing is unsaved at the start")

        // Round A (Default) is edited: its preview shows it and Save is offered.
        let skip = app.buttons["roundSkipNext"]
        revealBelowPreview(skip, preview: "roundPreview")
        skip.tap()
        XCTAssertTrue(save.waitForExistence(timeout: 5))
        XCTAssertFalse(
            presetCard("round-default").label.contains("unsaved"),
            "The viewed card carries no unsaved mark"
        )
        shot("P1-01-roundA-edited")

        // Round B is viewed: A is marked, and B, not being the one in use, offers Save.
        presetCard("round-clock").tap()
        expectSelected(presetCard("round-clock"))
        XCTAssertTrue(
            presetCard("round-default").label.contains("unsaved changes"),
            "label is \(presetCard("round-default").label)"
        )
        XCTAssertTrue(save.exists, "Choosing a preset waits for Save too")
        shot("P1-02-roundB-viewed-roundA-unsaved")

        // Back on A: its buttons, no mark, and the tick still there. Save.
        presetCard("round-default").tap()
        expectSelected(presetCard("round-default"))
        XCTAssertFalse(presetCard("round-default").label.contains("unsaved"))
        revealBelowPreview(skip, preview: "roundPreview")
        XCTAssertTrue(skip.isSelected, "The draft waited with its preset")
        save.tap()
        XCTAssertTrue(save.waitForNonExistence(timeout: 5))
        XCTAssertTrue(
            presetCard("round-default").label.contains("edited"),
            "Saved, it reads Edited"
        )
        shot("P1-03-roundA-saved")

        // Rectangle A: the same rule, and a draft there does not show buttons on Round.
        picker.buttons["Rectangle widget"].tap()
        XCTAssertTrue(presetCard("default").waitForSelected(timeout: 10))
        XCTAssertFalse(save.exists)
        let serif = app.buttons["font-serif"]
        revealBelowPreview(serif)
        serif.tap()
        XCTAssertTrue(save.waitForExistence(timeout: 5))
        picker.buttons["Round widget"].tap()
        XCTAssertTrue(
            save.waitForNonExistence(timeout: 5),
            "Round has nothing unsaved: the buttons belong to the page showing"
        )
        picker.buttons["Rectangle widget"].tap()
        XCTAssertTrue(save.waitForExistence(timeout: 5))
        // The card beside Default: Default first, then A to Z (2026-12-10).
        presetCard("boldtimes").tap()
        expectSelected(presetCard("boldtimes"))
        XCTAssertTrue(presetCard("default").label.contains("unsaved changes"))
        shot("P1-04-rectangleB-viewed-rectangleA-unsaved")
        // Cancel on B goes back to A, which still holds its draft; Cancel there drops it.
        cancel.tap()
        expectSelected(presetCard("default"))
        XCTAssertTrue(save.exists)
        cancel.tap()
        XCTAssertTrue(save.waitForNonExistence(timeout: 5))
        XCTAssertFalse(presetCard("default").label.contains("edited"))

        // Back to the default for later runs.
        picker.buttons["Round widget"].tap()
        let restore = app.buttons["restoreRoundPreset"]
        revealBelowPreview(restore, preview: "roundPreview")
        restore.tap()
        if save.waitForExistence(timeout: 3) { save.tap() }
    }

    /// The Inline tab has its own presets and options; the rectangle and the circle have
    /// presets that use the room the station leaves.
    func testInlineTabAndPresetsWithoutTheStation() {
        launch(tab: "widget", extra: ["-resetWidgetLooks", "YES"])
        let picker = app.descendants(matching: .any)["shapePicker"].firstMatch
        XCTAssertTrue(picker.waitForExistence(timeout: 30))
        let save = app.buttons["saveLook"]
        let cancel = app.buttons["cancelLook"]
        func preset(_ id: String) -> XCUIElement {
            app.descendants(matching: .any).matching(identifier: "preset-\(id)").firstMatch
        }
        // Walks a strip to `id` by choosing each card in turn, as a person would.
        func turn(through ids: [String], prefix: String = "") {
            for id in ids {
                choosePreset(prefix + id)
                expectSelected(preset(prefix + id))
            }
        }
        XCTAssertTrue(preset("default").waitForExistence(timeout: 10))

        // Default first, then A to Z (2026-12-10): Three lines is still the last card.
        turn(
            through: ["boldtimes", "commuter", "countdown", "board", "headline", "large", "myline", "arrivals", "nexttwo", "nightowl", "packed", "ridetime", "timetable", "soft", "terminal", "threelines"]
        )
        shot("41-rectangle-three-lines")
        let lineCount = app.descendants(matching: .any)["linesStepper"].firstMatch
        revealBelowPreview(lineCount)
        XCTAssertEqual(
            stepperValue("linesStepper"),
            "3",
            "Three lines shows three"
        )
        XCTAssertFalse(app.buttons["showsHeader"].isSelected, "Three lines has no station row")
        XCTAssertFalse(preset("roomy").exists, "Roomy is gone")
        cancel.tap()
        XCTAssertTrue(save.waitForNonExistence(timeout: 5))

        // Round: the new presets, and the station on top of the default one.
        picker.buttons["Round widget"].tap()
        XCTAssertTrue(preset("round-default").waitForExistence(timeout: 5))
        expectSelected(preset("round-default"))
        XCTAssertLessThan(
            preset("round-default").frame.minX,
            preset("round-clock").frame.minX,
            "Default leads the Round strip"
        )
        XCTAssertFalse(
            preset("round-minutes").exists,
            "Minutes drew the same as Default and is gone"
        )
        XCTAssertFalse(preset("round-ring").exists, "The countdown ring is gone")
        shot("43a-round-default-with-station")
        for (number, id) in [(43, "clock"), (44, "nexttwo"), (45, "twolines"), (46, "arrival"), (47, "bignumber")] {
            turn(through: [id], prefix: "round-")
            XCTAssertTrue(
                app.buttons["roundShowsFrom"].exists,
                "\(id) offers Show the station from"
            )
            shot("\(number)-round-\(id)")
        }
        XCTAssertFalse(preset("round-waitandtime").exists, "Wait and time is gone")
        // Big number says "min" too, and can be told not to; the number stays inside the circle.
        let unit = app.buttons["roundShowsUnit"]
        revealBelowPreview(unit, preview: "roundPreview")
        XCTAssertTrue(unit.isSelected, "Big number starts with min")
        shot("48-round-bignumber-min")
        unit.tap()
        XCTAssertFalse(unit.isSelected)
        cancel.tap()
        XCTAssertTrue(save.waitForNonExistence(timeout: 5))

        // Inline: five presets, no font, and an edit that stays with its preset.
        picker.buttons["Inline widget"].tap()
        XCTAssertTrue(preset("inline-default").waitForExistence(timeout: 5))
        expectSelected(preset("inline-default"))
        XCTAssertFalse(
            preset("inline-clock").exists,
            "Clock times drew the same as Default and is gone"
        )
        shot("49-inline-tab")
        // The Rectangle's page still exists off to the side; none of its font rows is on this one.
        let screen = app.windows.firstMatch.frame
        XCTAssertFalse(
            app.buttons.matching(
                NSPredicate(
                    format: "identifier BEGINSWITH 'font-' OR identifier BEGINSWITH 'roundFont-'"
                )
            ).allElementsBoundByIndex
            .contains { $0.exists && screen.contains(CGPoint(x: $0.frame.midX, y: $0.frame.midY)) },
            "No font can be chosen for Inline"
        )
        XCTAssertFalse(
            app.buttons.matching(
                NSPredicate(format: "identifier BEGINSWITH 'inlineFont'")
            ).firstMatch.exists
        )
        XCTAssertFalse(
            app.staticTexts["inlineFontNote"].exists,
            "Inline has no Font section: iOS sets its font"
        )
        XCTAssertFalse(app.descendants(matching: .any)["fold-inline-font"].firstMatch.exists)
        XCTAssertTrue(
            app.descendants(matching: .any)["inlineMaxTrains"].firstMatch.exists && app.buttons["inlineLine-first"].exists
        )
        for (number, id) in [(50, "arrival"), (51, "minutes"), (52, "packed"), (53, "three")] {
            turn(through: [id], prefix: "inline-")
            shot("\(number)-inline-\(id)")
        }
        let from = app.buttons["inlineShowsFrom"]
        revealBelowPreview(from, preview: "inlinePreview")
        XCTAssertFalse(from.isSelected, "Three trains leaves the station out")
        from.tap()
        XCTAssertTrue(from.isSelected)
        XCTAssertTrue(preset("inline-three").label.contains("edited"))
        // Clock times carries AM and PM and the arrival time; Minutes left has neither.
        let inlineMinutes = app.buttons["inlineTimesMinutes"]
        revealBelowPreview(inlineMinutes, preview: "inlinePreview")
        XCTAssertTrue(app.buttons["inlineShowArrival"].exists)
        XCTAssertFalse(
            app.buttons["inlineCompactTimes"].exists,
            "Use compact text is one row under Train Format now"
        )
        XCTAssertTrue(app.buttons["inlineShowsPeriod"].exists)
        XCTAssertTrue(
            app.buttons["inlineShowsRide"].exists && app.buttons["inlineShowsUnits"].exists,
            "The options for minutes are in view under clock times too"
        )
        inlineMinutes.tap()
        XCTAssertTrue(inlineMinutes.waitForSelected())
        XCTAssertTrue(
            app.buttons["inlineShowArrival"].exists,
            "The arrival stays in view, waiting for clock times"
        )
        XCTAssertTrue(
            app.buttons["inlineShowsRide"].exists && app.buttons["inlineShowsUnits"].isSelected
        )
        shot("54-inline-edited")
        let restore = app.buttons["restoreInlinePreset"]
        revealBelowPreview(restore, preview: "inlinePreview")
        XCTAssertTrue(restore.isEnabled)
        restore.tap()
        XCTAssertFalse(preset("inline-three").label.contains("edited"))
        cancel.tap()
        XCTAssertTrue(save.waitForNonExistence(timeout: 5))
        expectSelected(preset("inline-default"))
    }

    /// Which line the circle follows is an edit like any other: it waits for Save, and
    /// Cancel puts it back.
    func testTheLineChoiceWaitsForSave() {
        launch(tab: "widget")
        let picker = app.descendants(matching: .any)["shapePicker"].firstMatch
        XCTAssertTrue(picker.waitForExistence(timeout: 30))
        picker.buttons["Round widget"].tap()
        let save = app.buttons["saveLook"]
        let cancel = app.buttons["cancelLook"]
        XCTAssertTrue(
            app.descendants(matching: .any)["roundPreview"].firstMatch.waitForExistence(timeout: 10)
        )
        if save.waitForExistence(timeout: 1) { cancel.tap() }
        let follow = app.buttons["roundLine-first"]
        let wtc = app.buttons["roundLine-worldTradeCenter"]
        if !follow.exists {
            // The line choice is in Line Format since "Trains toward" went.
            let fold = app.buttons["fold-round-show"]
            revealBelowPreview(fold, preview: "roundPreview")
            fold.tap()
        }
        XCTAssertTrue(follow.waitForExistence(timeout: 5))
        revealBelowPreview(wtc, preview: "roundPreview")
        let wasFollowing = follow.isSelected
        let other = wasFollowing ? wtc : follow
        other.tap()
        XCTAssertTrue(other.isSelected)
        XCTAssertTrue(
            save.waitForExistence(timeout: 5),
            "Choosing a line offers Save, like any other change"
        )
        XCTAssertEqual(cancel.label, "Cancel changes")
        shot("14b-trains-toward-unsaved")
        cancel.tap()
        XCTAssertTrue(save.waitForNonExistence(timeout: 5))
        XCTAssertEqual(
            follow.isSelected,
            wasFollowing,
            "Cancel puts the line back"
        )
    }

    /// The legend closes for good and comes back from Settings; hiding the station row
    /// is explained first; the Show options change the preview.
    /// "Live" in the header, Font style under Font, and the circle behind the round widget.
    func testLiveSwitchFontStyleAndTheRoundCircle() {
        launch(
            tab: "widget",
            extra: ["-widgetLegendHidden", "YES", "-resetWidgetLooks", "YES", "-widgetPreviewLive", "NO",
            "-foldedSections", "()"]
        )
        // Off to begin with: the previews draw the sample trains from Journal Square.
        let live = app.buttons["showsLiveData"]
        XCTAssertTrue(live.waitForExistence(timeout: 30), "Live sits at the title's left")
        XCTAssertEqual(live.value as? String, "Off")
        XCTAssertLessThan(
            live.frame.midX,
            app.buttons["settingsButton"].frame.minX,
            "opposite the Settings button"
        )
        let preview = app.descendants(matching: .any)["lockScreenPreview"].firstMatch
        XCTAssertTrue(preview.waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["previewRefresh"].firstMatch.waitForExistence(timeout: 10))
        shot("60-widget-sample")

        // Font style: names bold already, times not.
        let stations = app.buttons["boldStations"], times = app.buttons["boldTimes"]
        revealBelowPreview(times)
        XCTAssertTrue(stations.isSelected, "Stations are bold as they always were")
        XCTAssertFalse(times.isSelected)
        times.tap()
        XCTAssertTrue(times.isSelected)
        XCTAssertTrue(
            app.buttons["saveLook"].waitForExistence(timeout: 5),
            "A change of font style is an edit like any other"
        )
        shot("61-bold-times")
        app.buttons["cancelLook"].tap()
        XCTAssertTrue(app.buttons["saveLook"].waitForNonExistence(timeout: 5))

        // Scrolled, the options go up under the title and the tabs and show through.
        app.swipeUp()
        shot("62-widget-scrolled-under-header")
        XCTAssertTrue(
            live.isHittable && app.buttons["settingsButton"].isHittable,
            "The header stays put over the options"
        )

        // Round: the same two switches, and the circle behind the widget.
        app.descendants(matching: .any)["shapePicker"].firstMatch.buttons["Round widget"].tap()
        let circle = app.buttons["roundShowsCircle"]
        XCTAssertTrue(circle.waitForExistence(timeout: 10))
        revealBelowPreview(circle, preview: "roundPreview")
        XCTAssertTrue(circle.isSelected, "The circle shows until it is turned off")
        circle.tap()
        XCTAssertFalse(circle.isSelected)
        shot("63-round-no-circle")
        app.buttons["cancelLook"].tap()
        XCTAssertTrue(
            app.buttons["roundBoldStations"].exists && app.buttons["roundBoldTimes"].exists
        )

        // Live on: what this phone would show now.
        live.tap()
        XCTAssertEqual(live.value as? String, "On")
        shot("64-widget-live")
        live.tap()
        XCTAssertEqual(live.value as? String, "Off")
    }

    /// The options added on 2026-12-02, each changed so the preview's change can be watched
    /// (record the simulator while this runs to step through the fades).
    func testNewOptionsAndPreviewChanges() {
        launch(
            tab: "widget",
            extra: ["-widgetLegendHidden", "YES", "-resetWidgetLooks", "YES", "-widgetPreviewLive", "NO",
            "-foldedSections", "()"]
        )
        func pause(
            _ seconds: TimeInterval = 1.6
        ) { _ = app.buttons["no-such-button"].waitForExistence(timeout: seconds) }
        let cancel = app.buttons["cancelLook"]
        XCTAssertTrue(
            app.descendants(
                matching: .any
            )["lockScreenPreview"].firstMatch.waitForExistence(timeout: 30)
        )

        // The Live switch is the word over the switch, one control.
        let live = app.buttons["showsLiveData"]
        XCTAssertTrue(live.waitForExistence(timeout: 10))
        // Stacked, not side by side: no wider than a round button.
        XCTAssertLessThan(live.frame.width, 60)
        XCTAssertEqual(live.value as? String, "Off")
        shot("69-live-stacked")

        // A restyle: Compact text fades the old line into the new one.
        let compact = app.buttons["compress"]
        revealBelowPreview(compact)
        compact.tap()
        pause()
        shot("70-compact-on")
        compact.tap()
        pause()

        // Words added: an arrival time arrives green, then settles.
        let arrival = app.buttons["showArrival"]
        revealBelowPreview(arrival)
        arrival.tap()
        pause()
        arrival.tap()
        pause()

        // "After every time" is under AM and PM whether that is on or off.
        let period = app.buttons["showsPeriod"]
        revealBelowPreview(period)
        let every = app.buttons["periodOnEvery"]
        XCTAssertTrue(every.exists && !every.isSelected, "In view while AM and PM is off")
        period.tap()
        XCTAssertTrue(period.waitForSelected())
        revealBelowPreview(every)
        every.tap()
        XCTAssertTrue(every.isSelected)
        pause()
        shot("72-am-pm-every-time")
        cancel.tap()
        XCTAssertTrue(cancel.waitForNonExistence(timeout: 5))

        // One line instead of two, filling the room; then on one row.
        let lineCount = app.descendants(matching: .any)["linesStepper"].firstMatch
        revealBelowPreview(lineCount)
        let fill = app.buttons["fillsRoom"]
        XCTAssertTrue(fill.exists, "Fill the room is under the stepper at every number")
        XCTAssertEqual(stepperValue("linesStepper"), "2")
        step("linesStepper", up: false)
        XCTAssertEqual(stepperValue("linesStepper"), "1")
        XCTAssertTrue(fill.isSelected, "It starts on")
        revealBelowPreview(fill)
        fill.tap()
        XCTAssertFalse(fill.isSelected)
        pause()
        shot("71-only-first-line")
        cancel.tap()
        XCTAssertTrue(cancel.waitForNonExistence(timeout: 5))

        // Inline: two lines in the one row.
        app.descendants(matching: .any)["shapePicker"].firstMatch.buttons["Inline widget"].tap()
        let both = app.descendants(matching: .any)["inlineLines"].firstMatch
        XCTAssertTrue(both.waitForExistence(timeout: 10))
        revealBelowPreview(both, preview: "inlinePreview")
        XCTAssertEqual(stepperValue("inlineLines"), "1")
        step("inlineLines", up: true)
        XCTAssertEqual(stepperValue("inlineLines"), "2")
        pause()
        shot("73-inline-both-lines")
        let inlineCompact = app.buttons["inlineCompress"]
        revealBelowPreview(inlineCompact, preview: "inlinePreview")
        inlineCompact.tap()
        pause()
        cancel.tap()

        // Round: a restyle (the circle).
        app.descendants(matching: .any)["shapePicker"].firstMatch.buttons["Round widget"].tap()
        let circle = app.buttons["roundShowsCircle"]
        XCTAssertTrue(circle.waitForExistence(timeout: 10))
        revealBelowPreview(circle, preview: "roundPreview")
        circle.tap()
        XCTAssertFalse(circle.isSelected)
        pause()
        cancel.tap()
    }

    /// Every preset of every shape, one screenshot each, on the sample trains: a record of
    /// how each sits in its card. `PRESET_LIVE=1` in the environment draws live trains instead.
    func testEveryPresetInItsCard() {
        let live = ProcessInfo.processInfo.environment["PRESET_LIVE"] == "1"
        let size = ProcessInfo.processInfo.environment["PRESET_TEXT"] ?? "0"
        launch(
            tab: "widget",
            extra: ["-widgetLegendHidden", "YES", "-resetWidgetLooks", "YES", "-widgetPreviewLive", live ? "YES" : "NO",
            "-textSizeOffset", "<integer>\(size)</integer>"]
        )
        XCTAssertTrue(
            app.descendants(
                matching: .any
            )["lockScreenPreview"].firstMatch.waitForExistence(timeout: 30)
        )
        func card(_ id: String) -> XCUIElement { app.descendants(matching: .any).matching(identifier: "preset-\(id)").firstMatch }
        func walk(
            _ ids: [String],
            prefix: String,
            tag: String
        ) {
            for (index, id) in ids.enumerated() {
                let name = card(prefix + id)
                XCTAssertTrue(name.waitForExistence(timeout: 5), "\(prefix)\(id) has a card")
                choosePreset(prefix + id)
                XCTAssertTrue(name.waitForSelected(timeout: 4), "\(id) can be chosen")
                _ = app.buttons["no-such-button"].waitForExistence(timeout: 0.8)
                shot(
                    "8\(tag)-\(String(format: "%02d", index))-\(id)\(live ? "-live" : "")\(size == "0" ? "" : "-text\(size)")"
                )
            }
        }
        // Each strip in its order, Default first and then A to Z (2026-12-10), so each
        // card is the next one along.
        walk(
            ["default", "boldtimes", "commuter", "countdown", "board", "headline", "large", "myline", "arrivals", "nexttwo", "nightowl",
            "packed", "ridetime", "timetable", "soft", "terminal", "threelines"],
            prefix: "",
            tag: "0"
        )
        guard !live, size == "0" else { return }
        app.buttons["cancelLook"].tap()
        app.descendants(matching: .any)["shapePicker"].firstMatch.buttons["Round widget"].tap()
        walk(
            ["default", "arrival", "bare", "bignumber", "clock", "nexttwo", "nightowl", "ridetime", "twolines"],
            prefix: "round-",
            tag: "1"
        )
        app.buttons["cancelLook"].tap()
        app.descendants(matching: .any)["shapePicker"].firstMatch.buttons["Inline widget"].tap()
        walk(
            ["default", "arrival", "minutes", "nightowl", "packed", "ridetime", "three", "bothlines"],
            prefix: "inline-",
            tag: "2"
        )
    }

    /// What scrolls passes up under each tab's header, and the header still works over it.
    /// The pictures are for the eye: one backdrop from the top of the screen down, no seam.
    func testHeadersLetContentShowThrough() {
        func pause(
            _ seconds: TimeInterval = 0.8
        ) { _ = app.buttons["no-such-button"].waitForExistence(timeout: seconds) }
        func drag(_ distance: CGFloat) {
            let from = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.72))
            from.press(
                forDuration: 0.05,
                thenDragTo: from.withOffset(CGVector(dx: 0, dy: distance))
            )
            pause()
        }
        launch(
            tab: "widget",
            extra: ["-sampleWidgetData", "YES", "-resetWidgetLooks", "YES", "-widgetLegendHidden", "NO",
            "-sampleBanners", "YES", "-issuesAsList", "NO"]
        )
        let shapes = app.descendants(matching: .any)["shapePicker"].firstMatch
        XCTAssertTrue(shapes.waitForExistence(timeout: 30))
        for shape in ["Rectangle", "Round", "Inline"] {
            shapes.buttons["\(shape) widget"].tap()
            pause(1)
            shot("90-widget-\(shape.lowercased())-rest")
            drag(-170)
            shot("91-widget-\(shape.lowercased())-scrolled")
            XCTAssertTrue(
                app.buttons["settingsButton"].isHittable,
                "The Settings button stays in reach over the rows"
            )
            XCTAssertTrue(
                shapes.buttons["\(shape) widget"].isHittable,
                "The tabs stay in reach over the rows"
            )
        }
        app.buttons["tab-issues"].tap()
        XCTAssertTrue(app.otherElements["issueTabs"].waitForExistence(timeout: 20))
        pause(1)
        shot("92-issues-rest")
        // By the left margin: a drag from the middle starts on an issue, which is a button.
        let margin = app.coordinate(withNormalizedOffset: CGVector(dx: 0.02, dy: 0.72))
        margin.press(forDuration: 0.05, thenDragTo: margin.withOffset(CGVector(dx: 0, dy: -170)))
        pause()
        shot("93-issues-scrolled")
        XCTAssertTrue(app.buttons["issuesViewToggle"].isHittable)
        app.buttons["tab-trains"].tap()
        XCTAssertTrue(picker.waitForExistence(timeout: 30))
        XCTAssertTrue(
            app.buttons.matching(
                NSPredicate(format: "label BEGINSWITH 'Departs'")
            ).firstMatch.waitForExistence(timeout: 10)
        )
        shot("94-trains-rest")
        drag(-150)
        shot("95-trains-scrolled")
        XCTAssertTrue(app.buttons["dayBar"].isHittable, "The date stays in reach over the rows")
        XCTAssertEqual(
            picker.buttons.count,
            3,
            "The tabs stay"
        )

        // A day's heading in the list reads much like the date in the header. Put one
        // behind the header, where under the station title it once showed as a ghost of the date:
        // yesterday's first train at the top, then the list moved up by the difference.
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/New_York")!
        let yesterday = calendar.date(
            byAdding: .day,
            value: -1,
            to: Date()
        )!
        guard calendar.component(
            .month,
            from: yesterday
        ) == calendar.component(.month, from: Date()) else { return }
        let spoken = DateFormatter()
        spoken.calendar = calendar
        spoken.timeZone = calendar.timeZone
        spoken.locale = Locale(identifier: "en_US")
        spoken.dateFormat = "EEEE, MMMM d"
        app.buttons["dayBar"].tap()
        let cell = app.buttons.matching(
            NSPredicate(format: "label BEGINSWITH %@", spoken.string(from: yesterday))
        ).firstMatch
        guard cell.waitForExistence(timeout: 5) else { return }
        cell.tap()
        XCTAssertTrue(app.buttons["dayBar"].waitForLabel(prefix: "Yesterday", timeout: 8))
        pause(1)
        shot("95a-trains-day-heading-under-columns")
        let title = app.buttons["originMenu"]
        let columns = app.buttons.matching(
            NSPredicate(format: "identifier BEGINSWITH 'column-'")
        ).firstMatch
        if title.exists, columns.exists {
            // The heading's words sit about 14 points above the first row; a drag loses
            // about 10 points before the list starts to move.
            // Slowly and held at the end, so the list does not coast on.
            let from = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.72))
            let distance = title.frame.midY - (columns.frame.maxY - 14) + 40
            from.press(
                forDuration: 0.05,
                thenDragTo: from.withOffset(CGVector(dx: 0, dy: distance)),
                withVelocity: .slow,
                thenHoldForDuration: 0.4
            )
            pause()
            shot("95b-trains-day-heading-under-header")
        }
    }

    /// Swiping a strip until the chosen preset leaves the screen hands the choice to the
    /// nearest whole one. The settings under the strip then change in place: their first
    /// row must not move up or down, and the strip keeps its height, while the choice
    /// changes or after. (What the owner saw on 2026-12-03 was inside the newly chosen
    /// Rectangle card: its top row slid out and in. A frame cannot show that; the
    /// pictures kept here can, and `WidgetPreviewCard` says how it is avoided.)
    /// Inline is left out: its strip is one line high and a slow swipe on it is taken
    /// for a hold often enough to make this fail for no fault of the app.
    func testSwipingThePresetStripDoesNotMoveTheSettings() {
        launch(
            tab: "widget",
            extra: ["-sampleWidgetData", "YES", "-resetWidgetLooks", "YES", "-widgetLegendHidden", "YES", "-foldedSections", "()"]
        )
        let shapes = app.descendants(matching: .any)["shapePicker"].firstMatch
        XCTAssertTrue(shapes.waitForExistence(timeout: 30))
        // One swipe carries the Round strip to its end, and a swipe on a strip at its end
        // turns the page to the next shape instead.
        for (shape, strip, first, section, swipes) in [("Rectangle", "lockScreenPreview", "default", "fold-widget-font", 3),
                                                       ("Round", "roundPreview", "round-default", "fold-round-font", 1)] {
            shapes.buttons["\(shape) widget"].tap()
            let heading = app.buttons[section]
            XCTAssertTrue(
                heading.waitForExistence(timeout: 10),
                "\(section) is the first thing under the strip"
            )
            let chosen = presetCard(first)
            XCTAssertTrue(chosen.waitForSelected(timeout: 5), "\(first) starts chosen")
            let preview = app.descendants(matching: .any)[strip].firstMatch
            let rest = heading.frame
            let stripRest = preview.frame
            for swipe in 1...swipes {
                swipeStrip(preview, forward: true)
                // While the choice changes, and once it has: looked at several times.
                for look in 0..<4 {
                    XCTAssertEqual(
                        heading.frame.minY,
                        rest.minY,
                        accuracy: 0.5,
                        "\(shape), swipe \(swipe), look \(look): the first row moved"
                    )
                    XCTAssertEqual(
                        preview.frame.height,
                        stripRest.height,
                        accuracy: 0.5,
                        "\(shape), swipe \(swipe): the strip changed height"
                    )
                }
            }
            XCTAssertTrue(
                shapes.buttons["\(shape) widget"].isSelected,
                "Still on the \(shape) page"
            )
            XCTAssertFalse(chosen.isSelected, "\(shape): the choice moved on with the strip")
            shot("99-\(shape.lowercased())-after-strip-swipes")
            app.buttons["cancelLook"].tap()
            XCTAssertTrue(app.buttons["saveLook"].waitForNonExistence(timeout: 5))
        }
    }

    /// Default leads the Round and Inline strips as it does the Rectangle's; the chosen
    /// Inline line is outlined and its strip is tall enough to swipe; and a tap on a dot
    /// under a strip goes to that preset and chooses it.
    func testDefaultLeadsEveryStripAndDotsChooseAPreset() {
        launch(
            tab: "widget",
            extra: ["-sampleWidgetData", "YES", "-resetWidgetLooks", "YES", "-widgetLegendHidden", "YES", "-foldedSections", "()"]
        )
        let shapes = app.descendants(matching: .any)["shapePicker"].firstMatch
        XCTAssertTrue(shapes.waitForExistence(timeout: 30))
        let cancel = app.buttons["cancelLook"]
        func pause(
            _ seconds: TimeInterval = 0.8
        ) { _ = app.buttons["no-such-button"].waitForExistence(timeout: seconds) }
        /// The dots of the strip on screen: every strip has its own row of them.
        func dot(_ index: Int, strip name: String) -> XCUIElement {
            let preview = app.descendants(matching: .any)[name].firstMatch
            return preview.buttons.matching(identifier: "pageDot-\(index)").firstMatch
        }

        // Rectangle: the last dot brings the last preset on screen and chooses it.
        XCTAssertTrue(presetCard("default").waitForSelected(timeout: 10))
        let lastRectangle = dot(16, strip: "lockScreenPreview")
        XCTAssertTrue(lastRectangle.waitForExistence(timeout: 5), "Every preset has a dot")
        XCTAssertTrue(lastRectangle.label.hasPrefix("Preset 17 of 17"), lastRectangle.label)
        XCTAssertGreaterThanOrEqual(
            lastRectangle.frame.height,
            44,
            "A dot's touch is tall enough to hit"
        )
        let dotsAtRest = app.descendants(matching: .any)["lockScreenPreview"].firstMatch
            .descendants(matching: .any)["pageDots"].firstMatch.frame
        let cardAtRest = presetCard("threelines").frame
        lastRectangle.tap()
        // Default first, then A to Z (2026-12-10): Three lines is last.
        XCTAssertTrue(
            presetCard("threelines").waitForSelected(timeout: 5),
            "The dot chose the last preset"
        )
        XCTAssertTrue(cancel.waitForExistence(timeout: 5), "A new choice brings Cancel and Save")
        pause()
        // Cancel and Save coming do not move the strip or its dots (2026-12-24): the page's
        // bottom room once reached the strip's own scroll view and grew under the cards.
        let dotsWithSave = app.descendants(matching: .any)["lockScreenPreview"].firstMatch
            .descendants(matching: .any)["pageDots"].firstMatch.frame
        XCTAssertEqual(
            dotsWithSave.minY,
            dotsAtRest.minY,
            accuracy: 0.5,
            "The dots moved when Cancel and Save came"
        )
        XCTAssertEqual(
            presetCard("threelines").frame.minY,
            cardAtRest.minY,
            accuracy: 0.5,
            "The cards moved when Cancel and Save came"
        )
        let width = app.frame.width
        shot("C1-rectangle-dot-chose-last")
        let landed = presetCard("threelines").frame
        XCTAssertTrue(
            landed.minX >= 0 && landed.maxX <= width,
            "and brought it whole on screen: \(landed)"
        )
        // A tap a little under a dot still lands on it: its touch stands out past the dot.
        let third = dot(2, strip: "lockScreenPreview")
        app.coordinate(withNormalizedOffset: .zero).withOffset(
            CGVector(dx: third.frame.midX, dy: third.frame.midY + 10)
        ).tap()
        XCTAssertTrue(
            presetCard("commuter").waitForSelected(timeout: 5),
            "A tap just under the third dot chose the third preset"
        )
        dot(0, strip: "lockScreenPreview").tap()
        XCTAssertTrue(presetCard("default").waitForSelected(timeout: 5))
        XCTAssertTrue(
            cancel.waitForNonExistence(timeout: 5),
            "Back on the saved preset there is nothing to save"
        )

        // Round: Default first and chosen, Arrival right after it (A to Z since 2026-12-10).
        shapes.buttons["Round widget"].tap()
        XCTAssertTrue(
            presetCard("round-default").waitForSelected(timeout: 10),
            "A fresh Round widget is on Default"
        )
        XCTAssertLessThan(
            presetCard("round-default").frame.minX,
            presetCard("round-arrival").frame.minX
        )
        XCTAssertEqual(presetCard("round-default").label, "Default")
        XCTAssertEqual(presetCard("round-arrival").label, "Arrival")
        XCTAssertFalse(
            presetCard("round-minutes").exists,
            "Minutes is gone: Default draws the same"
        )
        pause()
        shot("C2-round-strip-default-first")
        dot(8, strip: "roundPreview").tap()
        XCTAssertTrue(presetCard("round-twolines").waitForSelected(timeout: 5))
        pause()
        shot("C2a-round-dot-chose-last")
        cancel.tap()
        XCTAssertTrue(presetCard("round-default").waitForSelected(timeout: 5))

        // Inline: Default first, outlined, on a strip tall enough to swipe.
        shapes.buttons["Inline widget"].tap()
        XCTAssertTrue(
            presetCard("inline-default").waitForSelected(timeout: 10),
            "A fresh Inline widget is on Default"
        )
        XCTAssertEqual(presetCard("inline-default").label, "Default")
        let inline = app.descendants(matching: .any)["inlinePreview"].firstMatch
        let name = presetCard("inline-default")
        XCTAssertGreaterThanOrEqual(
            name.frame.minY - inline.frame.minY,
            44,
            "The room above the name, where a swipe lands, is at least 44 points tall"
        )
        pause()
        shot("C3-inline-strip-default-first-outlined")
        // A swipe that starts well above the text still moves the strip.
        let high = app.coordinate(withNormalizedOffset: .zero).withOffset(
            CGVector(dx: inline.frame.midX + 80, dy: inline.frame.minY + 5)
        )
        high.press(
            forDuration: 0.05,
            thenDragTo: high.withOffset(CGVector(dx: -inline.frame.width * 0.55, dy: 0))
        )
        pause()
        XCTAssertTrue(
            presetCard("inline-arrival").waitForSelected(timeout: 5),
            "The strip moved on to Arrival"
        )
        shot("C3a-inline-swiped-to-arrival")
        // Eight Inline presets since Night owl and Ride time came: Two lines is the last.
        dot(7, strip: "inlinePreview").tap()
        XCTAssertTrue(presetCard("inline-bothlines").waitForSelected(timeout: 5))
        pause()
        shot("C3b-inline-dot-chose-last")
        cancel.tap()
        XCTAssertTrue(presetCard("inline-default").waitForSelected(timeout: 5))
    }

    /// Every identifier on screen, from one look at it: asking for each row by itself
    /// reads the whole screen every time, and the strips hold every preset's card.
    private func identifiersOnScreen() -> Set<String> {
        var found = Set<String>()
        func walk(_ element: XCUIElementSnapshot) {
            if !element.identifier.isEmpty { found.insert(element.identifier) }
            element.children.forEach(walk)
        }
        if let snapshot = try? app.snapshot() { walk(snapshot) }
        return found
    }

    /// Every preset of a shape shows the same rows, and Number of lines to show has the
    /// same range on each: 1 to 3 on Rectangle, 1 to 2 on Round and Inline. The station
    /// takes the row it needs, the stepper keeps the number set, and a note says why
    /// fewer are shown. Keeps a picture of each shape's Line Format (`A1-` to `A3-`).
    func testEveryPresetOfAShapeHasTheSameRows() {
        launch(
            tab: "widget",
            extra: ["-sampleWidgetData", "YES", "-resetWidgetLooks", "YES", "-widgetLegendHidden", "YES", "-foldedSections", "()"]
        )
        let shapes = app.descendants(matching: .any)["shapePicker"].firstMatch
        XCTAssertTrue(shapes.waitForExistence(timeout: 30))
        let cancel = app.buttons["cancelLook"]
        func pause(
            _ seconds: TimeInterval = 0.8
        ) { _ = app.buttons["no-such-button"].waitForExistence(timeout: seconds) }
        func note(_ text: String) -> XCUIElement { app.staticTexts[text].firstMatch }
        func expectRows(
            _ rows: [String],
            presets: [String],
            prefix: String
        ) {
            for id in presets {
                choosePreset(prefix + id)
                pause(0.6)
                let found = identifiersOnScreen()
                let missing = rows.filter { !found.contains($0) }
                XCTAssertTrue(missing.isEmpty, "\(prefix)\(id) is missing \(missing)")
            }
        }
        func stepToTop(_ id: String, most: Int) {
            for _ in 0..<most + 1 { step(id, up: true) }
            XCTAssertEqual(
                stepperValue(id),
                "\(most)",
                "\(id) stops at \(most)"
            )
        }
        func stepToOne(_ id: String, most: Int) {
            for _ in 0..<most + 1 { step(id, up: false) }
            XCTAssertEqual(
                stepperValue(id),
                "1",
                "\(id) starts at 1"
            )
        }

        // Rectangle.
        let rectangleRows = ["font-standard", "font-rounded", "font-monospaced", "font-condensed", "font-serif", "boldStations", "boldTimes",
                             "size-compact", "size-regular", "size-large", "timesClock", "showsPeriod", "periodOnEvery", "showArrival",
                             "timesMinutes", "showsUnits", "showsUnits-long", "showsUnits-short", "showsRide",
                             "maxTimesStepper", "skipNext", "compress", "linesStepper", "fillsRoom", "showsHeader", "restorePreset"]
        expectRows(
            rectangleRows,
            presets: ["default", "countdown", "threelines", "myline", "nightowl"],
            prefix: ""
        )
        // My line is Extra large with the station shown, one line: still 1 to 3.
        choosePreset("myline")
        let lines = app.descendants(matching: .any)["linesStepper"].firstMatch
        revealBelowPreview(lines)
        XCTAssertEqual(stepperValue("linesStepper"), "1")
        stepToTop("linesStepper", most: 3)
        XCTAssertTrue(
            note("Showing 2: the station takes a row.").waitForExistence(timeout: 5),
            "The note says why two are shown"
        )
        shot("A1b-rectangle-line-format-myline-3-set-2-shown")
        cancel.tap()
        XCTAssertTrue(cancel.waitForNonExistence(timeout: 5))
        choosePreset("default")
        revealBelowPreview(lines)
        XCTAssertEqual(stepperValue("linesStepper"), "2")
        shot("A1-rectangle-line-format")
        stepToTop("linesStepper", most: 3)
        XCTAssertTrue(note("Showing 2: the station takes a row.").waitForExistence(timeout: 5))
        shot("A1a-rectangle-line-format-3-set-2-shown")
        stepToOne("linesStepper", most: 3)
        XCTAssertTrue(
            note("Your one line carries on over the 2 rows there are.").waitForExistence(timeout: 5)
        )
        shot("A1c-rectangle-line-format-1")
        if cancel.exists { cancel.tap() }
        XCTAssertTrue(cancel.waitForNonExistence(timeout: 5))

        // Round.
        shapes.buttons["Round widget"].tap()
        XCTAssertTrue(presetCard("round-default").waitForExistence(timeout: 10))
        let roundRows = ["roundFontSource-same", "roundFontSource-own", "roundFont-standard", "roundFont-serif", "roundBoldStations", "roundBoldTimes",
                         "roundSizeSource-same", "roundSizeSource-own", "roundSize-compact", "roundSize-regular", "roundSize-large",
                         "roundTimesClock", "roundShowsPeriod", "roundShowsArrival", "roundTimesMinutes", "roundShowsUnit", "roundShowsUnit-long",
                         "roundShowsUnit-short", "roundShowsRide", "roundMaxTrains", "roundSkipNext", "roundLines", "roundLine-first",
                         "roundShowsFrom", "roundLineBelow", "roundShowsCircle", "restoreRoundPreset"]
        expectRows(
            roundRows,
            presets: ["default", "twolines", "arrival", "bignumber"],
            prefix: "round-"
        )
        choosePreset("round-default")
        let roundLines = app.descendants(matching: .any)["roundLines"].firstMatch
        revealBelowPreview(roundLines, preview: "roundPreview")
        XCTAssertEqual(stepperValue("roundLines"), "1")
        shot("A2-round-line-format")
        stepToTop("roundLines", most: 2)
        XCTAssertTrue(
            note("Showing 1: the station takes a row.").waitForExistence(timeout: 5),
            "With the station shown the circle stays at one line"
        )
        shot("A2a-round-line-format-2-set-1-shown")
        // Hide the station: the second line shows and the note has nothing to say.
        let roundFrom = app.buttons["roundShowsFrom"]
        revealBelowPreview(roundFrom, preview: "roundPreview")
        roundFrom.tap()
        XCTAssertFalse(roundFrom.isSelected)
        XCTAssertTrue(note("Showing 1: the station takes a row.").waitForNonExistence(timeout: 5))
        XCTAssertEqual(
            stepperValue("roundLines"),
            "2",
            "The number set is kept"
        )
        revealBelowPreview(roundLines, preview: "roundPreview")
        pause(1.5)
        shot("A2b-round-line-format-2-shown")
        cancel.tap()
        XCTAssertTrue(cancel.waitForNonExistence(timeout: 5))

        // Inline.
        shapes.buttons["Inline widget"].tap()
        XCTAssertTrue(presetCard("inline-default").waitForExistence(timeout: 10))
        let inlineRows = ["inlineTimesClock", "inlineShowsPeriod", "inlineShowArrival", "inlineTimesMinutes", "inlineShowsUnits",
                          "inlineShowsUnits-long", "inlineShowsUnits-short", "inlineShowsRide", "inlineMaxTrains", "inlineSkipNext", "inlineCompress",
                          "inlineLines", "inlineLine-first", "inlineShowsFrom", "inlineShowsIssueMark", "restoreInlinePreset"]
        expectRows(
            inlineRows,
            presets: ["default", "minutes", "bothlines"],
            prefix: "inline-"
        )
        choosePreset("inline-default")
        let inlineLines = app.descendants(matching: .any)["inlineLines"].firstMatch
        revealBelowPreview(inlineLines, preview: "inlinePreview")
        XCTAssertEqual(stepperValue("inlineLines"), "1")
        shot("A3-inline-line-format")
        stepToTop("inlineLines", most: 2)
        pause(1.5)
        shot("A3a-inline-line-format-2")
        cancel.tap()
        XCTAssertTrue(cancel.waitForNonExistence(timeout: 5))
    }

    /// Words slide: on the Rectangle and Inline previews a setting that adds or removes
    /// a word makes the rest of the line slide and the new word fade in. Run eight times
    /// slower (`-motionScale 8`) so the pictures catch each change part way (`B1-` to
    /// `B2-`, five of each, half a second apart). The Round strip is `B4-`.
    func testWordsSlideInThePreviews() {
        launch(
            tab: "widget",
            extra: ["-sampleWidgetData", "YES", "-resetWidgetLooks", "YES", "-widgetLegendHidden", "YES", "-foldedSections", "()",
            "-motionScale", "8"]
        )
        let shapes = app.descendants(matching: .any)["shapePicker"].firstMatch
        XCTAssertTrue(shapes.waitForExistence(timeout: 30))
        func pause(
            _ seconds: TimeInterval
        ) { _ = app.buttons["no-such-button"].waitForExistence(timeout: seconds) }
        func burst(_ name: String) {
            // Plain sleeps: asking the app anything waits for its animations to end first.
            for frame in 0..<5 {
                Thread.sleep(forTimeInterval: frame == 0 ? 0.3 : 0.5)
                shot("\(name)-\(frame)")
            }
            pause(2.5)
        }
        func change(
            _ id: String,
            preview: String = "lockScreenPreview",
            name: String
        ) {
            let row = app.buttons[id]
            revealBelowPreview(row, preview: preview)
            let was = row.isSelected
            row.tap()
            burst(name)
            XCTAssertNotEqual(
                row.isSelected,
                was,
                "\(id) changed"
            )
        }
        change("showsPeriod", name: "B1a-rectangle-am-pm-on")
        change("showArrival", name: "B1b-rectangle-arrival-on")
        change("showArrival", name: "B1c-rectangle-arrival-off")
        change("compress", name: "B1d-rectangle-compact-on")
        change("compress", name: "B1e-rectangle-compact-off")
        change("timesMinutes", name: "B1f-rectangle-minutes")
        change("showsUnits", name: "B1g-rectangle-units-off")
        change("showsRide", name: "B1h-rectangle-ride-on")
        change("skipNext", name: "B1i-rectangle-skip-on")
        let cancel = app.buttons["cancelLook"]
        cancel.tap()
        XCTAssertTrue(cancel.waitForNonExistence(timeout: 10))

        shapes.buttons["Inline widget"].tap()
        XCTAssertTrue(presetCard("inline-default").waitForExistence(timeout: 10))
        pause(3)
        change(
            "inlineShowsPeriod",
            preview: "inlinePreview",
            name: "B2a-inline-am-pm-on"
        )
        change(
            "inlineShowsFrom",
            preview: "inlinePreview",
            name: "B2b-inline-station-off"
        )
        change(
            "inlineShowArrival",
            preview: "inlinePreview",
            name: "B2c-inline-arrival-on"
        )
        change(
            "inlineCompress",
            preview: "inlinePreview",
            name: "B2d-inline-compact-on"
        )
        change(
            "inlineTimesMinutes",
            preview: "inlinePreview",
            name: "B2e-inline-minutes"
        )
        cancel.tap()
        XCTAssertTrue(cancel.waitForNonExistence(timeout: 10))

        shapes.buttons["Round widget"].tap()
        XCTAssertTrue(presetCard("round-default").waitForExistence(timeout: 10))
        pause(3)
        shot("B4-round-strip")
    }

    /// "Number of trains to show": a bordered field as high as the stepper stands before
    /// it, the row has no note under its name on any shape, the most reads as its plain
    /// number, and neither the row nor the stepper moves with the value.
    func testACountRowKeepsItsShapeWhateverItsValue() {
        launch(
            tab: "widget",
            extra: ["-sampleWidgetData", "YES", "-resetWidgetLooks", "YES", "-widgetLegendHidden", "YES", "-foldedSections", "()"]
        )
        let row = app.descendants(matching: .any)["maxTimesStepper"].firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 30))
        revealBelowPreview(row)
        let plus = row.buttons["Increment"].firstMatch
        XCTAssertTrue(plus.exists, "The stepper is inside the row")
        /// The field's box is as high as the stepper and level with it; a row with no
        /// note under its name holds one line of text and nothing else.
        func expectShape(_ id: String, hasNote: Bool) {
            let row = app.descendants(matching: .any)[id].firstMatch
            let field = app.textFields["\(id)-field"].frame
            let minus = row.buttons["Decrement"].firstMatch.frame, plus = row.buttons["Increment"].firstMatch.frame
            XCTAssertEqual(
                field.height,
                plus.height,
                accuracy: 0.5,
                "\(id): the field is as high as the stepper"
            )
            XCTAssertEqual(
                field.midY,
                plus.midY,
                accuracy: 0.5,
                "\(id): and level with it"
            )
            XCTAssertLessThan(
                field.maxX,
                minus.minX + 1,
                "\(id): the field stands before the stepper"
            )
            XCTAssertEqual(
                row.staticTexts.count,
                hasNote ? 2 : 1,
                "\(id): \(hasNote ? "a name and a note" : "a name and no note under it")"
            )
        }
        // Default shows the most, 8, as a number; one step down is another digit.
        XCTAssertEqual(stepperValue("maxTimesStepper"), "8")
        XCTAssertFalse(app.staticTexts["As many as fit"].exists)
        expectShape("maxTimesStepper", hasNote: false)
        let rowAtMost = row.frame, plusAtMost = plus.frame
        shot("99a-count-row-rectangle-trains")
        step("maxTimesStepper", up: false)
        XCTAssertEqual(stepperValue("maxTimesStepper"), "7")
        _ = app.buttons["no-such-button"].waitForExistence(timeout: 0.8)
        XCTAssertEqual(
            row.frame.height,
            rowAtMost.height,
            accuracy: 0.5,
            "The row keeps its height"
        )
        XCTAssertEqual(
            plus.frame.minX,
            plusAtMost.minX,
            accuracy: 0.5,
            "The stepper stays where it was"
        )
        XCTAssertEqual(
            plus.frame.minY,
            plusAtMost.minY,
            accuracy: 0.5
        )
        shot("99b-count-row-digit")
        // The lines stepper under it keeps its note, and the same rows on Round and Inline.
        let lines = app.descendants(matching: .any)["linesStepper"].firstMatch
        revealBelowPreview(lines)
        expectShape("linesStepper", hasNote: true)
        shot("99c-count-row-rectangle-lines")
        app.buttons["cancelLook"].tap()
        let shapes = app.descendants(matching: .any)["shapePicker"].firstMatch
        for (tab, preview, trains, lines, name) in [("Round widget", "roundPreview", "roundMaxTrains", "roundLines", "round"),
                                                    ("Inline widget", "inlinePreview", "inlineMaxTrains", "inlineLines", "inline")] {
            shapes.buttons[tab].tap()
            let row = app.descendants(matching: .any)[trains].firstMatch
            XCTAssertTrue(row.waitForExistence(timeout: 10))
            _ = app.buttons["no-such-button"].waitForExistence(timeout: 1)
            revealBelowPreview(row, preview: preview)
            expectShape(trains, hasNote: false)
            shot("99d-count-row-\(name)-trains")
            revealBelowPreview(app.descendants(matching: .any)[lines].firstMatch, preview: preview)
            expectShape(lines, hasNote: true)
            shot("99e-count-row-\(name)-lines")
        }
    }

    /// A count can be typed: the field beside the stepper takes the numbers-only keypad
    /// and only digits get in, never a zero and never more than the most. What is typed
    /// or stepped shows in the preset's preview at once and is unsaved: the widget keeps
    /// the saved number until Save. Cancel and Save show exactly while the number is not
    /// the one saved for the preset, over the keypad or under the page, and the row is
    /// already where it will be when they come. A touch anywhere else keeps the typed
    /// number, unsaved, and does its own job. The owner's sequence of 2026-12-04 is walked
    /// step for step (`D1-` pictures).
    func testACountCanBeTypedAndIsHeldToItsRange() {
        launch(
            tab: "widget",
            extra: ["-sampleWidgetData", "YES", "-resetWidgetLooks", "YES", "-widgetLegendHidden", "YES", "-foldedSections", "()"]
        )
        let shapes = app.descendants(matching: .any)["shapePicker"].firstMatch
        XCTAssertTrue(shapes.waitForExistence(timeout: 30))
        let save = app.buttons["countSave"], cancel = app.buttons["countCancel"]
        let saveLook = app.buttons["saveLook"], cancelLook = app.buttons["cancelLook"]
        let keypad = app.keyboards.firstMatch
        func pause(
            _ seconds: TimeInterval = 0.8
        ) { _ = app.buttons["no-such-button"].waitForExistence(timeout: seconds) }
        func field(_ id: String) -> XCUIElement { app.textFields["\(id)-field"] }
        func reads(_ id: String) -> String { (field(id).value as? String) ?? "" }
        /// Opens a row's field: the keypad is up, the field is in the clear under the
        /// strip, and Cancel and Save are there only if something was pending already.
        func open(
            _ id: String,
            preview: String,
            pending: Bool = false,
            shot name: String? = nil
        ) {
            let row = app.descendants(matching: .any)[id].firstMatch
            revealBelowPreview(row, preview: preview)
            field(id).tap()
            XCTAssertTrue(keypad.waitForExistence(timeout: 5), "\(id): the keypad is up")
            pause(1.2)
            XCTAssertEqual(
                save.exists,
                pending,
                "\(id): Cancel and Save over the keypad only while a pending number differs"
            )
            XCTAssertEqual(cancel.exists, pending)
            XCTAssertFalse(
                app.buttons["tab-trains"].exists,
                "\(id): the tab bar has given up its place"
            )
            let strip = app.descendants(matching: .any)[preview].firstMatch.frame
            XCTAssertGreaterThan(
                field(id).frame.minY,
                strip.maxY - 16,
                "\(id): the field is clear of the pinned strip"
            )
            XCTAssertFalse(
                app.keyboards.keys["a"].exists || app.keyboards.keys["A"].exists,
                "\(id): the keypad has numbers only"
            )
            if let name { shot(name) }
        }
        /// Types into the open field and checks what it reads and whether the buttons show.
        func type(
            _ id: String,
            _ keys: String,
            reads expected: String,
            buttons: Bool,
            shot name: String? = nil
        ) {
            let before = field(id).frame
            field(id).typeText(keys)
            XCTAssertEqual(
                reads(id),
                expected,
                "\(id): after \(keys)"
            )
            if buttons {
                XCTAssertTrue(
                    save.waitForExistence(timeout: 5),
                    "\(id): \(expected) is not the saved number, so Save stands over the keypad"
                )
                XCTAssertTrue(cancel.exists)
                pause(0.6)
                let frame = field(id).frame
                XCTAssertEqual(
                    frame.minY,
                    before.minY,
                    accuracy: 0.5,
                    "\(id): the row did not scroll a second time for the bar"
                )
                XCTAssertLessThan(
                    frame.maxY,
                    save.frame.minY - 8,
                    "\(id): the field is above Cancel and Save, with room between"
                )
                XCTAssertLessThan(
                    save.frame.maxY,
                    keypad.frame.minY + 1,
                    "\(id): the bar is above the keypad"
                )
            } else {
                XCTAssertTrue(
                    save.waitForNonExistence(timeout: 5),
                    "\(id): \(expected.isEmpty ? "an empty field" : expected) offers nothing to save"
                )
                XCTAssertFalse(cancel.exists)
            }
            if let name { shot(name) }
        }
        let erase = XCUIKeyboardKey.delete.rawValue
        func expectClosed(_ message: String, buttons: Bool) {
            XCTAssertTrue(keypad.waitForNonExistence(timeout: 5), message)
            XCTAssertFalse(save.exists, "The pair over the keypad went with it")
            XCTAssertTrue(
                app.buttons["tab-trains"].waitForExistence(timeout: 5),
                "The tab bar is back"
            )
            if buttons {
                XCTAssertTrue(
                    saveLook.waitForExistence(timeout: 5),
                    "Cancel and Save stand under the page while a number is pending"
                )
            } else {
                XCTAssertTrue(
                    saveLook.waitForNonExistence(timeout: 5),
                    "Nothing pending: no Cancel or Save"
                )
            }
        }
        /// A tap on the tab's title, halfway between the top of the screen's content and
        /// the shape tabs. Until 2026-12-24 a fixed 12% of the screen's height, which on a
        /// 956-point screen is the shape tabs' top edge and turned the page to Round.
        func tapTitle() {
            let tabs = shapes.frame
            app.coordinate(withNormalizedOffset: .zero).withOffset(
                CGVector(dx: tabs.midX, dy: tabs.minY - 30)
            ).tap()
        }
        /// The chosen Rectangle card's spoken lines: what the preview draws.
        func previewText() -> String {
            app.descendants(matching: .any)["lockScreenPreview"].firstMatch.staticTexts.allElementsBoundByIndex.map(\.label).joined(separator: "|")
        }

        // Rectangle, Number of trains. The saved number is 8, the most.
        let trains = "maxTimesStepper"
        let row = app.descendants(matching: .any)[trains].firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 30))
        revealBelowPreview(row)
        XCTAssertEqual(stepperValue(trains), "8")
        shot("D0-rectangle-trains-at-rest")
        let heightAtRest = row.frame.height
        let previewAtEight = previewText()

        // The owner's sequence.
        open(
            trains,
            preview: "lockScreenPreview",
            shot: "D1-01-opened-8-no-buttons"
        )
        XCTAssertEqual(reads(trains), "8")
        XCTAssertEqual(
            row.frame.height,
            heightAtRest,
            accuracy: 0.5,
            "The row keeps its height while typing"
        )
        type(
            trains,
            erase,
            reads: "",
            buttons: false,
            shot: "D1-02-erased-no-buttons"
        )
        type(
            trains,
            "9",
            reads: "8",
            buttons: false,
            shot: "D1-03-typed-9-reads-8-no-buttons"
        )
        type(
            trains,
            "2",
            reads: "2",
            buttons: true,
            shot: "D1-04-typed-2-buttons"
        )
        XCTAssertNotEqual(
            previewText(),
            previewAtEight,
            "The preview shows the 2 at once, before Save"
        )
        tapTitle()
        expectClosed("A tap on the title put the keypad away", buttons: true)
        XCTAssertEqual(
            stepperValue(trains),
            "2",
            "The field still reads 2"
        )
        XCTAssertNotEqual(
            previewText(),
            previewAtEight,
            "and the preview still shows it"
        )
        shot("D1-05-keypad-gone-2-pending-buttons")
        open(
            trains,
            preview: "lockScreenPreview",
            pending: true,
            shot: "D1-06-reopened-buttons-still-there"
        )
        XCTAssertEqual(reads(trains), "2")
        type(
            trains,
            "4",
            reads: "4",
            buttons: true,
            shot: "D1-07-typed-4-buttons"
        )
        type(
            trains,
            erase + "2",
            reads: "2",
            buttons: true,
            shot: "D1-08-typed-2-buttons"
        )
        type(
            trains,
            erase + "8",
            reads: "8",
            buttons: false,
            shot: "D1-09-typed-8-no-buttons"
        )
        type(
            trains,
            erase,
            reads: "",
            buttons: false,
            shot: "D1-10-erased-no-buttons"
        )
        // An empty field shows the saved number again once the keypad goes.
        tapTitle()
        expectClosed("A tap on the title put the keypad away", buttons: false)
        XCTAssertEqual(stepperValue(trains), "8")
        XCTAssertEqual(
            previewText(),
            previewAtEight,
            "and the preview is the saved one's again"
        )

        // Save: the number becomes the saved one; the preview has shown it since it was typed.
        open(trains, preview: "lockScreenPreview")
        type(
            trains,
            "abc",
            reads: "8",
            buttons: false
        )
        type(
            trains,
            "0",
            reads: "8",
            buttons: false
        )
        type(
            trains,
            "3",
            reads: "3",
            buttons: true
        )
        save.tap()
        expectClosed("Save puts the keypad away", buttons: false)
        XCTAssertEqual(stepperValue(trains), "3")
        XCTAssertNotEqual(
            previewText(),
            previewAtEight,
            "Saved: the preview names three trains at the most"
        )
        shot("D1-11-saved-3")
        let previewAtThree = previewText()

        // Cancel: every pending number goes back to the saved one.
        open(trains, preview: "lockScreenPreview")
        type(
            trains,
            "5",
            reads: "5",
            buttons: true
        )
        cancel.tap()
        expectClosed("Cancel puts the keypad away", buttons: false)
        XCTAssertEqual(stepperValue(trains), "3")
        XCTAssertEqual(previewText(), previewAtThree)

        // A tap anywhere else leaves the number pending, and is a tap on what it landed on.
        let skip = app.descendants(matching: .any)["skipNext"].firstMatch
        XCTAssertTrue(skip.exists)
        XCTAssertFalse(skip.isSelected)
        open(trains, preview: "lockScreenPreview")
        type(
            trains,
            "2",
            reads: "2",
            buttons: true
        )
        XCTAssertLessThan(
            skip.frame.maxY,
            save.frame.minY,
            "Skip the next train is in view over the bar"
        )
        skip.tap()
        XCTAssertTrue(
            skip.waitForSelected(timeout: 3),
            "The one tap that closed the keypad also ticked the row under it"
        )
        expectClosed("A tap elsewhere put the keypad away", buttons: true)
        XCTAssertEqual(
            stepperValue(trains),
            "2",
            "and the typed number is still in the field"
        )
        // Straight away, with no wait, the next tap works too.
        skip.tap()
        pause(0.5)
        XCTAssertFalse(skip.isSelected, "The next tap is not lost either")

        // A touch that begins on a row and travels is a scroll: the keypad goes, the
        // page moves, and the row it began on is not also tapped.
        open(
            trains,
            preview: "lockScreenPreview",
            pending: true
        )
        type(
            trains,
            "5",
            reads: "5",
            buttons: true
        )
        let rowBefore = row.frame.minY
        let from = skip.coordinate(withNormalizedOffset: CGVector(dx: 0.3, dy: 0.5))
        from.press(forDuration: 0.05, thenDragTo: from.withOffset(CGVector(dx: 0, dy: 70)))
        expectClosed("A scroll put the keypad away", buttons: true)
        pause()
        XCTAssertEqual(
            stepperValue(trains),
            "5",
            "The number is still pending"
        )
        XCTAssertFalse(skip.isSelected, "A touch that became a scroll is not a tap where it began")
        XCTAssertGreaterThan(
            row.frame.minY,
            rowBefore + 20,
            "and it scrolled the page"
        )

        // The stepper counts from the pending number and changes only that.
        revealBelowPreview(row)
        step(trains, up: true)
        XCTAssertEqual(stepperValue(trains), "6")
        XCTAssertEqual(reads(trains), "6")
        // The preview follows the stepper at once too; what it names depends on the room.
        // The pair under the page is the same pair: Cancel drops the pending number.
        cancelLook.tap()
        XCTAssertTrue(saveLook.waitForNonExistence(timeout: 5))
        XCTAssertEqual(stepperValue(trains), "3")

        // A swipe on the strip swipes the strip.
        open(trains, preview: "lockScreenPreview")
        let strip = app.descendants(matching: .any)["lockScreenPreview"].firstMatch
        let packed = presetCard("packed").frame.minX
        swipeStrip(strip, forward: true)
        // A swipe of more than a card's width takes Default off the screen, and the choice
        // goes to the leftmost whole card (`testWidgetLookIsEditedThenSaved`): that is a
        // preset viewed, which waits for Save. Either way the keypad has gone.
        expectClosed(
            "A swipe on the strip put the keypad away",
            buttons: !presetCard("default").isSelected
        )
        XCTAssertLessThan(
            presetCard("packed").frame.minX,
            packed - 40,
            "and moved the strip"
        )
        swipeStrip(strip, forward: false)
        if cancelLook.exists {
            cancelLook.tap()
            XCTAssertTrue(saveLook.waitForNonExistence(timeout: 5))
        }

        // Number of lines on the Rectangle, 1 to 3.
        let lines = "linesStepper"
        open(
            lines,
            preview: "lockScreenPreview",
            shot: "D1c-rectangle-lines-keypad-no-bar"
        )
        type(
            lines,
            "7",
            reads: "3",
            buttons: true,
            shot: "D1d-rectangle-lines-changed-bar"
        )
        cancel.tap()
        expectClosed("Cancel puts the keypad away", buttons: false)
        XCTAssertEqual(stepperValue(lines), "2")

        // Round and Inline: the same row.
        shapes.buttons["Round widget"].tap()
        XCTAssertTrue(presetCard("round-default").waitForSelected(timeout: 10))
        revealBelowPreview(
            app.descendants(matching: .any)["roundMaxTrains"].firstMatch,
            preview: "roundPreview"
        )
        shot("D2-round-trains-at-rest")
        XCTAssertEqual(
            stepperValue("roundMaxTrains"),
            "2",
            "Round's Default names two trains"
        )
        open(
            "roundMaxTrains",
            preview: "roundPreview",
            shot: "D2a-round-trains-keypad-no-bar"
        )
        type(
            "roundMaxTrains",
            "5",
            reads: "2",
            buttons: false
        )
        type(
            "roundMaxTrains",
            erase + "1",
            reads: "1",
            buttons: true,
            shot: "D2b-round-trains-changed-bar"
        )
        open(
            "roundLines",
            preview: "roundPreview",
            pending: true,
            shot: "D2c-round-lines-keypad-bar-for-the-other-row"
        )
        type(
            "roundLines",
            "2",
            reads: "2",
            buttons: true,
            shot: "D2d-round-lines-changed-bar"
        )
        cancel.tap()
        expectClosed("Cancel puts the keypad away", buttons: false)
        XCTAssertEqual(stepperValue("roundLines"), "1")
        XCTAssertEqual(
            stepperValue("roundMaxTrains"),
            "2",
            "Cancel put back both rows"
        )

        shapes.buttons["Inline widget"].tap()
        XCTAssertTrue(presetCard("inline-default").waitForSelected(timeout: 10))
        revealBelowPreview(
            app.descendants(matching: .any)["inlineMaxTrains"].firstMatch,
            preview: "inlinePreview"
        )
        shot("D3-inline-trains-at-rest")
        let inlineSaved = stepperValue("inlineMaxTrains")
        let inlineOther = inlineSaved == "1" ? "2" : "1"
        open(
            "inlineMaxTrains",
            preview: "inlinePreview",
            shot: "D3a-inline-trains-keypad-no-bar"
        )
        type(
            "inlineMaxTrains",
            "9",
            reads: "4",
            buttons: inlineSaved != "4",
            shot: "D3b-inline-trains-typed"
        )
        type(
            "inlineMaxTrains",
            erase + inlineOther,
            reads: inlineOther,
            buttons: true
        )
        save.tap()
        expectClosed("Save puts the keypad away", buttons: false)
        XCTAssertEqual(stepperValue("inlineMaxTrains"), inlineOther)
        open(
            "inlineLines",
            preview: "inlinePreview",
            shot: "D3c-inline-lines-keypad-no-bar"
        )
        type(
            "inlineLines",
            "2",
            reads: "2",
            buttons: true,
            shot: "D3d-inline-lines-changed-bar"
        )
        cancel.tap()
        expectClosed("Cancel puts the keypad away", buttons: false)
    }

    /// Every Rectangle preset in the room the lock screen gives it: the card keeps the
    /// slot's size and place in the strip, and the widget's text stands inside it with
    /// the margin iOS keeps. Keeps a picture of each pair of cards (`R1-` to `R8-`).
    func testEveryRectanglePresetInTheLockScreensRoom() {
        launch(
            tab: "widget",
            extra: ["-sampleWidgetData", "YES", "-resetWidgetLooks", "YES", "-widgetLegendHidden", "YES"]
        )
        let strip = app.descendants(matching: .any)["lockScreenPreview"].firstMatch
        XCTAssertTrue(strip.waitForExistence(timeout: 30))
        XCTAssertTrue(presetCard("default").waitForSelected(timeout: 10))
        // Two cards whole on screen, a slot's width each and a slot's pitch apart, as before.
        // The slot is the lock screen's own for this screen (`LockScreenRoom.table`,
        // 2026-12-15): 174 wide on 430 and 440 points, 162 on 402. An unchosen card's
        // name reports the whole card (its widget is hidden from VoiceOver); the chosen
        // one's reports only its words, so the cards beside Default are measured.
        let wide = app.frame.width >= 430
        let slot: CGFloat = wide ? 174 : 162
        XCTAssertEqual(
            presetCard("boldtimes").frame.width,
            slot,
            accuracy: 0.5,
            "The card is the slot's width"
        )
        XCTAssertEqual(
            presetCard("commuter").frame.minX - presetCard("boldtimes").frame.minX,
            wide ? 196 : 184,
            accuracy: wide ? 1 : 24,
            "and a slot's pitch from the next"
        )
        // The chosen card's top row is the widget's own: it starts the margin in from the card's edge.
        let refresh = app.buttons["previewRefresh"].firstMatch
        if refresh.exists {
            XCTAssertEqual(
                refresh.frame.width,
                slot - 16,
                accuracy: 1,
                "The widget's top row is as wide as the room: the slot less 8 points at each side"
            )
        }
        // Default first, then A to Z (2026-12-10).
        let ids = ["default", "boldtimes", "commuter", "countdown", "board", "headline", "large", "myline", "arrivals", "nexttwo", "nightowl",
                   "packed", "ridetime", "timetable", "soft", "terminal", "threelines"]
        for (index, id) in ids.enumerated() where index % 2 == 0 {
            choosePreset(id)
            _ = app.buttons["no-such-button"].waitForExistence(timeout: 1.2)
            let pair = index + 1 < ids.count ? "\(id)-\(ids[index + 1])" : id
            shot("R\(index / 2 + 1)-rectangle-\(pair)")
        }
        app.buttons["cancelLook"].tap()
    }

    /// A phone left on Round's "Minutes" or Inline's "Clock times", which drew the same as
    /// Default and were removed, opens on Default; neither card is in its strip any more.
    /// Keeps the two strips' pictures (`M1-`, `M2-`).
    func testAPhoneOnARemovedPresetOpensOnDefault() {
        launch(
            tab: "widget",
            extra: ["-sampleWidgetData", "YES", "-widgetLegendHidden", "YES", "-roundPresetID", "minutes", "-inlinePresetID", "clock"]
        )
        let shapes = app.descendants(matching: .any)["shapePicker"].firstMatch
        XCTAssertTrue(shapes.waitForExistence(timeout: 30))
        shapes.buttons["Round widget"].tap()
        XCTAssertTrue(
            presetCard("round-default").waitForSelected(timeout: 10),
            "On Minutes before: on Default now"
        )
        XCTAssertFalse(presetCard("round-minutes").exists)
        XCTAssertFalse(
            app.buttons["saveLook"].exists,
            "Nothing to save: the widget shows what it showed"
        )
        _ = app.buttons["no-such-button"].waitForExistence(timeout: 1)
        shot("M1-round-strip-after-the-move")
        shapes.buttons["Inline widget"].tap()
        XCTAssertTrue(
            presetCard("inline-default").waitForSelected(timeout: 10),
            "On Clock times before: on Default now"
        )
        XCTAssertFalse(presetCard("inline-clock").exists)
        XCTAssertTrue(
            presetCard("inline-minutes").exists,
            "Inline's own Minutes is another preset and stays"
        )
        _ = app.buttons["no-such-button"].waitForExistence(timeout: 1)
        shot("M2-inline-strip-after-the-move")
    }

    /// The round button at each tab's top right: Trains and Issues both change how their
    /// tab looks and carry the same symbol; the Widget tab's is a gear and opens Settings.
    /// A symbol cannot be read from here, so this keeps the three pictures (`H1-` to
    /// `H3-`) and checks what each button does.
    func testTheHeaderButtonOnEveryTab() {
        launch()
        let look = app.buttons["trainsLookButton"]
        XCTAssertTrue(look.waitForExistence(timeout: 30))
        XCTAssertEqual(look.label, "Look of the list")
        shot("H1-header-button-trains")
        look.tap()
        XCTAssertTrue(
            app.descendants(
                matching: .any
            )["trainsLook-timeline"].firstMatch.waitForExistence(timeout: 5),
            "It opens the menu of looks"
        )
        app.descendants(matching: .any)["trainsLook-plain"].firstMatch.tap()
        app.buttons["tab-issues"].tap()
        let toggle = app.buttons["issuesViewToggle"]
        XCTAssertTrue(toggle.waitForExistence(timeout: 10))
        XCTAssertEqual(
            toggle.frame.size,
            look.frame.size,
            "The same button on both tabs"
        )
        shot("H2-header-button-issues")
        let label = toggle.label
        toggle.tap()
        XCTAssertTrue(
            toggle.waitForLabelChange(from: label),
            "It switches between stops and a list"
        )
        toggle.tap()
        app.buttons["tab-widget"].tap()
        let settings = app.buttons["settingsButton"]
        XCTAssertTrue(settings.waitForExistence(timeout: 10))
        XCTAssertEqual(settings.label, "Settings")
        shot("H3-header-button-widget")
        settings.tap()
        XCTAssertTrue(
            app.staticTexts["Settings"].firstMatch.waitForExistence(timeout: 5),
            "The gear opens Settings"
        )
    }

    /// A legend entry explains itself, the banner around it explains the legend, and a
    /// row's own explanation still opens on a hold: never two at once.
    func testLegendEntriesExplainThemselves() {
        launch(
            tab: "widget",
            extra: ["-sampleWidgetData", "YES", "-resetWidgetLooks", "YES", "-widgetLegendHidden", "NO", "-foldedSections", "()"]
        )
        let entry = app.descendants(matching: .any)["legend-small"].firstMatch
        XCTAssertTrue(entry.waitForExistence(timeout: 30))
        let entryTip = app.staticTexts.matching(
            NSPredicate(format: "label BEGINSWITH 'Something small'")
        ).firstMatch
        let legendTip = app.staticTexts["What each mark in this widget means."]
        func close(_ tip: XCUIElement) {
            // In the page's own left margin, where nothing is.
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.01, dy: 0.6)).tap()
            XCTAssertTrue(tip.waitForNonExistence(timeout: 5), "The explanation closes")
        }

        // On the entry's words: that entry's explanation, and only it.
        entry.coordinate(withNormalizedOffset: CGVector(dx: 0.6, dy: 0.5)).press(forDuration: 1.0)
        XCTAssertTrue(
            entryTip.waitForExistence(timeout: 5),
            "Holding an entry's words explains that mark"
        )
        XCTAssertFalse(legendTip.exists, "and the legend's own explanation stands down")
        // Nothing of it is cut off: the title on top and the last tip are both inside it.
        XCTAssertTrue(
            app.staticTexts.matching(
                NSPredicate(format: "label BEGINSWITH 'It stands left of'")
            ).firstMatch.isHittable,
            "The last line shows"
        )
        shot("96-legend-entry-explained")
        close(entryTip)

        // On the entry's symbol, beside the words: the legend's own.
        entry.coordinate(withNormalizedOffset: CGVector(dx: 0.03, dy: 0.5)).press(forDuration: 1.0)
        XCTAssertTrue(
            legendTip.waitForExistence(timeout: 5),
            "Holding the banner elsewhere explains the legend"
        )
        XCTAssertFalse(entryTip.exists)
        shot("97-legend-explained")
        close(legendTip)

        // An ordinary row still explains itself, and promptly.
        let row = app.buttons["font-rounded"]
        revealBelowPreview(row)
        row.press(forDuration: 0.7)
        let rowTip = app.staticTexts["Sets the typeface of the whole Rectangle widget."]
        XCTAssertTrue(
            rowTip.waitForExistence(timeout: 2),
            "A row's explanation opens on a short hold"
        )
        XCTAssertFalse(row.isSelected, "and the hold did not also choose the row")
        shot("98-row-explained")
        close(rowTip)
    }

    func testLegendAndShowOptions() {
        // The legend showing, no guide silenced and the built-in Default look, whatever an
        // earlier run left: this test reads the station row, which some presets hide.
        launch(
            tab: "widget",
            extra: ["-widgetLegendHidden", "NO", "-silencedGuides", "()", "-resetWidgetLooks", "YES"]
        )
        let legend = app.descendants(matching: .any)["widgetLegend"].firstMatch
        XCTAssertTrue(legend.waitForExistence(timeout: 30), "The legend sits under the preview")
        // Every mark at once, in the one banner.
        for mark in ["legend-refresh", "legend-small", "legend-big", "legend-arrival"] {
            XCTAssertTrue(
                app.descendants(matching: .any)[mark].firstMatch.exists,
                "\(mark) is in the legend"
            )
        }
        XCTAssertFalse(
            app.descendants(matching: .any)["widgetLegendDots"].firstMatch.exists,
            "No pages to step through"
        )
        shot("15-legend")
        app.buttons["widgetLegendDismiss"].firstMatch.tap()
        XCTAssertTrue(legend.waitForNonExistence(timeout: 5), "The X closes the legend")

        // Settings, About, Widget legend brings it back and steps out of the way.
        app.buttons["settingsButton"].tap()
        let row = app.buttons["widgetLegendRow"]
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        reveal(row)
        // Drag by the sheet's left margin: a swipe from the middle of the screen can start
        // on the Text size slider, which then moves instead of the list.
        for _ in 0..<12 where row.frame.maxY > app.buttons["tab-trains"].frame.minY - 8 {
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.02, dy: 0.75))
                .press(
                    forDuration: 0.05,
                    thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.02, dy: 0.4))
                )
        }
        row.tap()
        XCTAssertTrue(app.buttons["Close"].waitForNonExistence(timeout: 5), "Settings closes")
        XCTAssertTrue(legend.waitForExistence(timeout: 5), "The legend is back")

        // Hiding the station row is explained before it happens.
        let refresh = app.buttons["previewRefresh"].firstMatch
        XCTAssertTrue(
            refresh.waitForExistence(timeout: 10),
            "The station row is the preview's top row"
        )
        let header = app.buttons["showsHeader"]
        revealBelowPreview(header)
        XCTAssertTrue(header.isSelected)
        shot("16-show-section")
        header.tap()
        XCTAssertTrue(
            app.buttons["guideDontShowAgain"].waitForExistence(timeout: 5),
            "Hiding the station row is explained first"
        )
        shot("17-hide-header-guide")
        app.buttons["guideConfirm"].tap()
        XCTAssertTrue(app.buttons["guideConfirm"].waitForNonExistence(timeout: 5))
        XCTAssertFalse(header.isSelected)
        XCTAssertTrue(refresh.waitForNonExistence(timeout: 5), "The row is gone from the preview")

        // The rest are plain ticks.
        for option in ["skipNext", "showsPeriod", "compress"] {
            let box = app.buttons[option]
            revealBelowPreview(box)
            XCTAssertFalse(box.isSelected, "\(option) starts off")
            box.tap()
            XCTAssertTrue(box.isSelected)
        }
        shot("18-show-options-on")
        // The lines stepper goes to three whether or not the station row is shown; here
        // it is hidden, so the third line is drawn.
        let lineCount = app.descendants(matching: .any)["linesStepper"].firstMatch
        revealBelowPreview(lineCount)
        XCTAssertEqual(stepperValue("linesStepper"), "2")
        step("linesStepper", up: true)
        XCTAssertEqual(stepperValue("linesStepper"), "3")
        step("linesStepper", up: false)
        // Minutes left leaves the clock-time options where they are, waiting.
        let minutes = app.buttons["timesMinutes"]
        revealBelowPreview(minutes)
        XCTAssertFalse(minutes.isSelected)
        XCTAssertTrue(app.buttons["timesClock"].isSelected)
        let units = app.buttons["showsUnits"]
        XCTAssertTrue(
            app.buttons["showArrival"].exists && app.buttons["showsRide"].exists && units.exists,
            "Both sets of options are in view"
        )
        minutes.tap()
        XCTAssertTrue(minutes.waitForSelected())
        for kept in ["showsPeriod", "showArrival"] {
            XCTAssertTrue(app.buttons[kept].exists, "\(kept) stays in view under minutes")
        }
        XCTAssertTrue(units.isSelected)
        XCTAssertFalse(app.buttons["showsRide"].isSelected, "The ride time starts off")
        XCTAssertTrue(
            app.buttons["showsUnits-long"].isSelected && app.buttons["showsUnits-short"].exists
        )
        shot("19-show-minutes")
        revealBelowPreview(units)
        units.tap()
        XCTAssertFalse(units.isSelected)
        XCTAssertTrue(
            app.buttons["showsUnits-long"].exists && app.buttons["showsUnits-short"].exists,
            "Units off leaves their two ways in view"
        )
        // Nothing moves when it is ticked now, but in the clear, and at rest, before the second tap.
        revealBelowPreview(units)
        XCTAssertTrue(clearOfPreview(units), "showsUnits is in the clear at \(units.frame)")
        units.tap()
        XCTAssertTrue(units.waitForSelected(), "The second tap on showsUnits turns it back on")
        // Pressing and holding an option shows what it does to the widget.
        let skip = app.buttons["skipNext"]
        revealBelowPreview(skip)
        let wasSkipping = skip.isSelected
        skip.press(forDuration: 1.0)
        let effect = app.descendants(matching: .any)["effectPreview"].firstMatch
        _ = effect.waitForExistence(timeout: 5)
        shot("19a-skip-next-explained")
        XCTAssertTrue(effect.exists, "The explanation carries a preview of the change")
        XCTAssertEqual(
            skip.isSelected,
            wasSkipping,
            "Holding a row explains it and does not also tap it"
        )
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.08)).tap()
        XCTAssertTrue(effect.waitForNonExistence(timeout: 5))
        XCTAssertEqual(skip.isSelected, wasSkipping)
        revealBelowPreview(app.buttons["timesClock"])
        app.buttons["timesClock"].tap()
        XCTAssertTrue(app.buttons["timesClock"].waitForSelected())
        XCTAssertTrue(
            app.buttons["showsPeriod"].isSelected,
            "Its options kept what they were set to"
        )
        XCTAssertTrue(app.buttons["saveLook"].exists)
        app.buttons["cancelLook"].tap()
        XCTAssertTrue(app.buttons["saveLook"].waitForNonExistence(timeout: 5))
        XCTAssertTrue(header.isSelected, "Cancel brings the station row back")
    }

    /// A guide raised from inside Settings and closed must leave Settings working.
    func testSettingsOpensAgainAfterAGuide() {
        launch(tab: "widget")
        let menu = app.buttons["settingsButton"]
        XCTAssertTrue(menu.waitForExistence(timeout: 30))
        menu.tap()
        let fold = app.buttons["fold-settings-preferences"]
        XCTAssertTrue(fold.waitForExistence(timeout: 5))
        app.swipeUp()
        let restore = app.buttons["restoreDefaults"]
        reveal(restore)
        for _ in 0..<3 where restore.frame.maxY > app.buttons["tab-trains"].frame.minY - 8 { app.swipeUp() }
        restore.tap()
        XCTAssertTrue(app.buttons["guideCancel"].waitForExistence(timeout: 5))
        app.buttons["guideCancel"].tap()
        XCTAssertTrue(app.buttons["guideCancel"].waitForNonExistence(timeout: 5))
        XCTAssertTrue(restore.exists, "Settings is still there under the guide")

        app.buttons["Close"].firstMatch.tap()
        XCTAssertTrue(fold.waitForNonExistence(timeout: 5), "The X closes Settings")
        menu.tap()
        XCTAssertLessThan(
            menu.frame.width,
            100,
            "The button keeps its own frame, for VoiceOver and for this tap"
        )
        XCTAssertTrue(fold.waitForExistence(timeout: 5), "Settings opens again")
    }

    /// Waits for a carousel card to become the chosen one.
    private func expectSelected(
        _ element: XCUIElement,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        let selected = NSPredicate(format: "isSelected == true")
        let result = XCTWaiter().wait(
            for: [XCTNSPredicateExpectation(predicate: selected, object: element)],
            timeout: 6
        )
        XCTAssertEqual(
            result,
            .completed,
            "\(element) should be the chosen preset",
            file: file,
            line: line
        )
    }

    func testSettingsSheetDragsUpAndDownAndRestoresDefaults() {
        // Every section open but Lines preferred, as on a fresh install, whatever an earlier run folded.
        // And at the phone's own text size: this test makes the text three steps larger, and
        // a run that stopped before putting it back left the next one a sheet laid out
        // otherwise, which then failed at once (2026-12-04: three runs in a row).
        launch(
            tab: "widget",
            extra: ["-foldedSections", "(settings-lines)", "-textSizeOffset", "<integer>0</integer>"]
        )
        let menu = app.buttons["settingsButton"]
        XCTAssertTrue(menu.waitForExistence(timeout: 30))
        menu.tap()
        let station = app.buttons["fold-settings-preferences"]
        XCTAssertTrue(station.waitForExistence(timeout: 5))
        shot("12-settings-sheet")

        // At half height a drag on the content pulls the sheet up to full height.
        let top = station.frame.minY
        app.swipeUp()
        XCTAssertLessThan(
            station.frame.minY,
            top - 100,
            "Dragging the content up should expand the sheet"
        )

        // Something to restore, and something to keep: a larger text size and muted delays.
        let edge = app.coordinate(withNormalizedOffset: CGVector(dx: 0.02, dy: 0.75))
        func scrollUp() { edge.press(
            forDuration: 0.05,
            thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.02, dy: 0.45))
        ) }
        func scrollDown() { app.coordinate(
            withNormalizedOffset: CGVector(dx: 0.02, dy: 0.45)
        ).press(forDuration: 0.05, thenDragTo: edge) }
        // The shared helper waits for the list to stop between drags. Without that, a
        // position read while it coasted led to one pull down too many at the top of the
        // content, which lowers and then closes the sheet (found 2026-11-30).
        func bring(_ element: XCUIElement) { revealInSettings(element) }
        let muted = app.buttons["mutedIssues"]
        bring(muted)
        let muteDelays = app.buttons["mute-delay"]
        if !muteDelays.exists { muted.tap() }
        XCTAssertTrue(
            muteDelays.waitForExistence(timeout: 5),
            "Muted issues opens its kinds under it"
        )
        bring(muteDelays)
        if !muteDelays.isSelected {
            muteDelays.tap()
            // Muting asks first here too, as it does on an issue's own sheet.
            XCTAssertTrue(
                app.buttons["guideConfirm"].waitForExistence(timeout: 5),
                "Muting from Settings is explained first"
            )
            shot("12b-mute-from-settings")
            app.buttons["guideConfirm"].tap()
            XCTAssertTrue(app.buttons["guideConfirm"].waitForNonExistence(timeout: 5))
        }
        XCTAssertTrue(muteDelays.isSelected)
        let slider = app.sliders["textSizeSlider"]
        bring(slider)
        slider.adjust(toNormalizedSliderPosition: 1)
        // The text grows at every stop the knob crosses (2026-12-13), and the sheet is laid
        // out again under XCTest's drag, which can let go a stop short: once more from there.
        if slider.value as? String != "+3" { slider.adjust(toNormalizedSliderPosition: 1) }
        let phoneSize = app.buttons["restoreTextSize"]
        bring(phoneSize)
        XCTAssertTrue(phoneSize.isEnabled, "Away from the phone's size, there is a way back")
        XCTAssertEqual(phoneSize.label, "Reset to phone's text size")
        XCTAssertEqual(
            slider.value as? String,
            "+3",
            "The slider reaches its last stop"
        )

        let restore = app.buttons["restoreDefaults"]
        bring(restore)
        restore.tap()
        if !app.buttons["guideConfirm"].waitForExistence(timeout: 3) { restore.tap() }
        XCTAssertTrue(app.buttons["guideConfirm"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["guideDontShowAgain"].exists, "A destructive action always asks")
        // Three things can be kept, and none is ticked to begin with.
        for kept in ["favoriteStops", "mutedIssues", "presets"] {
            let box = app.buttons["guideOption-\(kept)"]
            XCTAssertTrue(box.exists, "\(kept) can be kept")
            XCTAssertFalse(box.isSelected, "\(kept) starts unticked")
        }
        XCTAssertEqual(
            app.buttons["guideOption-favoriteStops"].label,
            "Keep favorite stops, line order and hidden lines"
        )
        app.buttons["guideOption-mutedIssues"].tap()
        XCTAssertTrue(app.buttons["guideOption-mutedIssues"].isSelected)
        shot("13-restore-guide")
        app.buttons["guideConfirm"].tap()

        XCTAssertTrue(app.buttons["guideConfirm"].waitForNonExistence(timeout: 5))
        // The text size went back; the muted kind was kept.
        bring(phoneSize)
        XCTAssertFalse(phoneSize.isEnabled, "Restored: the app is at the phone's text size again")
        // One line, the same words at the phone's size, disabled there (2026-12-12).
        XCTAssertEqual(phoneSize.label, "Reset to phone's text size")
        bring(muted)
        if !muteDelays.exists { muted.tap() }
        XCTAssertTrue(muteDelays.waitForExistence(timeout: 5))
        XCTAssertTrue(muteDelays.isSelected, "Kept: delays are still muted")
        // Unmuting a delay asks nothing, and leaves later runs as they began.
        bring(muteDelays)
        muteDelays.tap()
        XCTAssertFalse(muteDelays.isSelected)

        // Small pulls on the content scroll it back to its top without lowering the sheet.
        // (`isHittable` is true for a row scrolled out under the title, so go by where it is.)
        let title = app.staticTexts["Settings"].firstMatch
        func pull(_ distance: CGFloat, fast: Bool = false) {
            let start = title.coordinate(
                withNormalizedOffset: CGVector(dx: 0.5, dy: 0)
            ).withOffset(CGVector(dx: 0, dy: 160))
            let end = start.withOffset(CGVector(dx: 0, dy: distance))
            if fast {
                start.press(
                    forDuration: 0.05,
                    thenDragTo: end,
                    withVelocity: .fast,
                    thenHoldForDuration: 0
                )
            } else {
                start.press(forDuration: 0.05, thenDragTo: end)
            }
        }
        for _ in 0..<20 where station.frame.minY < title.frame.maxY { pull(110) }
        XCTAssertGreaterThan(
            station.frame.minY,
            title.frame.maxY,
            "A pull down scrolls the content back to its top"
        )
        // (The last of those may have carried the sheet down a step; the title takes it back up.)
        title.swipeUp(velocity: .fast)
        // From the top of the content, a pull down takes the sheet to half height...
        let full = title.frame.minY
        pull(300, fast: true)
        shot("13b-after-pull-down")
        XCTAssertGreaterThan(
            title.frame.minY,
            full + 100,
            "Pulling the content down from its top should lower the sheet"
        )
        // ...and a quick, short pull on the title closes it. It must never go up.
        app.staticTexts["Settings"].firstMatch.swipeDown(velocity: .fast)
        XCTAssertTrue(
            app.buttons["Close"].waitForNonExistence(timeout: 5),
            "Pulling down at half height should close the sheet"
        )
    }

    func testSettingsShowAboutAndSupport() {
        launch(
            tab: "widget",
            extra: ["-foldedSections", "(settings-lines)", "-textSizeOffset", "<integer>0</integer>"]
        )
        let menu = app.buttons["settingsButton"]
        XCTAssertTrue(menu.waitForExistence(timeout: 30))
        menu.tap()
        XCTAssertTrue(app.buttons["fold-settings-preferences"].waitForExistence(timeout: 5))

        // Pressing and holding a plain button explains it and does not also press it.
        let update = app.buttons["updateSchedule"]
        for _ in 0..<10 where !update.exists || update.frame.maxY > app.buttons["tab-trains"].frame.minY - 8 {
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.02, dy: 0.75))
                .press(
                    forDuration: 0.05,
                    thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.02, dy: 0.5))
                )
        }
        XCTAssertTrue(update.exists)
        update.press(forDuration: 1.0)
        let tip = app.staticTexts["If a check fails, the last good schedule stays in use."]
        XCTAssertTrue(tip.waitForExistence(timeout: 5), "Holding the row explains it")
        XCTAssertTrue(update.isEnabled, "and no download was started by the hold")
        shot("17a-update-explained")
        // Close the explanation with a tap in the sheet's own left margin, where nothing
        // is: a tap above the sheet would close the sheet as well.
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.02, dy: 0.6)).tap()
        XCTAssertTrue(tip.waitForNonExistence(timeout: 5))
        XCTAssertTrue(
            app.buttons["fold-settings-preferences"].exists || app.staticTexts["Settings"].firstMatch.exists,
            "The sheet is still open"
        )

        let coffee = app.buttons["donate-coffee"]
        revealInSettings(coffee)
        XCTAssertTrue(app.buttons["donate-cashapp"].exists)
        shot("17-support")

        let privacy = app.buttons["privacyPolicy"]
        revealInSettings(privacy)
        XCTAssertTrue(app.buttons["emailDeveloper"].exists)
        XCTAssertTrue(app.buttons["reportProblem"].exists)
        XCTAssertTrue(app.buttons["shareApp"].exists)
        let version = app.descendants(matching: .any)["appVersion"].firstMatch
        revealInSettings(version)
        // "1.0 (1)": the version, then the build in brackets.
        let text = [version.label, version.value as? String ?? ""].joined(separator: " ")
        XCTAssertNotNil(
            text.range(of: #"\d+\.\d+(\.\d+)? \(\d+\)"#, options: .regularExpression),
            "Got: \(text)"
        )
        shot("18-about")
    }

    /// A tap that closes an explanation must not also close the sheet it was opened in,
    /// wherever in the sheet the tap lands: its title, or its margin.
    func testClosingAnExplanationLeavesTheSheetOpen() {
        launch(
            tab: "widget",
            extra: ["-foldedSections", "(settings-lines)", "-textSizeOffset", "<integer>0</integer>"]
        )
        let menu = app.buttons["settingsButton"]
        XCTAssertTrue(menu.waitForExistence(timeout: 30))
        menu.tap()
        let fold = app.buttons["fold-settings-preferences"]
        XCTAssertTrue(fold.waitForExistence(timeout: 5))
        let title = app.staticTexts["Settings"].firstMatch
        let row = app.buttons["mutedIssues"]
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        for (round, spot) in [title.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)),
                              app.coordinate(withNormalizedOffset: CGVector(dx: 0.02, dy: 0.6)),
                              title.coordinate(
                                  withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)
                              )].enumerated() {
            row.press(forDuration: 1.0)
            let popover = app.staticTexts["A muted kind stays in the Issues tab but leaves its badge, the banners and the lock screen widgets."]
            XCTAssertTrue(
                popover.waitForExistence(timeout: 5),
                "Round \(round): holding the row explains it"
            )
            spot.tap()
            XCTAssertTrue(
                popover.waitForNonExistence(timeout: 5),
                "Round \(round): the explanation closes"
            )
            _ = app.buttons["no-such-button"].waitForExistence(timeout: 0.6)
            XCTAssertTrue(
                fold.exists && app.buttons["Close"].firstMatch.exists,
                "Round \(round): the sheet is still open"
            )
        }
    }

    func testWelcomeShowsUntilSilenced() {
        // An empty list on the command line stands in for a fresh install's.
        app.launchArguments = ["-silencedGuides", "()"]
        app.launch()
        let gotIt = app.buttons["guideConfirm"]
        XCTAssertTrue(gotIt.waitForExistence(timeout: 30))
        XCTAssertFalse(app.buttons["guideCancel"].exists)
        XCTAssertEqual(gotIt.label, "Got it")
        // One button spans the popup: far wider than its title needs.
        XCTAssertGreaterThan(gotIt.frame.width, app.windows.firstMatch.frame.width * 0.6)
        shot("19-welcome")
        // Not silenced: it is there again at the next launch.
        gotIt.tap()
        // On a phone that has never been asked, the location step follows: what it is
        // for, then "Allow location" or "Not now". "Not now" is remembered.
        let notNow = app.buttons["guideCancel"]
        if notNow.waitForExistence(timeout: 3) {
            XCTAssertEqual(notNow.label, "Not now")
            XCTAssertEqual(gotIt.label, "Allow location")
            XCTAssertFalse(app.buttons["guideDontShowAgain"].exists)
            shot("19b-welcome-location")
            notNow.tap()
        }
        XCTAssertTrue(gotIt.waitForNonExistence(timeout: 5))
        app.terminate()
        app.launch()
        XCTAssertTrue(
            gotIt.waitForExistence(timeout: 30),
            "The note shows every time until it is silenced"
        )
        app.buttons["guideDontShowAgain"].tap()
        gotIt.tap()
        XCTAssertFalse(
            notNow.waitForExistence(timeout: 2),
            "Declined once, the app does not ask about location again by itself"
        )
        XCTAssertTrue(gotIt.waitForNonExistence(timeout: 5))

        app.terminate()
        app.launchArguments = []
        app.launch()
        XCTAssertTrue(app.buttons["tab-trains"].waitForExistence(timeout: 30))
        XCTAssertFalse(gotIt.waitForExistence(timeout: 3))

        // Still there to read under Settings, About.
        app.buttons["tab-widget"].tap()
        app.buttons["settingsButton"].tap()
        let note = app.buttons["welcomeNote"]
        XCTAssertTrue(note.waitForExistence(timeout: 5))
        revealInSettings(note)
        note.tap()
        XCTAssertTrue(gotIt.waitForExistence(timeout: 5))
        gotIt.tap()
    }

    /// Lines preferred lives in Settings: it starts folded, a line can be dragged first,
    /// the Trains tabs follow, and hiding one is explained before it happens.
    func testLinesPreferredReordersTheTabsAndExplainsHiding() {
        let menu = app.buttons["settingsButton"]
        let fold = app.buttons["fold-settings-lines"]
        let wtc = app.descendants(matching: .any)["lineHandle-worldTradeCenter"].firstMatch
        let first = app.descendants(matching: .any)["lineHandle-thirtyThirdStreet"].firstMatch

        /// Opens Settings with Lines preferred unfolded and its rows in the clear.
        func openLines(expectFolded: Bool) {
            XCTAssertTrue(menu.waitForExistence(timeout: 30))
            menu.tap()
            XCTAssertTrue(fold.waitForExistence(timeout: 5))
            if expectFolded { XCTAssertFalse(wtc.exists, "Lines preferred starts folded") }
            if !wtc.exists { fold.tap() }
            XCTAssertTrue(wtc.waitForExistence(timeout: 5))
            // Pull the sheet up to full height, then bring both rows into the clear between
            // the sheet's title and the tab bar: a row behind either cannot be dragged.
            app.swipeUp()
            _ = app.buttons["no-such-button"].waitForExistence(timeout: 0.8)
            let title = app.staticTexts["Settings"].firstMatch
            let tabBarTop = app.buttons["tab-trains"].frame.minY
            let middle = (title.frame.maxY + tabBarTop) / 2
            for _ in 0..<10 {
                let top = min(
                    first.frame.minY,
                    wtc.frame.minY
                ), bottom = max(first.frame.maxY, wtc.frame.maxY)
                if top > title.frame.maxY + 30 && bottom < tabBarTop - 30 { break }
                let start = app.coordinate(withNormalizedOffset: .zero).withOffset(
                    CGVector(dx: 200, dy: middle)
                )
                let distance = max(-200, min(200, middle - (top + bottom) / 2))
                start.press(
                    forDuration: 0.05,
                    thenDragTo: start.withOffset(CGVector(dx: 0, dy: distance))
                )
                // Look again only once the list has stopped.
                _ = app.buttons["no-such-button"].waitForExistence(timeout: 0.5)
            }
        }

        launch(tab: "widget", extra: ["-foldedSections", "(settings-lines)"])
        openLines(expectFolded: true)
        // World Trade Center above 33rd Street: its handle is dragged onto the first row's.
        if wtc.frame.minY > first.frame.minY { wtc.press(forDuration: 0.1, thenDragTo: first) }
        // Let the row settle before looking.
        _ = app.buttons["no-such-button"].waitForExistence(timeout: 1)
        if wtc.frame.minY > first.frame.minY {
            wtc.press(forDuration: 0.3, thenDragTo: first)
            _ = app.buttons["no-such-button"].waitForExistence(timeout: 1)
        }
        shot("26-lines-reordered")
        XCTAssertLessThan(
            wtc.frame.minY,
            first.frame.minY,
            "The dragged line is now first"
        )

        // The Trains tabs lead with the line put first, and the list under them is its list.
        app.buttons["Close"].firstMatch.tap()
        app.buttons["tab-trains"].tap()
        XCTAssertTrue(picker.waitForExistence(timeout: 30))
        let tabs = picker.buttons.allElementsBoundByIndex
        XCTAssertTrue(
            tabs.first?.label.contains("World Trade Center") ?? false,
            "First tab is \(tabs.first?.label ?? "none")"
        )
        XCTAssertTrue(
            app.buttons["column-worldTradeCenter"].waitForExistence(timeout: 10),
            "The page follows the tab that leads"
        )
        shot("27-tabs-reordered")

        // Back to the standard order for later runs, and it is remembered across a launch.
        app.terminate()
        launch(tab: "widget")
        openLines(expectFolded: false)
        XCTAssertLessThan(
            wtc.frame.minY,
            first.frame.minY,
            "The order is remembered"
        )
        first.press(forDuration: 0.1, thenDragTo: wtc)
        // Let the row settle before looking; a drag begun too soon after the scroll is lost.
        _ = app.buttons["no-such-button"].waitForExistence(timeout: 1)
        if first.frame.minY > wtc.frame.minY {
            first.press(forDuration: 0.3, thenDragTo: wtc)
            _ = app.buttons["no-such-button"].waitForExistence(timeout: 1)
        }
        XCTAssertLessThan(
            first.frame.minY,
            wtc.frame.minY,
            "33rd Street leads again"
        )

        // Hiding a line is explained first.
        let newark = app.buttons["line-newark"].firstMatch
        revealInSettings(newark)
        if !newark.isSelected { newark.tap() }
        newark.tap()
        XCTAssertTrue(
            app.buttons["guideDontShowAgain"].waitForExistence(timeout: 5),
            "Hiding a line is explained before it happens"
        )
        shot("14-hide-line-guide")
        app.buttons["guideCancel"].tap()
        XCTAssertTrue(newark.isSelected, "Cancel leaves the line showing")

        // Confirmed, the line's tab leaves Trains; shown again, it comes back.
        newark.tap()
        XCTAssertTrue(app.buttons["guideConfirm"].waitForExistence(timeout: 5))
        app.buttons["guideConfirm"].tap()
        XCTAssertTrue(app.buttons["guideConfirm"].waitForNonExistence(timeout: 5))
        XCTAssertFalse(newark.isSelected, "The line is hidden")
        app.buttons["Close"].firstMatch.tap()
        app.buttons["tab-trains"].tap()
        XCTAssertTrue(picker.waitForExistence(timeout: 30))
        XCTAssertEqual(
            picker.buttons.count,
            2,
            "Journal Square is left with two tabs"
        )
        XCTAssertFalse(
            picker.buttons.allElementsBoundByIndex.contains { $0.label.contains("Newark") },
            "Newark's tab is gone"
        )
        shot("14b-line-hidden")
        app.buttons["tab-widget"].tap()
        openLines(expectFolded: false)
        XCTAssertFalse(newark.isSelected, "Hidden lines are remembered")
        revealInSettings(newark)
        newark.tap()
        XCTAssertTrue(newark.isSelected, "Showing a line again asks nothing")
        app.buttons["Close"].firstMatch.tap()
        app.buttons["tab-trains"].tap()
        XCTAssertTrue(picker.waitForExistence(timeout: 30))
        XCTAssertEqual(
            picker.buttons.count,
            3,
            "Newark's tab is back"
        )
    }

    // MARK: Issues

    func testIssuesAreLaidOutByLineAndStop() {
        // Three made-up issues: one on JSQ-33 at two stops, one on NWK-WTC, one that names nothing.
        launch(tab: "issues", extra: ["-sampleBanners", "YES", "-issuesAsList", "NO"])
        let tabs = app.otherElements["issueTabs"]
        XCTAssertTrue(tabs.waitForExistence(timeout: 20))
        XCTAssertEqual(
            tabs.buttons.count,
            3,
            "A tab per line, the two Hoboken lines together"
        )
        let first = tabs.buttons.element(boundBy: 0)
        XCTAssertTrue(first.isSelected)
        XCTAssertTrue(
            first.value as? String != "Good",
            "The line with the signal problem says so under its name"
        )
        // The signal problem is written out at each stop it names.
        let signal = app.buttons.matching(identifier: "stopIssue-sample-signal")
        XCTAssertTrue(signal.firstMatch.waitForExistence(timeout: 5))
        XCTAssertEqual(
            signal.count,
            2,
            "Grove Street and Newport"
        )
        XCTAssertTrue(
            signal.firstMatch.label.contains("Crews on site"),
            "Every update shows, label is \(signal.firstMatch.label)"
        )
        XCTAssertTrue(
            signal.firstMatch.label.contains("Dispatch has reported"),
            "label is \(signal.firstMatch.label)"
        )
        shot("31-issues-jsq33")
        // What names no line or station is under every tab.
        let other = app.buttons["otherIssue-sample-notice"]
        reveal(other)
        XCTAssertTrue(other.exists)
        XCTAssertTrue(app.buttons["archivedRow"].exists || app.otherElements["archivedRow"].exists)
        shot("32-issues-other")
        for _ in 0..<3 { app.swipeDown() }

        // A stop's issue opens its sheet.
        signal.firstMatch.tap()
        XCTAssertTrue(app.buttons["muteRow"].waitForExistence(timeout: 5))
        shot("33-issue-from-stop")
        app.buttons["Close"].firstMatch.tap()
        _ = app.buttons["muteRow"].waitForNonExistence(timeout: 3)

        // The next line: its own issue, and the page follows the tab.
        tabs.buttons.element(boundBy: 1).tap()
        XCTAssertTrue(tabs.buttons.element(boundBy: 1).waitForSelected())
        XCTAssertTrue(app.buttons["stopIssue-sample-track"].waitForExistence(timeout: 5))
        shot("34-issues-nwkwtc")
        // A swipe turns the page too, to the Hoboken lines.
        app.swipeLeft()
        XCTAssertTrue(tabs.buttons.element(boundBy: 2).waitForSelected())
        shot("35-issues-hoboken")
        app.terminate()

        // At the largest text size the tabs and the stops still read.
        launch(
            tab: "issues",
            extra: ["-sampleBanners", "YES", "-textSizeOffset", "<integer>\(largestTextOffset)</integer>"]
        )
        XCTAssertTrue(
            app.buttons["stopIssue-sample-signal"].firstMatch.waitForExistence(timeout: 20)
        )
        XCTAssertEqual(app.otherElements["issueTabs"].buttons.count, 3)
        shot("36-issues-large")
    }

    func testClosingAnArchivedIssueGoesBackToTheArchive() {
        launch(tab: "issues", extra: ["-sampleBanners", "YES"])
        let row = app.descendants(matching: .any)["archivedRow"].firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 20))
        reveal(row)
        row.tap()
        let ended = app.buttons["archivedIssue-sample-ended"]
        XCTAssertTrue(ended.waitForExistence(timeout: 5))
        for _ in 0..<6 where !ended.isHittable { app.swipeUp() }
        shot("37-archive")
        ended.tap()
        XCTAssertTrue(app.buttons["muteRow"].waitForExistence(timeout: 5))
        shot("38-archived-issue")
        // The X on top closes only the issue: the archive is still there under it.
        app.buttons["Close"].firstMatch.tap()
        XCTAssertTrue(app.buttons["muteRow"].waitForNonExistence(timeout: 3))
        XCTAssertTrue(
            ended.waitForExistence(timeout: 3),
            "Closing the issue goes back to the archive"
        )
        XCTAssertTrue(ended.isHittable)
        shot("39-back-to-archive")
        // Each X is still its own size and closes its own sheet; then the tab works as before.
        XCTAssertLessThan(app.buttons["Close"].firstMatch.frame.width, 80)
        app.buttons["Close"].firstMatch.tap()
        XCTAssertTrue(ended.waitForNonExistence(timeout: 3))
        XCTAssertLessThan(app.buttons["issuesViewToggle"].frame.width, 80)
        XCTAssertTrue(row.isHittable)
    }

    func testIssuesSwitchToAListAndBack() {
        launch(tab: "issues", extra: ["-sampleBanners", "YES", "-issuesAsList", "NO"])
        let toggle = app.buttons["issuesViewToggle"]
        XCTAssertTrue(toggle.waitForExistence(timeout: 20))
        XCTAssertTrue(
            app.buttons["stopIssue-sample-signal"].firstMatch.waitForExistence(timeout: 5)
        )
        toggle.tap()
        // The same issue once, not at each of its stops.
        let listed = app.buttons.matching(identifier: "listIssue-sample-signal")
        XCTAssertTrue(listed.firstMatch.waitForExistence(timeout: 5))
        XCTAssertEqual(listed.count, 1)
        XCTAssertFalse(app.buttons["stopIssue-sample-signal"].exists)
        shot("40-issues-list")
        listed.firstMatch.tap()
        XCTAssertTrue(app.buttons["muteRow"].waitForExistence(timeout: 5))
        app.buttons["Close"].firstMatch.tap()
        _ = app.buttons["muteRow"].waitForNonExistence(timeout: 3)
        // Other and the archive are still under the list.
        let other = app.buttons["otherIssue-sample-notice"]
        reveal(other)
        XCTAssertTrue(other.exists)
        for _ in 0..<3 { app.swipeDown() }
        // It is remembered across a launch, then put back.
        app.terminate()
        launch(tab: "issues", extra: ["-sampleBanners", "YES"])
        XCTAssertTrue(listed.firstMatch.waitForExistence(timeout: 20))
        toggle.tap()
        XCTAssertTrue(
            app.buttons["stopIssue-sample-signal"].firstMatch.waitForExistence(timeout: 5)
        )
    }

    func testMutingAnIssueKindAsksFirst() {
        launch(tab: "issues", extra: ["-sampleBanners", "YES", "-issuesAsList", "NO"])
        let issue = app.buttons["stopIssue-sample-signal"].firstMatch
        XCTAssertTrue(issue.waitForExistence(timeout: 20))
        shot("15-issues")
        issue.tap()
        let mute = app.buttons["muteRow"]
        XCTAssertTrue(mute.waitForExistence(timeout: 5))
        reveal(mute)
        if mute.label.hasPrefix("Unmute") {
            mute.tap()
            confirmGuideIfShown()
        }
        XCTAssertTrue(mute.label.hasPrefix("Mute"), "label is \(mute.label)")
        mute.tap()
        // Muting is explained before it happens.
        XCTAssertTrue(
            app.buttons["guideConfirm"].waitForExistence(timeout: 5),
            "label is \(mute.label)"
        )
        shot("16-mute-guide")
        app.buttons["guideConfirm"].tap()
        _ = app.buttons["guideConfirm"].waitForNonExistence(timeout: 3)
        XCTAssertTrue(mute.label.hasPrefix("Unmute"))
        // Leave it as it was.
        mute.tap()
        confirmGuideIfShown()
        app.buttons["Close"].firstMatch.tap()
    }
}

private extension XCUIElement {
    func waitForSelected(timeout: TimeInterval = 5) -> Bool {
        let expectation = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "isSelected == true"),
            object: self
        )
        return XCTWaiter().wait(for: [expectation], timeout: timeout) == .completed
    }

    func waitForLabel(prefix: String, timeout: TimeInterval = 5) -> Bool {
        let expectation = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "label BEGINSWITH %@", prefix),
            object: self
        )
        return XCTWaiter().wait(for: [expectation], timeout: timeout) == .completed
    }

    func waitForLabelChange(from old: String, timeout: TimeInterval = 5) -> Bool {
        let expectation = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "label != %@", old),
            object: self
        )
        return XCTWaiter().wait(for: [expectation], timeout: timeout) == .completed
    }
}
