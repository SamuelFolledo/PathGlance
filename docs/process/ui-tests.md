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
| `-resetWidgetLooks YES` | Starts every widget shape on its built-in first preset, unedited, whatever an earlier run saved. `testLegendAndShowOptions` passes it |
| `-foldedSections "(settings-lines)"` | Starts with exactly those sections folded |
| `-sampleWidgetData YES` | The Widget tab's previews draw the sample trains (`SampleBoard`) whatever "Live" was left on |
| `-widgetPreviewLive YES` or `NO` | Starts with the "Live" switch on or off |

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

## When a unit run crashes

The unit tests run inside the app in the simulator and change its stored preferences; `StoredState.fresh` puts back what it found when a test ends. If the test process crashes in the middle, nothing is put back: `skipWelcome` stays on and the UI tests that follow see an app with no welcome note. This happened on 2026-11-30, from two threads adding to `FakeNet`'s list of requests at once (it is behind a lock now). If UI tests fail in ways that look like leftover state right after a crashed unit run, delete the app from the simulator or remove `skipWelcome` from its preferences.

## State after the warning sign and the sections pass (2026-12-02, night)

Unit tests: 489 of 489, three runs in a row. UI tests: **only three were run**, each alone and each passed: `testLegendAndShowOptions`, `testNewOptionsAndPreviewChanges`, `testTheLineChoiceWaitsForSave`. The full run is left to the pass that redoes the carousel, the headers and the animations.

- **New unit tests** are in `SignsAndFormatTests.swift`: every preset's fields and what it reads on the sample (`PresetTableTests`), the word list and the minutes (`SeverityTests`), where the sign goes (`SignPlacementTests`), no "~" (`NoTildeTests`), the two steppers and Fill the room, looks saved by older builds (`LookMigrationTests`, `StoredLookMigrationTests`), holidays (`HolidayRuleTests`, `HolidayWidgetTests`), the top row and the legend's entries.
- **`SharedLookTests.threeWidgetsMakeOneSetOfRequests` failed once** in four runs of the unit tests, counting more requests than its own. `Net.fetch` is one global, so a test elsewhere that reaches the network while it runs is counted too. It ran before any test added in this pass. Not looked into further.
- **What changed in the UI tests**, so they still find their rows:
	- The two lines ticks are a stepper, `linesStepper`; "Fill the room" is `fillsRoom`, shown while the stepper is 1. Inline's "Show two lines" tick is the stepper `inlineLines`. `thirdLine`, `onlyFirstLine` and `inlineBothLines` no longer exist.
	- A stepper is pressed with `step(_:up:)` and read with `stepperValue(_:)`: its value is what it reads ("2", "As many as fit").
	- The line choice (`roundLine-…`, `inlineLine-…`) is under `fold-round-show` and `fold-inline-show`; `fold-round-line` and `fold-inline-line` are gone. `testTrainsTowardWaitsForSave` is `testTheLineChoiceWaitsForSave`.
	- The legend's entries are `legend-small` and `legend-big` in place of `legend-short`, `legend-long` and `legend-alert`.
	- `testEveryPresetInItsCard` walks seven Round presets: no `badge`, no `thereby`.
- Changed and **not run**: `testEveryPresetInItsCard` and the test that turns to Three lines and reads `linesStepper` as "3".

## State after the eight presets pass (2026-12-02, evening)

Unit tests: 409 of 409. UI tests: 28 of 28 have passed on the final code, but not in one run. The one full run (37 minutes) ended 23 of 28:

| Failed in the full run | Cause |
|---|---|
| `testInlineTabAndPresetsWithoutTheStation` | **The app**, this pass: the blurred backdrop added under the preset carousel took the tap meant for a card. It no longer takes touches |
| `testNewOptionsAndPreviewChanges` (new) | The same backdrop, and then the test itself: its last step tapped a Round row that came to rest at the very edge of the carousel bar. That step was removed |
| `testSettingsSheetDragsUpAndDownAndRestoresDefaults` | **Not known.** A Settings row was not found after scrolling. Passed when run again with nothing changed in Settings |
| `testLinesPreferredReordersTheTabsAndExplainsHiding` | **Not known**, the same way. Passed when run again |
| `testTrainsTabSwitchesDestinationByTapAndSwipe` | **Not known.** A swipe did not turn the page. Passed when run again |

Those five were run again once: 4 of 5, the new test failing on its last step; with that step removed it passed alone. The other 23 were not run again after the backdrop stopped taking touches.

Two tests are new: `testNewOptionsAndPreviewChanges` (the new rows, and each kind of preview change; record the simulator while it runs to step through the fades) and `testEveryPresetInItsCard` (a screenshot of every preset of every shape on the sample trains; `PRESET_LIVE=1` and `PRESET_TEXT=3` in the environment draw live trains or the largest text).

The Settings pair has now failed in a full run and passed alone on four different days. Nothing here explains it.

## State after the previews and headers pass (2026-12-02, later)

Unit tests: 388 of 388. UI tests: 26 of 26 have passed on the final code, but not in one run. The one full run (32 minutes) ended 23 of 26:

| Failed in the full run | Cause |
|---|---|
| `testSettingsSheetDragsUpAndDownAndRestoresDefaults` | **The app**, this pass: the sheet's header had been made a bar its rows scroll under |
| `testTrainOpensItsStopsAndStepsToTheNext` | The same change |
| `testClosingAnArchivedIssueGoesBackToTheArchive` | The same change |

The change to the sheet's header was taken back (sheets keep a solid header; see [UI](../shared/ui.md#glass-headers)), and those three were run again with the two other Settings tests: 5 of 5. The other 21 were not run again after that; the only code that changed between the two runs is `AppSheet.swift`, put back as it was.

Two tests are new: `testLiveSwitchFontStyleAndTheRoundCircle` and `testClosingAnExplanationLeavesTheSheetOpen`. The second closes an explanation three times, by a tap on the sheet's title, in its margin and on the title again, and the sheet stayed open each time: the possible fault noted below (a tap on the title closing the sheet) was not reproduced.

Since this pass the Widget tab's previews draw sample trains unless "Live" is on, so the Widget tests no longer depend on what PATH is running at the station.

## State after the legend and Time Format pass (2026-12-02)

Unit tests: 364 of 364. UI tests: 24 of 24 have passed on the final code, but not in one run. The full run stopped at its 45-minute limit after 22 tests (19 passed, 3 failed), leaving `testWelcomeShowsUntilSilenced` and `testWidgetLookIsEditedThenSaved` unrun. The three failures were fixed once each and those five were then run together: 5 of 5. A full run now takes longer than 45 minutes; allow an hour.

What the three failures were, all in the tests:

- **`testSettingsSheetDragsUpAndDownAndRestoresDefaults`** (and, on 2026-11-30, `testLinesPreferredReordersTheTabsAndExplainsHiding`): its own scroll helper read a row's position while the list still coasted and pulled down once too often. At the top of the content a pull down lowers the Settings sheet and then closes it, as designed, so the row "was not found" because the sheet was gone: the failure's element dump showed the tab under the sheet. The helper now is `revealInSettings`, which waits for the list to stop between drags and fails with a plain message if the sheet has been closed.
- **`testSettingsShowAboutAndSupport`**: it closed an explanation popover with a tap at the top of the screen. When the popover was already going, the tap landed on the dimmed area above the sheet, which closes the sheet. It now taps in the sheet's own left margin and asserts the sheet is still open. Not established: whether a tap on the sheet's title while a popover is open can also close the sheet. A first attempt that tapped the title failed that assertion once; it was not run again to see why.
- **`testTappingTheTrainsTabAgainClosesItsSheet`**: it read every train row's frame from one list, which went stale when live times redrew the rows. It now looks rows up one at a time and reads only those still there.

## State after the correctness pass (2026-11-30)

Unit tests: 344 of 344. UI tests: no clean full run on the final code. Three full runs were made while fixing:

| Run | UI result | What failed | Cause |
|---|---|---|---|
| 1 | 22 of 24 | `testHeaderGivesWayToTheDateWhenScrolled`, `testSettingsShowAboutAndSupport` | Header: the app (see below). Settings: not known |
| 2 | 20 of 24 | the two above, `testFavoriteStopAddsAColumn`, `testWelcomeShowsUntilSilenced` | Header and favorite stop: the app. Welcome: the tests (a crashed unit run left `skipWelcome` on). Settings: not known |
| 3 (final code) | 22 of 24 | `testSettingsShowAboutAndSupport`, `testLinesPreferredReordersTheTabsAndExplainsHiding` | Not known |

- **The app, fixed:** the station title could be missing at launch because live times replaced the row the list rested on (`TrainListPage`; see [Trains](../app/trains.md#title-from-journal-square)). Both title tests passed in run 3.
- **The tests, fixed:** `FakeNet` was written to from two threads and crashed the unit run, which left `skipWelcome` on in the simulator.
- **Not known:** `testSettingsShowAboutAndSupport` failed in all three full runs at `revealInSettings` ("donate-coffee" not found after sixteen drags) and passed when run with one other test. `testLinesPreferredReordersTheTabsAndExplainsHiding` failed the same way in run 3 and passed in a run of three tests, taking 445 seconds, far longer than usual. Both scroll the Settings sheet by its margin. Whether the sheet scrolls differently now, the app is slower with a real PATH issue open (there was one all evening), or the helper is fragile was not worked out; the pass was stopped here. Nothing in this pass changed the Settings rows.
