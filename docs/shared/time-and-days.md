# Time, days, stations and lines

> **Code:** `Shared/ScheduleData.swift` (`PathTime`, `Departure`, `ServiceCalendar`, `TrainTime`, `ScheduleData`), `Shared/DayTypes.swift` (`DayType`, `Holiday`, `DayObservation`, `DayResolution`, `DayTypeLog`), `Shared/Station.swift`, `Shared/Realtime.swift` (`RealtimeFeed.serves`), `Shared/Issues.swift` (`PathLines`), `Shared/Board.swift` (`BoardRules.terminals`) · tests: `CorrectnessTests` (`ClockChangeTests`, `StoredLogTests`), `TimetableTests` (`ScheduleTests`, `StationTests`, `ImporterTests`), `LogicGapTests` (`TimeEdgeTests`, `RealtimeFeedTests`), `IssueTests` (`DayTypeTests`), `SignsAndFormatTests` (`HolidayRuleTests`)

## Summary

- **One time zone.** Every time the app works out or shows is New York time (`America/New_York`), whatever zone the device is in.
- **A scheduled time is a time on the clock**, not a number of minutes since midnight. On the two days a year the clocks change, an 8:07 train still leaves at 8:07.
- **A day is a New York calendar day.** There is no separate "service day": a train that started before midnight keeps its starting day's schedule past midnight, and a train that starts after midnight belongs to the new day.
- **Three schedules**: weekday, Saturday, Sunday. The calendar picks one; a holiday may run another. The app assumes Sunday on eleven major holidays, carries over what it learned in earlier years, and **learns from today's live trains**, but only from at least 40 trains seen in at least 3 looks spread over at least 30 minutes.
- **13 stations**, each with a fixed id and a bit. **Four lines**, plus the night and weekend routing from Journal Square to 33rd Street by way of Hoboken. A train's route is not stored as a line: it is the set of stations it still has ahead.

The schedule's stored shape is in [Storage](storage.md#schedulejson); where it comes from is in [Data sources](data-sources.md#the-schedule-page).

## Time zone and day numbers

`PathTime` (`Shared/ScheduleData.swift`).

| Thing | Rule | Example |
|---|---|---|
| Calendar | Gregorian, time zone `America/New_York`. Used for every "which day is it", "what time is it" and "what weekday" the app asks | |
| Day number, `ymd` | `year × 10000 + month × 100 + day`, in New York | 2026-11-26 is `20261126` |
| A day number back to a moment | midnight in New York at the start of that day | |
| Clock minute | `hour × 60 + minute` on the New York clock | 8:07 AM is `487` |
| Shown dates and times | written in New York time (`AppModel.dayText` "Nov 26", `AppModel.stampText` "Nov 26, 2026 at 9:04 PM") | `ImporterGuardTests.settingsWritesTheDownloadTimeInNewYorkTime` |

A rider in another zone therefore sees PATH's times, not their own. A port must not use the device's local zone anywhere in these rules.

**"Now" is `AppClock.now()`** (`Shared/AppClock.swift`) wherever the app and the Widget tab's previews ask the time: the phone's clock, unless a Debug build's demo mode fixed it (`-fixedNow`, `-demo YES`; [Demo](../process/demo.md)), so every screen draws one chosen moment (decided 2026-12-18). The widget extension always reads the phone's clock. Timers that only pace an animation or a wait (the loading screen's train, a press-and-hold) keep the real clock. `DemoModeTests.aFrozenClockStandsStillAndARunningOneMovesOnFromItsStart`.

## A scheduled time is a clock time

The schedule stores each departure as minutes after midnight, as PATH prints it ("8:00 AM" is 480). Turning that into a moment by adding minutes to midnight is wrong on the two days the clocks change: midnight plus eight hours is 9:00 on the 23-hour day and 7:00 on the 25-hour day.

`PathTime.DayAnchor(day)` gives two starting points for one calendar day:

| Name | Value |
|---|---|
| `midnight` | the start of that day in New York |
| `noonLess12` | noon of that day in New York, less 12 hours |

On an ordinary day they are the same moment. On the day the clocks go forward `noonLess12` is one hour **before** midnight; on the day they go back it is one hour **after**.

The moment the clock reads `minute` (0 to 1439) on that day:

- `minute < 120` (before 2:00 AM): `midnight + minute` minutes;
- otherwise: `noonLess12 + minute` minutes.

The clocks change at 2:00 AM, so times before it count from midnight and later ones from noon, which is where the change is taken up.

A departure with `minute ≥ 1440` (a stop after midnight on a train that started the day before) is `minute − 1440` on the **next** day's anchor.

Worked examples (`ClockChangeTests`; the fixture's Sunday trains from Journal Square to 33rd Street run at :07 and :37, the first Hoboken train to 33rd Street is 6:12, and after the last direct train at 10:37 PM comes the 11:07):

| Day | Asked after | Next trains | Test |
|---|---|---|---|
| Sunday 2027-03-14 (23 hours) | 7:55 | 8:07, 8:37 | `aScheduledTimeIsItsClockTimeOnTheDayTheClocksGoForward` |
| same | 0:50 | 1:07 | same |
| same | 5:30 from Hoboken | exactly 6:12 | same |
| same | 22:40 | exactly 23:07 | same |
| Sunday 2027-11-07 (25 hours) | 7:55 | 8:07, 8:37 | `aScheduledTimeIsItsClockTimeOnTheDayTheClocksGoBack` |
| same | 5:30 from Hoboken; 22:40 | exactly 6:12; exactly 23:07 | same |
| Tuesday 2026-11-24 | 7:55 | 8:00, 8:10; `midnight` equals `noonLess12` | `anOrdinaryDayIsUnchangedAndTripsAfterMidnightStillFollow` |

Not pinned by a test, and following from the rule: on the day the clocks go back, a time from 1:00 to 1:59 AM is the **first** of the two hours with that reading; on the day they go forward, a printed time from 2:00 to 2:59 AM, which does not exist on the clock, comes out one hour earlier (1:00 to 1:59).

Live trains are compared with the schedule on the same clock: on 2027-03-14 a live Hoboken train at 6:12 scores a gap of 0 against the Sunday schedule, where counting from midnight would have read it as 5:12 (`ClockChangeTests.liveTrainsAreScoredAgainstTheClockOnAClockChangeDay`).

## Days and their boundaries

- **The day changes at midnight in New York.** Which schedule a train belongs to is decided by the calendar day its row **starts** on.
- **A train that runs past midnight** keeps counting: its later stops have `minute ≥ 1440` and stay with the day it started. Monday's 11:40 PM train from Journal Square via Hoboken calls at Christopher Street at 12:05 AM on Tuesday, and is listed there on Tuesday morning from Monday's schedule (`ScheduleTests.lateTrainsFromYesterdayShowAfterMidnight`).
- **A train that starts after midnight** is in the new day's schedule. At 11:50 PM on Saturday the next train from Journal Square to 33rd Street is Sunday's 12:07 AM, from the Sunday schedule; at 11:50 PM on Sunday it is Monday's 12:00 AM, from the weekday schedule (`TimeEdgeTests.saturdayNightRunsOnIntoSundaysTimetable`, `beforeMidnightTheBoardRunsOnIntoTomorrow`).
- **Learning ignores the night.** Live trains due before 5:00 AM are not scored: overnight the three schedules are nearly the same and trains from the day before are still running.
- **The Trains tab reaches** from 7 days back to 14 days ahead of today (`AppModel.daysBack`, `daysAhead`).

## Day types

`DayType`, the three schedules PATH publishes. The raw value is the index into the schedule's `services` and the service number in every departure.

| Case | Raw value | Name shown | Runs by the calendar on |
|---|---|---|---|
| `weekday` | 0 | "Weekday" | Monday to Friday |
| `saturday` | 1 | "Saturday" | Saturday |
| `sunday` | 2 | "Sunday" | Sunday |

`DayType.normal(forYMD:)` is what the calendar alone says for a day: 2026-11-24 weekday, 2026-11-28 Saturday, 2026-11-29 Sunday (`DayTypeTests.theCalendarGivesTheNormalDayType`).

## From the schedule to upcoming trains

`ScheduleData.departures(from origin, to target, after date, limit)` is the one query everything else is built on. Output: a list of `TrainTime`, soonest first.

1. Take the origin station's list of departures. None gives an empty answer.
2. For each of three New York calendar days, **yesterday, today and tomorrow** relative to `date` (yesterday covers trains still running after midnight; tomorrow fills the list late at night):
	1. Work out the day number and the weekday index, Monday 0 to Sunday 6.
	2. Find the services that run that day. A service runs when the day is not in its `removed` list and either is in its `added` list, or lies from `start` to `end` and its weekday flag is set. (When the schedule states an end date, `feedEnd`, and the day is past it, `end` is ignored: an expired schedule keeps its weekly pattern and does not go blank. PATH's page states none, so this does not arise today.)
	3. If the schedule has a **day override** for that day number, the services that run are replaced by that one service ([Which schedule a day runs](#which-schedule-a-day-runs)).
	4. For every departure whose service runs and whose `downstream` mask has the target's bit: work out its moment with the day's anchor (above). Keep it when it is **after** `date`.
3. Sort by moment. Where two have the same moment keep one. Stop at `limit`.

`TrainTime`, one train at one station:

| Field | Type | Meaning |
|---|---|---|
| `time` | moment | when it leaves the station |
| `downstream` | integer bit mask | the stations it reaches after this stop |
| `isLive` | boolean | a live prediction, not a schedule time (false from this query) |
| `scheduled` | moment, optional | for a live train, the schedule time it is taken to be running in place of |

From those, for a live train: `delayMinutes` = whole minutes `time` is after `scheduled`, never below 0, and 0 when not live; it `isLate` from **2** minutes (`TrainTime.lateAfter`); the delay is written `+3m` or `+1h2m` (`TrainTime.delayText`). How a live train is matched to a scheduled one is in [Rules: trains](rules-trains.md#merging-live-trains).

Worked examples (`ScheduleTests`, `ImporterTests`, on the fixture schedule):

| Query | Answer | Test |
|---|---|---|
| Journal Square to 33rd Street after 7:01, Tuesday 2026-11-24 | 7:10, 7:20, 7:30 | `eachDayTypeRunsItsOwnTimetable` |
| same, Saturday 2026-11-28 | 7:03, 7:23, 7:43 | same |
| same, Sunday 2026-11-29 | 7:07, 7:37, 8:07 | same |
| Journal Square to Hoboken after noon on a Tuesday | 11:00 PM, 11:20 PM: only the night routing calls there | `aTargetOnlySomeTrainsReachFiltersTheList` |
| Christopher Street to 33rd Street after 12:01 AM Tuesday | 12:05 AM, Monday's train | `lateTrainsFromYesterdayShowAfterMidnight` |
| Thanksgiving 2026 (a Thursday) after 7:01, with and without an override to Sunday | 7:07, 7:37 with; 7:10, 7:20 without | `aDayOverrideSwapsTheTimetable` |
| Grove Street to Journal Square after 8:00, limit 12 | 12 trains, in order, no time twice | `limitAndOrderAreRespected` |
| 9th Street to 33rd Street after 12:10 AM on a weekday | first train 6:15: the overnight trains pass 9th Street | `ImporterTests.aStopTheTrainSkipsHasNoDeparture` |

Other questions the schedule answers, all from the `downstream` mask and the ride times:

| Question | Rule | Example |
|---|---|---|
| Does any train from A stop at B? (`reaches`) | A is not B, and some departure from A has B's bit | Journal Square reaches Hoboken; 33rd Street does not reach World Trade Center |
| How long is the ride from A to a later stop? (`rideMinutes`) | the stored figure for this exact routing (`A>B><mask>`), else the general one (`A>B`) | Journal Square to 33rd Street: 23 minutes direct, 32 via Hoboken (`ImporterTests.rideTimesFollowTheRouting`) |
| When is a train due at a later stop? (`arrival`) | its time at A plus that ride | |
| Which stops does a train make after A, in order? (`stops`) | every station whose bit is in the mask, each with its arrival time, sorted by time | the 11:03 PM Saturday train from Journal Square: Grove Street 11:07, Newport 11:11, Hoboken 11:19, Christopher Street 11:28, 9th 11:29, 14th 11:31, 23rd 11:32, 33rd 11:35 (`ImporterTests.stopsAreListedInTravelOrder`) |
| Where does a train end? (`terminal`) | the last of those stops | |
| Does it go by way of Hoboken? (`runsViaHoboken`) | A is not Hoboken, the mask has Hoboken's bit, and the train ends somewhere other than Hoboken | |
| What is it called in a list? (`routeName`) | the end's short name, with " via Hob" when it goes by way of Hoboken | "33rd", "33rd via Hob" |
| Where do trains from A end? (`terminals`) | for each distinct mask among A's departures, the stop with the longest ride | from Journal Square: 33rd Street, World Trade Center, Newark; not Hoboken, which the night trains only pass through |
| Is the schedule past its stated end? (`isExpired`) | `feedEnd` is present and today's day number is greater | never, for a schedule from PATH's page (`TimeEdgeTests.aTimetablePastItsEndDateIsExpired`) |

## Which schedule a day runs

PATH's schedule page has no holiday schedule and does not say which of the three a holiday runs. The app decides in this order (`DayTypeLog.resolution(forYMD:)`). The answer, when there is one, is a `DayResolution`; "nothing to say" means the day runs what the calendar says.

1. **Today's live trains, once there is enough evidence** (`DayObservation.matched`, below).
	- They match a schedule other than the calendar's: that schedule, source `observed`. Not a guess.
	- They match the calendar's: nothing to say, **even on a holiday**. The steps below are not reached.
2. The day is not a known holiday: nothing to say.
3. **The same holiday one year back, then two years back.** Used when that earlier day was learned (`matched`), ran something **other** than its own calendar schedule, and is not a weekday answer for a day that is a Saturday or Sunday this year. Source `earlierYear(year)`. A guess.
4. **A major holiday** (the eleven in the table below) with nothing learned: on a weekday, the **Sunday** schedule (`DayResolution.holidaySchedule`), source `assumedWeekend`, not flagged as a guess. On a Saturday or Sunday: nothing to say, it already runs that day's schedule.
5. **Any other known holiday** (the day after Thanksgiving, Christmas Eve, New Year's Eve): the calendar's schedule, source `unknownHoliday`. A guess.

`DayResolution`:

| Field | Type | Meaning |
|---|---|---|
| `type` | `DayType` | the schedule to use |
| `source` | one of `observed`, `earlierYear(year)`, `unknownHoliday`, `assumedWeekend` | why |
| `holiday` | `Holiday`, optional | the holiday the day is |
| `isUnsure` | boolean, derived | true for `earlierYear` and `unknownHoliday`: the day is flagged as a guess, with the outline warning sign on the widgets ([Widget](../app/widget.md#the-warning-sign)). False for `observed` and `assumedWeekend` |
| `note` | string, derived | the sentence the Trains tab shows, below |

| Source | Note (with `<label>` the holiday's name, or "Today" when the day is no holiday) |
|---|---|
| `observed` | `<label>: live trains match the <Sunday> schedule` |
| `earlierYear(2025)` | `<label>: using 2025's schedule (<Sunday>) until live trains are seen` |
| `unknownHoliday` | `<label>: holiday schedule not known yet, showing <Weekday>` |
| `assumedWeekend` | `<label>: showing the <Sunday> schedule, as on most major holidays` |

**How the answer reaches the schedule.** `DayTypeLog.overrides(around: date)` looks at four days, from the day before `date` to two days after, and returns `{day number: service index}` for each whose resolution differs from the calendar. Whoever loads the schedule (`SharedStore.loadSchedule`) puts those into it as day overrides, and the query above uses them. A widget that has just learned something applies the new overrides before it draws.

Whether PATH really runs a weekend schedule on these days, or a special one, has not been checked with PATH: it is an open item in [todos](../todos.md) ("Ask PATH how holiday schedules work"). The choice of Sunday over Saturday is recorded in [Data](data.md#day-types-and-holidays).

### Holidays

`Holiday` (`Shared/DayTypes.swift`). The raw value is the case name. `Holiday.on(ymd:)` is the first case in this order whose date in that year is the day.

| Case (raw value) | Name shown | Date | Major |
|---|---|---|---|
| `newYearsDay` | New Year's Day | January 1 | yes |
| `mlkDay` | Martin Luther King Jr. Day | third Monday of January | yes |
| `presidentsDay` | Presidents' Day | third Monday of February | yes |
| `memorialDay` | Memorial Day | last Monday of May | yes |
| `juneteenth` | Juneteenth | June 19 | yes |
| `independenceDay` | Independence Day | July 4 | yes |
| `laborDay` | Labor Day | first Monday of September | yes |
| `columbusDay` | Columbus Day | second Monday of October | yes |
| `veteransDay` | Veterans Day | November 11 | yes |
| `thanksgiving` | Thanksgiving | fourth Thursday of November | yes |
| `dayAfterThanksgiving` | Day after Thanksgiving | the day after the fourth Thursday of November | no |
| `christmasEve` | Christmas Eve | December 24 | no |
| `christmas` | Christmas | December 25 | yes |
| `newYearsEve` | New Year's Eve | December 31 | no |

A fixed-date holiday is taken on its own date: there is no "observed on Monday" rule.

| Check | Value | Test |
|---|---|---|
| Thanksgiving 2026, 2025 | 20261126, 20251127 | `DayTypeTests.holidaysFallOnTheRightDates` |
| Day after Thanksgiving 2026 | 20261127 | same |
| MLK Day, Presidents' Day, Memorial Day, Labor Day 2026 | 20260119, 20260216, 20260525, 20260907 | same |
| Columbus Day 2026, 2027; Veterans Day 2026 | 20261012, 20271011; 20261111 | `HolidayRuleTests.columbusDayAndVeteransDayFallWhereTheyShould` |
| 20261225; 20261124 | Christmas; no holiday | `DayTypeTests.holidaysFallOnTheRightDates` |
| The eleven major ones, and the three that are not | as in the table | `HolidayRuleTests.theMajorHolidaysAreTheseEleven` |

Worked examples of the order:

| Day | What is known | Answer | Test |
|---|---|---|---|
| Every major holiday of 2026 and 2027 on a weekday | nothing | Sunday, `assumedWeekend`, not unsure, note "<name>: showing the Sunday schedule, as on most major holidays"; the override for that day is 2 | `HolidayRuleTests.withNothingLearnedItIsTheSundayScheduleAndNotFlagged` |
| The same on a Saturday or Sunday | nothing | nothing to say | same |
| 2026-11-27, 2026-12-24, 2026-12-31 | nothing | weekday, `unknownHoliday`, unsure | `HolidayRuleTests.otherUnknownDaysKeepTheCalendarAndAreFlagged` |
| 2026-11-24, an ordinary Tuesday | nothing | nothing to say | same |
| Thanksgiving 2026 | today's trains fit Saturday (100 samples, sums 500, 80, 400) | Saturday, not unsure | `HolidayRuleTests.whatWasLearnedBeatsTheAssumption` |
| Thanksgiving 2026 | today's trains fit the weekday schedule (sums 80, 500, 400) | nothing to say: the calendar stands | same |
| Thanksgiving 2026 | Thanksgiving 2025 fitted Saturday | Saturday, `earlierYear(2025)`, unsure | same |
| Thanksgiving 2026 | Thanksgiving 2025 fitted Sunday; then also today fits Saturday | Sunday with the note "Thanksgiving: using 2025's schedule (Sunday) until live trains are seen"; then Saturday | `DayTypeTests.aHolidayStartsFromLastYearsAnswer`, `todaysLiveDataBeatsLastYear` |
| Christmas 2026 (a Friday) | Christmas 2025 (a Thursday) ran Sunday | Sunday, `earlierYear(2025)` | `StoredLogTests.lastYearsHolidayOnlyCarriesWhenItRanSomethingUnusual` |
| Christmas Eve 2028 (a Sunday) | Christmas Eve 2027 (a Friday) ran its ordinary weekday schedule | Sunday, `unknownHoliday`: an ordinary year says nothing, and a weekday answer never lands on a Sunday | same |
| July 4, 2027 (a Sunday) | July 4, 2026 (a Saturday) ran Saturday | nothing to say | same |
| Overrides around noon on 2026-11-24 | nothing | `{20261126: 2}`: Thanksgiving, two days on | `DayTypeTests.anOrdinaryDayKeepsItsTimetable` |
| Overrides around noon on 2026-11-17 | nothing | none | same |
| The trains listed on Thanksgiving 2026 with those overrides | | Sunday's, not the weekday's | `HolidayRuleTests.theScheduleReallyChangesOnTheDay` |

### Learning a day's schedule from live trains

`DayTypeLog.record(arrivals, schedule, now)` scores one look at the live feed against each of the three schedules, and `DayObservation.matched` decides once there is enough. The stored shape is in [Storage](storage.md#daytypesjson).

Constants:

| Name | Value | Meaning |
|---|---|---|
| `DayTypeLog.minimumSamples` | 40 | trains needed before anything is decided |
| `DayTypeLog.minimumLooks` | 3 | separate looks needed |
| `DayTypeLog.minimumSpan` | 30 minutes | from the first of those looks to the last |
| `DayTypeLog.lookSpacing` | 5 minutes | looks closer together than this are one look |
| gap cap | 10 minutes | the most one train can add to a schedule's sum |
| earliest train scored | 5:00 AM | |
| fits well enough | mean gap at most 2.5 minutes | |
| fits clearly better | at least 1.5 minutes better than the calendar's schedule | |

**Scoring one look.** Nothing is recorded unless the schedule has exactly three services. Take today's observation (or start one). For each live arrival:

1. It must be due **today** (New York day) and its clock minute must be 300 or more (5:00 AM). Otherwise skip it.
2. Work out every station the train serves from where it is, from its head sign ([Head signs](#head-signs-which-train-serves-which-destination)), as a bit mask. None, or a station with no departures in the schedule: skip it.
3. Make the train's key: `<station id>|<head sign>|<clock minute ÷ 10, rounded down>`. If today's list already has it, skip it: the same train shows in look after look, its time drifting a little, and counts once.
4. For each of the three schedules, its gap is the smallest difference, in minutes, between the train's clock minute and the `minute` of any departure from that station, of that service, whose `downstream` shares a station with the mask. No such departure, or a difference over 10: the gap is 10.
5. Add 1 to `samples` and each gap to that schedule's place in `errorSum`.

If at least one train was counted in this look: when the last look was under 5 minutes ago this is still the same look; otherwise add 1 to `looks`, set `firstLook` if it is not set, and set `lastLook` to now.

Then keep today's list of keys, drop days before January 1 of two years ago, and remove the key lists of every other day.

**Deciding.** `matched` is nothing until `samples ≥ 40` **and** the looks are spread out (`looks ≥ 3` and `lastLook − firstLook ≥ 30 minutes`; a day written by an early build, with no looks recorded, counts as spread out). Then:

- the mean gap of each schedule is its sum divided by `samples`;
- the best is the schedule with the smallest mean (on a tie, the first of weekday, Saturday, Sunday);
- the day ran the **best** when it is not the calendar's, its mean is at most 2.5, and the calendar's mean is at least 1.5 higher;
- otherwise the day ran the **calendar's** schedule.

The three-looks rule exists because one look covers every station at once: forty trains can come from a single disrupted moment, and one such moment must not change a day's schedule (decided 2026-11-29, [decisions/trains.md](../decisions/trains.md)).

**Who records.** Only the caller that made a fresh look, and only when it has arrivals: a widget (`WidgetPlanner.plan`) or the app's Trains tab (`TrainsView.reload`), each as one locked read-change-write (`DayTypeLog.learn`). So a phone with no widget still learns a holiday while the app is open.

| Case | Result | Test |
|---|---|---|
| Thanksgiving 2026, six hourly looks from 7:07 to 12:07 at trains running Sunday's schedule | at least 40 samples; matched Sunday; note "Thanksgiving: live trains match the Sunday schedule"; overrides `{20261126: 2}` | `DayTypeTests.liveTrainsOnTheSundayTimetableAreRecognisedOnAHoliday` |
| An ordinary Tuesday, the same looks at weekday trains | matched weekday; nothing to say | `DayTypeTests.anOrdinaryDayKeepsItsTimetable` |
| Five trains only | nothing matched; Thanksgiving falls back to the Sunday assumption | `DayTypeTests.tooLittleDataDecidesNothing` |
| Trains seen at 2:00 AM | none counted | `DayTypeTests.overnightArrivalsAreNotCounted` |
| The same two trains seen in looks at +0, +1 and +2 minutes | 2 samples, 1 look | `StoredLogTests.theSameTrainSeenAgainCountsOnce` |
| A Tuesday with 50 samples fitting Saturday (sums 300, 30, 300) from 1 look | nothing matched | `StoredLogTests.oneMomentIsNotEnoughToChangeADaysSchedule` |
| the same from 3 looks within 20 minutes | nothing matched | same |
| the same from 3 looks over 40 minutes | Saturday | same |
| Looks at +0, +20 and +40 minutes | counted 1, 2, 3; spread out | `StoredLogTests.looksAreCountedWhenTheyAreMinutesApart` |

## Stations

`Station` (`Shared/Station.swift`). Thirteen, in this fixed order. **The order is data**: a station's position is its bit in every `downstream` mask, so a new station must be added at the end and the schedule imported again.

| # | Id (raw value) | Bit | Name | Short name | Line label | Badge | Feed code | Latitude | Longitude |
|---|---|---|---|---|---|---|---|---|---|
| 0 | `newark` | 1 | Newark | Newark | NWK | NWK | `NWK` | 40.7345 | −74.1638 |
| 1 | `harrison` | 2 | Harrison | Harrison | HAR | HAR | `HAR` | 40.7393 | −74.1558 |
| 2 | `journalSquare` | 4 | Journal Square | J Sq | JSQ | JSQ | `JSQ` | 40.7332 | −74.0628 |
| 3 | `groveStreet` | 8 | Grove Street | Grove | GRV | GRV | `GRV` | 40.7196 | −74.0431 |
| 4 | `exchangePlace` | 16 | Exchange Place | Exch Pl | EXP | EXP | `EXP` | 40.7163 | −74.0329 |
| 5 | `worldTradeCenter` | 32 | World Trade Center | WTC | WTC | WTC | `WTC` | 40.7116 | −74.0113 |
| 6 | `newport` | 64 | Newport | Newport | NEW | NPT | `NEW` | 40.7268 | −74.0338 |
| 7 | `hoboken` | 128 | Hoboken | Hoboken | HOB | HOB | `HOB` | 40.7359 | −74.0292 |
| 8 | `christopherStreet` | 256 | Christopher Street | Chris St | CHR | CHR | `CHR` | 40.7330 | −74.0071 |
| 9 | `ninthStreet` | 512 | 9th Street | 9th | 9th | 9 | `09S` | 40.7343 | −73.9990 |
| 10 | `fourteenthStreet` | 1024 | 14th Street | 14th | 14th | 14 | `14S` | 40.7374 | −73.9969 |
| 11 | `twentyThirdStreet` | 2048 | 23rd Street | 23rd | 23rd | 23 | `23S` | 40.7429 | −73.9929 |
| 12 | `thirtyThirdStreet` | 4096 | 33rd Street | 33rd | 33rd | 33 | `33S` | 40.7491 | −73.9883 |

| Column | Used for |
|---|---|
| Id | every stored value and link: preferences, files, `pathglance://line?from=…&to=…` |
| Bit | `1` shifted left by the position; the `downstream` masks |
| Name | titles and sentences in the app |
| Short name | tight places: the Rectangle's top row ("From J Sq"), route names, list titles |
| Line label | the destination at the start of a widget line |
| Badge | two or three characters for the round station badge |
| Feed code | `consideredStation` in PATH's live feed |
| Latitude, longitude | picking the nearest station ([Data sources, Location](data-sources.md#location)) and the 200 m circles watched with "always" location |

Every station has its own bit and its own feed code (`StationTests.everyStationHasItsOwnBit`, `RealtimeFeedTests.everyStationHasItsOwnFeedCode`). The default station, when nothing is chosen and no location is known, is Journal Square.

## Lines

The schedule does not store lines. A train's route is the `downstream` mask it carries at each stop, which comes straight from the row of PATH's table it was read from. Lines are named in the code in four places, each for its own purpose; a port needs all four tables.

### The four lines, in travel order

| Line | PATH's code in issues | Stops, in order | Runs |
|---|---|---|---|
| Newark to World Trade Center | `NWK-WTC` | Newark, Harrison, Journal Square, Grove Street, Exchange Place, World Trade Center | every day |
| Journal Square to 33rd Street | `JSQ-33` | Journal Square, Grove Street, Newport, Christopher Street, 9th Street, 14th Street, 23rd Street, 33rd Street | every day |
| Hoboken to 33rd Street | `HOB-33` | Hoboken, Christopher Street, 9th Street, 14th Street, 23rd Street, 33rd Street | every day |
| Hoboken to World Trade Center | `HOB-WTC` | Hoboken, Newport, Exchange Place, World Trade Center | **weekdays only** |
| Journal Square to 33rd Street **via Hoboken** (nights and weekends) | reported under `JSQ-33` | Journal Square, Grove Street, Newport, Hoboken, Christopher Street, 9th Street, 14th Street, 23rd Street, 33rd Street | when PATH's tables say so |

Every line runs in both directions. "Runs" is what the importer insists on ([Data sources](data-sources.md#the-importer-step-by-step), step 7); when the via-Hoboken routing runs is whatever the downloaded tables hold. A train may skip a stop (PATH's overnight trains pass 9th and 23rd Street): the schedule then has no departure for it there and its mask lacks that bit.

### Where each table is and what it decides

| Table | Code | Contents | Decides |
|---|---|---|---|
| Line ends | `BoardRules.terminals` | 33rd Street, World Trade Center, Journal Square, Hoboken, Newark, **in that order** | what a destination tab or a widget line can be, and the standard order of lines (`lineOrder` in [Storage](storage.md#shared-preferences-read-by-the-app-and-the-widgets)) |
| Head-sign lines | `RealtimeFeed.lines`, `viaHobokenLine` | the four lines and the via-Hoboken routing, as in the table above | which destination a live train serves (next section) |
| Issue line codes | `PathLines.stations` | `NWK-WTC`, `HOB-33`, `HOB-WTC` as above; **`JSQ-33` includes Hoboken**: Journal Square, Grove Street, Newport, Hoboken, Christopher Street, 9th, 14th, 23rd, 33rd | whether an issue that names a code affects a trip: both the origin and the destination are on the code's list, in either direction (`AlertEntryTests.anIssueAffectsOnlyTripsOnItsLines`); since 2026-12-11 the stops an issue names along the code's list decide too ([Rules: issues](rules-issues.md#what-an-issue-does-and-to-whom)). Reading codes out of PATH's wording is in [Rules: issues](rules-issues.md#lines-reported-as-delayed-or-suspended) |
| Required runs | `WebTimetableImporter.requiredRuns`, `ScheduleSummary.pairs` | the eight end-to-end pairs: each of the four lines in both directions | what a complete schedule page must have; what the schedule summary in Settings lists |

### Head signs: which train serves which destination

`RealtimeFeed.serves(headSign, from origin, to target)` answers: does a train showing this head sign, boarded at `origin`, stop at `target`? PATH's live feed gives only the sign, so the route is worked out from it.

1. Put the sign in lower case. Find where the train ends, by the first of these that the sign **contains**:

	| Contains | Ends at |
	|---|---|
	| `world trade` or `wtc` | World Trade Center |
	| `33` | 33rd Street |
	| `journal` | Journal Square |
	| `newark` | Newark |
	| `hoboken` | Hoboken |
	| none of them | the answer is no |

2. The train goes by way of Hoboken when the sign contains `via hob`.
3. A train **reaches** `target` on a list of stops when, reading the list forwards or backwards, the list ends at the train's end, both stations are on it, and `target` comes after `origin`.
4. If the train goes by way of Hoboken: the answer is whether it reaches `target` on the via-Hoboken list.
5. Otherwise take the lines (of the four) that contain `origin` and have the train's end as one of their two ends. If there are any: the answer is whether it reaches `target` on any of them.
6. If there are none: the answer is whether it reaches `target` on the via-Hoboken list. The feed sometimes drops "via Hoboken" from the sign at stations along the way.

| Sign | From | To | Serves? | Why |
|---|---|---|---|---|
| "Journal Square" | Hoboken | Newport | yes | no regular line runs from Hoboken to Journal Square, so the via-Hoboken list is used |
| "Journal Square" | Hoboken | Journal Square | yes | same |
| "Journal Square" | Hoboken | Christopher Street | no | that is behind the train |
| "33rd via HOB" | Grove Street | Hoboken | yes | by way of Hoboken |
| "33rd Street" | Grove Street | Hoboken | no | the direct train does not call there |
| "Out of service" | Grove Street | Newport | no | no known end |

(`RealtimeFeedTests.aSignThatDroppedViaHobokenStillMatchesOvernight`.) A live train whose sign cannot be placed is ignored: the board stays as the schedule has it (`RealtimeFeedTests.aBoardIgnoresLiveTrainsItCannotPlace`).

**If PATH adds or renames a head sign**, this rule is the one place to teach it. A sign the rule does not know looks like "no live trains for this line" at every station, all day ([Data](data.md#signal-2-the-live-feed-has-nothing-for-a-line-that-should-be-running)).

## Open questions

- **Holidays.** Whether PATH runs the Sunday schedule, the Saturday one or a special one on each major holiday is assumed, not known. It is to be asked of PATH ([todos](../todos.md)).
- **Observed holidays.** A holiday on a weekend is not moved to the Monday or Friday. Not verified: whether PATH runs a holiday schedule on the observed day.
