# Where logic lives and how it is tested

> **Code:** `PathGlanceTests/` (unit tests) · `scripts/coverage.py` (the coverage tables) · running the tests and the UI tests' traps: [UI tests](ui-tests.md)

## Summary

- **A file either draws or decides, never both.** A view file holds views and nothing that could be wrong on its own. Anything that counts, picks, orders, words or measures is a plain type in a file of its own, and that file has unit tests. (decided 2026-12-04)
- **`scripts/check_docs.py` checks the docs against the code** (2026-12-12): it takes every backticked name and path in `docs/`, the README and each `CLAUDE.md` and reports the ones no source has (a renamed type, a removed test, a moved file). Run it after a rename and before a docs change is called done; it exits 1 when a name is gone. It cannot tell whether a sentence is still true. A line that says a thing is gone ("no longer", "replaced", "removed", "until 2026…") is history and is skipped; `--all` includes `docs/decisions/`.
- **The floor is 85% line coverage** for every logic file and for the logic files together. **Three files are held to 100%** (`HIGHER_FLOORS` in `scripts/coverage.py`; the owner, 2026-12-11): `Shared/IssueEffect.swift`, `Shared/IssueMatch.swift` and `Shared/ClosureDates.swift`, which read PATH's free text for every screen and widget. Add a file there by name to hold it higher. View files have no floor: a unit test cannot see a drawing, and the UI tests cover them.
- **`scripts/coverage.py` checks both**: it sorts every source file into logic or view by what the file declares, prints the tables, and exits 1 under the floor.

## The pattern

A view asks a question and draws the answer. The question is a call to a plain type: an `enum` of static functions, a `struct` of values, or an extension of a model type. It takes plain values and returns plain values, so a test can call it with made-up inputs and no screen.

```swift
// TrainListPage.swift, a view file: it only asks and draws.
let fit = ColumnFit(columns: list.columns, hidesTarget: model.hiddenColumns.contains(target),
                    width: proxy.size.width, look: look, columnWidth: columnWidth)

// TrainColumns.swift, a logic file: the arithmetic, with no view in sight.
struct ColumnFit: Equatable { let visible: [Station]; let skipped: Int; … }

// TrainsTabTests.swift: the rule, pinned with plain numbers.
#expect(fit(columns, width: 402).shown == [.newport, .christopherStreet, .thirtyThirdStreet])
```

### What counts as logic

Move it out of the view when a test could prove it wrong with inputs and an expected output:

- arithmetic beyond a fixed padding (what fits, an offset, a clamp, an index);
- a decision with more than one condition (which thing shows, where a sheet comes to rest, which banner is next);
- words made from values (a label, a VoiceOver sentence, a guide's points, an email's lines);
- dates, sorting, grouping, filtering;
- a state machine (a drag, a typed count).

Leave it in the view when it is only drawing: fonts, colors, paddings, `if flag { A } else { B }`, a one-line call into the model, a tone turned into a color. A plain value a view takes as its input and that has no branch in it (`UnderlineTab`, `PopoverAccessory`, `ListWindowBox`) may sit with its view.

### Where the file goes

| The logic belongs to… | Its file goes… | Examples |
|---|---|---|
| a shared component | beside the component, in `DesignSystem/UI/<Component>/` | `CountEntry.swift` beside `CountRow.swift`, `SheetMetrics.swift` beside `AppSheet.swift`, `TagFlowMath.swift`, `PageDotMetrics.swift`, `StripMetrics.swift`, `RowRules.swift`, `StationChoice.swift`, `Guide.swift` beside `GuideView.swift` |
| one tab | beside the tab's views, in `Features/<Tab>/` | `TrainsBoard.swift`, `TrainBanners.swift`, `TrainColumns.swift`, `TrainListPlace.swift`, `TrainStops.swift`, `TrainRowContext.swift`, `DateJump.swift`; `IssueWords.swift`; `WidgetWords.swift`, `SettingsText.swift`, `PreviewFeed.swift`, `ReorderDrag.swift`, `DayTypeText.swift` |
| the app's data, used by more than one tab | `PathGlance/Data/` | `TrainList.swift`, `TrainChoice.swift`, `IssueBoard.swift`, `PathFormat.swift`, `PresetBook.swift` |
| the app and the widgets | `Shared/` | `Board.swift`, `WidgetPlanner.swift`, `RoundWidget.swift` (the look and the face), with the views they are drawn by in files of their own (`RoundWidgetView.swift`, `InlineWidgetView.swift`, `BoardWidgetView.swift`, `LinePartsViews.swift`) |

### The widget extension

`PathGlanceWidget/PathGlanceWidget.swift` is the only file no unit test loads: the tests run inside the app, and the extension is another program. So it decides nothing. What its three timelines have in common is in `Shared/WidgetPlanner.swift` (`WidgetTimeline.frames`, `shownAt`, `fetchedAt`, `retryDate`), with `RoundLook.stale`, `InlineLook.stale`, `AppLink.line(board:following:)` and `BoardHeader.spoken`; the extension wraps those answers in its entry types and hands them to WidgetKit. `Shared/` is built into both targets, and its coverage is counted once, from the app's copy.

### Naming and shape

- An `enum` with static functions when there is no state (`TrainsBoard`, `SettingsText`, `ReorderDrag`); a `struct` when the answer is several values worked out together (`ColumnFit`, `SheetMetrics`, `TrainStepper`); an extension when it is a question about a model type (`TrainList.move`, `Issue.rail`, `TrainTime.hasLeft`).
- A function that needs the time takes `now`. One that needs the screen takes its width. One that needs the model takes the values it reads, not the model.
- A decision that ends in a side effect returns what to do as a value and leaves the doing to the view (`SettingsText.locationStep` returns `.request`, `.requestAlways`, `.openSettings` or `.nothing`; the sheet does it).
- Colors stay out of the tested type where a tone will do (`TrainsBoard.WaitTone`), so the test does not compare colors.

### No exception

Until 2026-12-11 `DesignSystem/UI/Header/HeaderFade.swift` held `HeaderFadeStyle` with its views, left as it was because the owner had approved its look on the phone. When the owner asked for a new shape the style moved to `HeaderFadeStyle.swift` beside it, a logic file like any other; `HeaderFade.swift` only draws.

## Tests

- **Swift Testing** (`@Suite`, `@Test`, `#expect`), one file per area, named for what it covers (`TrainsTabTests.swift`, `IssueWordsTests.swift`, `DesignSystemRulesTests.swift`, `WidgetAndSettingsWordsTests.swift`, `PreviewAndMenuTests.swift`).
- **A test's name is the rule in words** (`aFlickGoesOneStepDownOrAllTheWayUp`), and a surprising expectation carries its reason as the `#expect` comment.
- **Tables where one rule has many cases**: `@Test(arguments:)` with the inputs and the expected value side by side. Give the table its type (`as [(Int, CGFloat, Int)]`) or the compiler gives up.
- **Assert what it does, not that it ran.** No test exists only to touch a line.
- **No duplicates.** Before adding a test, search for the function's name in `PathGlanceTests/`. One rule is asserted in one place.
- **Stored state**: a test that writes preferences or the App Group's files goes under `StoredState` and uses `StoredState.fresh` or `keepingFiles` ([UI tests](ui-tests.md)).
- **`#expect` compares a `CGFloat` with an `Int` sum as unequal** (`x == 34 + 32` fails where `x == 66` passes): write the number.
- **A date with its time has a narrow space before "PM"** (`PathFormat.dayTime`); compare after replacing `\u{202F}`, as `IssueWordsTests` does.

## Coverage

```
xcodebuild test -project PathGlance.xcodeproj -scheme PathGlance -destination '<simulator>' \
    -only-testing:PathGlanceTests -enableCodeCoverage YES -resultBundlePath /tmp/pg.xcresult
scripts/coverage.py /tmp/pg.xcresult
```

- **A view file** declares something that draws: a `View`, `ViewModifier`, `Layout`, `GeometryEffect`, `UIView`, `UIViewRepresentable`, `App` or `Widget`, or an extension of `View`. **Every other file is logic.** Adding a view to a logic file turns the whole file into a view file in the table, which is how a slip shows.
- `--json out.json` keeps the numbers; `--before out.json` prints them beside the next run's.
- The unit tests run inside the app, so a view file shows whatever the app drew while launching. That number says little; it is printed, not judged.
- The widget extension's file is listed apart, at 0%: nothing loads it.

### Where it stands (2026-12-04)

811 unit tests (642 before the pass). Line coverage, from `scripts/coverage.py`:

| | Before the pass | After |
|---|---|---|
| Logic files | 96.5% of 4,342 lines | 97.5% of 6,583 lines |
| View files | 59.5% of 14,084 lines | 57.0% of 12,251 lines |
| App and Shared, every file | 68.2% | 71.2% |
| With the widget extension's file | 66.9% | 70.0% |

The logic files grew by about 2,200 lines: that is what moved out of the views. No logic file is under 85%; the lowest are `DateJump.swift` (85.7%: the two fallbacks for a calendar that cannot add a day), `AppInfo.swift` (87.0%) and `WidgetSupport.swift` (92.5%).

**After the evening's pass (2026-12-04):** 834 unit tests. Logic files 97.5% of 6,611 lines; view files 57.5% of 12,376; app and Shared together 71.5%; with the widget extension's file 70.2%. No logic file is under 85%.

**After the one-line count row and the strip's fade (2026-12-04, night):** 837 unit tests (three new, `StripFadeTests`). Logic files 97.5% of 6,618 lines; view files 57.5% of 12,371; app and Shared together 71.5%; with the widget extension's file 70.3%. No logic file is under 85%. No UI test was run. The tests a port should take first are listed by rule in [Conformance](../port/conformance.md).

**After the saved and pending counts (2026-12-04, late):** 842 unit tests. Logic files 97.5% of 6,678 lines; view files 58.2% of 12,378; app and Shared together 72.0%; with the widget extension's file 70.8%. No logic file is under 85% (`CountDrafts.swift`, since removed, and `CountEntry.swift` are at 100%). No UI test was run.

**After the train list was carried by distance (2026-12-05):** 879 unit tests, 885 with the two faults fixed after it. The list's arithmetic is a plain type (`ListFrame` and its neighbours in `Data/TrainListFrame.swift`, 99%), tested against every look, three text sizes and every day boundary of a real list; that the list on screen obeys it is tested by hosting the rows (`TrainLookCostTests`).

**After the ninth round (2026-12-11):** 932 unit tests. Logic files 97.5% of 7,176 lines; view files 58.3% of 13,271; app and Shared together 72.0%; with the widget extension's file 70.9%. No logic file is under 85%. New suites: `BackToTopTests` (the rule, every look at two text sizes, both ways), `ScrollRunTests`, `PathLineTests` (line colours, the colours of a service, the two dividers, the Issues diagram's colours); new cases for one banner for one thing, the dots' room and the shared sheet. No UI test was run. `TrainLookCostTests.scrollingKeepsEveryStepAndTheChildThatLeadsIsReported` now allows one step of sixty to be moved: with more hosted tests running beside it, about one run in four lost a step to another test's window opening.

**After the eleventh round (2026-12-11):** 968 unit tests. New suites: `PresetDeskTests` and `PresetDraftScenarioTests` (drafts per preset, the owner's scenario), `TypedCountTests`, `RememberedChoicesTests`, `LockScreenRoomTests`, `StagedSceneTests`; `HeaderFadeStyleTests` and `StripFadeTests` rewritten for the new fade; `CountDraftsTests` gone with `CountDrafts`. Logic files 97.5% of 7,461 lines; view files 58.3% of 13,370; app and Shared together 72.3%; with the widget extension's file 71.2%. No logic file is under 85%. No UI test was run.

- **A test may host a view to measure it or to ask what it chose**, in a window of its own: `RectangleFitTests.fitted` reads which train count the widget's own view fits in a width (`FittedChoiceKey`), and `TrainLookCostTests` times a list's first drawing and a change of look, and reads back from the hosted list's own scroll view where it stands. Both run inside the app like every unit test; neither touches the app's own screens.
- **A limit on time is about twice what was measured**, with the measurement in the test's comment: a slower Mac passes, a change that doubles the cost does not.
- **A time is the main thread's own running time, the least of several goes** (decided 2026-12-20; the quickest of three goes by the wall clock until then). On a Mac loaded by other sessions (load averages of 38 to 330 seen on 16 cores) seven checks of `TrainLookCostTests` failed with the code unchanged: a drawing took two to four times its cost by the wall clock. Load only adds time, in two ways: the main thread waits for a core, which its own running time leaves out (`TrainLookCostTests.mainThreadTime`, the thread's CPU clock), and it runs slower on a busy or slower core, which the least of up to eight goes leaves out (`TrainLookCostTests.least`, stopping at the first go under the limit; a go that changes the list is undone before the next). What is measured is still what the main thread spends on the drawing, the cost the limits were set for, so the limits are unchanged. Checked both ways on 2026-12-20, at load averages of 170 to 215: every check passed; with 250 ms of busy work added to each drawing of the rows (`TrainRows.body`, taken out again), every cost check failed. A sleep would not show: a thread that sleeps does not run.

### What is not covered, and why

- **View files** (57%): drawing. The UI tests walk every screen and keep a picture of each step.
- **`PathGlanceWidget.swift`** (0%): the extension is not loaded by the tests. It holds the three `TimelineProvider`s' calls to WidgetKit, the sample entry and the three small views.
- **`AppOrigin.storeEnvironment`** (`AppInfo.swift`): the one call to StoreKit, which has no answer in a test. `AppOrigin.load(isDebug:isSimulator:ask:)` takes the asking as a parameter so the rest is tested.
- **`SharedStore`'s failure branches**: the App Group missing, a file that cannot be written or coordinated. They only log.
- **The first lines of `AppModel.init`** for the `-resetWidgetLooks` launch argument, which only the UI tests pass.

Open work on coverage is in [todos](../todos.md#tests).
