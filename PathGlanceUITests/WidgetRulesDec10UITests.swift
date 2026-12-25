import XCTest

/// The owner's Widget tab feedback of 2026-12-10, on the running app: a preview line no
/// longer opens the Trains tab, rows under an option that is off are disabled but still
/// explain themselves, Inline's Packed names both lines, and the presets are in order.
/// Written on 2026-12-10 and not yet run (the owner's instruction).
final class WidgetRulesDec10UITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() {
        continueAfterFailure = false
        app = XCUIApplication()
        // `-forgetChoices`: the Widget tab opens on Rectangle, whatever shape an earlier
        // test left showing (the tap below aims at the Rectangle strip).
        app.launchArguments = ["-startTab", "widget", "-skipWelcome", "YES", "-forgetChoices", "YES", "-sampleWidgetData", "YES",
                               "-resetWidgetLooks", "YES", "-widgetLegendHidden", "YES", "-foldedSections", "()"]
        app.launch()
        XCTAssertTrue(
            app.descendants(matching: .any)["shapePicker"].firstMatch.waitForExistence(timeout: 30)
        )
    }

    private func element(_ id: String) -> XCUIElement { app.descendants(
        matching: .any
    )[id].firstMatch }

    private func pause(
        _ seconds: TimeInterval = 0.8
    ) { _ = app.buttons["no-such-button"].waitForExistence(timeout: seconds) }

    /// Scrolls the settings under the pinned preview until `target` can be tapped.
    private func reveal(_ target: XCUIElement) {
        let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.15, dy: 0.8))
        for _ in 0..<12 where !(target.exists && target.isHittable) {
            start.press(forDuration: 0.05, thenDragTo: start.withOffset(CGVector(dx: 0, dy: -220)))
            pause(0.5)
        }
    }

    func testAPreviewLineDoesNotOpenTheTrainsTab() {
        let preview = element("lockScreenPreview")
        XCTAssertTrue(preview.waitForExistence(timeout: 10))
        // The middle of the chosen card, where its lines are.
        let card = element("preset-default")
        let line = app.coordinate(withNormalizedOffset: .zero).withOffset(
            CGVector(dx: card.frame.midX, dy: card.frame.minY - 30)
        )
        line.tap()
        pause()
        XCTAssertTrue(element("shapePicker").isHittable, "Still on the Widget tab")
        // By the tab bar: the Trains tab's header is in the accessibility tree even while
        // another tab shows (`ContentView.page`, 2026-12-24), so its presence says nothing.
        XCTAssertTrue(app.buttons["tab-widget"].isSelected, "The Trains tab did not open")
        XCTAssertFalse(app.buttons["tab-trains"].isSelected)
    }

    func testRowsUnderAnOffParentAreDisabledButStillExplain() {
        // Default shows clock times, so the rows under Show minutes left are off.
        let units = app.buttons["showsUnits"]
        reveal(units)
        XCTAssertTrue(units.exists)
        let wasOn = units.isSelected
        units.tap()
        pause()
        XCTAssertEqual(
            units.isSelected,
            wasOn,
            "A tap leaves a disabled row as it was"
        )
        XCTAssertFalse(
            app.buttons["saveLook"].exists,
            "Nothing was changed, so there is nothing to save"
        )
        // A press and hold still explains it.
        units.press(forDuration: 1.0)
        XCTAssertTrue(
            app.staticTexts.containing(
                NSPredicate(format: "label CONTAINS 'Says what the numbers count'")
            ).firstMatch.waitForExistence(timeout: 3)
        )
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.1)).tap()
        // Choosing Show minutes left makes them usable.
        let minutes = app.buttons["timesMinutes"]
        reveal(minutes)
        minutes.tap()
        reveal(units)
        units.tap()
        pause()
        XCTAssertNotEqual(
            units.isSelected,
            wasOn,
            "Under the chosen radio the row toggles"
        )
        app.buttons["cancelLook"].tap()
    }

    func testInlinePackedNamesBothLines() {
        element("shapePicker").buttons["Inline widget"].tap()
        let packed = element("preset-inline-packed")
        XCTAssertTrue(packed.waitForExistence(timeout: 10))
        let strip = element("inlinePreview")
        for _ in 0..<10 where !(packed.frame.minX >= 0 && packed.frame.maxX <= app.frame.width) {
            strip.swipeLeft()
            pause(0.4)
        }
        packed.tap()
        pause()
        // The strip is a container with no words of its own; the chosen card's line is
        // the only one VoiceOver reads in it (the others are hidden), so read its texts.
        let label = strip.staticTexts.allElementsBoundByIndex.map(\.label).joined(separator: " ")
        XCTAssertTrue(label.contains("33rd") && label.contains("WTC"), "Both lines: \(label)")
    }

    func testPresetsAreInOrderOnEveryShape() {
        XCTAssertLessThan(
            element("preset-default").frame.minX,
            element("preset-boldtimes").frame.minX,
            "Default, then Bold times"
        )
        element("shapePicker").buttons["Round widget"].tap()
        XCTAssertTrue(element("preset-round-arrival").waitForExistence(timeout: 10))
        XCTAssertLessThan(
            element("preset-round-default").frame.minX,
            element("preset-round-arrival").frame.minX
        )
        element("shapePicker").buttons["Inline widget"].tap()
        XCTAssertTrue(element("preset-inline-arrival").waitForExistence(timeout: 10))
        XCTAssertLessThan(
            element("preset-inline-default").frame.minX,
            element("preset-inline-arrival").frame.minX
        )
    }
}
