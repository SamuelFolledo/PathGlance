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
| `-startTab trains`, `-startTab issues` or `-startTab widget` (or `settings`) | Opens on that tab, whatever tab was left showing (without it the app opens on the tab remembered, Trains at first; `RememberedChoices.startTab`) |
| `-skipWelcome YES` | The welcome note does not open with the app. `launch()` in the UI tests always passes it; `testWelcomeShowsUntilSilenced` leaves it out |
| `-silencedGuides "()"` | Starts with no guide silenced |
| `-sampleBanners YES` | Adds made-up issues (two placed on lines, one that names nothing, one ended) so banners, the Issues tab and the archive have something to show. Never saved |
| `-stagedScene suspended` (or `stopClosed`, `stationClosed`) | **Debug builds only.** A made-up state of PATH (`StagedScene`): Journal Square – 33rd Street suspended with its trains taken out of the live feed, Christopher Street closed, or Journal Square closed. The issue is worded as PATH words its alerts and goes through the same reading as a real one; nothing is saved. With `-widgetPreviewLive YES` the Widget tab's previews show it. `AppModel.showNextStops()` opens the next train's stops for a picture (2026-12-11), and `AppModel.showSettings()` opens Settings over the Widget tab (2026-12-13). |
| `-forgetChoices YES` | Every screen opens on its default tab and segment, whatever was left showing (`RememberedChoices`). The UI tests' `launch` passes it. (2026-12-11) |
| `-bannerDismissals none` | Starts with no banner put away today |
| `-issuesAsList YES` or `NO` | Starts the Issues tab as a plain list, or as stops |
| `-textSizeOffset "<integer>3</integer>"` | Starts with the app's text that many steps from the phone's size |
| `-widgetLegendHidden NO` | Starts with the legend showing on the Widget tab |
| `-resetWidgetLooks YES` | Starts every widget shape on its built-in first preset, unedited, whatever an earlier run saved. `testLegendAndShowOptions` passes it |
| `-foldedSections "(settings-lines)"` | Starts with exactly those sections folded |
| `-sampleWidgetData YES` | The Widget tab's previews draw the sample trains (`SampleBoard`) whatever "Live" was left on |
| `-widgetPreviewLive YES` or `NO` | Starts with the "Live" switch on or off (read as a word since 2026-12-18; until then the argument did nothing, since it arrives as text) |
| `-trainsLook standard` | Starts the train list in that look (`TrainsLook`'s raw value), whatever is stored. `launch()` in the UI tests always passes it, unless called with `keepsLook: true` (the test that the look is remembered) |
| `-motionScale 8` | Debug builds: the previews' changes run that many times slower, so a picture can catch one part way |
| `-demo YES` | **Debug builds only.** Demo mode (`DemoMode`, 2026-12-18): the clock fixed at Wednesday, December 16, 2026, 8:14 AM in New York, the offline sample feed, and Journal Square as the station, stored nowhere. What it shows and how to record it: [Demo](demo.md) |
| `-fixedNow 2026-12-16T08:14:00-05:00` | **Debug builds only.** Every "now" in the app and the widget previews is that moment (ISO 8601; `AppClock`, `FixedClock`), with or without `-demo`. `-clockRuns YES` lets it move on from there |
| `-offlineFeed YES` | **Debug builds only.** The sample schedule, live trains and issues (`DemoFeed`) stand for PATH's: nothing is fetched and nothing is stored |
| `-demoStation hoboken`, `-demoTarget worldTradeCenter` | **Debug builds only.** The station and the line the Trains tab opens on (`Station`'s raw values), for this launch only |
| `-demoFavorites christopherStreet` | **Debug builds only.** The favorite stops for this launch (comma-separated raw values), each a column in the train list; nothing is stored |
| `-demoShape round` | **Debug builds only.** The shape the Widget tab opens on (`rectangle`, `round`, `inline`) |
| `-demoOpen stops` (or `issue`, `suspension`, `settings`, `date`) | **Debug builds only.** Opens that sheet 1.5 s after launch (`DemoOpen`, `AppModel.openDemoSheet`) |
| `-forceLandscape YES` | **Debug builds only.** The app turns on its side (`DemoHooks`), since a simulator cannot be turned from the command line |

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
- **A full run takes about an hour and a half** (39 tests, 87 minutes on 2026-12-04; 34 took 67 minutes that morning; about half an hour when there were 24). The file holds 46 tests on 2026-12-12; no full run has been made since 2026-12-04.
- **`testDateJumpAndBackToNow`** has failed and passed on the same code in the past. Since 2026-11-30 it picks a day in the calendar and checks the day bar, so it also depends on the calendar cell's spoken label ("Monday, November 30").
- **A hidden tab bar accessory was still found** (2026-12-18, fixed 2026-12-20): "Now" (`backToNow`) waited behind the tab bar, transparent, with `accessibilityHidden`, and XCTest reported it as existing and hittable there. Since 2026-12-20 it is taken out of the hierarchy once it has slid out, so `exists` and `waitForNonExistence` say whether it is offered (`nowIsOffered()` also checks that, when it is there, it stands out beside the bar). Wait for it to go rather than reading `exists` at once: it is there for the 0.25 s of its slide out. See [watchlist](../watchlist.md).
- *Fixed 2026-12-24:* **The first drag of a train list can be undone** (seen 2026-12-20, one run in three or four of `testBackToNowComesSixRowsOnAndGoesInsideThat`, on a loaded Mac): the list's scroll view hears its top inset (the header, 212.67 on a Pro Max) only at the first touch, and the list is put back under the header (`keepTop` in the `listAim` log, inset 0 → 212.67), so the drag's rows are lost and "Seven rows on it is offered" fails. Not caused by the test's change; a test that counts rows may need a small first touch before its drags. **Fixed in the app on 2026-12-24, with no touch added to the test:** the header's room was on screen all along; the scroll view only began counting it as its inset at the first touch, and the list took that for a banner coming ([Train rules](../shared/rules-trains.md#the-lists-place-by-distance)). The test then passed three runs in a row.
- **Train rows the eye cannot see are not in the tree** (2026-12-20): rows drawn under the header and the column names, behind the tab bar or beyond the screen are hidden from VoiceOver, so XCTest does not find them either (`ListFrame.heard`). A test that looks for a train finds only those with their middle in the room between the column names and the tab bar; `onlyTheTrainsSeenAreInTheTree` checks that, once the list is at rest. A value read only inside a `ForEach`'s closure does not draw the view again when it changes: two rows stayed in the tree under the column names until `TrainRows` read what is heard in its body (2026-12-20). Once it did, `accessibilityHidden` took them out; on "Now", transparent behind the bar, it never did, so "Now" is taken out of the hierarchy instead. Its search for rows (labels that begin "Depart") also caught the Widget tab's "Departure board" preset card, pinned in that tab's header bar and left in the tree while Trains showed; the app hides it since 2026-12-24 ([Widget](../app/widget.md)).
- **The other tabs are in the tree** (found 2026-12-24): the tabs not showing keep their headers, line tabs, banners and issues in the accessibility tree at their places; `accessibilityHidden` on a page, on its header or on an element outside a scroll view did not take them out in the iOS 27 simulator. On the Widget tab the Issues line tabs lay over the shape tabs, so XCTest called the shape tabs not hittable, until each page was made a container with the one showing on top (2026-12-24). So a search by label or identifier can find a hidden tab's element: look for it inside the tab's own container, or check its frame. **`accessibilityHidden` is not to be trusted to take a view out of the tree**; check its absence in a failing test's tree (the `App UI hierarchy` attachment), and take a view out of the hierarchy where it must be gone ("Now"; the tab bar under the keypad, 2026-12-24).
- **The hour of the run changes what the train list shows** (2026-12-18): late in the evening the night's last trains are within six rows of the next one, so "Now" is not offered there. `testEveryLookWhereADayBegins` and `testBackToNowComesSixRowsOnAndGoesInsideThat` now launch with `-fixedNow` at 8:14 AM today, New York time (`thisMorning()`); `testEveryLookOfTheTrainList` takes the list back with "Now" after a train is opened, since the opened train leads the list.
- **Rows behind pinned bars** count as hittable to XCTest. Scroll the row clear first (`revealBelowPreview`, `reveal`) and filter by frame before asking `isHittable`.
- **Leftover state** from an earlier run (a custom preset, folded sections) can move rows. Tests that depend on position reveal the row first.

## When a unit run crashes

The unit tests run inside the app in the simulator and change its stored preferences; `StoredState.fresh` puts back what it found when a test ends. If the test process crashes in the middle, nothing is put back: `skipWelcome` stays on and the UI tests that follow see an app with no welcome note. This happened on 2026-11-30, from two threads adding to `FakeNet`'s list of requests at once (it is behind a lock now). If UI tests fail in ways that look like leftover state right after a crashed unit run, delete the app from the simulator or remove `skipWelcome` from its preferences.

## State after the Widget tab rules of 2026-12-10 (built 2026-12-12)

No unit test and no UI test was run (the owner's instruction); the app, the widget and both test targets build with no warnings of ours. The previews of every preset on every shape were looked at in the simulator, with sample trains and with Live on.

- **New:** `WidgetRulesDec10UITests`: `testAPreviewLineDoesNotOpenTheTrainsTab`, `testRowsUnderAnOffParentAreDisabledButStillExplain`, `testInlinePackedNamesBothLines`, `testPresetsAreInOrderOnEveryShape`.
- **Changed for the A to Z order:** `testInlineTabAndPresetsWithoutTheStation`, `testDefaultLeadsEveryStripAndDotsChooseAPreset`.
- **For the owner to run**, the six above and `testWidgetLookIsEditedThenSaved`, `testLegendAndShowOptions` (they walk the Widget tab's rows and strips).
- **Unit tests most likely to need a number changed:** `RectangleFitTests.everyPresetNamesThisManyTrainsInTheRoom` (the trains each preset names now that a line is tried 88% size first; its 145-point column was checked against the simulator's previews on a 402-point phone, where Ride time names 3 and Night owl still 1; the 156-point column was not seen) and the new `WidgetRulesDec10Tests`.

## State after the train list was carried by distance (2026-12-05)

Unit tests: 885 of 885 (842 before; 879 after the list, 885 after the two faults below). **No UI test was run** (the owner's instruction; the owner runs them). The UI test code compiles and was not changed: no identifier, label or behaviour it asserts moved. App and widget targets: no warnings in a clean build (Debug, the simulator).

- **For the owner to run**, since each of them touches what changed (how the list is drawn and kept in its place): `testEveryLookOfTheTrainList`, `testTheChosenTrainLeadsTheListWhileItsStopsShow`, `testDateJumpAndBackToNow`, `testHeaderGivesWayToTheDateWhenScrolled`, `testTrainsTabSwitchesDestinationByTapAndSwipe`, `testTrainOpensItsStopsAndStepsToTheNext`, `testFavoriteStopAddsAColumn`, `testIssueBannersPageOpenAndDismiss`, `testTappingTheTrainsTabAgainClosesItsSheet`, `testTrainMenuOpensTheStationListForFavorites`, `testHeadersLetContentShowThrough`, `testLinesPreferredReordersTheTabsAndExplainsHiding`.
- **What was seen instead, and how.** Three ways, with pictures in `/tmp/pathglance-shots/v9` (the same steps on the code before are in `/tmp/pathglance-shots/v9-before`):
	- *The app itself, launched with `-trainsLook <look> -startTab trains -skipWelcome YES`*: `A-launch-<look>-dark` for all seven looks of that day (four since 2026-12-18) and `A-launch-standard-light`, `A-launch-cards-light`. Each list stands at the present when first drawn, the next train right under the column names, as in `F1-` to `F7-` of `v6`.
	- *The whole of the app's screens in a window of their own, driven from a test inside the app* (it sets the model as the buttons do: the look, the line, a jump to a date, back to now; it moves the list's scroll view; a shell loop takes `xcrun simctl io … screenshot`): `B-look-<look>` (a change to each look at the present), `C-line-2-standard`, `C-line-3-standard`, `C-line-2-cards-right-after-the-change` (a look changed and the other line turned to a tenth of a second later: it is in the new look, at the present), `C-line-2-followed-two-hours-on` (the anchor moved while that line was off screen), `D1-two-weeks-ahead`, `D2-ahead-<look>`, `D3-ahead-line-2-compact`, `D4-`, `D5-back-to-now-…`, `S1-` to `S8-` (the list carried 9,000 points on and 20,000 back by the scroll view's own animation, pictured part way and after; its very top with the card's rounded corners; its very end; forty steps of 137 points; back to now).
	- *The real list page under a header, with the mark set from the test* (`E-<look>-marked-train-brought-into-view`, dark for all seven and `light-E-…`): a train thirty rows below the screen is marked and the sheet "closes"; the list scrolls and rests with two rows above the marked one, to the point in every look; a second mark already in view moves nothing.
- **Two small faults were fixed after the list** (each strip's own sheet; "No live trains" lasting as long as its gap): unit tests only. The three new sheets were not seen on screen: they are two paragraphs of text in the sheet the holiday note already used, and nothing in the simulator's data raises those strips. `testIssueBannersPageOpenAndDismiss` is the UI test nearest to them.
- **Not seen at all:** a real finger. A drag, a fling, a sideways swipe between lines and the pull to refresh rest on the unit tests and on the scroll view being moved from code, which is not the same thing: a finger changes the scroll view's phase, and the code that gives up a pending move when a finger takes the list (`TrainRows`, `ListAim.step`) was never run by one. A tap on a row could not be made from inside the app either (accessibility activation answers no), so the mark's path from a tap through the stops sheet to the list is unchanged code that was not exercised: only the list's part of it was. VoiceOver was not tried.
- **Measured this way:** [Trains](../app/trains.md#what-a-change-of-look-costs). The before numbers were taken again with the same two probes on the code before.
- **The probes are not in the repo.** Two test files kept only while measuring: one hosts a list's rows (the method `TrainLookCostTests` keeps), one hosts `ContentView` with a model of its own. Run together they overlap, since tests run side by side: each was run alone.
- **`xcodebuild test` did not exit** three times in about thirty runs: the tests had ended (or the app had gone) and `simctl diagnose` was collecting. Killing it and running again passed each time.
- **The simulator's preferences** `trainsLook` and `skipWelcome` were written for the pictures and deleted again afterwards.

## State after the one-line row, the strip's fade and the saved and pending counts (2026-12-04, night)

Unit tests: 842 of 842 (834 before). **No UI test was run** (the owner's instruction; the owner runs them). The UI test code compiles. App and widget targets: no warnings in a clean build (Debug, the owner's phone as destination).

- **Rewritten and not run:** `testACountCanBeTypedAndIsHeldToItsRange`. It walks the owner's sequence on the Rectangle's trains row (`D1-01-` to `D1-11-`): saved 8; erase, 9, 2, the keypad dismissed, the field reopened, 4, 2, 8, erase, with Cancel and Save checked at each step, over the keypad (`countSave`) and under the page (`saveLook`), and the chosen card's spoken text unchanged until Save. Then Save, Cancel, a tap and a scroll elsewhere, the stepper, a swipe on the strip, and the same rows on Round and Inline.
- **Still true but changed in meaning, not run:** every test that presses a stepper (`step`) and reads it back (`stepperValue`) now reads the pending number; the preview in their pictures (`71-`, `73-`, `99b-`) no longer changes with the stepper.
- **What was seen instead**, driven from inside the app as before (a probe test, not in the repo; pictures in the session's scratch folder, not kept):
	- the two count rows' names on one line on all three shapes, at rest and while typed into, dark and light;
	- the page scrolled 10, 22, 40, 75, 130 and 300 points under each strip, dark and light: nothing readable across the dots or the names;
	- the owner's sequence on the Rectangle's trains row, dark: opened (8, no buttons), erased (empty, none), 9 (reads 8, none), 2 (buttons over the keypad), keypad dismissed (2 in the field, buttons under the page, tab bar back), reopened (2, buttons over the keypad), 4 (buttons), 2 (buttons), 8 (none), erased (none), dismissed empty (the row reads 8, no buttons).
- **Not seen:** a tap on Save or on Cancel. The probe could not press a SwiftUI button from inside the app. That Save hands the pending numbers to the tab and Cancel tells it rests on `LookSaveBarTests` (the bar drawn in a window of its own), `CountEditSessionTests` and `pendingCountsReachTheLooksOnlyWithSave` (the first and the last since removed with the bar). No real touch was made at all, as before.
- **The simulator's preferences** `startTab`, `skipWelcome` and `widgetLegendHidden` were set for the pictures and deleted afterwards.

## State after the number rows, header buttons, presets and Rectangle room pass (2026-12-04, evening)

Unit tests: 834 of 834 (811 before). **No UI test result stands for this pass.** Two UI tests were run once, early, before the owner's instruction to run none; after it none was run, and the owner runs the full set themselves. App and widget targets: no warnings in a clean build (Debug, the owner's phone as destination).

- **The one early run** (the two count tests, on the first version of the new rows): `testACountRowKeepsItsShapeWhateverItsValue` passed; `testACountCanBeTypedAndIsHeldToItsRange` failed where it checks that Cancel and Save are absent when the keypad opens, three times, the third on a version in which the two buttons are not created at all until the number differs. Driven from inside the app the buttons are not there (below). Whether those runs drove a stale app (see "Stale build products") was not found out.
- **Changed and not run:**
	- `testACountRowKeepsItsShapeWhateverItsValue`: the field as high as the stepper and level with it, no note under the trains row on any shape, a note under the lines row, "8" and never "As many as fit" (`99a-` to `99e-`).
	- `testACountCanBeTypedAndIsHeldToItsRange`: rewritten. No bar when the keypad opens, the bar once the number differs and gone again when typed back, the row not moving when the bar comes, zero refused, Cancel the only way back, and a touch elsewhere keeping the number while doing its own job: a tap ticks the row under it and the next tap works at once, a touch that travels scrolls the page without ticking the row it began on, a swipe on the strip moves the strip (`D0-` to `D3d-`).
	- The preset walks and strips, for the two presets that are gone (`round-minutes`, `inline-clock`): `testWidgetLookIsEditedThenSaved`, `testInlineTabAndPresetsWithoutTheStation`, `testEveryPresetInItsCard`, `testDefaultLeadsEveryStripAndDotsChooseAPreset` (the last Round dot is `pageDot-6`, the last Inline one `pageDot-5`), `testEveryPresetOfAShapeHasTheSameRows`, `testWordsSlideInThePreviews`.
- **New and not run:**
	- `testTheHeaderButtonOnEveryTab` (`H1-` to `H3-`): what each tab's top-right button does. A symbol cannot be read by a UI test.
	- `testAPhoneOnARemovedPresetOpensOnDefault` (`M1-`, `M2-`): launched with `-roundPresetID minutes -inlinePresetID clock`.
	- `testEveryRectanglePresetInTheLockScreensRoom` (`R1-` to `R8-`): the card keeps the slot's width, the chosen card's top row is as wide as the room.
- **Not run either:** `testLinesPreferredReordersTheTabsAndExplainsHiding`. `ReorderDrag` and `LinesPreferredRows` were read for why `line-newark` leaves the tree after the drags; nothing was found by reading, and the test was not run to look further.
- **What was seen instead, and how.** The simulator cannot be touched from the command line, so the app was driven from inside: a test in the app's own process made a count's field take the keyboard, handed digits to the field's delegate as the keypad does, turned the shape pages and the Rectangle strip by their scroll views, and a shell loop took `xcrun simctl io … screenshot` at each step. The pictures are in `/tmp/pathglance-shots/v8`: `A-<shape>-<row>-1-at-rest-after-typing`, `-2-keypad-no-bar`, `-3-changed-bar` for both rows on all three shapes, `A-rectangle-trains-2b-typed-9-at-8-no-bar`, `B-header-button-<tab>`, `D-round-strip-after-the-move`, `D-inline-strip-after-the-move`, `E-rectangle-presets-<n>-<n+1>` for all sixteen. The probe test is not in the repo.
	- **Seen this way:** the border and the field's height, no note under the trains row, a plain 8, no bar when the keypad opens, 9 over 8 back to 8 with no bar, the bar once the number differs, the row not moving when the bar comes, the number kept when the field gives up the keyboard, the gear and the shared symbol, both strips on Default after the move, every Rectangle preset inside its card.
	- **Not seen at all:** any real touch. That a tap, a scroll and a strip swipe each work on the first touch while the keypad closes rests on the code and on `OutsideTouchTests`, not on a finger. In the Round and Inline pictures the shape tabs still underline Rectangle: the pages were turned without the tab bar being told, an artefact of the probe.
	- **Measured this way:** the main thread's longest silence while the keypad comes and goes (about 200 ms closing before, 0 to 50 after), and what a change of look costs ([Trains](../app/trains.md#what-a-change-of-look-costs)).
- **The simulator's preferences** were set for the pictures with `xcrun simctl spawn … defaults write` (`startTab`, `skipWelcome`, `widgetLegendHidden`, `roundPresetID`, `inlinePresetID`) and deleted again afterwards. Left set, `startTab` and `widgetLegendHidden` fail two unit tests in `AppModelTests`: they are read through the tests' fresh start.
- **`xcodebuild test` did not exit** after one of about fifteen unit runs, with every test passed.

## State after the coverage pass (2026-12-04, afternoon)

Unit tests: 811 of 811 (642 before). UI tests: one full run of 39, the four failures once more, then the one that failed again alone. App and widget targets: no warnings in a clean build (Debug, generic iOS device). No UI test was added: every flow whose view was rewired already had one. What moved and why is in [Where logic lives](testing.md).

- **The full run: 35 of 39 passed** (101 minutes). It was the first run on code whose views hand their decisions to plain types.
- **The rerun of the four: 3 of 4.** Nothing was changed between the two.
	- `testInlineTabAndPresetsWithoutTheStation` (a tap on `inlineTimesMinutes` did not select it) and `testLiveSwitchFontStyleAndTheRoundCircle` (a tap on `roundShowsCircle` did not untick it): **not known.** Both are a tap on a settings row that did nothing, as on 2026-12-03 on two other tests. Both passed in the rerun.
	- `testSettingsSheetDragsUpAndDownAndRestoresDefaults`: **not known**, as on six earlier days (`mutedIssues` not found after scrolling). Passed in the rerun.
	- `testLinesPreferredReordersTheTabsAndExplainsHiding`: failed in the full run and in the rerun the same way, then **passed alone** with nothing changed. The two lines had been dragged and put back; then `line-newark` was looked for through sixteen drags of the sheet and was never in the tree, though the sheet's title was. It has failed this way in full runs before (2026-11-30, 2026-12-02). The cause is not known; it is not ruled out that the pass made it likelier, since the sheet's drag (`SheetDragTracker`) and the rows' reordering (`ReorderDrag`) are among the code that moved.
- **After those: 39 of 39 have passed on the final code, but not in one run.**
- **The pictures** (`/tmp/pathglance-shots/v7`) were compared with the morning's (`v6`) name by name: every picture has the same size, and the pairs that differed most were looked at side by side (the Widget tab's Line Format rows, the Trains list in two looks, the Settings sheet, the archive, a train's stops, an issue's sheet, the station list, the calendar, the Round tab). Nothing shifted, clipped, off-colour or ghosted; what differed was the time of day, PATH's own issues and how far a page had been scrolled.
- **`xcodebuild test` did not exit** after three of about twenty-five unit runs, each time after every test had passed. It was killed; no result bundle is written then, so a coverage run has to be made again.

## State after the typed count, strips, marked train and looks pass (2026-12-04, later)

Unit tests: 642 of 642. UI tests: one full run of 39, then the three failures once more, then single tests run to find out why two still failed. App and widget targets: no warnings in a clean build (Debug, generic iOS device).

- **The full run: 36 of 39 passed** (87 minutes; five tests are new).
- **The rerun of the three: 1 of 3.**
	- `testWelcomeShowsUntilSilenced`: **the simulator's state.** `skipWelcome` was stored as true in the app's preferences, as a unit run that ends in the middle of `StoredState.fresh` leaves it (see "When a unit run crashes"); which run left it is not known, and a unit run made afterwards did not leave it. Removed from the simulator's preferences; the test then passed.
	- `testEveryPresetInItsCard`: failed in the full run and again in the rerun, at the same card (`preset-commuter`, whole on screen and "not hittable"), then once more at a Round card after a change to the tests that did not help. **Passed once, alone, after the app change below.** Seen in the element tree: the Trains tab's rows, on a page that is not showing, were in the accessibility tree at their places on screen, under the Widget tab's cards. `accessibilityHidden` on the tab's page (`ContentView.page`) does not reach them; the build before this pass has the same. The rows' page now says it itself (`TrainListPage`), and they are gone from the tree while another tab shows. That this was the cause is likely, not proven: one passing run.
	- `testSettingsSheetDragsUpAndDownAndRestoresDefaults`: in the full run, **not known**, as on five earlier days (`mutedIssues` not found after scrolling). In the rerun and twice more it failed at once for another reason, **the test's own leftover**: it makes the text three steps larger, the failed run never put it back, and with the larger text the helper's drags closed the sheet. The same test on the commit before this pass passed alone in that state, slowly. With `textSizeOffset` removed from the simulator's preferences it passed alone here (290 seconds). It now launches with `-textSizeOffset` 0.
- **After those: 39 of 39 have passed on the final code, but not in one run.** The three that failed in the full run each passed alone afterwards, two of them after a change (the accessibility change in the app; the launch argument in the test).
- **`xcodebuild` did not exit once** after a run of two tests with one failure; it was killed by hand eight minutes later. Not seen again.
- **New in the UI tests:**
	- `testDefaultLeadsEveryStripAndDotsChooseAPreset` (`C1-` to `C3-`): Default first on Round and Inline, the Inline outline and the strip's height, dots that choose a preset, a tap just under a dot.
	- `testACountCanBeTypedAndIsHeldToItsRange` (`D1-` to `D3-`): the field on every shape with the keypad and the bar up, letters left out, the most, zero, an empty field, Cancel three ways, the row clear of the strip and the bar. It takes five minutes: every `typeText` waits for the app.
	- `testTheChosenTrainLeadsTheListWhileItsStopsShow` (`E1-` to `E3-`; rewritten 2026-12-11 and not yet run) and `testBackToNowComesSixRowsOnAndGoesInsideThat` (`H1-`, `H2-`; new 2026-12-11; first run 2026-12-18, fixed and passed twice).
	- `testEveryLookOfTheTrainList` (`F0-`, `F1-` to `F7-`: rest, a train marked, scrolled, in dark; rest and scrolled in light) and `testEveryLookWhereADayBegins` (`G1-` to `G7-`). The first takes eleven minutes. It sets the simulator to light and back to dark (`XCUIDevice.shared.appearance`); if it stops half way the simulator stays light.
	- `launch()` passes `-trainsLook standard`, so a test that stops half way through the looks does not leave the others a list in another look.
	- `swipeStrip` closes the strip's own explanation if a swipe opened it (`closeStripExplanationIfOpen`). It was added on a guess that turned out wrong for the failure above, and never fired; it is harmless and stays.
- **A count's field** is `app.textFields["<row id>-field"]`; the bar over the keypad is `countCancel` and `countSave`. A dot under a strip is `pageDot-<index>` inside the strip (`lockScreenPreview`, `roundPreview`, `inlinePreview`).
- **A row of the train list on another page of the pager** matches `label BEGINSWITH 'Depart'` too, at an x off the screen: filter by frame before using one.
- **A live train's row changes its time** with each look at PATH's feed: a test that opens a row and finds it again by its label can miss it.

## State after the words slide and same settings pass (2026-12-04)

Unit tests: 598 of 598. UI tests: one full run, then the two failures once more. App and widget targets: no warnings in a clean build.

- **The full run: 32 of 34 passed** (67 minutes), the first full run since 2026-12-03 and the first on the "same settings on every preset" code.
- **The rerun: 2 of 2.**
	- `testEveryPresetOfAShapeHasTheSameRows` (new): **the test**. It read the lines stepper expecting My line, after a walk that ends on Night owl. It now chooses My line first.
	- `testSettingsSheetDragsUpAndDownAndRestoresDefaults`: **not known**, as on four earlier days: a Settings row (`mutedIssues`) was not found in the full run, and the test passed alone with nothing changed.
- **New in the UI tests:**
	- `testEveryPresetOfAShapeHasTheSameRows` walks presets of each shape, checks every row is there, and keeps pictures of each Line Format (`A1-` to `A3-`).
	- `testWordsSlideInThePreviews` runs the previews eight times slower (`-motionScale 8`) and keeps five pictures of each change, half a second apart (`B1-` Rectangle, `B2-` Inline), and one of the Round strip (`B4-`). **It sleeps between pictures instead of asking the app anything**: any query waits for the app's animations to end, so a picture taken after one shows the change finished.
	- Rows that used to slide away now stay, so the tests that waited for a row to go (`waitForNonExistence`) check that it is still there and what is selected (`waitForSelected`).
- **New unit tests:** `LinePartsTests` and `LinePartsFitTests` (the parts spell each line exactly, keep their identity through a change and a change of fit, and take the room of the one text), `StationAndLineIssueTests` (every station and line case on all three shapes), `SameSettingsTests` (ranges, priorities, notes and older looks).

## State after the preset strip and headers pass (2026-12-03)

Unit tests: 506 of 506. UI tests: one full run, then the failures once more.

- **The full run: 23 of 30 passed** (61 minutes). All seven failures had one cause, in the app: the legend's hold was first mended by watching for the finger landing (`updating` on the long press), and that stopped every drag that began on a view with an explanation. Sheets would not rise, and the strip would not scroll. It was replaced by a short wait (see [UI](../shared/ui.md)) before the rerun.
- **The rerun: 11 of 13** (the seven, plus six the later changes touched). Passed: `testLiveSwitchFontStyleAndTheRoundCircle`, `testNewOptionsAndPreviewChanges`, `testSettingsOpensAgainAfterAGuide`, `testSettingsSheetDragsUpAndDownAndRestoresDefaults`, `testWelcomeShowsUntilSilenced`, `testEveryPresetInItsCard`, `testInlineTabAndPresetsWithoutTheStation`, `testHeadersLetContentShowThrough`, `testLegendEntriesExplainThemselves`, `testIssuesAreLaidOutByLineAndStop`, `testIssueBannersPageOpenAndDismiss`.
- **Still failing, not rerun again:**
	- `testLegendAndShowOptions`, at the second tap on `showsUnits` (the "short" style never appeared).
	- `testWidgetLookIsEditedThenSaved`, at the tap on `roundFontSource-same` (Round's own fonts stayed).
	- Both are a tap on a settings row that did nothing. The same taps work when made alone, at once or after a pause (tried by hand in a scratch test). **The cause is not known.** The likeliest is the row's place: the strip is shorter than the carousel was, so rows rest elsewhere, and `roundFontSource-same` is tapped without being revealed first, where it can lie under the pinned strip. Not proven.
- `testHeadersLetContentShowThrough` was run again alone after the last change to the header (the Issues tab's rows were passing under it sharp) and passed.
- **New in the UI tests:**
	- `choosePreset(_:)` swipes a strip until the card is whole on screen, then taps it; `swipeStrip(_:forward:)` is one swipe. Several cards show at once and the rest are off screen, where a tap cannot land. **A finger must go down on the strip itself**: its frame comes from `lockScreenPreview`, `roundPreview` or `inlinePreview`. A card's own frame is no guide to where it is drawn (the name under an unchosen card reports the whole card's width).
	- `testHeadersLetContentShowThrough` scrolls each tab and keeps the pictures (`90-` to `95-`); `testLegendEntriesExplainThemselves` holds a legend entry, the legend and a row (`96-` to `98-`).
	- `testWidgetLookIsEditedThenSaved` checks that two Rectangle cards are whole on screen and the third only peeks in, and that swiping the chosen card off the screen hands the choice to the leftmost whole card.
- **The preset walks are slow**: `testEveryPresetInItsCard` took over seven minutes and the Inline walk over six, most of it XCTest reading a screen that now holds every card of a strip at once.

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

## The twenty-third round (2026-12-13): what was seen, and how

No UI test was run (the owner's rule). The same kind of probe, driving the app from inside a unit test (not in the repo); pictures in `/tmp/pathglance-shots/v23`, not kept.

- `A-<portrait|left|right>-1…5`: the tab bar's accessories: "Now" hidden at the next train, shown away from it (risen on a 402-point phone upright, in the bar's row on its side), with Cancel and Save, a train's stops open (both accessories hidden), after "Now" (asked from code, not tapped).
- `W-log.txt`: how wide iOS makes a system sheet, upright and on its side both ways.

**UI tests to run:** `testBackToNowComesSixRowsOnAndGoesInsideThat`, `testEveryLookOfTheTrainList`, `testDateJumpAndBackToNow`, the new `testTheTabBarsAccessoriesHideUnderASheet`, `testStationButtonChangesTheStation`, `testLandscapeKeepsTheList`.

## The eleventh round (2026-12-11): what was seen, and how

No UI test was run (the owner's instruction). The app was driven from inside by a probe test that is not in the repo (it hosts `ContentView` with a model of its own, changes the model, turns pages by their scroll views and makes a count's field take the keyboard), while a shell loop took `xcrun simctl io … screenshot`. Pictures are in `/tmp/pathglance-shots/v11`, not kept:

- `A-<dark|light>-…`: the preset drafts, step by step (Round's Default edited, Clock time viewed with Default marked "Unsaved", back, Save; the Rectangle's Default edited, Packed viewed, Cancel twice; a count typed with the pair over the keypad).
- `B-…`: a relaunch opening on the Widget tab's Round page, Issues on Hoboken, Trains on World Trade Center.
- `C-…`: the new header fade and the fade behind the tab bar on each tab, dark and light; Timeline and Cards; the Widget tab with the keypad up. The Trains "scrolled" pictures did not move (the list is carried by distance and ignored the probe's offset); at rest that list already has rows under the header.
- `G-<scene>-…`: each staged scene on Trains (banner, stops, the issue's sheet), on Issues (by stop, as a list, the sheet) and in the three widget previews.
- **Not seen:** any real touch, a tap on Save or Cancel, a real relaunch, a real lock screen.

**UI tests to run:** `testPresetDraftsStayWithTheirPresetUntilSaved` and `testTheAppOpensWhereItWasLeft` (new); `testACountCanBeTypedAndIsHeldToItsRange` (the preview now follows a typed count); `testWidgetLookIsEditedThenSaved`, `testInlineTabAndPresetsWithoutTheStation`, `testTheLineChoiceWaitsForSave`, `testDefaultLeadsEveryStripAndDotsChooseAPreset`, `testNewOptionsAndPreviewChanges`, `testLiveSwitchFontStyleAndTheRoundCircle`, `testWordsSlideInThePreviews`, `testLegendAndShowOptions` (Save and Cancel now belong to the preset viewed on the page showing); `testHeadersLetContentShowThrough`, `testHeaderGivesWayToTheDateWhenScrolled`, `testSwipingThePresetStripDoesNotMoveTheSettings`, `testIssuesAreLaidOutByLineAndStop`, `testEveryPresetInItsCard`, `testEveryRectanglePresetInTheLockScreensRoom` (the fade, the padding under the headers, the rooms).

## The twelfth round (2026-12-11): what was seen, and how

No UI test was run. The same probe (not in the repo) drove the app from inside; pictures in `/tmp/pathglance-shots/v12`, not kept.

- `G-suspended-*`: the tab reading "Suspended", the same banner on the tab and in the stops sheet, the three widget previews. `G-closed-stop-*`, `G-closed-own-station-*`: the red banner with the filled sign, the red disc on Issues, the Round presets with the sign beside "JSQ" (`-7-widget-round`, `-round-last-presets`).
- `D-<dark|light>-trains-<look>-at-rest`, `-moving`, `-scrolled-at-rest` for Default, Timeline and Cards: the list carried from code three hours on (`AppModel.jump`), caught on the way and at rest there. `D-*-issues-scrolled-110`, `-230`, `D-*-widget-scrolled`: those pages moved by their scroll views.
- **Not seen:** a finger scrolling; the cover coming and going in motion (a still cannot show it); the debug card in Settings (the probe cannot open the sheet).
- `xcodebuild` did not exit after a passing unit-test run, twice in rounds 11 and 12; killed by hand, and the next run then failed once on a locked build database until the leftover process was gone.

**UI tests to run:** `testASuspendedLineSaysSoOnItsTabAndInBothBanners` (new, uses `-stagedScene suspended`); `testIssueBannersPageOpenAndDismiss`, `testTrainOpensItsStopsAndStepsToTheNext`, `testIssuesAreLaidOutByLineAndStop`, `testIssuesSwitchToAListAndBack` (banner and issue colours, one list for the tab and the stops sheet); `testHeadersLetContentShowThrough`, `testHeaderGivesWayToTheDateWhenScrolled`, `testBackToNowComesSixRowsOnAndGoesInsideThat`, `testEveryLookOfTheTrainList`, `testTheChosenTrainLeadsTheListWhileItsStopsShow` (the header's cover at rest); `testEveryPresetInItsCard`, `testLiveSwitchFontStyleAndTheRoundCircle` (the Round sign and number size); `testSettingsSheetDragsUpAndDownAndRestoresDefaults`, `testSettingsShowAboutAndSupport` (a debug card above About).

## The thirteenth round (2026-12-11): what was seen, and how

No UI test was run. The same probe (not in the repo); pictures in `/tmp/pathglance-shots/v13`, not kept.

- `B-<dark|light>-…`: every tab at rest and scrolled with the header as glass again (Trains in Default, Timeline and Cards, carried from code; Issues and Widget moved by their scroll views).
- `E-<dark|light>-1…6`: the pinned footer: Cancel and Save on Trains after a station was picked with location on, gone on another tab and after Save; the Widget tab's pair above the tab bar and over the keypad.
- Part A rests on unit tests with PATH's three alerts word for word (`DirectionWordsTests`) and on a re-reading of the 73 real alerts stored on the simulator; no picture was taken of it.
- **Not seen:** a tap on any footer button; the footer sliding; a real lock screen.
- The test scripts now end `xcodebuild` themselves once the verdict is in the log: it did not exit after a passing run three times in rounds 11 to 13.

**UI tests to run:** `testStationButtonChangesTheStation` (with location on it now walks Cancel and Save), `testStationButtonBringsTheTrainsTabForward`, `testTrainMenuOpensTheStationListForFavorites`; every Widget test that taps `saveLook`, `cancelLook`, `countSave` or `countCancel`, since the bar is now the shared footer: `testWidgetLookIsEditedThenSaved`, `testACountCanBeTypedAndIsHeldToItsRange`, `testPresetDraftsStayWithTheirPresetUntilSaved`, `testInlineTabAndPresetsWithoutTheStation`, `testTheLineChoiceWaitsForSave`, `testNewOptionsAndPreviewChanges`, `testDefaultLeadsEveryStripAndDotsChooseAPreset`, `testLegendAndShowOptions`, `testWordsSlideInThePreviews`, `testLiveSwitchFontStyleAndTheRoundCircle`; `testIssueBannersPageOpenAndDismiss`, `testIssuesAreLaidOutByLineAndStop`, `testMutingAnIssueKindAsksFirst` (placement, the down-the-line rule, the mute guide); `testHeadersLetContentShowThrough`, `testHeaderGivesWayToTheDateWhenScrolled` (the header is glass at rest again).


## The fourteenth round (2026-12-11): what was seen, and how

No UI test was run. The same probe (not in the repo); pictures in `/tmp/pathglance-shots/v14`, not kept.

- `H-<dark|light>-trains-<standard|timeline>-<at-rest|moving|scrolled-at-rest>`, `H-…-issues-scrolled-110|230`, `H-…-widget-scrolled`: the header with the lighter glass (blur 0.5, tint 0.2 to 0.5) and nothing behind the tab bar.
- **Not seen:** a real finger's scroll; the phone itself, where the owner judged the header too solid.
- Why `xcodebuild test` did not exit after a passing run (rounds 11 to 13): it was collecting simulator diagnostics (`simctl diagnose`, up to ten minutes). `-collect-test-diagnostics never` ends the run at once.

**UI tests to run:** `testHeadersLetContentShowThrough`, `testHeaderGivesWayToTheDateWhenScrolled`, `testEveryLookOfTheTrainList`, `testIssuesAreLaidOutByLineAndStop`, `testSwipingThePresetStripDoesNotMoveTheSettings`.

## The sixteenth round (2026-12-11): what was seen, and how

No UI test was run. The same probe; pictures in `/tmp/pathglance-shots/v16`, not kept.

- `A-1…5`: Back to now and the footer upright (both, no footer, four frames on the way, after the pick) and with the phone on its side (`requestGeometryUpdate`): side by side, no lift.
- `B-1`, `B-2`: the Settings sheet hosted alone, the header blur's card at 35% and 60%; `B-3-trains-moving-blur-15|35|70`.
- `C-1`: `-stagedScene stationClosed`, every row greyed.
- **Not seen:** the slider dragged; the Settings sheet opened by its button; Restore defaults tapped (unit-tested).

**UI tests to run:** `testStationButtonChangesTheStation`, `testEveryLookOfTheTrainList` (Back to now), every test that opens Settings (a new card, `settings-header-blur`, `headerBlurSlider`; the debug card `settings-debug-glass` is gone): `testSettingsSheetDragsUpAndDownAndRestoresDefaults`, `testSettingsShowAboutAndSupport`, `testSettingsOpensAgainAfterAGuide`; `testASuspendedLineSaysSoOnItsTabAndInBothBanners`, `testIssuesAreLaidOutByLineAndStop`.

## The fifteenth round (2026-12-11): what was seen, and how

No UI test was run (the owner: not until the look is final). The same probe (not in the repo); pictures in `/tmp/pathglance-shots/v15`, not kept.

- `K-*` and `K-census.txt`: the station changed six ways while standing on a destination that is not the first tab, on purpose inside an animation; the probe counts the header fades and lists on screen on the way and at rest (two before the fix, one after) and compares the pager's page with the tab underlined.
- `B-<dark|light>-1…3`: Back to now without a footer, above Cancel and Save, and back down after Cancel.
- `C-<dark|light>-<current|sharper>-trains-moving|issues-scrolled`: the two header blurs.
- `G-<suspended|closed-stop|closed-own-station>-1…7`: `-stagedScene` on the Trains tab, a train's stops, the issue's sheet, the Issues tab by stop, the Rectangle preview, and Trains from 33rd Street with Journal Square closed.
- `F-<dark|light>-strip-*`: the Widget strip with the long ramp, at rest and scrolled 260 and 305.
- **Not seen:** any touch; the station menu itself; the footer or the button sliding; a real closure or suspension; a real lock screen.

**UI tests to run:** `testStationButtonChangesTheStation`, `testStationButtonBringsTheTrainsTabForward` (a station change, and a draft that is now let go on another tab), `testHeadersLetContentShowThrough`, `testSwipingThePresetStripDoesNotMoveTheSettings` (the strip's fade), `testTrainOpensItsStopsAndStepsToTheNext` (the stops rows were rebuilt), `testIssuesAreLaidOutByLineAndStop`, and every test launched with `-stagedScene` (the tab's word is now "Closed" for a closed station; a suspension's card is under "Whole line").
