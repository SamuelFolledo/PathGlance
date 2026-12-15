# Widget rules

> **What:** the three lock screen widgets as language-neutral rules: when each is drawn, what text it writes, and how the text is fitted to its room. Written so the widgets can be rebuilt without reading Swift. · **Code:** `WidgetPlanner`, `WidgetTimeline` (`Shared/WidgetPlanner.swift`), `Board`, `BoardLine`, `BoardRow`, `CompactTimes`, `WidgetStyle`, `BoardPlan.board(at:)` (`Shared/Board.swift`), `WidgetFontStyle`, `BoardHeader`, `AppLink`, `RefreshBoardIntent` (`Shared/WidgetSupport.swift`), `BoardWidgetView` (`Shared/BoardWidgetView.swift`), `RoundLook`, `RoundFace` (`Shared/RoundWidget.swift`), `RoundWidgetView` (`Shared/RoundWidgetView.swift`), `InlineLook`, `InlineFace` (`Shared/InlineWidget.swift`), `InlineWidgetView` (`Shared/InlineWidgetView.swift`), `InlineRoom` (`PathGlance/Features/Widget/InlineRoom.swift`), `StripMetrics` (`PathGlance/DesignSystem/UI/Carousel/StripMetrics.swift`), `SharedFeed` (`Shared/SharedFeed.swift`), the three providers in `PathGlanceWidget/PathGlanceWidget.swift`

Companion pages: every preset and setting is in [Presets and settings](presets-and-settings.md); the Widget tab as a screen is in [Widget and Settings](../app/widget.md); how the trains, live times and issues behind a board are worked out is in [Data](data.md). This page starts from a finished list of trains per line and says what is written and drawn.

## Summary

- **One plan, many frames.** Each widget builds one plan (station, lines, trains, signs) and draws it at a list of moments: exact for two hours, clock times only for two more, then "open the app".
- **A line of text is a pure function** of the trains, the moment and the look. Every format has exact outputs in the tables below, each taken from a unit test.
- **Rectangle: a train is dropped before text is cut, and text is never shrunk.** The widget tries the most trains per line first and draws the first block of lines whose width fits the room. The room is what the widget measured on the phone, else the slot less the system's margins measured on the owner's phone (`LockScreenRoom`, 2026-12-14): 158 by 60 points in a 172 by 76 slot (measured: 7 at each side, 8 above and below), 146 by 56 in a 160 by 72 slot (assumed; the slot's share, 145 by 57, from 2026-12-11).
- **Round: one circle, 60 (or 57; 56 until 2026-12-11) points across, three small rows at most.** Settings compete for the rows in a fixed order of priority; text shrinks to the circle.
- **Inline: one line of text that iOS draws.** The widget offers the line with fewer and fewer trains and the first that fits is drawn.
- **One warning sign in two weights**, placed differently on each shape.
- A port needs its own text measurer. Each fitting rule below says exactly which string is measured in which font.

## Words used on this page

| Word | Meaning |
|---|---|
| Board | The trains of one station at one moment: `station`, up to three `rows` (one per line), a `stationSign`, and the fields that steer filling (below). |
| Row (`BoardRow`) | One line's upcoming trains before they are cut to what fits: `label` ("33rd"), `target` (the station the line ends at), `times` (departure moments, soonest first), and the format fields copied from the look. |
| Line (`BoardLine`) | One row of text on the Rectangle: a row cut to a number of trains, or a continuation of the row above with an empty label. |
| Look | The settings of one widget. Shapes: `WidgetLook` (Rectangle), `RoundLook`, `InlineLook`. Field tables are in [Presets and settings](presets-and-settings.md#the-three-looks). |
| Sign | `DelayLevel`: `none` (0), `minor` (1, the outline sign), `major` (2, the filled sign). Compared by that number; "the heavier" is the larger. |
| Line label | A station's short code as a line's name: NWK, HAR, JSQ, GRV, EXP, WTC, NEW, HOB, CHR, 9th, 14th, 23rd, 33rd (`Station.lineLabel`). |
| Short name | A station's name in the Rectangle's top row: Newark, Harrison, J Sq, Grove, Exch Pl, WTC, Newport, Hoboken, Chris St, 9th, 14th, 23rd, 33rd (`Station.shortName`). |

All clock times are written in New York time (`PathTime.calendar`), 12-hour.

## The planner and the timeline

`WidgetPlanner.plan`, `WidgetTimeline`

### What a widget does when the system asks for a timeline

iOS asks each widget for a list of dated drawings (a timeline) and a date to ask again. Each of the three widgets does the same steps on its own:

1. **Read the look** it was last saved with, and for Round and Inline the line it follows (see [storage](presets-and-settings.md#how-a-look-is-stored)). Round first fills in the font and size it takes from the Rectangle, if set to (`RoundLook.resolved`).
2. **Choose the station** (`WidgetPlanner.station`): the station picked by hand; else the nearer-in-time of the widget's own location fix and the station the app last saved (the fix wins only when it is newer than the saved station and close enough to PATH to name a station); else Journal Square.
3. **Build the plan** (`WidgetPlanner.plan`). With no downloaded schedule there is no plan: go to "No schedule yet" below. Otherwise the plan holds, per line, the upcoming trains with live times applied, each line's sign and status, and the station's sign. How that is worked out is in [Data](data.md). The board style handed to the planner differs by shape:
   - Rectangle: its own `WidgetStyle`, whole.
   - Round: a default `WidgetStyle` with only `skipNext`, `showArrival` (when the arrival is drawn, `drawsArrival`) and `showsRide` (when the ride is drawn, `drawsRide`) taken from the look (`RoundLook.boardStyle`).
   - Inline: a default `WidgetStyle` with `skipNext`, `showArrival` = arrival on and not counting minutes, `showsRide` = ride on and counting minutes (`InlineLook.boardStyle`).
   - So a Round or Inline board is always a clock-time board with two lines asked for. The face works the waits out itself from the frame's date.
4. **Make the frames** (`WidgetTimeline.frames`), one per moment, and wrap each in the shape's entry.
5. **Ask to be rebuilt** at `now + 30 minutes` when live times are on, `now + 60 minutes` when they are off (`WidgetTimeline.reloadDate`).

The three widgets are rebuilt at the same moment and share one look at PATH's two feeds (`SharedFeed.look`): the first asks, the others wait for its answer, and the answer, a failure included, is kept for 120 seconds (`SharedFeed.widgetAge`; the app uses 20 seconds, `appAge`). Only the widget that made the request writes what it learned. A live answer older than 30 minutes (`liveLifetime`) no longer counts as live. Pinned by `LiveFeedAgeTests` and `TimelineTests.aLookTellsLiveTimesFromTheScheduleAlone` (`CorrectnessTests.swift`).

### The moments

Inputs: the plan, `now`, and `everyMinute` (true when the widget counts minutes: Rectangle `showsMinutes`, Round `showsMinutes`, Inline `showsMinutes`).

Constants: `horizon` = 2 hours, `tail` = 2 hours, `trusted` = 45 minutes, `grace` = 60 seconds (a train stays on the board for a minute after it leaves).

1. **Departure moments** (`BoardPlan.refreshDates(from:horizon:maxCount:)`): for every train of every line, `train time + 60 s`, kept when it is later than `from` and no later than `from + horizon`; duplicates removed, sorted, at most `maxCount`. The list starts with `from` itself.
2. **Exact part.** Departure moments from `now` over the horizon (at most 200). When `everyMinute`, add `now` and every whole minute after it up to `now + horizon` inclusive (`RoundFace.minuteDates`: the first is the next multiple of 60 seconds, then every 60 seconds). Sort, remove duplicates. Each is a moment with `isStale = false` and `isEstimate = (date − now > 45 minutes)`.
3. **Stale part.** Departure moments from `now + horizon` over the tail, at most 80, each with `isStale = true`, `isEstimate = true`. The first of them is `now + horizon` itself, which can also be the last exact moment: the list is sorted but that one date may appear twice.
4. **Last.** One moment at `now + horizon + tail` with `isStale`, `isEstimate` and `isLast` all true.

Examples (`TimelineTests.aMinuteTimelineCoversTheWholeHorizonAndEndsWithoutACount`): from 7:58 with `everyMinute`, there are at least 120 exact moments, the first is `now` and is not an estimate, a train at 8:03 gives a moment at 8:04:00, every stale moment is at or after `now + 2 h`, exactly one moment is last, and the first moment more than 45 minutes out is an estimate. `RoundWidgetTests.redrawsEveryWholeMinute`: from a start that is not on a whole minute, five minutes ahead gives 6 dates, the first the start itself and the rest on whole minutes.

### The frames

A frame is `date`, `board` (absent on the last), `isStale`, `isLast` (`WidgetTimeline.Frame`). For each moment:

- `board = plan.board(at: date, stale: isStale, estimate: isEstimate)`, except the last frame, which has none.
- A stale board has `minutesFrom` removed from every row, so every line writes clock times. `board.isEstimate` is true when live times were wanted and could not be had, or the moment is an estimate or stale. Nothing draws `isEstimate` today (the "~" it stood for was removed on 2026-12-02); it is kept for whatever replaces the mark.

Pinned by `WidgetFrameTests` (`WidgetAndSettingsWordsTests.swift`): one frame per moment, only the last has no board, the first frame's board equals the plan's board at `now`.

### What each shape draws in each kind of frame

| Frame | Rectangle | Round | Inline |
|---|---|---|---|
| Exact | The board with its look. Top row's right side: the time live times were read (see below). | The face for the look at the frame's date. | The face for the look at the frame's date. |
| Stale (not last) | The same look; lines read clock times because the board has no `minutesFrom`. Top row's right side reads "Schedule". | The look's stale form (`RoundLook.stale`): `showsMinutes` off, `lines` set to the number of lines it was drawing, `showsArrival` set to whether the arrival was being drawn. So the circle keeps its rows and writes clock times. | The look's stale form (`InlineLook.stale`): `showsMinutes` off, `showArrival` kept only if it was on while clock times were chosen. |
| Last | No board: the text "Open PathGlance to refresh" (`WidgetTimeline.openApp`). | "Open app" (`openAppShort`). | "Open PathGlance" (`openAppInline`). |
| No schedule yet | One frame at `now`: "Open PathGlance to download the schedule" (`noSchedule`). | One frame: "Open app". | One frame: "Open PathGlance". |

- **No schedule yet:** the single frame is followed by a request to be rebuilt at `now + 30 minutes` (`WidgetTimeline.retry`).
- **The Rectangle's message** is drawn in the look's body font, up to 3 lines, leading-aligned, and may shrink to 0.6 of its size. With no board and no message it reads "No schedule" (`BoardHeader.noSchedule`).
- **A board with no trains** (no line has a train left): the Rectangle draws its top row, if shown, and "No upcoming trains" under it; the circle reads "No trains" (spoken "No upcoming trains"); the line reads "No PATH trains" (`InlineFace.noTrains`).
- **An arrival that waited for clock times does not appear because a frame is stale** (`WidgetFrameTests.theInlineLookGoneStaleWritesClockTimes`, `RoundLineCountTests.aLateEntryKeepsTheRowsItHad`).

### The time in the Rectangle's top row

- `shownAt` = when PATH's live feed last answered, if live times are on; `now` (when the widget was built) if live times are off (`WidgetTimeline.shownAt`). With live times on and no answer in the last 30 minutes it is absent.
- A frame's `fetchedAt` = absent for a stale frame that is not the last, otherwise `shownAt` (`WidgetTimeline.fetchedAt`).
- The row writes `fetchedAt` as "9:16 AM", or "Schedule" when it is absent (`BoardHeader.updated`).

Examples (`WidgetFrameTests.theHeadersTimeIsWhenLiveTimesWereReadOrWhenItWasDrawn`, `aStaleFrameHasNoUpdatedTimeAndTheLastOneKeepsIt`): live on and read at T gives T; live on and not read gives none; live off gives `now`; a stale frame gives none; the last frame keeps it.

### When live times cannot be read

- **Rectangle:** the top row's right side reads "Schedule" in place of the time. With the top row hidden nothing says it.
- **Round and Inline:** nothing is shown for it (**Open:** whether they should say anything, see [Widget and Settings](../app/widget.md#open-questions)).
- A wait from the schedule alone is written like any other (`TimelineTests.aWaitFromTheScheduleAloneCarriesNoMark`).

### Taps

| Where | What it does |
|---|---|
| Rectangle, top row (the whole row, the gap between its two texts included) | Runs `RefreshBoardIntent`, which does nothing itself: the system rebuilds the widget's timeline after any widget button runs. Ignored by iOS while the phone is locked. |
| Rectangle, a line of trains (the block's height is split equally between the board's lines at its `perLine` count, one target each) | Opens `pathglance://line?from=<station>&to=<station>` (`AppLink.line`), the raw names of the station and of that line's last stop (for example `journalSquare`, `thirtyThirdStreet`). The app opens that line's train list. A continuation row links to the same line. |
| Round, Inline (anywhere) | Opens the same link for the line the widget follows, or the board's first line when it follows none or that line is not on the board. No link with no board or no lines (`AppLink.line(board:following:)`, `WidgetFrameTests.aTapOpensTheLineFollowedOrTheBoardsFirst`). |

## The text of a line

`CompactTimes`, `BoardLine.timesText`, `BoardLine.text`

A Rectangle line reads `<label> <times text>`, or only the times text on a continuation row (empty label). The warning sign is drawn before it and is not part of the text. The times text is the first that applies:

1. The line is suspended: `Suspended`.
2. The line counts minutes (`minutesFrom` is set): the waits (below).
3. Otherwise: the clock times (below).

### Clock times

`CompactTimes.string(times, arrivalOfFirst, format, showsPeriod, compress, arrow, periodOnEvery)`

Inputs: the times in order; optionally the first train's arrival at its last stop; `format` `full` or `short`; `showsPeriod`; `compress`; the arrow (`→`, or ` → ` on Inline when not compact); `periodOnEvery`.

1. No times: the empty string.
2. Make the list of moments in reading order: each time, with the arrival inserted straight after the first time.
3. The joiner before each moment: nothing before the first; the arrow before the arrival; before any later time a space when `format` is `short`, otherwise `, ` (or `,` when `compress`).
4. How a moment is written: `h:mm` with a 12-hour hour and no leading zero (`12:05` for 00:05). In `short` format the hour is dropped when it equals the hour written just before it: `:mm`. The arrival takes part in this: its hour is compared with the first time's, and the second time's with the arrival's.
5. With `showsPeriod`: ` AM` or ` PM` (hour under 12 is AM) is written after a moment when it is the last moment, or the next moment is on the other side of noon or midnight, or `periodOnEvery` is on.

| Times | Options | Output | Test |
|---|---|---|---|
| 7:10 7:30 7:50 8:00 8:10 PM | short | `7:10 :30 :50 8:00 :10` | `CompactTimesTests.shortFormDropsARepeatedHour` |
| 7:10 7:30 7:50 | full | `7:10, 7:30, 7:50` | `CompactTimesTests.fullFormWritesEveryTime` |
| 7:10 7:30, arrival 7:33 | full | `7:10→7:33, 7:30` | `CompactTimesTests.arrivalFollowsTheFirstTime` |
| 7:10 7:30, arrival 7:33 | short | `7:10→:33 :30` | same |
| 7:50 8:10 8:30, arrival 8:13 | short | `7:50→8:13 :10 :30` | `TimeEdgeTests.anArrivalInTheNextHourWritesItsHour` |
| 7:50 8:10 8:30, arrival 8:13 | full, compress | `7:50→8:13,8:10,8:30` | same |
| 11:40 11:55 PM, 12:10 12:25 AM | full, period | `11:40, 11:55 PM, 12:10, 12:25 AM` | `TimeEdgeTests.thePeriodClosesEachSideOfMidnight` |
| the same | short, period | `11:40 :55 PM 12:10 :25 AM` | same |
| the same | short | `11:40 :55 12:10 :25` | same |
| 7:10 7:30 AM, arrival 7:33 | full, period | `7:10→7:33, 7:30 AM` | `TimeEdgeTests.anArrivalInTheSameHalfOfTheDaySharesOnePeriod` |
| the same | short, period | `7:10→:33 :30 AM` | same |
| 11:50 AM 12:05 PM, arrival 12:13 PM | full, period | `11:50 AM→12:13, 12:05 PM` | `TimeEdgeTests.anArrivalAcrossNoonOrMidnightGetsItsOwnPeriod` |
| the same | short, period | `11:50 AM→12:13 :05 PM` | same |
| 11:50 PM 12:10 AM, arrival 12:13 AM | full, period | `11:50 PM→12:13, 12:10 AM` | same |
| 11:50 AM 11:58 AM 12:05 PM, arrival 12:13 PM | full, period | `11:50 AM→12:13 PM, 11:58 AM, 12:05 PM` | same |
| 11:50 AM 12:05 PM, arrival 12:13 | full | `11:50→12:13, 12:05` | same |
| 9:20 9:30 9:40 9:50 AM | full, period, on every | `9:20 AM, 9:30 AM, 9:40 AM, 9:50 AM` | `PresetTableTests` (Night owl) |
| none | any | (empty) | `TimeEdgeTests.noTimesWriteNothing` |

Single times: `CompactTimes.clock` gives `12:05` for 00:05; `clockWithPeriod` gives `12:05 AM`, `12:00 PM`, `7:05 PM` (`CompactTimesTests.clocksUseTwelveHourNewYorkTime`).

### Waits

`CompactTimes.minutes(times, from, format, compress, ride, arrow)`

Inputs: the times; `now` (the frame's date); `format` `long`, `short` or `bare`; `compress`; optionally the first train's ride in minutes; the arrow.

`format` comes from two settings (`WaitFormat(shows:units:)`): units off gives `bare` whatever the style; units on gives `long` for "hr min" and `short` for "h m".

For each time, with `wait` = seconds from `now` and `minutes` = `wait / 60` rounded down:

1. `wait < 60` (a train already gone but still inside its minute of grace included): `Now`.
2. `bare`: the minutes, an hour or more included (`80`).
3. Under 60 minutes: the first such wait carries the unit (`20 min`, `20m`), later ones are the number alone.
4. 60 minutes or more: the first such wait is written in full (`1 hr 20 min`, `1h 20m`, or `1 hr`, `1h` on the hour); later ones write the hours with their unit and then the minutes alone (`1 hr 50`, `1h 50`, or `2 hr`, `2h` on the hour).
5. After the first wait only, when there is a ride: the arrow and the ride as a duration in the same format (`→23 min`, `→23m`, `→23`; an hour or more as `1 hr 15 min`). It follows `Now` too.
6. Join with `, `. With `compress`, remove every space from the result.

A wait is never written as a clock time.

| Waits (minutes) | Options | Output | Test |
|---|---|---|---|
| 20, 50, 80, 110 | long | `20 min, 50, 1 hr 20 min, 1 hr 50` | `WaitListTests.theUnitIsSaidOnceForMinutesAndOnceForHours` |
| 20, 50, 80, 110 | short | `20m, 50, 1h 20m, 1h 50` | same |
| 60, 120, 150 | short | `1h, 2h, 2h 30` | same |
| 65, 120 | long | `1 hr 5 min, 2 hr` | same |
| 0.5, 10, 20 | short | `Now, 10m, 20` | same |
| 20, 50, 80 | bare | `20, 50, 80` | `WaitListTests.withoutUnitsEveryWaitIsBareMinutes` |
| 20, 50, ride 23 | bare | `20→23, 50` | same |
| 20, 50, 80, 110 | short, compress | `20m,50,1h20m,1h50` | `WaitListTests.compactTextTakesEverySpaceOut` |
| 20, 50, 80, 110 | long, compress | `20min,50,1hr20min,1hr50` | same |
| 20, 50, ride 23 | short, compress | `20m→23m,50` | same |
| 20, 50, ride 23 | short | `20m→23m, 50` | `WaitListTests.theDurationFollowsTheFirstWaitWithAnArrow` |
| 20, 50, ride 23 | long | `20 min→23 min, 50` | same |
| 20, 50, ride 75, arrow ` → ` | long | `20 min → 1 hr 15 min, 50` | same |
| −30 s, 59 s | long | `Now, Now` | `TimeEdgeTests.minutesAtTheirEdges` |
| 60 s, 119 s, 120 s | long | `1 min, 1, 2` | same |
| 59 min 59 s, 60 min | long | `59 min, 1 hr` | same |
| 60 min, 75 min | long | `1 hr, 1 hr 15` | same |
| 30 s, 60 min | long | `Now, 1 hr` | same |
| 55, 75 | long / short / bare | `55 min, 1 hr 15 min` / `55m, 1h 15m` / `55, 75` | `RoundOptionTests.minutesAreWrittenForReading` |
| Now, 14, 24 then ride 22 on two trains | long | `Now, 14 min, 24` and `Now→22 min, 14 min` | `NowHidesNothingTests.theRectangleAndTheLineAboveTheClockKeepEveryTrain` |

One wait alone (`CompactTimes.wait(seconds, format)`): 59 s is `Now` in every format; 4 min 30 s is `4 min`; 4 min is `4m` short and `4` bare; 65 min is `1 hr 5 min`, `1h 5m`, `65`. A duration (`CompactTimes.duration(minutes, format)`): 60 is `1 hr`, 120 short is `2h`, 0 is `0 min` (`WaitFormatTests.oneWaitInEveryForm`).

### From the look to a Rectangle line

`BoardPlan.board(at:)` copies the Rectangle's `WidgetStyle` onto every row:

| Row field | From the style |
|---|---|
| `timeFormat` | `timeFormat` |
| `showsPeriod`, `periodOnEvery` | the same names |
| `compress` | `compress` |
| `minutesFrom` | the frame's date when `showsMinutes`, else absent |
| `waitFormat` | from `showsUnits` and `unitStyle` |
| `arrival` | the first train's arrival at the line's last stop, only when `showArrival` and not `showsMinutes` |
| `ride` | minutes from the first train's departure to its arrival at the last stop, rounded to the nearest minute and never below 0, only when `showsRide`. It is the schedule's ride, not a live figure. Written only while minutes are counted. |

- **Compact text is one switch** (`WidgetStyle.isCompact`): turning it on sets `compress = true` and `timeFormat = short`; off sets `compress = false` and `timeFormat = full`. It reads as on when either is set. In a line of waits, spaces are removed when the line is compact in either sense (`BoardLine.isCompact`). On the Rectangle, letters are also set 0.5 points closer when `compress` is on.
- **Skip the next train:** of the trains still to leave (time at or after the frame's date), the first is dropped when more than one is left; otherwise the list is unchanged, so the last train of the night still shows. Applied when the board is built, to every line.

Option combinations on a Rectangle line, at Journal Square with trains at 7:10 and 7:20 (9 and 19 minutes away) and a 23-minute ride (`ShapeOptionTests`, `WidgetOptionTests.swift`):

| Setting | Line |
|---|---|
| minutes, units on, hr min | `33rd 9 min, 19` |
| minutes, h m | `33rd 9m, 19` |
| minutes, units off | `33rd 9, 19` |
| minutes, ride | `33rd 9 min→23 min, 19` |
| minutes, ride, h m | `33rd 9m→23m, 19` |
| clock times, ride on | `33rd 7:10, 7:20` (the ride waits for minutes) |
| minutes, h m, compact | `33rd 9m,19` (`CompactTextTests.compactWaitsLoseTheirSpacesOnEveryShape`) |
| minutes, three trains | `33rd 9 min, 19, 29`; a minute later the first two read `8 min, 18` (`RoundOptionTests.theRectangleCountsMinutes`) |

What every Rectangle preset reads on the sample trains is the `reads` column of `PresetTableTests.rectangles`, copied into [Presets and settings](presets-and-settings.md#rectangle-presets).

## Rectangle: fitting

`BoardWidgetView`, `Board.lines(perLine:)`, `Board.counts(cap:)`, `WidgetFontStyle`, `StripMetrics.rectangleContentSize`

### The room

**Measured on nine screens on 2026-12-15** (slots, rooms and margins per phone, and where Apple's table is wrong): [Lock screen metrics](lock-screen-metrics.md). Not used by the previews yet; that is question C1 there.

| | Widest phones (screen 430 points wide or more) | Other phones |
|---|---|---|
| Slot (the size iOS documents for the widget) | 172 × 76 | 160 × 72 |
| Margin iOS keeps inside the slot | 7 at each side, 8 above and below (the room measured by the widget on a 440-point phone, 2026-12-14, less the 430 row's slot, which is assumed for 440) | the same points (assumed, not measured) |
| Room the widget's view is laid out in | 158 × 60 | 146 × 56 in 160 × 72, 143 × 56 in 157 × 72 (assumed: the slot less the same margins, `LockScreenRoom.margins`; the slot's share, 145 × 57, from 2026-12-11 to 2026-12-14; the widget's own measurement on the phone wins when there is one) |

- **Measured by the widget on the owner's iPhone 17 Pro Max** (440 × 956, copied from Settings › Widget room (debug) on 2026-12-14): "Rectangle room: Measured 158 × 60 on a 440-point screen. Believed: the previews use it (slot 172 × 76). Round room: Measured 60 × 60 on a 440-point screen. Believed: the previews use it (slot 76 × 76)." So 14 × 16 less than the Rectangle's slot and 16 × 16 less than the Round's.
- **Those margins are the system's, not ours** (2026-12-14). The note of the room (`RoomNote`) stands at the root of each widget's view (`BoardView`, `RoundView`), in a `ZStack` with nothing of ours around it: no padding, no frame, and the container's background is clear (`containerBackground(.clear, for: .widget)`), which adds none. The widget does not turn off the system's content margins (`contentMarginsDisabled` is not used: the owner chose on 2026-12-04 to keep the margin iOS gives). What iOS leaves inside the slot is its own default content margin for lock screen widgets, 7 and 8 points here; Apple documents no number for it. With no measurement on a phone, the previews use the slot less these margins (`LockScreenRoom.assumedRoom`), which on a 440-point phone is exactly what was measured. Tests: `LockScreenRoomTests.withNoMeasurementTheRoomIsTheSlotLessTheSystemsMarginsMeasuredOnTheOwnersPhone`, `aMeasurementOnThisScreenIsBelievedAndUsed`.
- **What was measured, on what, and what is assumed** (2026-12-14, `LockScreenRoom.measured`):

  | Phone | Screen | Slot | Room measured by the widget | Source |
  |---|---|---|---|---|
  | iPhone 17 Pro Max (the owner's) | 440 × 956 | 172 × 76 and 76: **assumed**, Apple's for 430 × 932 (440 is not in Apple's table) | Rectangle **158 × 60**, Round **60 × 60** | Settings › Widget room (debug), copied by the owner |
  | iPhone 17, 17 Pro (402 × 874), iPhone Air (420 × 912), iPhone 17e, SE (375 × 667), any iPad | | Apple's, or the nearest listed row | **not measured** | no way found to draw a lock screen widget in a simulator without placing it by hand |

  **Apple says** (HIG, Widgets, read 2026-12-14): the slots above, and "widgets use smaller margins on the desktop on Mac and on the Lock Screen, including in StandBy"; the standard margin elsewhere is 16 points (11 for tight layouts). WidgetKit: `contentMarginsDisabled()` turns off "default content margins" the system "automatically" adds "for each context". **No number is published for the lock screen's margins, and nothing says whether they are points or a share of the slot.**

  **Points or a share?** On the one phone measured both read the same: 14 and 16 points less than 172 × 76 is also 92% and 79% of it. Over Apple's slots the two rules differ by under 2 points (1.2 × 0.8 on a 157 × 72 slot, 1.6 × 1.7 on 153 × 68: `LockScreenRoom.shareRoom`, `LockScreenRoomTests.pointsOrAShareOfTheSlotDifferByUnderTwoPointsOnEveryListedSlot`), so no preview would change by a train. Points are kept, as SwiftUI states content margins in points. Telling them apart needs the room measured on a phone with a 72-point slot (an iPhone 17 or 17 Pro).

  **Why no simulator was measured** (tried 2026-12-14): the widget notes its room only when iOS draws it on the lock screen, and a simulator draws no lock screen widget until one is placed on its lock screen by hand (long press, Customize, add); `simctl` has no way to place one or to tap, its lock screen settings are not files a script can write, and XCUITests were not to be used. Xcode's widget previews (`#Preview(as: .accessoryRectangular)`) would draw it at the system's size, but only inside Xcode.
- The widget does not ask iOS for the whole slot.
- **The widget's own notes on the owner's phone (440 points, 2026-12-13):** Round 60 × 60, the 76 slot less 8 at each side, as the photo shows. Rectangle 158 wide (two more than the photo's 156); its height was the content's (36) until the note was made to fill the room the same day. Its height, 60, was measured on 2026-12-14 (above).
- **Width decides what fits. Height decides nothing:** nothing is dropped or shrunk for height. Text taller than the room runs into the margin and is cut only at the slot's edge. Every preset is at most 60 points tall in 156 points of width; Large, Next train and Next two are 57 points tall in 145 and in 142, exactly the 57 assumed for other phones since 2026-12-11 (one over the 56 assumed before) (`RectangleFitTests.everyPresetFitsTheRoomOnEveryPhone`). No font at any size with any option is taller than the slot (`noFontAtAnySizeIsCutWithEveryOptionThatAddsHeight`).

### The rows

A vertical stack, leading-aligned, no spacing between the top row and the block of lines:

1. **The top row**, when `showsHeader` is on. See [The top row](#the-top-row).
2. **The block of lines**: one text of up to three lines, or "No upcoming trains".

How many lines of trains are drawn (`WidgetStyle.lineCount`):

| Station row | Font Size | Lines asked for (`lines`) | Lines drawn |
|---|---|---|---|
| shown | any | 1 | 1 |
| shown | any | 2 or 3 | 2 |
| hidden | Compact or Regular | 1, 2, 3 | as asked |
| hidden | Extra large | 1 | 1 |
| hidden | Extra large | 2 or 3 | 2 |

- A third row needs the station row hidden and a size below Extra large (`hasRoomForThree`). The number asked for is kept either way.
- The station may have fewer lines with trains than were asked for. Then fewer rows have a name, and free rows may be filled (next section).
- Space between two lines of the block: 0 with the station row shown or with three lines; with the station row hidden and one or two lines, 4 points (6 at Extra large).

### Fill the room, and which trains each line gets

`Board.lines(perLine: count)` turns the rows into lines with `count` trains each. The board carries four fields that steer it:

| Field | Type | Default | Meaning |
|---|---|---|---|
| `singleLine` | bool | false | Fill the room is off: no row is ever filled. |
| `fillRows` | int | 2 | How many rows the lines may take in all. |
| `fillCap` | int or none | none | The most trains the line that carries on names over all its rows. None is as many as fit. |
| `lineCap` | int or none | none | The most trains a line that stays on one row names while another carries on. None leaves it to the count. |

How the board is built from the style and the lines that have a train coming (`BoardPlan.freshBoard`), first case that applies:

| Case | `rows` | `singleLine` | `fillRows` | `fillCap` | `lineCap` |
|---|---|---|---|---|---|
| No line has a train | none | false | 2 | none | none |
| One line asked for (`lineCount == 1`), fill on | the first line, up to 24 trains | false | 3 if a third row has room, else 2 | none when `maxTimes` is 8 or more, else `maxTimes` | none |
| One line asked for, fill off | the first line, up to 8 trains | true | 2 | none | none |
| Two or more lines have trains, and the first two are the same trains serving both ends | one row labelled `A+B` (for example `JSQ+HOB`), up to 16 trains, its sign the heavier of the two | true when fill is off | 2 | none | none |
| Two or more lines have trains | the first `lineCount` of them; the first with up to 24 trains, the others up to 8 | true when fill is off | `lineCount` | none | none when `maxTimes` is 8 or more, else `maxTimes` |
| One line has trains, more asked for | that line, up to 24 trains | true when fill is off | `lineCount` | none | none |

"The same trains": the first `timesPerLine` trains of both lines leave at the same moments and each serves the other's last stop. `timesPerLine` is 5 (compact text, Compact size), 4 (compact text, Regular; or full times, Compact), 3 (full times, Regular; or compact text, Extra large), 2 (full times, Extra large). It is also `perLine`, the count used where nothing measures (VoiceOver, the previews' explanations).

Then, for a count:

1. `freeRows` = 0 when `singleLine` or there are no rows; else `max(fillRows − number of rows, 0)`.
2. The first row **carries on** when `freeRows > 0`.
3. For each row in order:
   - Its trains: when it carries on, its first `fillCap` trains (all of them with no cap); otherwise all of its trains.
   - The most on its own row: `count` when it carries on or nothing is free; otherwise `min(count, lineCap)`.
   - It becomes a line with its label, sign, target, arrival, ride, status and format.
   - When it carries on and is not suspended: while trains are left and fewer than `freeRows` extra rows have been made, the next `count` trains become a line with an empty label, no sign, no arrival and no ride.

The counts worth trying, most first (`Board.counts(cap: maxTimes)`): 8 down to 1 while `freeRows > 0`; otherwise `min(max(maxTimes, 1), 8)` down to 1.

Examples on the sample trains (`FillTheRoomTests`, `SignsAndFormatTests.swift`):

| Style | Lines at 3 a row |
|---|---|
| 1 line, fill on, station shown | `33rd 9:20, 9:30, 9:40` / `9:50, 10:00, 10:10` |
| 1 line, fill on, station hidden | the same, then `10:20, 10:30, 10:40` |
| 1 line, fill on, station hidden, Extra large | two rows |
| 1 line, fill off, `maxTimes` 3 | `33rd 9:20, 9:30, 9:40`; counts tried are 3, 2, 1 |
| 1 line, fill on, station hidden, `maxTimes` c (1 to 7), p a row | `min(c, 3p)` trains over `min(3, ceil(min(c, 3p) / p))` rows; counts tried are 8 down to 1 |
| the same at `maxTimes` 8, 5 a row | 5, 5, 5 |
| 2 lines | the same lines whatever fill is set to |

On a real plan (`FillTheRoomTests.aRealPlanFillsTheSameWay`, `aStationWithOneLineStillFillsBothRowsWhateverTheNumber`): Journal Square, 1 line, station hidden, `maxTimes` 5, 2 a row gives rows of 2, 2, 1 trains labelled `33rd`, empty, empty. World Trade Center has one line; with two asked for and `maxTimes` 2 it still runs on over both rows with as many as fit (4 and 4 at 4 a row). More cases: `RectangleFillTests` (`SameSettingsTests.swift`), among them a station with two lines and three asked for giving the free row to the first, and a suspended line having nothing to carry on with.

### Fonts

Sizes in points (`WidgetFontStyle.sizes`). "Top row" is the top row's text; "body" is every line of trains.

| Font (`WidgetFontStyle`) | Typeface | Compact: top row / body | Regular | Extra large |
|---|---|---|---|---|
| `standard` | the system font | 10 / 15 | 11 / 18 | 11 / 20 |
| `rounded` | the system font, rounded design | 10 / 15 | 11 / 18 | 11 / 20 |
| `monospaced` | the system monospaced font | 9 / 12 | 10 / 15 | 10 / 17 |
| `condensed` | the system font, condensed width | 10 / 16 | 11 / 19 | 11 / 21 |
| `serif` | the system serif font | 10 / 14 | 11 / 17 | 11 / 19 |

- Regular is the Compact size plus 1 (top row) and plus 3 (body); Extra large plus 1 and plus 5.
- **Weights:** medium, except that the station's name in the top row and each line's label are bold while "Bold the stations" is on, and the times are bold while "Bold the times" is on. "From " and the right side of the top row are always medium.
- **Digits** are fixed-width (tabular) in every font but Condensed, which uses the condensed face's own digits.
- The sizes are fixed: neither the phone's text size nor the app's text size slider changes them.
- A port without these typefaces must pick its own five and re-derive the expected train counts below with its own measurer; the rule (measure, drop a train, never shrink) is what carries over.

### How many trains fit

1. Take the counts worth trying, most first.
2. For each count, build the lines and compose the **block**: one text with a line break between lines. Each line is: the sign's symbol and one space, when the line has a sign (see [The warning sign](#the-warning-sign)); the label in the name weight; a space; the times text in the times weight. All at the body size, with letter spacing −0.5 when `compress` is on.
3. **Measure the block's natural width**: the width of its widest line laid out on one row with no wrapping.
4. Draw the first block whose width is at most the room's width (156, or 145 assumed on other phones). Every line of the block has the same count (less where a line has fewer trains, or `lineCap` or `fillCap` holds it).
5. When not even the block with 1 train a line fits (a long label at the larger sizes), draw the 1-train block and let it shrink, to no less than 0.5 of its size. This is the only place a line's text is ever smaller than the size chosen.

What a port must measure: for each candidate count, each line's string `"<label> <times text>"` (prefixed by the sign and a space when it has one), label part in the name weight and the rest in the times weight, at the body size from the table, with the −0.5 letter spacing when compact, with tabular digits (except Condensed). The candidate fits when the widest line is no wider than the room.

Trains named on each line on the sample trains (9:16 AM at Journal Square, see [the sample](presets-and-settings.md#the-sample-board)), pinned by `RectangleFitTests.trains` and `everyPresetNamesThisManyTrainsInTheRoom` (`PreviewAndStyleTests.swift`). The two slot columns are what the whole slot would hold, pinned by `theSmallerRoomOnlyEverTakesTrainsAwayAndNeverTheFirst` (172) and by the table (160):

| Preset (`id`) | Room 156 | Room 145 (144 until 2026-12-11, the same counts) | Slot 172 | Slot 160 |
|---|---|---|---|---|
| `default` | 3 | 2 | 3 | 3 |
| `packed` | 4 | 4 | 5 | 4 |
| `large` | 3 | 2 | 3 | 3 |
| `arrivals` | 1 | 1 | 1 | 1 |
| `board` | 4 | 3 | 4 | 4 |
| `timetable` | 3 | 3 | 3 | 3 |
| `soft` | 3 | 2 | 3 | 3 |
| `commuter` | 2 | 2 | 3 | 2 |
| `nexttwo` | 2 | 2 | 2 | 2 |
| `terminal` | 2 | 2 | 3 | 3 |
| `headline` | 3 | 3 | 3 | 3 |
| `threelines` | 3 | 3 | 3 | 3 |
| `countdown` | 4 | 4 | 5 | 4 |
| `ridetime` | 2 | 2 | 3 | 2 |
| `myline` | 2 | 2 | 3 | 2 |
| `nightowl` | 1 | 1 | 2 | 1 |

These numbers hold for Apple's system fonts. They are the conformance suite for an iOS rebuild and a sanity check for a port: a port's own fonts will give other numbers, and that is expected.

Not verified: the 160-slot column is recorded in the test's table but no test measures it. Not verified: the 145-point room on a real phone.

### Text is never shrunk

Font size is a function of the font and the Font Size setting alone: showing three lines, a sign, or more trains never changes it (`RectangleStationPriorityTests.textIsNeverShrunkToFitALine`). The two exceptions are the fallback in step 5 above and the top row, which may shrink to 0.6.

## The top row

`BoardWidgetView.headerRow`, `BoardHeader`

One row, one line of text, in the top-row size:

| Part | Content |
|---|---|
| Sign | The station's sign symbol, when it has one, first. |
| Left | `From ` in medium weight, then the station's short name in the name weight: `From J Sq`. No colon. |
| Gap | The row's spare room, at least 4 points. Parts are 4 points apart. |
| Right | `9:16 AM` (when live times were last read) or `Schedule`, then a space and the refresh symbol (a clockwise arrow, `arrow.clockwise`). |

- The whole row may shrink to 0.6 of its size before anything is cut.
- The whole row is the refresh button, the gap included.
- Hidden with "Show the station from" off. The last-updated time and the refresh tap go with it, and the station's sign moves to a line (below).
- VoiceOver (`BoardHeader.spoken`): `Trains from Journal Square, updated 7:57 AM. Refresh.`; without a time `Trains from Journal Square, from the schedule. Refresh.`; with a sign `, <sign in words> at this station` is added before the full stop (`WidgetFrameTests.theRectanglesTopRowSaysWhatItShowsAndThatItRefreshes`).
- Signs and the word "Schedule" add no height (`TopRowTests.signsAndTheWordScheduleTakeNoExtraHeight`).

## Round: the circle

`RoundLook`, `RoundFace.make`, `RoundWidgetView`

### The room

Measured per phone on 2026-12-15: [Lock screen metrics](lock-screen-metrics.md).

The slot is Apple's published size for the screen (76 points square on 414 to 440-point phones, 72 on 360 to 402, 68 on the 375 × 667 phone: `LockScreenRoom.table`); the circle the widget draws in is the widget's own measurement on that phone or else the slot less 16 (`LockScreenRoom.circleMargin`), **60 points across in a 76-point slot (56 in 72, assumed)**. The 60 is measured (by the widget on a 440 × 956 phone, 2026-12-14, and in a photo before; the 76-point slot there is Apple's 430 row, assumed); the 56 is the same 8 points at every side taken from a 72-point slot, assumed (a share of the slot would give 56.8) (57, a share, from 2026-12-11 to 2026-12-14). The dim circle is iOS's own lock screen background (`AccessoryWidgetBackground`), drawn only while "Show a background" is on; off, the text stands on the wallpaper at the same size.

### What is drawn, against what is set

A setting keeps what was chosen while the circle has no room for it. Priority: the station, then the arrival or the ride, then the number of lines, then the number of trains.

| Drawn value | Rule (`RoundLook`) |
|---|---|
| `trains` | `maxTrains` held to 1…2 |
| `linesSet` | `lines` held to 1…2 |
| `drawsArrival` | `showsArrival` and not `showsMinutes` |
| `drawsRide` | `showsRide` and `showsMinutes` and not `showsFrom` and not `lineBelow` and `trains == 1` |
| `linesLimit` | none unless `linesSet == 2`; then `station` if `showsFrom`, else `arrival` if `drawsArrival`, else `ride` if `drawsRide`, else none |
| `lineCount` | 2 when `linesSet == 2` and there is no `linesLimit`; else 1. Also 1 whenever the board has fewer than two lines with trains. |
| `trainsLimit` | none unless `trains == 2`; then `twoLines` if `lineCount == 2`, else `arrival` if `drawsArrival`, else none |
| `trainCount` | `trains` with no `trainsLimit`; else 1 |
| `drawsPeriod` | `showsPeriod` and not `showsMinutes` and `lineCount == 1` |
| `drawsLineBelow` | `lineBelow` and not `showsFrom` and `lineCount == 1` and not `drawsArrival` |
| wait format | from `showsUnit` and the unit style, except that with two lines the style is always `short` |

Pinned by `RoundOptionMatrixTests` (`LogicGapTests.swift`), `RoundLineCountTests` (`SameSettingsTests.swift`) and `TrainCountTests.theCircleHoldsOneOrTwoAndTheLineOneToFour`.

### Building the face

Inputs: the board, the look, the line followed (or none), `now` (the frame's date). Output: a face with `label`, `value`, `unit`, `suffix`, `top`, `bottom`, `from`, `pairs`, `sign`, `isSuspended`. No face when no row has trains.

1. Rows = the board's rows that have at least one train. The row followed = the row whose target is the line followed, else the first row.
2. `label` = the row's label. `sign` = the heavier of the row's sign and the station's sign; a suspended row counts as `major`.
3. **Suspended row:** `isSuspended`, `value` = the label, `bottom` = `Suspended`, nothing else (no station on top). Stop.
4. `from` = the station's line label (`JSQ`) when `showsFrom`.
5. **Two lines** (`lineCount == 2`): take the followed row then the board's other rows, the first two. `sign` = the heaviest of the station's and both rows'. One pair per row: label and value. The value is `Susp.` for a suspended row; counting minutes, the wait (step 7) with `m` after a count of minutes (nothing when units are off); otherwise the clock time `h:mm`. Stop.
6. **Arrival drawn:** `value` = the next train's clock time. With an arrival time: `unit` = `→` + the arrival's clock time, plus ` AM` or ` PM` when `drawsPeriod`; and when `drawsPeriod` and leaving and arriving are on different sides of noon or midnight, `suffix` = the departure's AM or PM. Without an arrival time and with `drawsPeriod`: `suffix` = the departure's AM or PM.
7. **Otherwise**, with the first `trainCount` trains. One wait is written (`RoundFace.wait`): under 60 seconds `Now`; under 60 minutes, or with units off, the whole minutes as a number; from an hour on `1h 5m` (always the short form in the circle).
   - **Counting minutes:**
     - `value` = the first wait.
     - Two trains and both are counts of minutes: `value` = `<first>m, <second>` (`4m, 14`; with units off `4, 14`).
     - Two trains, the first is `Now` and the second a count of minutes: `value` = `Now, <second>m` (`Now, 14m`; units off `Now, 14`).
     - Otherwise, when the first is a count of minutes: `unit` = `min`, `m` or nothing by the wait format. (A second train an hour or more away is left out: `4`.)
   - **Clock times:** `value` = the clock time, or with two trains the short form of both (`9:20 :40`). With `drawsPeriod`, `unit` = the last train's AM or PM.
8. **Where each piece goes.** The ride text, when `drawsRide` and the row has a ride: `→` + the duration in short units (bare when units are off): `→22m`. First case that applies:

| Case | `top` | `suffix` | `bottom` |
|---|---|---|---|
| Arrival drawn | `label`, or `from→label` (`JSQ→33rd`) with the station shown | as set in step 6 | `unit` (`→9:42`) |
| Station shown | `from` | `unit` | `label` |
| Line under the number | (empty) | `unit` | `label` |
| Ride | `label` | `unit` | the ride text |
| Otherwise | `label` | `unit` when it is `m` | `unit` when it is anything else (`min`, `AM`) |

The value with its suffix reads `4 min`, `4m`, `9:20 PM`: `m` is attached, anything else follows a space (`valueText`).

What each preset reads on the sample (`PresetTableTests.rounds`: top, value with suffix, bottom):

| Preset | Reads |
|---|---|
| Default | `JSQ` / `4 min` / `33rd` |
| Clock time | `JSQ` / `9:20` / `33rd` |
| Next two | `JSQ` / `4m, 14` / `33rd` |
| Two lines | `33rd 4m` / `WTC 7m` |
| Arrival | `JSQ→33rd` / `9:20` / `→9:42` |
| Big number | `4 min` / `33rd` |
| Bare | `JSQ` / `4 min` / `33rd` |

More examples: station off, one train, units long: `33rd` / `4` / `min`; under a minute `Now` with no unit; 75 minutes away `1h 15m` with no unit, and `75` with units off (`RoundWidgetTests.underAMinuteIsNowAndAnHourAwayIsHoursAndMinutes`). Clock time with AM and PM: station off, `33rd` / `7:10` / `AM`; station on, `JSQ` / `7:10 AM` / `33rd`; two trains, `7:10 :20` with `AM` under (`RoundOptionTests.minutesOrClockTimesOnEveryRoundPreset`). Arrival with AM and PM, both in the morning: `7:10` over `→7:33 AM` (`ShapeOptionTests.theRoundArrivalSaysWhichHalfOfTheDay`). Ride: station off, `33rd` / `9 min` / `→23m` (`ShapeOptionTests.theRoundRideTimeTakesTheRowUnderTheNumber`). A second train 90 minutes away is not listed: `4` (`RoundWidgetTests.nextTwoListsBothWaits`). Two lines following WTC: WTC first (`twoLinesPairsEachLineWithItsWait`). `NowHidesNothingTests`: `Now, 14m`, and a train an hour away reads `JSQ` / `1h 5m` / `33rd`.

### Drawing the face

Every size below is multiplied by the look's scale: 0.86 Compact, 1 Regular (the default), 1.14 Extra large (`RoundLook.textScale`). Typefaces are the five of the Rectangle's table, with the same digit rule. The name weight is bold while "Bold the stations" is on, else medium. The value weight is bold while "Bold the times" is on, else semibold.

**One line (stacked), centered, rows overlapping by 2 points, 7 points of padding at each side:**

| Row | Text | Size | Weight |
|---|---|---|---|
| Top (when not empty) | `top` | 11, or 9 when it is longer than 5 characters | name weight |
| Value | `value`, then the suffix (`m` attached, anything else after a space) | value: see below; suffix: 10 | value: value weight (name weight when suspended); suffix: semibold while "Bold the times" is on, else medium |
| Bottom (when not empty) | `bottom` | 11 when it is the line's label, else 10 | label: name weight; anything else: semibold while "Bold the times" is on, else medium |

The value's size, from `n` = the value's character count, plus 2 for a suffix longer than one character or 1 for a one-character suffix:

| | n ≤ 1 | n = 2 | n = 3 | n = 4 or 5 | n > 5 |
|---|---|---|---|---|---|
| Nothing on top | 38 | 32 | 24 | 20 | 16 |
| Something on top | 26 | 26 | 18 | 18 | 14 |
| Nothing on top and a sign standing above (2026-12-11) | 32 | 26 | 20 | 18 | 14 |

- Every row is one line. The value row may shrink to 0.4 of its size and every other text to 0.5, to the width it has; nothing is cut before that.
- The value has 3 more points of padding at each side when the top or the bottom is empty; the bottom has 4.
- **Two lines:** two rows, no spacing, 7 points of padding at each side, each `label value` at size 13: the label in the name weight, the value bold while "Bold the times" is on, else medium. The station is never drawn with them.
- **The sign** (`RoundFace.signPlace`, 2026-12-11): the symbol at 7 points, bold. **With a top row** it leads that row's text, with a thin space after it ("⚠ JSQ"): one line, so the sign never lies on the letters. **With no top row** (two lines, a suspended line, a number with the line under it) it stands alone, centered at the top of the circle, 4 points down; the stacked text is then moved 6 points down (`signClearance`; not the two-line form) and the value is one step smaller (the table's last row). Until then it was always laid over the top of the circle and took no row, so it was drawn on "JSQ". `RoundSignPlaceTests` walks every preset.
- **No face:** the message at size 11, medium, centered: "No trains", or "Open app".
- VoiceOver (`RoundFace.spokenText`): `33rd, 4 min`; `From JSQ, 33rd, 4 min`; with a ride `33rd, 9 min, 23m to the last stop`; suspended `33rd, suspended`; two lines `33rd 4m, WTC 6m`; a sign's words are added after the value.

What a port must measure: nothing ahead of time. Lay each row out at the size given and scale it down to the width the circle leaves it (the circle's width less the paddings), to the limits above.

## Inline: the line above the clock

`InlineLook`, `InlineFace.make`, `InlineWidgetView`, `InlineRoom`

### What iOS gives it

- One line of text beside the date above the lock screen's clock. **iOS draws it in its own font, size, weight and colour**: the widget chooses none of them, which is why Inline has no font settings.
- iOS keeps a short date in front ("Sun 29") and may show one symbol before the text.
- The widget hands over a list of candidate lines, fullest first, and the system draws the first that fits in one line (`ViewThatFits`). A train is dropped before any text is cut.

### Building the candidates

Inputs: the board, the look, the line followed, `now`. No face when no row has trains.

1. The row followed: as on Round.
2. `lead` = `<station line label> → <row label>` (`JSQ → 33rd`) with the station shown, else the row label.
3. `most` = `maxTrains` held to 1…4, and no more than the row has trains.
4. The sign = the heavier of the row's (a suspended row counts as `major`) and the station's. With "Show a warning sign" off there is never a sign. The symbol leads the line.
5. **Suspended row:** one candidate, `<lead> Suspended`. Stop.
6. For each count from `most` down to 1, one candidate `<lead> <text>`:
   - Counting minutes: the waits of the first `count` trains in the look's wait format, spaces removed when compact, with the ride after the first wait when the board has one. The arrow is ` → `, or `→` when compact. When the text starts with a digit it is prefixed with `in `: `in 4 min, 14`; `Now, 10 min` stands alone.
   - Clock times: the clock times in the look's time format, with AM and PM if set, the arrival after the first time if set and the board has one, the same arrow rule.
7. **Two lines** (`lines` is 2 and the board has two rows with trains): one more candidate goes first. The followed row then the other, each as `<label> <next train>`, joined by ` · `, with `<station> → ` in front when the station is shown. The next train is `Susp.` for a suspended row; the single wait in the look's format when counting minutes; otherwise its clock time `h:mm`. The sign is then the heaviest of the station's and both rows'. `leading` = 1 marks that the first candidate is this form and not a count of trains.

Examples (`PresetTableTests.inlines`, on the sample):

| Preset | Candidates, fullest first |
|---|---|
| Default | `JSQ → 33rd 9:20, 9:30` · `JSQ → 33rd 9:20` |
| Arrival | `JSQ → 33rd 9:20 → 9:42` |
| Minutes | `JSQ → 33rd in 4 min, 14` · `JSQ → 33rd in 4 min` |
| Packed | `33rd 9:20 :30 :40 :50` · `33rd 9:20 :30 :40` · `33rd 9:20 :30` · `33rd 9:20` |
| Three trains | `33rd 9:20, 9:30, 9:40` · `33rd 9:20, 9:30` · `33rd 9:20` |
| Two lines | `33rd 4m · WTC 7m` · `33rd in 4m` |

Every option at Journal Square with trains at 7:10 and 7:20, 9 and 19 minutes away (`ShapeOptionTests.theInlineLineFollowsEveryOption`):

| Look | Fullest candidate |
|---|---|
| default | `JSQ → 33rd 7:10, 7:20` |
| AM and PM | `JSQ → 33rd 7:10, 7:20 AM` |
| compact | `JSQ → 33rd 7:10 :20` |
| arrival | `JSQ → 33rd 7:10 → 7:33, 7:20` |
| arrival, AM and PM | `JSQ → 33rd 7:10 → 7:33, 7:20 AM` |
| minutes | `JSQ → 33rd in 9 min, 19` |
| minutes, h m | `JSQ → 33rd in 9m, 19` |
| minutes, units off | `JSQ → 33rd in 9, 19` |
| minutes, ride | `JSQ → 33rd in 9 min → 23 min, 19` |
| clock times, ride on | `JSQ → 33rd 7:10, 7:20` |
| station off, skip next, 1 train | `33rd 7:20` |
| minutes, h m, compact | `JSQ → 33rd in 9m,19` (`CompactTextTests`) |
| `maxTrains` 9 | four candidates |

Edges (`InlineEdgeTests`, `LogicGapTests.swift`): never more candidates than trains nor fewer than one; `33rd Now, 10 min`; `33rd in 1 hr 15 min`. VoiceOver reads the fullest candidate with ` → ` and `→` said as " to " and ` · ` as ", ", then the sign in words: `JSQ to 33rd 7:05, big issue or long delay`.

### The room, for a preview

**Measured on nine screens on 2026-12-15** (the font, gaps and sign are the same on every phone; the widest line is each phone's own and the date's width comes out of it; Apple's widths are 15 to about 35 points below what is drawn): [Lock screen metrics](lock-screen-metrics.md). Not used by the previews yet; that is question C1 there.

`InlineRoom`. The real widget measures nothing. The in-app preview, and any port that has to choose the candidate itself, uses this arithmetic:

**The text's room is Apple's inline width, except where a phone was seen to give more** (decided 2026-12-14). Apple's widths came in that morning (the owner: "replace the app's estimate with Apple's HIG Inline widths … For screens Apple doesn't list (402, 440), use the nearest smaller listed screen's width"); later that day the owner's lock screen pictures showed the 440-point phone drawing 280 points of the widget's own text, more than Apple's 257, so 440 takes what was seen. Until then it was the app's own estimate, the screen less 28 points each side, less the date and its gap.

**Measured on a real lock screen** (2026-12-14, `InlineRoom`): the owner's three lock screen pictures of 2026-12-10 (`marketing/screens/2026-12-10/lock-screen-1.jpg` to `-3.jpg`, a 440 × 956 iPhone 17 Pro Max, 3 pixels a point), each word's ink measured row by row and column by column and set against the system font's own glyphs:

| What | Seen | So |
|---|---|---|
| The date's and the text's capitals | 15.7 to 16.3 points high | the system font, **regular, 22.5 points** (16.0 points of capital at 22.5; 15.5 at 22) |
| "33rd 1:59 → 2:30, 2:40, 3:20", whole | **277.7 points of ink** | 22.5-point regular draws 277.8 of ink, 280.1 wide; 22-point 271.7. Every word of the three pictures is within a pixel of 22.5-point regular |
| Between "Thu 10" and the text | 12.7 to 13.0 points of clear space between the inks | **10.5 points** between the two, the glyphs' own side room (1.0 after the "0", 1.2 before the "3") taken away |
| The warning triangle leading the text ("⚠ 33rd 2:00 · WTC 1:59") | 18 by 16.3 points of ink, its foot on the baseline, as tall as a capital | the symbol at the text's size and the **small** image scale (18.9 by 16.1 at small, 23.9 by 21 at the default, medium) |
| Between the triangle and the text | 7.7 to 8.0 points of clear space between the inks | **4.5 points** between the two, the symbol's own side room (about 2) and the "3"'s (1.2) taken away |
| The line, date and text together | its ink centred 0.5 points left of the screen's middle | centred |

| Quantity | Value |
|---|---|
| Room for the widget's text (`metrics(screenWidth:)`, `textRoom`) | **281 at 440** (seen, 2026-12-14); elsewhere Apple's width for the screen's width held upright: **257** at 430 and 428, **248** at 414, **234** at 393 and 390, **225** at 375 and 360. A screen in no row takes the **nearest smaller** row's (**450 → 281**, **402 → 234**); one smaller than 360 takes 225. Apple's own width stays in `appleWidth` |
| Height | 26 points (`appleHeight`, Apple's, every phone) |
| Font | the system font, regular weight, **22.5 points** (22 until 2026-12-14), whatever the phone's text size. Measured on 440 only; **assumed** on every other screen, since Apple gives every phone the same 26-point height |
| Date in front | the weekday and day of the month in the phone's language with any comma removed: `Sun 29`; **not counted** in the text's room |
| Gap after the date | **10.5 points** (12 until 2026-12-14); assumed the same on other screens |
| A leading sign | drawn at the **small** image scale, **4.5 points** before the text (`InlineSignLabelStyle`); it takes **27.5 points** from the text's room (`symbolWidth`; 30 until 2026-12-14) |
| Where the whole line is placed (`lineWidth`) | `max(screen width − 2 × 28, 200)`, date included; it only centres the line |

- Screen width is the phone's shorter side.
- **Which candidate:** measure each candidate's width in that font; draw the first that is no wider than the room. When none fits, draw the last (one train) and let it be cut. The preview offers its text exactly the room (`.frame(maxWidth:)` on `InlineWidgetView`), so `ViewThatFits` picks as the arithmetic does.
- **How many trains fit** (`fittedTrains(widths, room)`): with widths fullest first, the index of the first that fits (the last index when none does), counted from the end: `count − index`. With a two-line candidate in front: if it fits there is no count; otherwise the count is taken over the rest.
- The preview draws the date, the gap and the text centered together in a row as wide as the line's place and 28 points high. **The text is as wide as what it draws** (`AtMostWide`): it is offered the room and no more, and never grows to the room around a shorter line. Until 2026-12-14 a frame with a largest width took the whole room and set a short line in its middle, so the gap after the date looked 22 points wider than the lock screen's (34 points of clear space where the lock screen leaves 13).
- **Checked** (2026-12-14): the preview on an iPhone 17 Pro Max simulator against the owner's lock screen picture, the same words and sign, every word, the sign and both gaps within a pixel ([picture](../visuals/inline-2026-12-14/README.md)).

Examples (`InlineRoomTests`, `PreviewAndStyleTests.swift`): Apple's width 257 at 440, 430 and 428; 248 at 414; 234 at 402, 393 and 390; 225 at 375, 360 and 320 (`applesInlineWidthForTheScreen`); the text's room 281 at 440 and 450, Apple's elsewhere (`theTextIsOfferedTheRoomSeenOrApplesWidth`); every row 22.5 points with gaps of 10.5 and 4.5 (`everyScreenDrawsTheMeasuredFontGapsAndSign`). "33rd 1:59 → 2:30, 2:40, 3:20" is 280 points, fits 281 and not Apple's 257 (`theOwnersLockScreenLinesFit`). "33rd → JSQ 11:01, 11:11, 11:20" is 289 points, so at 440 the preview offers two of those three trains (`the440PhoneHoldsTwoOfTheseTrains`); three were said to fit on 2026-11-29, in no picture kept. Widths 300, 240, 180, 120 in a room of 250 give 3 trains, in 400 give 4; 300, 240 in 50 give 1; no widths give none. Line place 384 at 440 points wide, 346 at 402, 337 at 393, 200 at 100.

**Whether Apple's width is the text's own room** (Q3, looked at again 2026-12-14): on the 440-point phone it is neither the text's room nor the whole line's. The widget's text alone ran to 280 points, and the whole line, date and gap included, to 355; Apple's 257 (for the nearest listed screen, 430) bounds neither. So Apple's width is at most a floor there. Not verified: the most the 440-point phone gives (only that 280 fits); any width on another phone; the font, gaps and sign on another phone; whether the date follows the phone's text size. On the [watchlist](../watchlist.md).

**What Apple and others say about the room** (looked up 2026-12-13, the owner: "can you look at apple's doc or other reliable sources or someone shared?"):

- **Documented by Apple.** The Human Interface Guidelines' widget page, "Specifications › iOS dimensions" ([developer.apple.com/design/human-interface-guidelines/widgets](https://developer.apple.com/design/human-interface-guidelines/widgets)), gives an inline widget **26 points high on every phone** and this width by the screen's size held upright: **257** at 430 × 932 and 428 × 926; **248** at 414 × 896 and 414 × 736; **234** at 393 × 852 and 390 × 844; **225** at 375 × 812, 375 × 667 and 360 × 780; none at 320 × 568. **The 402 × 874 and 440 × 956 screens (iPhone 16 Pro and Pro Max and later, iPhone 17 Pro and Pro Max) are not in the table.** WidgetKit's accessory inline family ([documentation](https://developer.apple.com/documentation/widgetkit/widgetfamily/accessoryinline)): "a single row of text and an optional image". WWDC22 "Complications and widgets: Reloaded" ([session 10050](https://developer.apple.com/videos/play/wwdc2022/10050/)): the inline slot "comes in many sizes", is "drawn according to system-defined coloring and font", and `ViewThatFits` picks "the first content view that fits the available space without truncation or clipping", which is what the widget does.
- **Seen by others, not documented.** A developer forum post ([thread 712656](https://developer.apple.com/forums/thread/712656), iOS 16 beta) saw only one image and one text drawn when a widget gave several, and all of them drawn when they were put into one `Text`. No one has published a measured inline width that could be found.
- **Unknown.** Whether Apple's width is the widget's own room or includes the date iOS keeps in front; the widths on the 402- and 440-point screens; whether the table still holds on iOS 26 and at other text sizes; how iOS cuts a line that is too long.
- **Against this page's estimate:** with a 68-point date, the estimate leaves the text **257 points at 393 wide** where Apple says 234, and 294 at 430 where Apple says 257. If Apple's width is the text's own room, the 309-point line seen to fit on the owner's 440-point phone (date and gap included) is a 229-point text, inside both. Kept as it was on 2026-12-13; **replaced on 2026-12-14 by Apple's widths** (above), the owner's choice.

## The warning sign

`DelayLevel`, `WarningSign`, `Board.signs(for:showsStation:)`, `RoundFace.sign`, `InlineFace.symbol`

What sets a line's or the station's sign (minutes late, PATH's words, muting) is in [Widget and Settings](../app/widget.md#the-warning-sign) and [Data](data.md). This section is where it is drawn.

| Weight | Symbol | Spoken |
|---|---|---|
| `minor` | an outline triangle with an exclamation mark (`exclamationmark.triangle`) | "small issue or short delay" |
| `major` | the same triangle filled (`exclamationmark.triangle.fill`) | "big issue or long delay" |
| `none` | nothing | (nothing) |

**Rectangle** (`Board.signs`): one sign per line of the block, in order.

1. A line's sign is its row's sign, except: a continuation row (empty label) has none, and a suspended line has none (the word says it).
2. With the station row shown, the station's sign stands at the left of "From" in the top row.
3. With the station row hidden and a station sign: it goes on the first line that has a label and is not suspended, as the heavier of the two. With no such line it is shown nowhere (the known gap: every line suspended and the station row hidden).
4. A sign is drawn inline at the text's own size, before the label, followed by a space. It takes width, so it can cost a train.

**Round:** one sign, in front of the top row's text, or alone at the top of the circle when there is no top row (see drawing above): the heavier of the followed line's and the station's; with two lines the heaviest of the station's and both lines'.

**Inline:** one sign, leading the line as the widget's symbol, and only while "Show a warning sign" is on. With two lines in the row, one sign stands for both.

Pinned by `SignPlacementTests` (`SignsAndFormatTests.swift`), `StationAndLineIssueTests` (`SameSettingsTests.swift`), `AlertMarkTests` (`NewPresetTests.swift`).

## A suspended line, and a line with no live trains

`LineStatus`: `suspended` (raw value `suspended`), `noLive` (`noLive`). Texts: `Suspended`, and `No live trains` (used by the Trains tab only). How each is decided is in [Widget and Settings](../app/widget.md#a-line-that-is-suspended-or-has-no-live-trains).

| | Rectangle | Round | Inline |
|---|---|---|---|
| **Suspended** | `33rd Suspended` in place of the times; no sign on the row; nothing carries on from it; spoken "To 33rd Street: suspended" | The filled sign, the line's label where the number would be (in the name weight), `Suspended` under it; the station gives up its row. As the second of two lines: `WTC Susp.` | `JSQ → 33rd Suspended` behind the filled sign, one candidate. In the two-line form: `33rd Susp.` |
| **No live trains** | The schedule's times, with at least the outline sign on the line | The schedule's times, with at least the outline sign | The schedule's times, with at least the outline sign |

A live train on a suspended line outweighs the suspension: the line shows its times (`StationAndLineIssueTests.aLiveTrainOnASuspendedLineShowsItsTimes`). Pinned by `LineStatusTests` (`TimeFormatTests.swift`).

## Accessibility of the widgets

| Element | Label |
|---|---|
| Rectangle top row | see [The top row](#the-top-row) |
| Rectangle line | `To 33rd Street: 7:16 PM, 7:30 PM`; with a sign `To 33rd Street, small issue or short delay: …`; suspended `To 33rd Street: suspended`. Every time is read with AM or PM whatever the look (`BoardLine.spokenText`). The block of text itself is hidden from VoiceOver. |
| Round | the face's spoken text, or "No upcoming trains" |
| Inline | the fullest candidate with arrows said as words |
| A sign's symbol | hidden; its words are in the labels above |
