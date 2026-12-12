# Modules for a port

> **Code:** the iPhone app's folders: `Shared/` (built into the app and the widget extension), `PathGlance/Data/`, `PathGlance/Features/<Tab>/`, `PathGlance/DesignSystem/`, `PathGlanceWidget/`

## Summary

- **The split follows one rule the iPhone app already keeps**: a file either draws or decides ([Where logic lives](../process/testing.md)). Everything that decides is plain values in and plain values out, with no screen, no network and no clock of its own. That part ports line for line; the drawing is written again.
- **Seven modules.** Five decide (model, schedule, feeds, rules, widgets) and are tested by the [conformance suite](conformance.md). Two are the platform's: storage with the network behind seams, and the UI.
- **Build from the bottom**: model, then schedule, then rules. A train list on screen from a fixture, with no network, is the first milestone.

## The modules

| Module | What it holds | Depends on | iPhone code it mirrors | Spec |
|---|---|---|---|---|
| `model` | Stations, lines, terminals, day types, New York time, the service day | nothing | `Station.swift`, `DayTypes.swift` (the calendar part), `ScheduleData.swift` (the shapes) | [Time and days](../shared/time-and-days.md) |
| `schedule` | The schedule's shape, the importer from PATH's page, the query "trains from this station on this day", the archive and its fingerprint | `model` | `ScheduleData.swift`, `WebTimetableImporter.swift`, `TimetableArchive.swift` | [Data sources](../shared/data-sources.md#the-schedule-page), [Time and days](../shared/time-and-days.md#from-the-schedule-to-upcoming-trains) |
| `feeds` | Parsing the live feed and the issue feed; the issue log (merge, archive, 90 days); learning a day's schedule from live trains; "No live trains" | `model`, `schedule` | `Realtime.swift`, `Issues.swift`, `DayTypes.swift` (the learning part), `LiveGap.swift`, `SharedFeed.swift` | [Data sources](../shared/data-sources.md), [Issue rules](../shared/rules-issues.md) |
| `rules` | The board (a station's trains per line, live in place of scheduled), the train list and its marks, issue kinds, sizes, matching and wording, **what an issue does and to whom** (one model every surface asks: stretches, closures with their dates, the off-stretch rule), banners, station choice, the Trains looks | `model`, `schedule`, `feeds` | `Board.swift` (the plan), `IssueMatch.swift`, `IssueWording.swift`, `PathGlance/Data/*`, the logic files in `Features/Trains` and `Features/Issues` | [Train rules](../shared/rules-trains.md), [Issue rules](../shared/rules-issues.md) |
| `widgets` | The three looks and their presets, the text of a line, the fitting rules (given a text measurer), the planner, the preset books, edits, older looks | `model`, `rules` | `Board.swift` (the style and text), `WidgetPlanner.swift`, `RoundWidget.swift`, `InlineWidget.swift`, `WidgetSupport.swift`, `PresetBook.swift`, `SettingNotes.swift`, `LookSummary.swift`, `CountEntry.swift` | [Widget rules](../shared/rules-widgets.md), [Presets and settings](../shared/presets-and-settings.md) |
| `platform` | Storage (preferences and files), the network call, location, the clock, the scheduler, haptics: each behind an interface with a stand-in for tests | `model` for the shapes | `SharedStore.swift`, `Net.swift`, `LocationService.swift`, `AppInfo.swift` | [Storage](../shared/storage.md), [Platforms](platforms.md) |
| `ui` | Tokens, components, the three tabs, Settings, guides, the platform's widgets | all of the above | `DesignSystem/`, the view files in `Features/`, `ContentView.swift`, `PathGlanceWidget.swift` | [Tokens](../shared/tokens.md), [Components](../shared/components.md), the pages under [`app/`](../app/README.md) |

## Seams to keep

The iPhone app's tests never touch the network, the phone's place or the real time. A port needs the same four seams from the first day, or its conformance tests cannot run:

| Seam | iPhone | In a test |
|---|---|---|
| Network | `Net.fetch`, one function taking a request | `FakeNet` answers from a table of addresses; an address nothing answers fails like a dropped connection |
| Time | every rule takes `now` as an input; nothing reads the clock itself | the test passes a date |
| Location | a protocol in front of Core Location | `FakeLocationManager` records what was asked |
| Storage | `SharedStore`, pointed at a fresh store | `StoredState.fresh` starts from a new install and puts back what was there |

Two more that the widget rules need:

- **A text measurer** as an input to the fitting rules: a function from (text, font, size, weight, letter spacing) to a width. The iPhone app lets the system's layout choose (`ViewThatFits`); a port passes its own measurer, and in tests a made-up one (every character 8 points wide) is enough to pin the rule apart from the font.
- **The sample board** ([Presets and settings](../shared/presets-and-settings.md#the-sample-board)): the fixed trains every preview and every preset test is drawn from.

## The order to build in

| Step | Build | Proves |
|---|---|---|
| 1 | `model`, then the schedule's shape and the fixture (`Fixture.pageModel()`) | Stations, lines, New York time |
| 2 | The importer and the schedule query | The fixture page imports; "next trains from Journal Square" answers |
| 3 | The live feed's parser and the board | A live train takes the place of the scheduled one it is |
| 4 | The train list and a plain Trains screen from a stored schedule | **First milestone:** a usable list, offline |
| 5 | Network, storage, refresh and staleness | The app keeps itself current and says when it is not |
| 6 | Issues: the log, kinds, matching, wording; the Issues screen and banners | |
| 7 | Day types and holidays | The right schedule on the right day |
| 8 | The widget text and fitting, with the measurer; then the platform's widgets | **Second milestone:** the glance |
| 9 | Presets, the Widget screen, Settings, guides | |
| 10 | Location, the looks of the train list, polish | |

## One core or two

The docs do not choose. The options, for when both Android and the web are wanted:

| Option | Benefit | Trade-off |
|---|---|---|
| One shared core in Kotlin Multiplatform, compiled for Android and to JavaScript for the web | The five deciding modules are written and tested once | The web build carries Kotlin's runtime, and the web's UI still has to be written apart |
| One shared core in TypeScript, with Android in React Native or as a web view | One language end to end, and the web port comes first | Android widgets must still be native, and they need the widget rules, so those rules are written twice or bridged |
| Two ports, each native, both held to the conformance suite | Each is idiomatic, and the widgets on Android are straightforward | Every rule is written twice; the suite is what keeps them the same |

## Open questions

- Which of the three options, once the first platform is chosen ([Porting](README.md#open-questions)).
