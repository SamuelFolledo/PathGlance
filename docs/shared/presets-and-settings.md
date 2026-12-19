# Presets and settings

> **What:** every look, preset and setting of the three lock screen widgets, as data: fields, defaults, ranges, the words on screen, how a look is stored and how older ones are read. · **Code:** `WidgetLook`, `WidgetPreset`, `WidgetFontStyle` (`Shared/WidgetSupport.swift`), `WidgetStyle`, `WidgetDensity`, `WidgetTimeFormat`, `WaitUnits` (`Shared/Board.swift`), `RoundLook`, `RoundPreset`, `RoundContent`, `WidgetShape` (`Shared/RoundWidget.swift`), `InlineLook`, `InlinePreset` (`Shared/InlineWidget.swift`), `PresetBook` (`PathGlance/Data/PresetBook.swift`), the look parts of `AppModel` (`PathGlance/App/AppModel.swift`), `SharedStore` (`Shared/SharedStore.swift`), `SettingNotes`, `LookSummary`, `WidgetWords`, `WidgetView` (`PathGlance/Features/Widget/`), `CountEntry`, `CountRow` (`PathGlance/DesignSystem/UI/Rows/`), `SampleBoard` (`Shared/SampleBoard.swift`)

What a look draws is in [Widget rules](rules-widgets.md). The Widget tab as a screen is in [Widget and Settings](../app/widget.md). Where everything else the app stores lives is in [Storage](storage.md); the shapes of a look and of a preset book are defined here.

## Summary

- **A look is a flat set of values**, one shape per widget: `WidgetLook` (Rectangle), `RoundLook`, `InlineLook`. A preset is a name and a look, nothing more.
- **Sixteen Rectangle presets, seven Round, six Inline.** The first of each is Default, the look a fresh install has.
- **Every preset of a shape shows the same settings with the same ranges.** A setting keeps its value while the widget has no room for it; a grey note under the row says why less shows.
- **Edits belong to the preset in hand**: unsaved, they are that preset's draft, shown in its preview at once; saved, they are kept with the preset. Save sends only the preset being viewed, on the shape showing; Cancel drops its draft and goes back to the preset the widget is on (2026-12-11; until then one Save sent all three shapes).
- **Every field is optional when a look is read**, so a look saved by an older build still reads, with what it lacks at its default.

## The three shapes

`WidgetShape`, in this order everywhere:

| Case (raw value) | Name on screen | Spoken tab title | What it is |
|---|---|---|---|
| `rectangle` | Rectangle | Rectangle widget | The lock screen widget that takes two slots |
| `round` | Round | Round widget | The one-slot circle |
| `inline` | Inline | Inline widget | The line of text above the clock |

## Enums

| Enum | Cases (raw values) | Name on screen | Detail on screen |
|---|---|---|---|
| `WidgetFontStyle` | `standard`, `rounded`, `monospaced`, `condensed`, `serif` | Standard, Rounded, Monospaced, Condensed, Serif | (none) |
| `WidgetDensity` | `compact`, `regular`, `large` | Compact, Regular, Extra large | "Smaller text, more trains", "Larger text, fewer trains", "The largest text, fewest trains". On Round: "Smaller text, more air around it", "The usual size", "Larger text, shrunk where it would not fit" (`WidgetWords.roundSizeDetail`) |
| `WidgetTimeFormat` | `full`, `short` | Full, Shortened (not shown as a row: it is half of "Use compact text") | examples "10:16, 10:35, 10:55", "10:16 :35 :55" |
| `WaitUnits` | `long`, `short` | hr min, h m | examples "20 min, 50, 1 hr 20 min", "20m, 50, 1h 20m" |
| `RoundContent` (read only, see [older looks](#looks-saved-by-older-builds)) | `minutes`, `clock`, `nextTwo`, `twoLines`, `arrival`, `bigNumber` | (none) | (none) |

## The three looks

### Rectangle: `WidgetLook`

| Field | Type | Default | Meaning |
|---|---|---|---|
| `font` | `WidgetFontStyle` | `standard` | The typeface of the whole widget. |
| `style` | `WidgetStyle` | all defaults | Everything else, below. |

`WidgetStyle`:

| Field | Type | Range | Default | Meaning |
|---|---|---|---|---|
| `density` | `WidgetDensity` | | `compact` | Font Size. |
| `timeFormat` | `WidgetTimeFormat` | | `full` | `short` drops a repeated hour. Set by "Use compact text". |
| `showArrival` | bool | | false | The first train's arrival at its last stop, with clock times. |
| `maxTimes` | int | 1…8 | 8 | Number of trains to show, per line. 8 is as many as fit. |
| `skipNext` | bool | | false | Each line starts from its second train. |
| `showsPeriod` | bool | | false | AM and PM, with clock times. |
| `compress` | bool | | false | No space after commas, letters 0.5 points closer. Set by "Use compact text". |
| `showsHeader` | bool | | true | The station row on top. |
| `showsMinutes` | bool | | false | Minutes left instead of clock times. |
| `lines` | int | 1…3 | 2 | Number of lines to show, as set. What is drawn is `lineCount`. |
| `fillsRoom` | bool | | true | Free rows are filled by the first line carrying on. |
| `showsUnits` | bool | | true | Units after a wait. |
| `unitStyle` | `WaitUnits` | | `long` | "hr min" or "h m", while units are shown. |
| `showsRide` | bool | | false | The first train's ride to its last stop, with minutes left. |
| `boldStations` | bool | | true | Station and line names bold. |
| `boldTimes` | bool | | false | Times and waits bold. |
| `periodOnEvery` | bool | | false | AM or PM after every time, while `showsPeriod` is on. |

Derived, never stored: `isCompact` = `compress` or `timeFormat == short`; `lineCount`, `linesLimit`, `fillRows`, `fillCap`, `timesPerLine` (see [Widget rules](rules-widgets.md#rectangle-fitting)).

### Round: `RoundLook`

| Field | Type | Range | Default | Meaning |
|---|---|---|---|---|
| `font` | `WidgetFontStyle` | | `standard` | Its own typeface. |
| `skipNext` | bool | | false | Follows the line's second train. |
| `showsPeriod` | bool | | false | AM or PM with a clock time. |
| `showsMinutes` | bool | | true | Minutes left instead of the clock time. |
| `showsFrom` | bool | | true | The station small on top. |
| `showsUnit` | bool | | true | Units with a wait. |
| `unitStyle` | `WaitUnits` | | `long` | "min" or "m". |
| `showsRide` | bool | | false | "→22m" under a single wait. |
| `maxTrains` | int | 1…2 | 1 | Number of trains to show, as set. |
| `lines` | int | 1…2 | 1 | Number of lines to show, as set. |
| `showsArrival` | bool | | false | The arrival at the last stop, with clock times. |
| `lineBelow` | bool | | false | The line's name under the number, nothing above it. |
| `density` | `WidgetDensity` | | `regular` | Its own text size: scale 0.86, 1, 1.14. |
| `usesRectangleFont` | bool | | false | Take the font from the Rectangle's saved look when drawing. |
| `usesRectangleSize` | bool | | false | Take the size from the Rectangle's saved look when drawing. |
| `boldStations` | bool | | true | Station and line names bold (medium when off). |
| `boldTimes` | bool | | false | The time or wait bold (semibold when off). |
| `showsCircle` | bool | | true | The dim circle behind the text. |

### Inline: `InlineLook`

| Field | Type | Range | Default | Meaning |
|---|---|---|---|---|
| `showsFrom` | bool | | true | "JSQ → " before the line. |
| `showsMinutes` | bool | | false | "in 4 min, 14" instead of clock times. |
| `skipNext` | bool | | false | Starts from the second train. |
| `showsIssueMark` | bool | | true | "Show a warning sign". The stored name is older than the label. |
| `showArrival` | bool | | false | "9:20 → 9:42". |
| `timeFormat` | `WidgetTimeFormat` | | `full` | `short` is "Use compact text" (`isCompact`). |
| `maxTrains` | int | 1…4 | 2 | Number of trains to show. |
| `showsPeriod` | bool | | false | AM and PM after the last clock time. |
| `showsUnits` | bool | | true | Units after a wait. |
| `unitStyle` | `WaitUnits` | | `long` | "hr min" or "h m". |
| `showsRide` | bool | | false | The ride after the first wait. |
| `lines` | int | 1…2 | 1 | Number of lines to show. |

Inline has no font, size or weight: iOS draws the line.

### Not part of a look

The app's own "Header" card (Apple's or Custom, stored as `headerEffect`, and Custom's softness as a share of Apple's, stored as `headerShareOfApple`, by a slider back on 2026-12-15) is an app setting, not a widget's: see [Settings](../app/settings.md#header) and [Storage](storage.md).

| Value | Type | Default | Meaning |
|---|---|---|---|
| `roundLine` | station or none | none | The line the circle follows. None is "Use my first preferred line". |
| `inlineLine` | station or none | none | The same for the line above the clock. |

They wait for Save and are undone by Cancel like a look, but belong to no preset and never make one read "Edited". The stations offered are the five line ends in this order (`BoardRules.terminals`): 33rd Street, World Trade Center, Journal Square, Hoboken, Newark. At a station that line does not leave from, the first line is used.

## Presets

A preset: `id` (stable, stored), `name` (on screen, under its card), `detail` (a sentence; not shown on screen today), `look`. **The strip shows every shape's presets Default first, then A to Z by name** (`PresetOrder`, 2026-12-10); the lists below are in the order the presets were added. Pinned field by field and by what each reads on the sample by `PresetTableTests` (`SignsAndFormatTests.swift`).

### Rectangle presets

`WidgetPreset.builtIn`. Every field not named is at its default.

| `id` | Name | `detail` | Font | Changes from the defaults | Reads on the sample (top row, then lines at `perLine`) |
|---|---|---|---|---|---|
| `default` | Default | Full times, compact | standard | none | `From J Sq` · `9:16 AM` / `33rd 9:20, 9:30, 9:40, 9:50` / `WTC 9:23, 9:33, 9:43, 9:53` |
| `packed` | Packed | Shortened times, as many trains as fit | condensed | `timeFormat` short | top row / `33rd 9:20 :30 :40 :50 10:00` / `WTC 9:23 :33 :43 :53 10:03` |
| `large` | Large | Regular size, three trains a line | rounded | `density` regular, `timeFormat` short, `maxTimes` 3 | top row / `33rd 9:20 :30 :40` / `WTC 9:23 :33 :43` |
| `arrivals` | Next train | The next train and when it arrives | standard | `density` regular, `showArrival` true, `maxTimes` 2 | top row / `33rd 9:20→9:42, 9:30` / `WTC 9:23→9:35, 9:33` |
| `board` | Departure board | Monospaced, columns line up | monospaced | `timeFormat` short | as Packed |
| `timetable` | Schedule | Serif, like a printed schedule | serif | none | as Default |
| `soft` | Soft | Rounded text, full times | rounded | none | as Default |
| `commuter` | Commuter | When the next train arrives, then as many as fit | condensed | `showArrival` true | top row / `33rd 9:20→9:42, 9:30, 9:40, 9:50` / `WTC 9:23→9:35, 9:33, 9:43, 9:53` |
| `nexttwo` | Next two | Big and rounded, only the next two trains | rounded | `density` regular, `maxTimes` 2 | top row / `33rd 9:20, 9:30` / `WTC 9:23, 9:33` |
| `terminal` | Terminal | Big monospaced text, up to four trains | monospaced | `density` regular, `timeFormat` short, `maxTimes` 4 | top row / `33rd 9:20 :30 :40 :50` / `WTC 9:23 :33 :43 :53` |
| `headline` | Headline | Big serif text, up to three trains | serif | `density` regular, `timeFormat` short, `maxTimes` 3 | as Large |
| `threelines` | Three lines | No station row, a third line of trains | standard | `timeFormat` short, `showsHeader` false, `lines` 3 | `33rd 9:20 :30 :40 :50 10:00` / `WTC 9:23 :33 :43 :53 10:03` / `NWK 9:25 :40 :55 10:10 :25` |
| `countdown` | Countdown | Minutes until each train on both lines | standard | `showsMinutes` true, `unitStyle` short | top row / `33rd 4m, 14, 24, 34` / `WTC 7m, 17, 27, 37` |
| `ridetime` | Ride time | The wait, then how long the ride is | standard | `showsMinutes` true, `unitStyle` short, `showsRide` true | top row / `33rd 4m→22m, 14, 24, 34` / `WTC 7m→12m, 17, 27, 37` |
| `myline` | My line | Only your first line, large | rounded | `density` large, `timeFormat` short, `maxTimes` 3, `lines` 1, `fillsRoom` false | top row / `33rd 9:20 :30 :40` |
| `nightowl` | Night owl | AM or PM after every time | standard | `showsPeriod` true, `periodOnEvery` true | top row / `33rd 9:20 AM, 9:30 AM, 9:40 AM, 9:50 AM` / `WTC 9:23 AM, 9:33 AM, 9:43 AM, 9:53 AM` |
| `boldtimes` | Bold times | The times as heavy as the stations | standard | `boldTimes` true (added 2026-12-10) | top row / `33rd 9:20, 9:30, 9:40, 9:50` / `WTC 9:23, 9:33, 9:43, 9:53` |

- "Reads" is the look's text at its unmeasured count (`perLine`, capped by `maxTimes`), not what fits a phone. What fits is in [Widget rules](rules-widgets.md#how-many-trains-fit).
- The `timetable` id and several code names keep the word; on screen it is "Schedule".
- Only `threelines` hides the station row. No two presets hold the same values (`LineRangeTests.aPresetIsOnlyASetOfValues`).
- A look equal to a preset's is that preset: the first match in list order (`WidgetPreset.matching`).

### Round presets

`RoundPreset.builtIn`.

| `id` | Name | `detail` | Changes from the defaults | Reads on the sample |
|---|---|---|---|---|
| `default` | Default | Minutes until the next train, as the widget starts | none | `JSQ` / `4 min` / `33rd` |
| `clock` | Clock time | When the next train leaves | `showsMinutes` false | `JSQ` / `9:20` / `33rd` |
| `nexttwo` | Next two | This train and the one after | `font` rounded, `maxTrains` 2 | `JSQ` / `4m, 14` / `33rd` |
| `twolines` | Two lines | Minutes for two lines | `font` condensed, `showsFrom` false, `lines` 2 | `33rd 4m` / `WTC 7m` |
| `arrival` | Arrival | When the next train leaves and arrives | `showsMinutes` false, `showsArrival` true | `JSQ→33rd` / `9:20` / `→9:42` |
| `bignumber` | Big number | The wait as large as it goes | `showsFrom` false, `lineBelow` true | `4 min` / `33rd` |
| `bare` | Bare | Minutes, with no circle behind them | `showsCircle` false | `JSQ` / `4 min` / `33rd` |
| `ridetime` | Ride time | The wait, and how long the ride is under it | `showsFrom` false, `unitStyle` short, `showsRide` true (added 2026-12-10; the ride needs the station row off) | `33rd` / `4m` / `→22m` |
| `nightowl` | Night owl | When the next train leaves, with AM or PM | `showsMinutes` false, `showsPeriod` true (added 2026-12-10; with the station on top, AM or PM sits beside the time and the line under it, as on Clock time: corrected 2026-12-18, the table had `JSQ` / `9:20` / `AM`, which the face never drew) | `JSQ` / `9:20 AM` / `33rd` |

Every Round preset is at `density` regular and follows the Rectangle for neither font nor size. One becomes another when its settings are changed to match (`LineRangeTests.oneRoundPresetBecomesAnotherBySettingsAlone`).

### Inline presets

`InlinePreset.builtIn`.

| `id` | Name | `detail` | Changes from the defaults | Candidates on the sample, fullest first |
|---|---|---|---|---|
| `default` | Default | From, the line and its next two trains, as the widget starts | none | `JSQ → 33rd 9:20, 9:30` · `JSQ → 33rd 9:20` |
| `arrival` | Arrival | When the next train leaves and arrives | `showArrival` true, `maxTrains` 1 | `JSQ → 33rd 9:20 → 9:42` |
| `minutes` | Minutes | Minutes until the next two trains | `showsMinutes` true | `JSQ → 33rd in 4 min, 14` · `JSQ → 33rd in 4 min` |
| `packed` | Packed | No station, shortened times, both lines | `showsFrom` false, `timeFormat` short, `maxTrains` 4, `lines` 2 (2 since 2026-12-10) | `33rd 9:20 :30 :40 :50 · WTC 9:23 :33 :43 :53` · … · `33rd 9:20 · WTC 9:23` · `33rd 9:20 :30 :40 :50` · … · `33rd 9:20` |
| `three` | Three trains | No station, the next three trains | `showsFrom` false, `maxTrains` 3 | `33rd 9:20, 9:30, 9:40` · `33rd 9:20, 9:30` · `33rd 9:20` |
| `bothlines` | Two lines | No station, the next train of two lines | `showsFrom` false, `showsMinutes` true, `maxTrains` 1, `unitStyle` short, `lines` 2 | `33rd 4m · WTC 7m` · `33rd in 4m` |
| `ridetime` | Ride time | The wait, then how long the ride is | `showsFrom` false, `showsMinutes` true, `unitStyle` short, `showsRide` true (added 2026-12-10) | `33rd in 4m → 22m, 14` · `33rd in 4m → 22m` |
| `nightowl` | Night owl | AM or PM after the times | `showsPeriod` true (added 2026-12-10) | `JSQ → 33rd 9:20, 9:30 AM` · `JSQ → 33rd 9:20 AM` |

With `lines` 2, the two-line candidates come first, with as many trains each as `maxTrains` and then fewer, before the followed line alone (2026-12-10; the two-line form had one train each until then). With a sign on the second line only, it stands in front of that line (`InlineFace.middleSymbol`).

### Removed presets

| Shape | Removed `id` | Stands in | Since |
|---|---|---|---|
| Round | `minutes` | `default` (the same values) | 2026-12-04 (`RoundPreset.retired`) |
| Inline | `clock` | `default` (the same values) | 2026-12-04 (`InlinePreset.retired`) |
| Round | `badge`, `thereby` | none: falls back to the first preset as built | 2026-12-02 |

Ids are per shape: Round's `clock` and Inline's `minutes` are other presets and stay.

## The sample board

`SampleBoard`. What every preview draws while Live is off, what the explanations compare, and what the tables above read.

| | Value |
|---|---|
| Station | Journal Square |
| Moment | in the previews, the present minute (`SampleBoard.moment`, 2026-12-14); in tests and the tables on this page, `SampleBoard.now`, Monday 2026-06-15, 9:16 AM in New York |
| Top row time | that moment |
| Signs, issues, delays | none |

| Line | Label | Waits in minutes | Ride to the last stop |
|---|---|---|---|
| 33rd Street | `33rd` | 4, 14, 24, 34, 44, 54, 64, 74, 84, 94, 104, 114, 124, 134, 144, 154 | 22 |
| World Trade Center | `WTC` | 7, 17, 27, 37, 47, 57, 67, 77, 87, 97, 107, 117, 127, 137, 147, 157 | 12 |
| Newark | `NWK` | 9, 24, 39, 54, 69, 84, 99, 114, 129, 144, 159, 174, 189, 204, 219, 234 | 14 |

Building the board for a style at a moment (`SampleBoard.board(style:now:)`; every train is its wait after the moment, never written out):

1. Take the first `lineCount` lines.
2. With `skipNext`, drop each line's first wait.
3. Keep the first 8 trains of each line, or 24 when one line fills the room (`lineCount == 1` and `fillsRoom`).
4. The arrival is the first train's time plus the ride, set only with `showArrival` and clock times; the ride is set only with `showsRide`.
5. `singleLine` is true for one line with fill off; `fillRows` and `fillCap` are the style's for one line that fills, else 2 and none.

The sample does not fill free rows for a station with fewer lines than asked for: it always has three lines. Pinned by `SampleBoardTests` (`PreviewAndStyleTests.swift`).

**The Live switch.** `AppModel.showsLiveData`, stored as `widgetPreviewLive` in the app's own defaults, off by default. Off, previews draw the sample counted from the present minute. On, they draw this phone's station, live times and issues at the present moment. The launch argument `-sampleWidgetData YES` forces it off whatever is stored. It changes only the in-app previews. Restore defaults turns it off. See [Live or sample trains](../app/widget.md#live-or-sample-trains).

## Settings

### Sections and order

One order on every shape. A section is a fold card (`FoldCard`); folded, it shows its summary.

| Section | Rectangle id | Round id | Inline id | Folded summary |
|---|---|---|---|---|
| Font | `widget-font` | `round-font` | (none) | the font's name; on Round "Same as Rectangle" while it follows |
| Font Style | `widget-fontstyle` | `round-fontstyle` | (none) | "Stations", "Stations and times", "Times" or "None" (`FontEmphasis.summary`) |
| Font Size | `widget-size` | `round-size` | (none) | the size's name; on Round "Same as Rectangle" while it follows |
| Time Format | `widget-times` | `round-times` | `inline-times` | "Clock times" or "Minutes left" |
| Train Format | `widget-trains` | `round-trains` | `inline-trains` | `trainSummary` |
| Line Format | `widget-show` | `round-show` | `inline-show` | `lineSummary`; on Round and Inline followed by the line: "1 line, first preferred", "2 lines, World Trade Center" (`WidgetWords.lineValue`) |
| Layout | `widget-layout` | `round-layout` | `inline-layout` | `layoutSummary` |
| (last row) Restore preset | `restorePreset` | `restoreRoundPreset` | `restoreInlinePreset` | |

Folded summaries (`LookSummary.swift`; pinned by `ShowSummaryTests`, `LogicGapTests.swift`):

| | Rectangle | Round | Inline |
|---|---|---|---|
| Train Format | "All that fit" at 8, else "Up to N"; then ", skip next" and ", compact" when on | "1 train" or "Up to 2" by the trains **drawn**; then ", skip next" | "1 train" or "Up to N"; then ", skip next", ", compact" |
| Line Format | by lines **drawn**: "1 line, filling the room", "1 line", "2 lines", "3 lines" | by lines drawn: "1 line" or "2 lines" | by lines set: "1 line" or "2 lines" |
| Layout | "Station" or "No station" | "Station, background", "Station, no background", "No station, background", "No station, no background" | "Station, warning sign", "Station, no warning sign", "No station, warning sign", "No station, no warning sign" |

### Kinds of row

| Kind | Behaviour |
|---|---|
| Radio (`RadioRow`) | One of a group is chosen. Tapping the chosen one changes nothing. |
| Tick (`CheckRow`) | On or off. |
| Count (`CountRow`) | A number: a stepper and a field that can be typed into. See [Typing a count](#typing-a-count). |
| Dependent | A row set in 34 points under the row it belongs to. It is always there and keeps its value whatever the row above is set to. |

Every row has an identifier (the "id" columns below; used by tests and worth keeping as test ids in a port) and an explanation shown on a press and hold: a title (the row's label) and the tips listed. Rows marked † also show the widget's text with the option off and on, the difference in red (struck through) and green.

### Rectangle rows

| Section | id | Kind | Label (and example line under it) | Field | Explanation tips |
|---|---|---|---|---|---|
| Font | `font-<raw>` ×5 | radio | the font's name in that font, over "33rd 7:16, 7:30, 7:50" | `font` | "Sets the typeface of the whole Rectangle widget." / "Round can follow it or keep its own, under its Font." |
| Font Style | `boldStations` | tick | Bold the stations | `boldStations` | "The station in the top row and each line's name are drawn bold, so the eye finds the line first." / "On is how the widget has always looked." |
| Font Style | `boldTimes` | tick | Bold the times | `boldTimes` | "Clock times and waits are drawn bold too. Bold text is wider, so a line may hold one train fewer." |
| Font Size | `size-<raw>` ×3 | radio | the size's name over its detail | `density` | the detail and a full stop / "The text is never shrunk to fit: larger text simply shows fewer trains." |
| Time Format | `timesClock` | radio | Show clock times | `showsMinutes` = false | † (read backwards) "Each line lists when its trains leave: 9:20, 9:40." / "Its own options show under it while it is chosen." |
| Time Format | `showsPeriod` | tick, dependent | Show AM and PM | `showsPeriod` | † "Adds AM or PM after each line's last time." / "Where the times cross noon or midnight, each side ends with its own." |
| Time Format | `periodOnEvery` | tick, dependent twice | Show AM and PM after every time ("11:50 PM, 12:10 AM") | `periodOnEvery` | † "AM or PM follows every time, not only the last on the line." / "Nothing is left to work out late at night, but each time is longer, so a line holds fewer trains." / "It is used while Show AM and PM is on." |
| Time Format | `showArrival` | tick, dependent | Show the arrival at the last stop | `showArrival` | † "Adds when the first train on each line reaches its last stop." / "Shown with an arrow after the first time only: 7:16→7:35, 7:30." |
| Time Format | `timesMinutes` | radio | Show minutes left | `showsMinutes` = true | † "Each line counts the time until its trains: 4 min, 14, 24." / "A wait is never mixed with a clock time: an hour or more away is written 1 hr 5 min." |
| Time Format | `showsUnits` | tick, dependent | Show min and hr | `showsUnits` | † "Says what the numbers count, on the first of each kind: 20 min, 50, 1 hr 20 min, 1 hr 50." / "Off, the numbers stand alone, which can be mistaken for something else." / "On, choose how they are written under this." |
| Time Format | `showsUnits-long`, `showsUnits-short` | radio, dependent twice | hr min ("20 min, 50, 1 hr 20 min"), h m ("20m, 50, 1h 20m") | `unitStyle` | "Units written out: 20 min, 50, 1 hr 20 min." / "Units as one letter: 20m, 50, 1h 20m. It fits more trains." |
| Time Format | `showsRide` | tick, dependent | Show the ride to the last stop ("4 min→22 min") | `showsRide` | † "Adds how long the next train takes from your station to its last stop." / "Shown with an arrow after the first wait only: 4 min→22 min, 14." / "It is the schedule's usual ride time, not a live figure." |
| Train Format | `maxTimesStepper` | count 1…8 | Number of trains to show | `maxTimes` | "The most trains each line names, from 1 to 8." / "Fewer show when fewer fit: the text is never shrunk." / "With one line that fills the room, it is the most trains over all its rows." / "Where your station has fewer lines than you asked for, the first fills the free rows with as many trains as there is room for, whatever this is set to." / the typing tip |
| Train Format | `skipNext` | tick | Skip the next train | `skipNext` | † "Each line starts from its second train." / "For when the walk to the station is too long to catch the next one." / "The last train of the night still shows." |
| Train Format | `compress` | tick | Use compact text ("9:20 :40 :50 or 20m,50,1h20m") | `isCompact` (sets `compress` and `timeFormat`) | † "Fits as many trains on a line as it can hold." / "Clock times drop the hour where it repeats: 9:20 :40 :50." / "Waits lose their spaces: 20m,50,1h20m." |
| Line Format | `linesStepper` | count 1…3 | Number of lines to show | `lines` | † (1 against 3) "How many of your station's lines the widget shows, each on its own row: 1, 2 or 3." / "The station row takes priority for the room it needs: while it is shown, two lines fit. So does Extra large text." / "The number you set is kept. The widget shows what fits, and shows the rest as soon as there is room." / "The lines come in the order under Lines preferred in Settings. With 1, it is the first of them." / the typing tip |
| Line Format | `fillsRoom` | tick | Fill the room with more trains | `fillsRoom` | † "Rows left free are filled by the first line carrying on with its later trains, without repeating its name." / "With Number of lines to show at 1, that line runs on over every row there is: two with the station shown, three with it hidden. It names up to the Number of trains to show, under Train Format." / "Where your station has fewer lines than you asked for, the first line carries on over the rows the others would have had." / "Off, every line stays on one row. Choose a larger Font Size to use the room that leaves." |
| Layout | `showsHeader` | tick | Show the station from | `showsHeader` | † "The top row: the station the trains leave from at the left, when the widget last updated at the right." / "Tapping that row on the lock screen refreshes the widget." / "It takes priority for the room it needs: while it is shown the widget has two rows of trains, and three with it hidden." / "Off, two lines stand further apart." |

- **Turning "Show the station from" off asks first** with the guide `hide-widget-header`: title "Hide the station row?", confirm "Hide", four points (`WidgetWords.hideHeaderGuide`): "The widget will show only its train lines, with nothing above them." / "This suits you if you always ride from the same station, or only care about certain lines." / "The time it last updated and the refresh tap are on that row, so they go too. A warning sign about your station moves to the first line." / "Tick Show the station from again to bring the row back." Turning it on asks nothing.
- The typing tip, last on every count's explanation (`WidgetWords.typingTip`): "Tap the number to type it. The preview changes at once; the widget changes when you tap Save. Cancel puts back the saved number."

### Round rows

| Section | id | Kind | Label | Field | Explanation tips |
|---|---|---|---|---|---|
| Font | `roundFontSource-same` | radio | Use the same as Rectangle (under it "Now Standard", the Rectangle's font as being edited) | `usesRectangleFont` = true | "This widget takes its font from the Rectangle widget, and changes whenever that does." |
| Font | `roundFontSource-own` | radio | Choose your own | `usesRectangleFont` = false | "This widget keeps its own font, whatever the Rectangle widget is set to." |
| Font | `roundFont-<raw>` ×5 | radio, dependent | the font's name in that font, over "33rd 4 min" | `font`, and `usesRectangleFont` = false | "Sets the typeface of the Round widget." |
| Font Style | `roundBoldStations` | tick | Bold the stations | `boldStations` | "The station and the line's name are drawn bold." / "On is how the widget has always looked." |
| Font Style | `roundBoldTimes` | tick | Bold the times | `boldTimes` | "The time or the wait is drawn bold instead of semibold." |
| Font Size | `roundSizeSource-same`, `roundSizeSource-own` | radio | as Font, with "size" for "font" and "Now Compact" | `usesRectangleSize` | as Font, with "size" |
| Font Size | `roundSize-<raw>` ×3 | radio, dependent | the size's name over its Round detail | `density`, and `usesRectangleSize` = false | the Round detail and a full stop / "The circle is small: text that would run over its edge is shrunk whatever the size." |
| Time Format | `roundTimesClock` | radio | Show clock times | `showsMinutes` = false | † "When the train leaves: 9:20." / "Show AM and PM and the arrival belong to clock times, so they are under this." |
| Time Format | `roundShowsPeriod` | tick, dependent | Show AM and PM | `showsPeriod` | † "Adds AM or PM to the time." / "It sits under the time when that row is free, and small beside it otherwise." / "Beside a line's name, with two lines, there is no room for it." |
| Time Format | `roundShowsArrival` | tick, dependent | Show the arrival at the last stop ("9:20 over →9:42") | `showsArrival` | † "Under when the train leaves, when it reaches the last stop of its line: 9:20, then →9:42." / "It takes a row and follows one train, so the circle then holds one line and one train." / "The Arrival preset starts with it on." |
| Time Format | `roundTimesMinutes` | radio | Show minutes left | `showsMinutes` = true | † "The time until the train: 4 min." / "A wait is never mixed with a clock time: an hour or more away is written 1h 5m." |
| Time Format | `roundShowsUnit`, `roundShowsUnit-long`, `roundShowsUnit-short` | as the Rectangle's | Show min and hr; hr min; h m | `showsUnit`, `unitStyle` | as the Rectangle's |
| Time Format | `roundShowsRide` | tick, dependent | Show the ride to the last stop ("4 min→22 min") | `showsRide` | as the Rectangle's |
| Train Format | `roundMaxTrains` | count 1…2 | Number of trains to show | `maxTrains` | "One train, or the next two: 4m, 14." / "Two is the most a circle this small can hold." / "With two lines each line has room for one train, and the arrival follows one train. The number you set is kept." / the typing tip |
| Train Format | `roundSkipNext` | tick | Skip the next train | `skipNext` | † "The circle follows the line's second train." / "For when the walk to the station is too long to catch the next one." / "The last train of the night still shows." |
| Line Format | `roundLines` | count 1…2 | Number of lines to show | `lines` | † (1 against 2) "One line, or two: each line's name beside its next train, 33rd 4m over WTC 7m." / "Two lines take both rows of the circle. The station takes priority for the row it needs, so with it shown the circle holds one line. So do the arrival and the ride to the last stop." / "The number you set is kept, and the second line shows as soon as there is room." / "The line this widget follows comes first, then your station's other line." / the typing tip |
| Line Format | `roundLine-first` | radio | Use my first preferred line (under it "The first line your station has, in the order set in Settings") | `roundLine` = none | "This widget follows one line's trains. Left on this, it takes the first line your station has trains to." / "It changes as you move between stations, and with the order under Lines preferred in Settings." |
| Line Format | `roundLine-<station raw>` ×5 | radio | the station's full name | `roundLine` | title "Trains toward <name>": "The circle always shows the trains that end at <name>." / "At a station those trains do not leave from, it uses your first preferred line instead." |
| Layout | `roundShowsFrom` | tick | Show the station from | `showsFrom` | † "The station the trains leave from, small on top. The line moves under the number." / "It takes priority for the row it needs: with it shown the circle holds one line, whatever Number of lines to show is set to." / "Off, the line is on top and the number has more room." |
| Layout | `roundLineBelow` | tick | Show the line under the number | `lineBelow` | † "Nothing stands above the number, so it is as large as it goes. The line's name is under it." / "The Big number preset starts with it on." / "With the station shown the line is under the number already." |
| Layout | `roundShowsCircle` | tick | Show a background | `showsCircle` | "The dim circle iOS draws behind the widget." / "Off, the text stands straight on your wallpaper, at the same size." / "On a busy photo the background keeps the text readable." |

While Round follows the Rectangle for font or size, none of its own choices is marked; choosing one is choosing its own (`RoundLook.choose`, `owns`).

### Inline rows

| Section | id | Kind | Label | Field | Explanation tips |
|---|---|---|---|---|---|
| Time Format | `inlineTimesClock` | radio | Show clock times | `showsMinutes` = false | † "The line lists when its trains leave: 9:20, 9:40." / "Its own options show under it while it is chosen." |
| Time Format | `inlineShowsPeriod` | tick, dependent | Show AM and PM | `showsPeriod` | † "Adds AM or PM after the last time." / "Where the times cross noon or midnight, each side ends with its own." |
| Time Format | `inlineShowArrival` | tick, dependent | Show the arrival at the last stop | `showArrival` | † "Adds when the next train reaches its last stop, after the first time only: 9:20 → 9:42, 9:40." |
| Time Format | `inlineTimesMinutes` | radio | Show minutes left | `showsMinutes` = true | † "Counts the time until the trains: in 4 min, 24." / "A wait is never mixed with a clock time: an hour or more away is written 1 hr 5 min." |
| Time Format | `inlineShowsUnits`, `inlineShowsUnits-long`, `inlineShowsUnits-short` | as the Rectangle's | Show min and hr; hr min; h m | `showsUnits`, `unitStyle` | as the Rectangle's |
| Time Format | `inlineShowsRide` | tick, dependent | Show the ride to the last stop ("4 min→22 min") | `showsRide` | as the Rectangle's |
| Train Format | `inlineMaxTrains` | count 1…4 | Number of trains to show | `maxTrains` | "The most trains the line names, from 1 to 4." / "Fewer show when fewer fit: a train is dropped before any text is cut off." / "On the lock screen iOS decides the room, so the real line may hold one more or one fewer than this preview." / the typing tip |
| Train Format | `inlineSkipNext` | tick | Skip the next train | `skipNext` | † "The line starts from the second train." / "For when the walk to the station is too long to catch the next one." / "The last train of the night still shows." |
| Train Format | `inlineCompress` | tick | Use compact text ("9:20 :40 :50 or 20m,50,1h20m") | `isCompact` (sets `timeFormat`) | as the Rectangle's |
| Line Format | `inlineLines` | count 1…2 | Number of lines to show | `lines` | † (1 against 2) "One line with as many trains as you set, or the next train of two lines in the one row." / "With two, the line this widget follows comes first, then your station's other line." / "The station takes priority for the room it needs: when both lines do not fit, the row shows the one line, and your 2 is kept." / "At a station with one line it changes nothing." / the typing tip |
| Line Format | `inlineLine-first`, `inlineLine-<station raw>` ×5 | radio | as Round's | `inlineLine` | as Round's, with "The line always shows…" |
| Layout | `inlineShowsFrom` | tick | Show the station from | `showsFrom` | † "Starts the line with the station the trains leave from: JSQ → 33rd." / "Off, there is room for one more train." |
| Layout | `inlineShowsIssueMark` | tick | Show a warning sign | `showsIssueMark` | "A warning sign leads the line while your line or your station has a delay or a PATH issue: an outline for a small one, filled for a big one." / "It only shows while there is something to warn of, so most of the time this changes nothing you can see." / "Off, the line never carries a sign." |

### The grey notes

`SettingNotes`. A note is one grey line under a row's label. "Number of trains to show" never has one. Pinned by `WaitingOptionNoteTests`, `LineCountTests`, `RectangleFillTests.theNoteUnderFillSaysWhatItDoesNow`, `RoundLineCountTests.theRideNoteSaysWhatItWaitsFor`, `InlineLineCountTests`.

| Shape | Row | Condition, first that applies | Note |
|---|---|---|---|
| all | Show AM and PM; Show the arrival at the last stop (Rectangle, Inline) | minutes left chosen | "Used with clock times." |
| all | Show min and hr; Show the ride (Rectangle, Inline) | clock times chosen | "Used with minutes left." |
| all | hr min, h m | clock times chosen | "Used with minutes left." |
| all | hr min, h m | minutes chosen, Show min and hr off | "Used while Show min and hr is on." |
| Rectangle | Show AM and PM after every time | minutes chosen | "Used with clock times." |
| Rectangle | Show AM and PM after every time | Show AM and PM off | "Used while Show AM and PM is on." |
| Rectangle | Number of lines to show | fewer drawn than set, station row shown | "Showing 2: the station takes a row." (the number is the lines drawn) |
| Rectangle | Number of lines to show | fewer drawn than set, station hidden (Extra large) | "Showing 2: Extra large text has room for 2 rows." |
| Rectangle | Number of lines to show | otherwise | "Each on its own row, in the order under Lines preferred." |
| Rectangle | Fill the room with more trains | one line drawn | "Your one line carries on over the 2 rows there are." (3 when a third row has room) |
| Rectangle | Fill the room with more trains | otherwise | "Used where your station has fewer than 2 lines: the first carries on over the free rows." (the number is the lines drawn) |
| Round | Number of lines to show | 2 set, station shown | "Showing 1: the station takes a row." |
| Round | Number of lines to show | 2 set, arrival drawn | "Showing 1: the arrival takes a row." |
| Round | Number of lines to show | 2 set, ride drawn | "Showing 1: the ride takes a row." |
| Round | Number of lines to show | otherwise | "The circle holds two at most." |
| Round | Show AM and PM | minutes chosen | "Used with clock times." |
| Round | Show AM and PM | two lines drawn | "Not shown with two lines: there is no room beside a line's name." |
| Round | Show the arrival at the last stop | minutes chosen | "Used with clock times." |
| Round | hr min, h m | none of the notes above, two lines drawn | "Two lines always write one letter: 4m." |
| Round | Show the ride to the last stop | clock times chosen | "Used with minutes left." |
| Round | Show the ride to the last stop | station shown | "Not shown while the station is shown: the line takes that row." |
| Round | Show the ride to the last stop | line under the number on | "Not shown while the line is under the number." |
| Round | Show the ride to the last stop | two trains set | "Not shown with two trains." |
| Round | Show the line under the number | station shown | "The station already puts the line under the number." |
| Round | Show the line under the number | arrival drawn | "Not used while the arrival is shown." |
| Round | Show the line under the number | two lines drawn | "Not used with two lines." |
| Inline | Number of lines to show | 1 set | "Two reads 33rd 4m · WTC 7m, when both fit." |
| Inline | Number of lines to show | 2 set, the station has one line with trains now | "Showing 1: your station has one line now." |
| Inline | Number of lines to show | 2 set, both do not fit the preview, station shown | "Showing 1: with the station there is no room for both." |
| Inline | Number of lines to show | 2 set, both do not fit, station hidden | "Showing 1: there is no room for both." |
| Inline | Number of lines to show | otherwise | "The line you follow first, then your station's other line." |
| Inline | Show AM and PM; Show the arrival; Show the ride | the "Used with…" note above does not apply and the preview is drawing the two-line form | "Not shown with two lines." |

Inline's notes about room depend on what the preview can fit on this phone (`InlineRoom.showsBothLines`): they describe the preview, and the lock screen may differ by a train.

## Typing a count

`CountEntry`, `CountRow`, `CountEditSession`, `OutsideTouch`. Pinned by `CountEntryTests`, `TypedCountTests`, `OutsideTouchTests`, `CountEditSessionTests` (`CountEntryTests.swift`), `PinnedFooterRulesTests` (`PinnedFooterTests.swift`) and `CountProposalTests` (`DesignSystemRulesTests.swift`). How the row is laid out is in [Widget and Settings](../app/widget.md#train-format) and [UI](ui.md#rows).

A count has a smallest value of 1 and a largest, `most` (8, 3, 2, 4, 2, 2 for the six rows). The stepper moves by 1 within the range. The field beside it:

| Step | Rule |
|---|---|
| Opening | A tap on the field opens a numbers-only keypad. The field shows the current number. |
| First key | The first thing typed after opening replaces the whole number, as if it had been selected (`isFresh`). A deletion edits in place. |
| What gets in | Only decimal digits, of any script, turned into 0 to 9 (`CountEntry.digits`). Everything else is dropped: "1a" leaves "1". A change with no digit in it at all (a pasted word) changes nothing, and does not clear what it was pasted over. At most 3 digits are kept. |
| Leading zeros | Dropped while more than one digit is left: "05" is 5. |
| Zero | A change that would leave the field reading zero ("0", "00") is refused: the field goes back at once to what it held, and the phone gives a warning tap. The next digit still replaces the whole number. |
| Over the most | The field shows the most and its value is the most; the phone gives the same warning tap. "30" on the Rectangle's trains becomes 8. |
| Empty | Allowed while typing; it has no value yet. |
| In range | The field shows the digits, and the count is that number at once: the preset's preview shows it (2026-12-11; until then the preview waited for Save). |
| Saved and unsaved | Each row has the number the widget has **saved** for the preset being viewed, and the number it **shows**, which is part of that preset's draft like any tick or radio ([Presets, drafts, Save and Cancel](#presets-edits-save-and-cancel)). Typing and the stepper change the shown number at once, and the preview with it; the widget keeps the saved one until Save. |
| Empty | An erased field is the **saved** number again (`CountEntry.count(after:saved:)`): the preview goes back to it, and the field shows it once the keypad goes. |
| Stepper | − and + count from the shown number, with the keypad up or down. |
| Cancel and Save | Shown exactly while what is viewed differs from what the widget has saved for that shape (`AppModel.showsSaveButtons`): for a count, while its number is not the saved one. With the keypad up they stand over it (`countCancel`, `countSave`); with it down, over the bottom of the page (`cancelLook`, `saveLook`). One pair: both are spoken "Cancel changes" and "Save". |
| Save | The preset being viewed, with everything unsaved on it, becomes the one that shape's widget is on and goes to the widget (`AppModel.saveLook(_:)`). The keypad goes. |
| Cancel | Everything unsaved on the preset being viewed is dropped (`cancelLook(_:)`). The keypad goes. |
| A touch anywhere else | The keypad goes, the typed number stays, unsaved, and the touch does what it would have done. A touch that travels more than 10 points (`OutsideTouch.slop`) is a scroll or swipe and puts the keypad away as it starts; one that lifts where it landed is a tap and puts it away as it lifts. A touch on the field or on the bar is not "elsewhere". |
| Another count opened, another shape's page, another tab, another preset | The number stays with its preset, unsaved. |
| The app closed | Every unsaved change is gone. |

The owner's sequence of 2026-12-04, which `TypedCountTests.theOwnersSequenceAgainstTheSavedNumber` walks step for step, as it reads since 2026-12-11. The preset has 8 saved, the most, throughout:

| Step | Field reads | Cancel and Save | Preview |
|---|---|---|---|
| Open the field | 8 | no | 8's |
| Erase | empty | no | 8's |
| Type 9 | 8 (over the most, with a warning tap) | no | 8's |
| Type 2 | 2 | yes | 2's |
| Dismiss the keypad | 2 | yes, under the page | 2's |
| Open the field again | 2 | yes | 2's |
| Type 4 | 4 | yes | 4's |
| Type 8 | 8 | no | 8's |
| Erase | empty | no | 8's |
| (from 2 unsaved) Save | 2 | no | 2's, and now the widget's |
| (from 2 unsaved) Cancel | 8 | no | 8's |

Examples (`CountEntryTests`): with most 8, typing "12" gives text "8", value 8, corrected, and so does a 20-digit paste; "8" is not a correction; with most 3, "9" gives "3"; "0" or "00" over "3" gives text "3", value 3, refused, and over an empty field leaves it empty; when typing ends, "5" keeps 5, "" with 2 before keeps 2, "20" keeps 8, "abc" with 2 before keeps 2.

There is no second pair of buttons: over the keypad and under the page it is the Widget tab's one Cancel and Save.

## Presets, edits, Save and Cancel

`AppModel`, `PresetDesk`, `PresetBook`. Pinned by `PresetDeskTests` and `PresetDraftScenarioTests` (`PresetDeskTests.swift`: the owner's scenario of 2026-12-11 step by step, with what the widgets have after each), the `StoredState` tests in `RoundWidgetTests.swift` (`anEditStaysWithItsPresetOnceSaved`, `turningToAnotherPresetKeepsWhatWasNotSavedOnTheOneLeftBehind`, `restorePresetIsAnEditLikeAnyOther`, `saveSendsBothLooksAndCancelPutsBothBack`, `restoreDefaultsClearsEditsUnlessPresetsAreKept`) and `ShapeOptionTests.everyInlineEditIsSentToTheWidgetOnSave`.

### State, per shape

One `PresetDesk` per shape (`AppModel.rectangleDesk`, `roundDesk`, `inlineDesk`), a plain value (decided 2026-12-11):

| State | Meaning |
|---|---|
| saved: `book` (`PresetBook`: `selected`, `edits`) and `savedLine` | The preset the widget is on, the looks saved over built-in presets by preset id (a preset at its built-in values has no entry), and the line a Round or Inline widget follows. **Only Save changes it, and only it reaches the widgets.** Stored. |
| viewed (`viewed`; `presetID`, `roundPresetID`, `inlinePresetID`) | The card chosen in the strip. Starts on the preset in use. Not stored. |
| drafts (`drafts`, by preset id) | What was changed on a preset and not saved: its look, and the line when that was changed there. A draft equal to what is saved does not exist. **Never stored: a relaunch drops them all.** |
| `look`, `roundLook`, `inlineLook`, `roundLine`, `inlineLine` | The viewed preset's saved-plus-draft. Setting one edits that preset's draft. |

### Rules

| Event | What happens |
|---|---|
| A setting changes (a tick, a radio, a typed or stepped count, the line, Restore preset) | The viewed preset's draft changes. Its card shows it at once. Nothing reaches the widget. |
| What a card draws (`look(forPreset:)`) | Saved plus draft, for every preset, viewed or not. |
| Cancel and Save show (`showsSaveButtons(shape)`, `PresetDesk.showsButtons`) | On a shape's page, exactly while what is viewed differs from what that widget has saved: the viewed preset holds a draft, **or** it is not the preset in use (choosing a preset waits for Save too). |
| Another preset is chosen (`selectPreset`) | It becomes the viewed one. **Nothing is dropped**: the one left behind keeps its draft. An unknown id does nothing. |
| The unsaved mark (`isUnsaved`, `WidgetWords.presetMark`) | A card that holds a draft and is not being viewed has a dashed outline in the accent colour and reads "Name · Unsaved" (spoken "Name, unsaved changes"). The viewed card has the solid outline and no unsaved mark: Cancel and Save say it. The mark's form is one setting, `WidgetWords.unsavedStyle`: `dashedOutline`, `colouredOutline` (solid, purple) or `dot`. |
| "Edited" | A card reads "Name · Edited" (spoken "Name, edited") when the look it draws differs from the preset's built-in look (`isEdited`). On a card that also carries the unsaved mark, "Unsaved" stands in its place: a card has room for one word, and the one that asks for something to be done wins. Saved, it reads "Edited". |
| Save (`saveLook(shape)`) | **The viewed preset of the shape showing, and nothing else**: the book records its look (`selected` becomes it; a look equal to the built-in one clears that preset's entry), the saved line becomes its line, its draft is cleared, both are written to the storage the widgets read, and the widgets rebuild. Drafts on other presets stay, marked; the other shapes are not touched. |
| Cancel (`cancelLook(shape)`) | The viewed preset's draft is dropped and the strip goes back to the preset the widget is on, so that what is viewed is what is saved. If that preset holds a draft of its own, Cancel and Save are still there for it: only its own Cancel drops it. |
| Restore preset (`restorePreset`) | The viewed preset's draft becomes its built-in look. Shown at once, sent by Save, undone by Cancel. Offered only when the viewed preset reads "Edited" (`canRestorePreset`). |
| Another shape's tab | That shape's page has its own saved state, viewed preset and drafts, and the same rule decides its Cancel and Save. |
| Relaunch | Every draft is gone and each strip is on the preset in use. |
| Restore defaults (Settings) | Every draft is dropped. With "lock screen presets" not kept: every look key is removed, so each widget is on Default as built, and the books are emptied and on the first preset. With it kept, looks and books stay. Either way the legend is shown again and Live is off. |

The owner's scenario of 2026-12-11 (`PresetDraftScenarioTests.roundAEditedThenRoundBThenBackSaveThenRectangleA`): Round's Default edited → its preview shows it, Cancel and Save show, the widget keeps the saved values · Clock time viewed → Default is marked "Unsaved", the widget is still on Default · back on Default → Cancel and Save, no mark · Save → the widget has it, nothing unsaved · the Rectangle's Default edited → the same, with the Round widget untouched.


## How a look is stored

Two stores. The **shared store** is the one the widget extension can read (the App Group's defaults, `group.com.samuelfolledo.PathGlance`). The **app's own store** (standard defaults) holds what only the app needs. A port needs one place the widgets read and one for the editor's bookkeeping; the keys below are iOS's.

### The saved looks (shared store)

| Shape | Stored as |
|---|---|
| Rectangle | One key per field: `fontStyle` (string), `widgetDensity` (string), `widgetTimeFormat` (string), `showArrivalOnWidget` (bool), `widgetMaxTimes` (int), `widgetSkipNext`, `widgetShowsPeriod`, `widgetCompress`, `widgetShowsHeader`, `widgetShowsMinutes` (bools), `widgetLines` (int), `widgetFillsRoom`, `widgetShowsUnits` (bools), `widgetUnitStyle` (string), `widgetShowsRide`, `widgetBoldStations`, `widgetBoldTimes`, `widgetPeriodOnEvery` (bools) |
| Round | One key per field: `roundFont`, `roundSkipNext`, `roundShowsPeriod`, `roundShowsMinutes`, `roundShowsFrom`, `roundShowsUnit`, `roundUnitStyle`, `roundShowsRide`, `roundMaxTrains`, `roundLines`, `roundShowsArrival`, `roundLineBelow`, `roundDensity`, `roundUsesRectangleFont`, `roundUsesRectangleSize`, `roundBoldStations`, `roundBoldTimes`, `roundShowsCircle` |
| Inline | One key, `inlineLook`: the look as JSON (below) |
| Lines followed | `roundLine`, `inlineLine`: a station's raw name (`worldTradeCenter`), or absent for the first preferred line |

A missing key reads as the field's default. `widgetLines` and `roundLines` are held to their ranges when read; `roundMaxTrains` to 1…2.

### The books (app's own store)

| Key | Type | Meaning |
|---|---|---|
| `widgetPresetID`, `roundPresetID`, `inlinePresetID` | string | The book's `selected` preset id. |
| `widgetPresetEdits`, `roundPresetEdits`, `inlinePresetEdits` | JSON data | An object from preset id to the look saved over it. |
| `widgetPreviewLive` | bool | The Live switch. |
| `widgetLegendHidden` | bool | The legend was closed. |
| `foldedSections` | (see [Storage](storage.md)) | Which fold cards are folded, by the section ids above. |

Written whenever a book changes.

### A look as JSON

Field names are exactly the ones in the tables above; enums are their raw values. Every field is written; every field is optional when read.

`widgetPresetEdits`, one edited preset (a `WidgetLook` is `font` and `style`):

```json
{
  "packed": {
    "font": "condensed",
    "style": {
      "density": "compact", "timeFormat": "short", "showArrival": false, "maxTimes": 3,
      "skipNext": false, "showsPeriod": false, "compress": false, "showsHeader": true,
      "showsMinutes": false, "showsUnits": true, "unitStyle": "long", "showsRide": false,
      "boldStations": true, "boldTimes": false, "periodOnEvery": false, "lines": 2, "fillsRoom": true
    }
  }
}
```

A `RoundLook` (in `roundPresetEdits`):

```json
{
  "font": "rounded", "skipNext": false, "showsPeriod": false, "showsMinutes": true, "showsFrom": true,
  "showsUnit": true, "unitStyle": "long", "showsRide": false, "maxTrains": 2, "lines": 1,
  "showsArrival": false, "lineBelow": false, "density": "regular", "usesRectangleFont": false,
  "usesRectangleSize": false, "boldStations": true, "boldTimes": false, "showsCircle": true
}
```

An `InlineLook` (the `inlineLook` key, and in `inlinePresetEdits`):

```json
{
  "showsFrom": false, "showsMinutes": true, "skipNext": false, "showsIssueMark": true, "showArrival": false,
  "timeFormat": "full", "maxTrains": 1, "showsPeriod": false, "showsUnits": true, "unitStyle": "short",
  "showsRide": false, "lines": 2
}
```

## Looks saved by older builds

Pinned by `LookMigrationTests`, `StoredLookMigrationTests` (`SignsAndFormatTests.swift`), `SameSettingsMigrationTests` (`SameSettingsTests.swift`), `NewPresetTests.looksSavedBeforeTheOptionsExistedReadAsBefore`, `ShapeOptionTests.aLookSavedBeforeTheseOptionsReadsWithTheirDefaults`.

**The general rule:** a field missing from a stored look reads as its default (`{}` reads as the default look). Numbers out of range are brought into it (`"lines": 9` reads 3, `0` reads 1; Inline `"lines": 5` reads 2).

Fields that are read and never written:

| Shape | Old field or key | Read as |
|---|---|---|
| Rectangle | `onlyFirstLine` (JSON), `widgetOnlyFirstLine` (key): "Show only my first line" | `lines` 1 and `fillsRoom` false, unless `lines` / `fillsRoom` are stored themselves |
| Rectangle | `thirdLine`, `widgetThirdLine`: "Show a third line of trains" | `lines` 3 (drawn as 2 while the station row is shown); with both ticks, 1 |
| Rectangle | neither tick | `lines` 2 |
| Rectangle | a damaged tick (`"onlyFirstLine": "yes"`) | off |
| Rectangle | no `maxTimes`, or `null` | 8 |
| Inline | `bothLines`: "Show two lines" | `lines` 2, unless `lines` is stored |
| Round | `content` (JSON), `roundContent` (key): the kind of face | the settings that face stood for, below; an unknown value (`badge`, `thereBy`, `ring`, `waitAndTime`) reads as `minutes` |

The two Rectangle keys and `roundContent` are removed the next time a look is saved.

What a Round face stood for, used only for a field that is itself missing:

| `content` | `showsMinutes` | `showsFrom` | `showsUnit` | `maxTrains` | `lines` | `showsArrival` | `lineBelow` |
|---|---|---|---|---|---|---|---|
| `minutes` (or none) | true | true | true | 1 | 1 | false | false |
| `clock` | false | true | true | 1 | 1 | false | false |
| `nextTwo` | true | true | true | 2 | 1 | false | false |
| `twoLines` | true | false | true | 1 | 2 | false | false |
| `arrival` | always false, whatever is stored | true | true | 1 | 1 | true | false |
| `bigNumber` | true | false | false | 1 | 1 | false | true |

So a look saved on an older preset draws as it did and its preset does not read "Edited" (`SameSettingsMigrationTests.anOlderRoundPresetReadsAsThePresetItWas`).

## Working the books out at launch

`AppModel.loadPresets`, `PresetBook.retiring`, `PresetBook.resolve`. Pinned by `RetiredPresetTests`, `DefaultPresetTests` (`DefaultPresetAndDotsTests.swift`), `StoredDefaultPresetTests`, and the `PresetBook` tests in `RoundWidgetTests.swift`.

### 1. Fold removed presets into their stand-ins (Round and Inline)

`retiring(retired, storedID, storedEdits)` for each pair old → target (`minutes` → `default` on Round, `clock` → `default` on Inline):

1. Take the old preset's saved edits out of the edits.
2. If the stored id is the old one: the id becomes the target, and the target's edits become the old one's (replacing any of the target's own; with none, the target is as built).
3. Otherwise, if the old one had edits, the target has none of its own, and the target is not the stored id: the target takes them.
4. Otherwise they are dropped.

A phone that never had the old preset gets back what it stored. Doing it twice gives the same as once.

### 2. Resolve each book

`resolve(saved, storedID, storedEdits, custom, builtIn, fallback)`, where `saved` is the look the widget is drawing, `custom` is the one spare custom look much older builds kept (Rectangle and Round only), and `fallback` is the first preset. In every case, stored edits for presets that no longer exist, or that equal the built-in look, are dropped.

| Case | Result |
|---|---|
| The stored id names a preset this build does not have | `selected` = the first preset, as built unless it has stored edits of its own. What the widget shows is not kept. |
| The stored id names a preset this build has | `selected` = it, and the saved look is recorded as that preset's look: what the widget draws wins over a stale book. |
| No stored id, and the saved look equals a built-in look | `selected` = the first such preset. The spare custom look becomes edits on the first preset, unless the first preset is the one selected or the custom look equals it as built. |
| No stored id, and the saved look matches nothing | `selected` = the first preset, with the saved look as its edits. |

### 3. Afterwards

- The old custom keys (`customWidgetPreset`, `customRoundPreset`: JSON `{ "look": …, "savedAt": … }`) are removed.
- The three books are written back, so the next launch finds nothing to move.
- If the look of any book's selected preset now differs from the saved look in the shared store (a removed preset), all three selected looks are written to the shared store and the widgets are told to rebuild.
- The launch argument `-resetWidgetLooks YES` removes every look and book key first, so a test starts from the built-in looks.

## The legend

`WidgetWords.legend`, `legendTips`, `LegendBanner`. A grey banner over the settings listing what each mark means. Its X hides it for good on every shape (`widgetLegendHidden`); "Widget legend" under About in Settings and Restore defaults bring it back. Pinned by `LegendTextTests` (`TimeFormatTests.swift`) and `LegendEntryTests` (`SignsAndFormatTests.swift`).

| Shape | id | Symbol | Title | Subtitle |
|---|---|---|---|---|
| Rectangle | `legend-refresh` | clockwise arrow | Refresh button | Refreshes the times shown. |
| Rectangle | `legend-small` | outline warning sign | Outline warning sign | Small issue or short delay |
| Rectangle | `legend-big` | filled warning sign | Filled warning sign | Big issue or long delay |
| Rectangle | `legend-arrival` | right arrow | 7:16→7:35 | Arrival time at that line's last stop. |
| Round | `legend-now` | clock | Now | Under a minute away. |
| Round | `legend-small`, `legend-big` | as above | as above | as above |
| Round | `legend-from` | up arrow | JSQ above the number | The station you leave from. |
| Inline | `legend-from` | right arrow | JSQ → 33rd | Your station, then the line's last stop. |
| Inline | `legend-arrival` | right arrow | 9:20 → 9:42 | Arrival time at that line's last stop. |
| Inline | `legend-small`, `legend-big` | as above | as above | as above |
| Inline | `legend-fit` | scissors | Fewer trains than you set | The line ran out of room. |

What an entry explains on a press and hold (title = the entry's title):

| id | Tips |
|---|---|
| `legend-refresh` | "Tap the top row of the widget to read PATH's live times again. The time beside the symbol is when they were last read." / "It reads Schedule when only the schedule is shown. iOS ignores the tap while the phone is locked." |
| `legend-small` | "Something small: the line is 10 to 29 minutes late, PATH's live feed shows none of its trains, or PATH has posted an issue that does not stop trains." / the place sentence |
| `legend-big` | "Something big: a delay of 30 minutes or more, or a PATH issue that says trains are suspended, not running, skipping a station or sharing one track." / the place sentence + " A suspended line reads Suspended in place of its times." |
| `legend-arrival` | "The time after the arrow is when that train reaches the last stop of its line." / "Only the first train on a line has it." |
| `legend-now` | "The next train leaves in under a minute." / "It is written as a word because 0 min would read as a mistake." |
| `legend-from` (Round) | "The small code on top is the station the trains leave from." / "The line they run on moves under the number." |
| `legend-from` (Inline) | "The line starts with your station's code, then an arrow, then the last stop of the line the trains run on." |
| `legend-fit` | "The line above the clock is short. When the trains you asked for do not fit, one is dropped at a time until the text fits." / "No text is ever cut off part way." |

The place sentence, by shape: Rectangle "It stands left of the line's name, or left of From when it is about the station you leave from."; Round "It leads the small top row of the circle, or sits alone at the top when there is no top row."; Inline "It leads the line, after the date. Show a warning sign, under Layout, turns it off."

The banner as a whole explains itself too: title "Legend", "What each mark in this widget means." / "The X closes it for good. Widget legend, under About in Settings, brings it back."
