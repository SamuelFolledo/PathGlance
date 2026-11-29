# Tests

> **Code:** `PathGlanceTests/` (unit), `PathGlanceUITests/PathGlanceUITests.swift` (UI)

## Running

```
xcodebuild test -scheme PathGlance -destination 'platform=iOS Simulator,name=iPhone 17 Pro'
```

Add `-only-testing:PathGlanceTests` for the unit tests alone. Unit tests that change stored preferences or the App Group's files (`AppModelTests`, `SharedStoreTests`, `PresetEditTests`, `GuideTests`) sit under the serialized `StoredState` suite and use `StoredState.fresh { }`, which starts from a fresh install's preferences and restores what was there. For coverage add `-enableCodeCoverage YES -resultBundlePath <path>` and read it with `xcrun xccov view --report <path>`; the unit tests run inside the app, so view files show coverage from the app merely launching.

- **Unit tests** run the real importer on a made-up schedule (`Fixture.swift`), so they need no network.
	- Nothing in them reaches the network or the phone's location. `FakeNet` (`SeamTests.swift`) takes the place of `Net.fetch` and answers from a table of addresses; a request nothing answers fails like a dropped connection. `FakeLocationManager` takes the place of Core Location and only records what was asked of it.
	- Tests that write the App Group's files run inside `StoredState.keepingFiles`, which puts `schedule.json`, `issues.json`, `daytypes.json` and the schedule archive back as they were.
- **UI tests** drive the app against PATH's live data, so they need the network and take several minutes.

## Launch arguments

| Argument | Effect |
|---|---|
| `-startTab issues` or `-startTab widget` | Opens on that tab instead of Trains |
| `-skipWelcome YES` | The welcome note does not open with the app. `launch()` in the UI tests always passes it; `testWelcomeShowsUntilSilenced` leaves it out |
| `-silencedGuides "()"` | Starts with no guide silenced |
| `-sampleBanners YES` | Adds made-up issues (two placed on lines, one that names nothing, one ended) so banners, the Issues tab and the archive have something to show. Never saved |
| `-bannerDismissals none` | Starts with no banner put away today |
| `-issuesAsList YES` or `NO` | Starts the Issues tab as a plain list, or as stops |
| `-textSizeOffset "<integer>3</integer>"` | Starts with the app's text that many steps from the phone's size |
| `-widgetLegendHidden NO` | Starts with the legend showing on the Widget tab |
| `-foldedSections "(settings-lines)"` | Starts with exactly those sections folded |

## Screenshots

Set `TEST_RUNNER_SHOT_DIR=/some/folder` to keep a screenshot of each UI test step. They are a ready source for README and doc images.

## Known traps

- **Stale build products.** After adding or moving source files, tests can fail to find new types, or run an old app. Before a test run delete, under `~/Library/Developer/Xcode/DerivedData/PathGlance-*/Build/`: `Products/Debug-iphonesimulator/PathGlance.swiftmodule`, `Products/Debug-iphonesimulator/PathGlanceUITests-Runner.app` and `Intermediates.noindex/PathGlance.build/Debug-iphonesimulator/PathGlanceUITests.build`.
- **The UI tests share what the simulator has saved**, so one test that fails midway can fail another in a later run. On 2026-11-30 five full runs of the same app code ended 21, 22, 22, 22 and 23 of 24, each time on different tests; every failure was in a test, not the app:
	- a section a test needed was folded, or the text size was left three steps up, by an earlier failed run (the Settings tests now start with `-foldedSections` and `-textSizeOffset` set);
	- a tap or a frame was read while the list was still coasting (the scroll helpers now wait for it to stop);
	- a carousel tap or swipe landed while it was settling (retried once);
	- **`testLegendAndShowOptions` assumes the Rectangle widget is on its Default preset.** In the fifth run it found "Packed", left saved when `testWidgetLookIsEditedThenSaved` failed in the fourth. It should put the preset back itself; see [todos](../todos.md).
- A sixth run of the same code, started with nothing changed once the preset was back on Default, passed 24 of 24.
- **A full run takes about half an hour** (24 tests).
- **`testDateJumpAndBackToNow`** has failed and passed on the same code in the past. Since 2026-11-30 it picks a day in the calendar and checks the day bar, so it also depends on the calendar cell's spoken label ("Monday, November 30").
- **Rows behind pinned bars** count as hittable to XCTest. Scroll the row clear first (`revealBelowPreview`, `reveal`) and filter by frame before asking `isHittable`.
- **Leftover state** from an earlier run (a custom preset, folded sections) can move rows. Tests that depend on position reveal the row first.
